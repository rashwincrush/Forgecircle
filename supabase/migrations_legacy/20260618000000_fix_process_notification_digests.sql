-- ============================================================================
-- BUG FIX: process_notification_digests inserts invalid notification rows
-- Date: 2026-06-18
--
-- Problems:
--   1. Uses obsolete column `user_id` instead of `recipient_id`
--      (recipient_id is NOT NULL; user_id is nullable)
--   2. Uses type `digest` which is NOT in chk_notifications_type constraint
--   3. Missing explicit module column (relies on default, but explicit is safer)
--
-- Fix:
--   1. Change user_id -> recipient_id
--   2. Change type 'digest' -> 'system' (already valid in constraint + frontend)
--   3. Explicitly set module = 'system'
-- ============================================================================

BEGIN;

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
      recipient_id, type, title, message, link, module, is_read
    ) VALUES (
      v_digest.recipient_id,
      'system',
      CASE v_digest.digest_type
        WHEN 'admin_user_approvals' THEN v_digest.item_count || ' user approval(s) pending'
        WHEN 'job_approvals' THEN v_digest.item_count || ' job approval(s) pending'
        WHEN 'event_approvals' THEN v_digest.item_count || ' event approval(s) pending'
        ELSE v_digest.item_count || ' system alert(s)'
      END,
      'Batch digest: ' || v_digest.item_count || ' items',
      '/admin/worklist',
      'system',
      false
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

COMMIT;
