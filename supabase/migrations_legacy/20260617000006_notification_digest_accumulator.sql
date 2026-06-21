-- ============================================================================
-- P0-3: NOTIFICATION DIGEST ACCUMULATOR
-- Prevents admin email bombardment by batching notifications into digests
-- ============================================================================

BEGIN;

-- 1. Digest queue table: accumulates similar notifications for batching
CREATE TABLE IF NOT EXISTS public.notification_digests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  digest_type TEXT NOT NULL CHECK (digest_type IN ('admin_user_approvals','job_approvals','event_approvals','system_alerts')),
  -- JSON array of accumulated notification payloads
  payload JSONB NOT NULL DEFAULT '[]'::jsonb,
  -- count of accumulated items
  item_count INTEGER NOT NULL DEFAULT 0,
  -- when this digest should be sent (first item sets baseline + interval)
  scheduled_at TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '15 minutes'),
  -- status tracking
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','sent','cancelled')),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  -- dedup: one pending digest per recipient + type
  UNIQUE (recipient_id, digest_type, status)
  DEFERRABLE INITIALLY DEFERRED
);

CREATE INDEX IF NOT EXISTS idx_notification_digests_pending ON public.notification_digests(status, scheduled_at)
  WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS idx_notification_digests_recipient ON public.notification_digests(recipient_id);

ALTER TABLE public.notification_digests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS notification_digests_select ON public.notification_digests;
CREATE POLICY notification_digests_select
  ON public.notification_digests
  FOR SELECT
  TO authenticated
  USING (recipient_id = auth.uid() OR public.is_platform_admin(auth.uid()));

DROP POLICY IF EXISTS notification_digests_insert ON public.notification_digests;
CREATE POLICY notification_digests_insert
  ON public.notification_digests
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_platform_admin(auth.uid()) OR recipient_id = auth.uid());

-- 2. Helper: upsert a digest entry (accumulate or create new)
CREATE OR REPLACE FUNCTION public.upsert_notification_digest(
  p_recipient_id UUID,
  p_digest_type TEXT,
  p_item JSONB,
  p_batch_interval_minutes INTEGER DEFAULT 15
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_digest_id UUID;
  v_existing UUID;
BEGIN
  -- Look for an existing pending digest for this recipient+type
  SELECT id INTO v_existing
  FROM public.notification_digests
  WHERE recipient_id = p_recipient_id
    AND digest_type = p_digest_type
    AND status = 'pending'
    AND scheduled_at > now()
  ORDER BY created_at DESC
  LIMIT 1
  FOR UPDATE SKIP LOCKED;

  IF v_existing IS NOT NULL THEN
    -- Accumulate into existing digest
    UPDATE public.notification_digests
    SET payload = payload || p_item,
        item_count = item_count + 1,
        updated_at = now()
    WHERE id = v_existing;
    v_digest_id := v_existing;
  ELSE
    -- Create new digest
    INSERT INTO public.notification_digests (
      recipient_id, digest_type, payload, item_count, scheduled_at
    ) VALUES (
      p_recipient_id,
      p_digest_type,
      jsonb_build_array(p_item),
      1,
      now() + (p_batch_interval_minutes || ' minutes')::interval
    )
    RETURNING id INTO v_digest_id;
  END IF;

  RETURN v_digest_id;
END;
$$;

-- 3. Trigger: intercept raw admin notifications and convert to digest
-- This trigger runs on notification_preferences insert (or we call it from app code)
CREATE OR REPLACE FUNCTION public.trg_batch_admin_notifications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_recipient_id UUID;
  v_is_admin BOOLEAN;
BEGIN
  -- Only batch for admin-targeted notifications
  IF NEW.type NOT IN ('user_approval','job_approval','event_approval','content_approval') THEN
    RETURN NEW;
  END IF;

  v_recipient_id := NEW.user_id;

  -- Check if recipient is admin (admins get digested; regular users get immediate)
  SELECT public.is_platform_admin(v_recipient_id) INTO v_is_admin;

  IF v_is_admin THEN
    -- Upsert digest instead of sending immediately
    PERFORM public.upsert_notification_digest(
      v_recipient_id,
      CASE NEW.type
        WHEN 'user_approval' THEN 'admin_user_approvals'
        WHEN 'job_approval' THEN 'job_approvals'
        WHEN 'event_approval' THEN 'event_approvals'
        ELSE 'system_alerts'
      END,
      jsonb_build_object(
        'title', NEW.title,
        'body', NEW.body,
        'link', NEW.link,
        'created_at', NEW.created_at
      )
    );

  END IF;

  RETURN NEW;
END;
$$;

-- NOTE: Trigger intentionally NOT applied because `notifications` table lacks `status` column.
-- The batching logic is invoked via application code calling `upsert_notification_digest()` directly.
-- If future schema adds `status` to `notifications`, uncomment below:
-- DROP TRIGGER IF EXISTS trg_batch_admin_notifications ON public.notifications;
-- CREATE TRIGGER trg_batch_admin_notifications
--   BEFORE INSERT ON public.notifications
--   FOR EACH ROW
--   EXECUTE FUNCTION public.trg_batch_admin_notifications();

-- 4. RPC: process pending digests and send batched emails (called by pg_cron or edge function)
CREATE OR REPLACE FUNCTION public.process_notification_digests(
  p_max_batch_size INTEGER DEFAULT 100
)
RETURNS TABLE(digests_processed INTEGER, emails_sent INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_digests_processed INTEGER := 0;
  v_emails_sent INTEGER := 0;
  v_digest RECORD;
BEGIN
  FOR v_digest IN
    SELECT id, recipient_id, digest_type, payload, item_count
    FROM public.notification_digests
    WHERE status = 'pending'
      AND scheduled_at <= now()
    ORDER BY scheduled_at
    LIMIT p_max_batch_size
    FOR UPDATE SKIP LOCKED
  LOOP
    -- Insert a single consolidated notification for the digest
    INSERT INTO public.notifications (
      user_id, type, title, body, link
    ) VALUES (
      v_digest.recipient_id,
      'digest',
      CASE v_digest.digest_type
        WHEN 'admin_user_approvals' THEN v_digest.item_count || ' user approval(s) pending'
        WHEN 'job_approvals' THEN v_digest.item_count || ' job approval(s) pending'
        WHEN 'event_approvals' THEN v_digest.item_count || ' event approval(s) pending'
        ELSE v_digest.item_count || ' system alert(s)'
      END,
      'Batch digest: ' || v_digest.item_count || ' items',
      '/admin/worklist'
    );

    -- Mark digest as sent
    UPDATE public.notification_digests
    SET status = 'sent',
        updated_at = now()
    WHERE id = v_digest.id;

    v_digests_processed := v_digests_processed + 1;
    v_emails_sent := v_emails_sent + 1;
  END LOOP;

  RETURN QUERY SELECT v_digests_processed, v_emails_sent;
END;
$$;

-- 5. Cron: run every 15 minutes to process pending digests
SELECT cron.schedule(
  'process-notification-digests',
  '*/15 * * * *',
  'SELECT public.process_notification_digests()'
);

COMMIT;
