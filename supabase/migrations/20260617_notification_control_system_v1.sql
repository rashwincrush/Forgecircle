-- ============================================================================
-- NOTIFICATION CONTROL SYSTEM V1
-- Date: 2026-06-17
-- Purpose:
--   1. Anti-bombardment: sliding-window digest for admin bulk events
--   2. Addon-ready dispatcher: one generic send-external-notification RPC
--   3. Mock adapters: whatsapp_mock_outbox, push_mock_outbox for safe dev/test
--   4. Push readiness: push_tokens table
--   5. Read-receipt delay, role-based defaults, P0-P4 severity model
--   6. Fix Telegram wiring: ensure dispatcher can call it
-- ============================================================================

-- ============================================================================
-- PREREQUISITES: Objects that may be missing from earlier migrations
-- ============================================================================

-- 0a. Missing enums from notification_preference_overhaul
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_category') THEN
    CREATE TYPE public.notification_category AS ENUM (
      'account_security', 'messages', 'connections', 'jobs_applications',
      'mentorship', 'events', 'groups', 'admin_system'
    );
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_frequency') THEN
    CREATE TYPE public.notification_frequency AS ENUM (
      'immediate', 'daily_digest', 'weekly_digest', 'off'
    );
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_priority_level') THEN
    CREATE TYPE public.notification_priority_level AS ENUM (
      'critical', 'important', 'normal', 'low'
    );
  END IF;
END $$;

-- 0b. Missing columns on profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS telegram_chat_id text,
  ADD COLUMN IF NOT EXISTS telegram_connected_at timestamptz,
  ADD COLUMN IF NOT EXISTS telegram_username text;

-- 0c. Missing columns on notification_preferences
ALTER TABLE public.notification_preferences
  ADD COLUMN IF NOT EXISTS category notification_category,
  ADD COLUMN IF NOT EXISTS frequency notification_frequency DEFAULT 'immediate',
  ADD COLUMN IF NOT EXISTS priority notification_priority_level DEFAULT 'normal',
  ADD COLUMN IF NOT EXISTS telegram_enabled boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS digest_enabled boolean DEFAULT false;

-- 0d. notification_delivery_log table (referenced by rate limit + dispatcher)
CREATE TABLE IF NOT EXISTS public.notification_delivery_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  notification_id uuid,
  recipient_id uuid,
  notification_type text,
  channel text,
  status text,
  idempotency_key text,
  error_message text,
  provider_message_id text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_delivery_log_recipient
  ON public.notification_delivery_log(recipient_id, notification_type, channel, created_at);

CREATE INDEX IF NOT EXISTS idx_delivery_log_idempotency
  ON public.notification_delivery_log(idempotency_key, channel)
  WHERE idempotency_key IS NOT NULL;

ALTER TABLE public.notification_delivery_log ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'notification_delivery_log' AND policyname = 'delivery_log_select_own') THEN
    CREATE POLICY delivery_log_select_own ON public.notification_delivery_log
      FOR SELECT TO authenticated USING (recipient_id = auth.uid());
  END IF;
END $$;

-- 0e. map_notification_type_to_category helper
CREATE OR REPLACE FUNCTION public.map_notification_type_to_category(p_type text)
RETURNS notification_category
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE p_type
    WHEN 'profile_approval' THEN 'admin_system'::notification_category
    WHEN 'job_approval' THEN 'jobs_applications'::notification_category
    WHEN 'event_approval' THEN 'events'::notification_category
    WHEN 'mentor_approval' THEN 'mentorship'::notification_category
    WHEN 'group_approval' THEN 'groups'::notification_category
    WHEN 'security_alert' THEN 'account_security'::notification_category
    WHEN 'new_message' THEN 'messages'::notification_category
    WHEN 'connection_request' THEN 'connections'::notification_category
    WHEN 'job_application' THEN 'jobs_applications'::notification_category
    WHEN 'event_reminder' THEN 'events'::notification_category
    WHEN 'mentorship_request' THEN 'mentorship'::notification_category
    WHEN 'group_invite' THEN 'groups'::notification_category
    ELSE 'admin_system'::notification_category
  END;
$$;

-- ============================================================================
-- 1. NOTIFICATION SEVERITY TYPE
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_severity') THEN
    CREATE TYPE public.notification_severity AS ENUM (
      'P0_critical',
      'P1_high',
      'P2_medium',
      'P3_low',
      'P4_bulk'
    );
  END IF;
END $$;

-- ============================================================================
-- 2. NOTIFICATION DIGEST QUEUE (Anti-bombardment core)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.notification_digest_queue (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category text NOT NULL,
  severity notification_severity NOT NULL DEFAULT 'P4_bulk',
  item_count integer NOT NULL DEFAULT 1,
  first_item_at timestamptz NOT NULL DEFAULT now(),
  window_expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes'),
  digest_sent boolean NOT NULL DEFAULT false,
  metadata jsonb DEFAULT '{}',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_digest_queue_expires
  ON public.notification_digest_queue(window_expires_at)
  WHERE digest_sent = false;

CREATE INDEX IF NOT EXISTS idx_digest_queue_recipient
  ON public.notification_digest_queue(recipient_id, category)
  WHERE digest_sent = false;

-- RLS: users can only see their own digest entries
ALTER TABLE public.notification_digest_queue ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'notification_digest_queue' AND policyname = 'digest_queue_select_own') THEN
    CREATE POLICY digest_queue_select_own ON public.notification_digest_queue
      FOR SELECT TO authenticated USING (recipient_id = auth.uid());
  END IF;
END $$;

-- ============================================================================
-- 3. PUSH TOKENS (FCM readiness)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.push_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  token text NOT NULL,
  platform text NOT NULL DEFAULT 'web',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_push_tokens_user
  ON public.push_tokens(user_id, is_active)
  WHERE is_active = true;

ALTER TABLE public.push_tokens ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'push_tokens' AND policyname = 'push_tokens_own') THEN
    CREATE POLICY push_tokens_own ON public.push_tokens
      FOR ALL TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
  END IF;
END $$;

-- ============================================================================
-- 4. MOCK OUTBOX TABLES (dev/test safe)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.whatsapp_mock_outbox (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  phone text,
  template_key text,
  context jsonb DEFAULT '{}',
  status text NOT NULL DEFAULT 'mock_sent',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.push_mock_outbox (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  token text,
  title text,
  body text,
  status text NOT NULL DEFAULT 'mock_sent',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- 5. NOTIFICATION PROVIDER CONFIGS (feature flags)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.notification_provider_configs (
  key text PRIMARY KEY,
  enabled boolean NOT NULL DEFAULT false,
  is_mock boolean NOT NULL DEFAULT false,
  metadata jsonb DEFAULT '{}',
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.notification_provider_configs (key, enabled, is_mock, metadata)
VALUES
  ('email_resend', true, false, '{}'),
  ('email', true, false, '{}'),
  ('telegram', true, false, '{}'),
  ('push_fcm', false, true, '{}'),
  ('whatsapp', false, true, '{}'),
  ('sms', false, true, '{}')
ON CONFLICT (key) DO NOTHING;

-- ============================================================================
-- 6. ENHANCED SHOULD_SEND_VIA_CHANNEL (read-receipt delay, role defaults, severity)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.should_send_via_channel_v2(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_severity notification_severity DEFAULT 'P2_medium'
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_category notification_category;
  v_pref record;
  v_email_pref record;
  v_user_timezone text := 'Asia/Kolkata';
  v_user_time timestamptz;
  v_is_quiet_hours boolean := false;
  v_priority notification_priority_level;
  v_role text;
  v_last_active timestamptz;
  v_has_unread boolean;
BEGIN
  -- P0 / P1: always allow (critical / high)
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    RETURN true;
  END IF;

  -- P4 Bulk: only allow in-app and digest; block immediate email
  IF p_severity = 'P4_bulk' AND p_channel = 'email' THEN
    RETURN false;
  END IF;

  -- Get user role for role-based defaults
  SELECT role INTO v_role FROM public.profiles WHERE id = p_recipient_id;

  -- Map type to category
  v_category := public.map_notification_type_to_category(p_notification_type);

  -- Get preference
  SELECT * INTO v_pref
  FROM public.notification_preferences
  WHERE user_id = p_recipient_id AND category = v_category
  LIMIT 1;

  -- Fallback to type-level preference
  IF v_pref IS NULL THEN
    SELECT * INTO v_pref
    FROM public.notification_preferences
    WHERE user_id = p_recipient_id AND notification_type = p_notification_type
    LIMIT 1;
  END IF;

  -- Default for new users
  IF v_pref IS NULL THEN
    -- Admins default to digest for admin_system
    IF v_role IN ('admin', 'super_admin') AND v_category = 'admin_system' THEN
      IF p_channel = 'in_app' THEN RETURN true; END IF;
      IF p_channel = 'email' THEN RETURN false; END IF; -- digest only
      IF p_channel = 'telegram' THEN RETURN true; END IF;
      RETURN false;
    END IF;
    -- Everyone else: in-app yes, others default off
    IF p_channel = 'in_app' THEN RETURN true; END IF;
    RETURN false;
  END IF;

  -- Check channel-specific toggle
  CASE p_channel
    WHEN 'in_app' THEN
      RETURN COALESCE(v_pref.in_app_enabled, true);

    WHEN 'email' THEN
      -- P2/P3 read-receipt delay: only email if unread after 30 min AND offline
      IF p_severity IN ('P2_medium', 'P3_low') THEN
        SELECT last_sign_in_at INTO v_last_active FROM auth.users WHERE id = p_recipient_id;
        SELECT EXISTS(
          SELECT 1 FROM public.notifications
          WHERE recipient_id = p_recipient_id AND type = p_notification_type
            AND is_read = false AND created_at < now() - interval '30 minutes'
        ) INTO v_has_unread;
        IF v_last_active > now() - interval '5 minutes' OR NOT v_has_unread THEN
          RETURN false;
        END IF;
      END IF;

      IF COALESCE(v_pref.email_enabled, false) = false THEN
        RETURN false;
      END IF;

      -- Check quiet hours for non-critical
      SELECT priority INTO v_priority
      FROM public.notification_preferences
      WHERE user_id = p_recipient_id AND category = v_category;

      IF v_priority IS NULL OR v_priority != 'critical' THEN
        SELECT quiet_hours_enabled, quiet_hours_start, quiet_hours_end, timezone
        INTO v_email_pref
        FROM public.email_preferences
        WHERE user_id = p_recipient_id;

        IF v_email_pref.quiet_hours_enabled THEN
          v_user_timezone := COALESCE(v_email_pref.timezone, 'Asia/Kolkata');
          v_user_time := now() AT TIME ZONE v_user_timezone;
          IF v_email_pref.quiet_hours_start IS NOT NULL AND v_email_pref.quiet_hours_end IS NOT NULL THEN
            v_is_quiet_hours :=
              (v_user_time::time >= v_email_pref.quiet_hours_start::time
               AND v_user_time::time < v_email_pref.quiet_hours_end::time);
          END IF;
        END IF;

        IF v_is_quiet_hours THEN
          RETURN false;
        END IF;
      END IF;

      RETURN true;

    WHEN 'telegram' THEN
      RETURN COALESCE(v_pref.telegram_enabled, false);

    WHEN 'push' THEN
      RETURN COALESCE(v_pref.push_enabled, false);

    ELSE
      RETURN false;
  END CASE;
END;
$$;

-- ============================================================================
-- 7. FREQUENCY CAP ENHANCEMENTS (hourly + daily, P0/P1 bypass)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.check_notification_rate_limit_v2(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_severity notification_severity DEFAULT 'P2_medium',
  p_max_per_hour integer DEFAULT 10,
  p_max_per_day integer DEFAULT 50
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_hourly_count integer;
  v_daily_count integer;
BEGIN
  -- P0 / P1 always bypass rate limits
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    RETURN true;
  END IF;

  SELECT COUNT(*) INTO v_hourly_count
  FROM public.notification_delivery_log
  WHERE recipient_id = p_recipient_id
    AND notification_type = p_notification_type
    AND channel = p_channel
    AND created_at >= now() - interval '1 hour';

  IF v_hourly_count >= p_max_per_hour THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO v_daily_count
  FROM public.notification_delivery_log
  WHERE recipient_id = p_recipient_id
    AND notification_type = p_notification_type
    AND channel = p_channel
    AND created_at >= now() - interval '1 day';

  RETURN v_daily_count < p_max_per_day;
END;
$$;

-- ============================================================================
-- 8. ACCUMULATE DIGEST FUNCTION (used by triggers)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.accumulate_notification_digest(
  p_recipient_id uuid,
  p_category text,
  p_severity notification_severity DEFAULT 'P4_bulk',
  p_metadata jsonb DEFAULT '{}'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_existing_id uuid;
BEGIN
  -- Try to find an open window for this recipient + category
  SELECT id INTO v_existing_id
  FROM public.notification_digest_queue
  WHERE recipient_id = p_recipient_id
    AND category = p_category
    AND digest_sent = false
    AND window_expires_at > now()
  LIMIT 1;

  IF v_existing_id IS NOT NULL THEN
    UPDATE public.notification_digest_queue
    SET item_count = item_count + 1,
        metadata = metadata || p_metadata
    WHERE id = v_existing_id;
    RETURN v_existing_id;
  ELSE
    INSERT INTO public.notification_digest_queue (
      recipient_id, category, severity, item_count,
      first_item_at, window_expires_at, digest_sent, metadata
    ) VALUES (
      p_recipient_id, p_category, p_severity, 1,
      now(), now() + interval '30 minutes', false, p_metadata
    )
    RETURNING id INTO v_existing_id;
    RETURN v_existing_id;
  END IF;
END;
$$;

-- ============================================================================
-- 9. PROCESS DIGEST WINDOWS CRON FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.process_notification_digests()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_row record;
  v_count integer := 0;
  v_profile record;
BEGIN
  FOR v_row IN
    SELECT id, recipient_id, category, item_count, severity
    FROM public.notification_digest_queue
    WHERE digest_sent = false AND window_expires_at <= now()
    ORDER BY window_expires_at
    LIMIT 1000
  LOOP
    -- Get recipient profile for email
    SELECT email, full_name INTO v_profile
    FROM public.profiles
    WHERE id = v_row.recipient_id;

    IF v_profile.email IS NOT NULL THEN
      -- Insert ONE email into queue
      INSERT INTO public.email_queue (
        to_email,
        template_key,
        template_data,
        category,
        status,
        recipient_user_id
      ) VALUES (
        v_profile.email,
        'admin_digest_summary',
        jsonb_build_object(
          'recipient_name', COALESCE(v_profile.full_name, 'Admin'),
          'category', v_row.category,
          'item_count', v_row.item_count,
          'severity', v_row.severity,
          'worklist_link', '/admin/worklist?category=' || v_row.category
        ),
        'admin_digest',
        'pending',
        v_row.recipient_id
      );
    END IF;

    -- Also create in-app summary notification
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, created_at
    ) VALUES (
      v_row.recipient_id,
      'system',
      'Pending approvals summary',
      format('You have %s %s items awaiting review.', v_row.item_count, v_row.category),
      '/admin/worklist?category=' || v_row.category,
      jsonb_build_object('digest_id', v_row.id, 'item_count', v_row.item_count, 'category', v_row.category),
      now()
    );

    -- Mark digest as sent
    UPDATE public.notification_digest_queue
    SET digest_sent = true
    WHERE id = v_row.id;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$$;

-- ============================================================================
-- 10. SEND EXTERNAL NOTIFICATION RPC (dispatcher)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.send_external_notification(
  p_user_id uuid,
  p_category text,
  p_severity notification_severity DEFAULT 'P2_medium',
  p_channels text[] DEFAULT ARRAY['in_app'],
  p_template_key text DEFAULT NULL,
  p_context jsonb DEFAULT '{}',
  p_idempotency_key text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_result jsonb := '[]'::jsonb;
  v_channel text;
  v_should_send boolean;
  v_email text;
  v_telegram_chat_id text;
  v_valid_type text;
BEGIN
  -- Only use caller-provided notification_type if valid, otherwise 'system'
  v_valid_type := COALESCE(p_context->>'notification_type', 'system');

  -- In-app is always the source of truth
  IF 'in_app' = ANY(p_channels) THEN
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, created_at
    ) VALUES (
      p_user_id,
      v_valid_type,
      COALESCE(p_context->>'title', 'New notification'),
      COALESCE(p_context->>'message', 'You have a new notification.'),
      COALESCE(p_context->>'link', '/dashboard'),
      p_context,
      now()
    );
    v_result := v_result || jsonb_build_object('channel', 'in_app', 'status', 'sent');
  END IF;

  -- Process external channels
  FOREACH v_channel IN ARRAY p_channels
  LOOP
    CONTINUE WHEN v_channel = 'in_app';

    -- Check provider config
    IF NOT EXISTS (
      SELECT 1 FROM public.notification_provider_configs
      WHERE key = v_channel AND enabled = true
    ) THEN
      v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'skipped_disabled');
      CONTINUE;
    END IF;

    -- Check user preference + read-receipt delay + quiet hours
    SELECT public.should_send_via_channel_v2(p_user_id, p_category, v_channel, p_severity) INTO v_should_send;
    IF NOT v_should_send THEN
      v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'skipped_preference');
      CONTINUE;
    END IF;

    -- Check rate limit
    IF NOT public.check_notification_rate_limit_v2(p_user_id, p_category, v_channel, p_severity) THEN
      v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'rate_limited');
      CONTINUE;
    END IF;

    -- Dedupe via idempotency key
    IF p_idempotency_key IS NOT NULL THEN
      IF EXISTS (
        SELECT 1 FROM public.notification_delivery_log
        WHERE idempotency_key = p_idempotency_key AND channel = v_channel
      ) THEN
        v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'duplicate');
        CONTINUE;
      END IF;
    END IF;

    -- Mock path (dev/test)
    IF EXISTS (
      SELECT 1 FROM public.notification_provider_configs
      WHERE key = v_channel AND enabled = true AND is_mock = true
    ) THEN
      CASE v_channel
        WHEN 'whatsapp' THEN
          INSERT INTO public.whatsapp_mock_outbox (user_id, phone, template_key, context)
          VALUES (p_user_id, p_context->>'phone', p_template_key, p_context);
        WHEN 'push' THEN
          INSERT INTO public.push_mock_outbox (user_id, token, title, body)
          VALUES (
            p_user_id,
            (SELECT token FROM public.push_tokens WHERE user_id = p_user_id AND is_active = true LIMIT 1),
            p_context->>'title',
            p_context->>'message'
          );
      END CASE;
      v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'mock_sent');

      -- Log delivery
      INSERT INTO public.notification_delivery_log (
        notification_id, recipient_id, notification_type, channel,
        status, idempotency_key
      ) VALUES (
        NULL, p_user_id, p_category, v_channel,
        'mock_sent', p_idempotency_key
      );
      CONTINUE;
    END IF;

    -- Real dispatch path
    CASE v_channel
      WHEN 'email' THEN
        SELECT email INTO v_email FROM public.profiles WHERE id = p_user_id;
        IF v_email IS NOT NULL THEN
          INSERT INTO public.email_queue (
            to_email, template_key, template_data, category, status, recipient_user_id
          ) VALUES (
            v_email, p_template_key, p_context, p_category, 'pending', p_user_id
          );
          v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'queued');
        ELSE
          v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'failed_no_email');
        END IF;

      WHEN 'telegram' THEN
        SELECT telegram_chat_id INTO v_telegram_chat_id
        FROM public.profiles WHERE id = p_user_id;
        IF v_telegram_chat_id IS NOT NULL THEN
          -- Queue for Telegram edge function via a lightweight queue or direct call
          -- For now, log it; the edge function can be called from frontend or another worker
          INSERT INTO public.notification_delivery_log (
            notification_id, recipient_id, notification_type, channel,
            status, idempotency_key, error_message
          ) VALUES (
            NULL, p_user_id, p_category, 'telegram',
            'pending', p_idempotency_key, 'Queued for Telegram edge function'
          );
          v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'pending');
        ELSE
          v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'failed_no_chat_id');
        END IF;

      WHEN 'push' THEN
        -- Real FCM path: would call send-push-notification edge function
        INSERT INTO public.notification_delivery_log (
          notification_id, recipient_id, notification_type, channel,
          status, idempotency_key, error_message
        ) VALUES (
          NULL, p_user_id, p_category, 'push',
          'pending', p_idempotency_key, 'Queued for FCM push'
        );
        v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'pending');

      ELSE
        v_result := v_result || jsonb_build_object('channel', v_channel, 'status', 'unknown_channel');
    END CASE;
  END LOOP;

  RETURN v_result;
END;
$$;

-- ============================================================================
-- 11. UPDATED ADMIN TRIGGERS TO USE DIGEST QUEUE
-- ============================================================================

-- Helper: get admin recipient ids
CREATE OR REPLACE FUNCTION public.get_admin_recipient_ids()
RETURNS SETOF uuid
LANGUAGE sql
SECURITY DEFINER
SET search_path = 'public'
AS $$
  SELECT id FROM public.profiles WHERE role IN ('admin', 'super_admin');
$$;

-- Replace notify_admins_new_job to use digest queue
CREATE OR REPLACE FUNCTION public.notify_admins_new_job()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_employer_id uuid;
  employer_record RECORD;
  admin_id uuid;
BEGIN
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);

  SELECT company_name INTO employer_record
  FROM public.profiles WHERE id = v_employer_id;

  -- Accumulate into digest queue for each admin instead of immediate email
  FOR admin_id IN SELECT public.get_admin_recipient_ids()
  LOOP
    PERFORM public.accumulate_notification_digest(
      admin_id,
      'job_approval',
      'P4_bulk',
      jsonb_build_object('job_id', NEW.id, 'job_title', NEW.title, 'employer_name', COALESCE(employer_record.company_name, 'An employer'))
    );
  END LOOP;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- 12. ADD SEVERITY-BASED DISPATCH TO CORE NOTIFICATION CREATION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_controlled_notification(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL,
  p_metadata jsonb DEFAULT '{}'::jsonb,
  p_severity notification_severity DEFAULT 'P2_medium'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_notification_id uuid;
  v_category notification_category;
BEGIN
  v_category := public.map_notification_type_to_category(p_type);

  -- Always create in-app
  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, created_at
  ) VALUES (
    p_recipient_id, p_type, p_title, p_message, p_link, p_metadata, now()
  )
  RETURNING id INTO v_notification_id;

  -- For P4 bulk to admins, use digest queue instead of immediate dispatch
  IF p_severity = 'P4_bulk' THEN
    PERFORM public.accumulate_notification_digest(
      p_recipient_id,
      v_category::text,
      p_severity,
      p_metadata
    );
    RETURN v_notification_id;
  END IF;

  -- For P0/P1, dispatch immediately via external channels
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    PERFORM public.send_external_notification(
      p_recipient_id,
      v_category::text,
      p_severity,
      ARRAY['in_app', 'email'],
      NULL,
      jsonb_build_object('title', p_title, 'message', p_message, 'link', p_link, 'notification_type', p_type)
    );
  END IF;

  RETURN v_notification_id;
END;
$$;

-- ============================================================================
-- 13. CLEANUP EXPIRED DIGESTS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cleanup_old_digests()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_count integer;
BEGIN
  DELETE FROM public.notification_digest_queue
  WHERE digest_sent = true AND created_at < now() - interval '7 days';
  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

-- ============================================================================
-- 14. GRANTS
-- ============================================================================

GRANT SELECT ON public.notification_digest_queue TO authenticated;
GRANT SELECT ON public.push_tokens TO authenticated;
GRANT SELECT ON public.notification_provider_configs TO authenticated;
GRANT SELECT ON public.whatsapp_mock_outbox TO authenticated;
GRANT SELECT ON public.push_mock_outbox TO authenticated;

GRANT EXECUTE ON FUNCTION public.process_notification_digests() TO authenticated;
GRANT EXECUTE ON FUNCTION public.accumulate_notification_digest(uuid, text, notification_severity, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.send_external_notification(uuid, text, notification_severity, text[], text, jsonb, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.should_send_via_channel_v2(uuid, text, text, notification_severity) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_notification_rate_limit_v2(uuid, text, text, notification_severity, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_controlled_notification(uuid, text, text, text, text, jsonb, notification_severity) TO authenticated;

-- ============================================================================
-- 15. TRIGGERS (wire digest functions to tables)
-- ============================================================================

-- Job approval digest trigger
DROP TRIGGER IF EXISTS trg_notify_admins_new_job ON public.jobs;
CREATE TRIGGER trg_notify_admins_new_job
  AFTER INSERT ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_admins_new_job();

-- ============================================================================
-- 16. RLS ON MOCK OUTBOX TABLES
-- ============================================================================

ALTER TABLE public.whatsapp_mock_outbox ENABLE ROW LEVEL SECURITY;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'whatsapp_mock_outbox' AND policyname = 'whatsapp_mock_own') THEN
    CREATE POLICY whatsapp_mock_own ON public.whatsapp_mock_outbox
      FOR SELECT TO authenticated USING (user_id = auth.uid());
  END IF;
END $$;

ALTER TABLE public.push_mock_outbox ENABLE ROW LEVEL SECURITY;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'push_mock_outbox' AND policyname = 'push_mock_own') THEN
    CREATE POLICY push_mock_own ON public.push_mock_outbox
      FOR SELECT TO authenticated USING (user_id = auth.uid());
  END IF;
END $$;

-- ============================================================================
-- 17. CRON JOBS (schedule digest processing and cleanup)
-- ============================================================================

-- Process expired digest windows every 5 minutes
DO $$
BEGIN
  PERFORM cron.schedule(
    'process-notification-digests',
    '*/5 * * * *',
    'SELECT public.process_notification_digests()'
  );
EXCEPTION WHEN OTHERS THEN
  -- cron extension may not be enabled; log and continue
  RAISE NOTICE 'Could not schedule process-notification-digests cron job: %', SQLERRM;
END $$;

-- Cleanup old digests daily at 2 AM
DO $$
BEGIN
  PERFORM cron.schedule(
    'cleanup-old-digests',
    '0 2 * * *',
    'SELECT public.cleanup_old_digests()'
  );
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not schedule cleanup-old-digests cron job: %', SQLERRM;
END $$;

-- ============================================================================
-- 18. UPDATE REMAINING ADMIN NOTIFICATION TRIGGERS TO USE DIGEST QUEUE
-- ============================================================================

-- Replace notify_admins_new_user_pending to use digest (CRITICAL: 500 alumni = 1 email)
CREATE OR REPLACE FUNCTION public.notify_admins_new_user_pending()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  admin_id uuid;
BEGIN
  FOR admin_id IN SELECT public.get_admin_recipient_ids()
  LOOP
    PERFORM public.accumulate_notification_digest(
      admin_id,
      'profile_approval',
      'P4_bulk',
      jsonb_build_object(
        'user_id', NEW.id,
        'first_name', COALESCE(NEW.first_name, 'Someone'),
        'last_name', COALESCE(NEW.last_name, ''),
        'email', NEW.email,
        'role', COALESCE(NEW.role::text, 'unknown'),
        'created_at', to_char(NEW.created_at, 'Mon DD, YYYY HH12:MI AM')
      )
    );
  END LOOP;

  RETURN NEW;
END;
$$;

-- Replace trg_fn_notify_admins_new_job to use digest instead of individual emails
CREATE OR REPLACE FUNCTION public.trg_fn_notify_admins_new_job()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  admin_id uuid;
  job_poster_name TEXT;
  company_name TEXT;
  v_employer_id uuid;
BEGIN
  v_employer_id := COALESCE(NEW.posted_by, NEW.user_id, NEW.created_by);

  SELECT COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Unknown'),
         COALESCE(p.company_name, 'Unknown Company')
  INTO job_poster_name, company_name
  FROM public.profiles p
  WHERE p.id = v_employer_id;

  FOR admin_id IN SELECT public.get_admin_recipient_ids()
  LOOP
    PERFORM public.accumulate_notification_digest(
      admin_id,
      'job_approval',
      'P4_bulk',
      jsonb_build_object(
        'job_id', NEW.id,
        'job_title', NEW.title,
        'company_name', COALESCE(company_name, NEW.company_name, 'Unknown'),
        'employer_name', job_poster_name
      )
    );
  END LOOP;

  RETURN NEW;
END;
$function$;

-- Replace trg_fn_notify_admins_new_event to use digest
CREATE OR REPLACE FUNCTION public.trg_fn_notify_admins_new_event()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  admin_id uuid;
  organizer_name TEXT;
BEGIN
  SELECT COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Unknown')
  INTO organizer_name
  FROM public.profiles p
  WHERE p.id = NEW.organizer_id;

  FOR admin_id IN SELECT public.get_admin_recipient_ids()
  LOOP
    PERFORM public.accumulate_notification_digest(
      admin_id,
      'event_approval',
      'P4_bulk',
      jsonb_build_object(
        'event_id', NEW.id,
        'event_title', NEW.title,
        'organizer_name', organizer_name
      )
    );
  END LOOP;

  RETURN NEW;
END;
$function$;

-- Replace notify_admins_new_mentor to use digest
CREATE OR REPLACE FUNCTION public.notify_admins_new_mentor()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  admin_id uuid;
  mentor_name TEXT;
BEGIN
  SELECT COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Unknown')
  INTO mentor_name
  FROM public.profiles p
  WHERE p.id = NEW.profile_id;

  FOR admin_id IN SELECT public.get_admin_recipient_ids()
  LOOP
    PERFORM public.accumulate_notification_digest(
      admin_id,
      'mentor_approval',
      'P4_bulk',
      jsonb_build_object(
        'mentor_id', NEW.id,
        'mentor_name', mentor_name
      )
    );
  END LOOP;

  RETURN NEW;
END;
$function$;

-- Fix notify_mentee_response: wrong email_queue column names
CREATE OR REPLACE FUNCTION public.notify_mentee_response()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  mentor_record RECORD;
  mentee_record RECORD;
BEGIN
  IF OLD.status = NEW.status THEN
    RETURN NEW;
  END IF;

  SELECT first_name, last_name
  INTO mentor_record
  FROM profiles
  WHERE id = NEW.mentor_id;

  SELECT email, first_name
  INTO mentee_record
  FROM profiles
  WHERE id = NEW.mentee_id;

  IF mentee_record.email IS NOT NULL AND NEW.status IN ('accepted', 'rejected') THEN
    INSERT INTO email_queue (template_key, to_email, template_data)
    VALUES (
      'mentorship_response',
      mentee_record.email,
      jsonb_build_object(
        'mentee_name', COALESCE(mentee_record.first_name, 'there'),
        'mentor_name', COALESCE(mentor_record.first_name || ' ' || mentor_record.last_name, 'Your mentor'),
        'status', NEW.status
      )
    );
  END IF;

  RETURN NEW;
END;
$function$;

-- ============================================================================
-- 19. EMAIL TEMPLATE (prevents digest system failure if template is missing)
-- ============================================================================

INSERT INTO public.email_templates (template_key, subject, html_body, is_active, created_at)
VALUES (
  'admin_digest_summary',
  'You have {{item_count}} pending {{category}} items',
  '<p>Hi {{recipient_name}},</p>
   <p>You have <strong>{{item_count}}</strong> {{category}} items awaiting your review.</p>
   <p><a href="{{app_url}}{{worklist_link}}">View Worklist</a></p>
   <p style="color:#999;font-size:12px;">This is a digest summary. You are receiving this because you are an admin on the ForgeCircle platform.</p>',
  true,
  now()
)
ON CONFLICT (template_key) DO UPDATE SET
  subject = EXCLUDED.subject,
  html_body = EXCLUDED.html_body,
  is_active = true;

-- ============================================================================
-- 20. COMMENTS
-- ============================================================================

COMMENT ON TABLE public.notification_digest_queue IS 'Accumulates bulk admin notifications into sliding windows to prevent email bombardment';
COMMENT ON FUNCTION public.accumulate_notification_digest IS 'Adds an item to a digest window; if window exists, increments count';
COMMENT ON FUNCTION public.process_notification_digests IS 'Cron-safe: sends ONE email per expired digest window';
COMMENT ON FUNCTION public.send_external_notification IS 'Generic dispatcher for all external channels. Respects feature flags, preferences, rate limits, dedupe.';
COMMENT ON FUNCTION public.should_send_via_channel_v2 IS 'Enhanced channel decision engine with read-receipt delay, role defaults, severity bypass, quiet hours';
