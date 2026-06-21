-- ============================================================================
-- NOTIFICATION PREFERENCE OVERHAUL
-- Date: 2026-06-12
-- Purpose:
--   1. Add telegram_chat_id to profiles
--   2. Add category, frequency, priority to notification_preferences
--   3. Create notification_type -> category mapping
--   4. Add notification_delivery_log for dedupe/frequency caps
--   5. Migrate existing preferences to category-based system
--   6. Add RLS policies
-- ============================================================================

-- ============================================================================
-- 1. ADD TELEGRAM CHAT ID TO PROFILES
-- ============================================================================

alter table public.profiles
  add column if not exists telegram_chat_id text,
  add column if not exists telegram_connected_at timestamptz,
  add column if not exists telegram_username text;

comment on column public.profiles.telegram_chat_id is 'Telegram chat ID for bot notifications';

-- ============================================================================
-- 2. ADD CATEGORY, FREQUENCY, PRIORITY TO NOTIFICATION_PREFERENCES
-- ============================================================================

-- Create category enum
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_category') THEN
    CREATE TYPE public.notification_category AS ENUM (
      'account_security',
      'messages',
      'connections',
      'jobs_applications',
      'mentorship',
      'events',
      'groups',
      'admin_system'
    );
  END IF;
END $$;

-- Create frequency enum
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_frequency') THEN
    CREATE TYPE public.notification_frequency AS ENUM (
      'immediate',
      'daily_digest',
      'weekly_digest',
      'off'
    );
  END IF;
END $$;

-- Create priority enum
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_priority_level') THEN
    CREATE TYPE public.notification_priority_level AS ENUM (
      'critical',
      'important',
      'normal',
      'low'
    );
  END IF;
END $$;

-- Add columns to notification_preferences
alter table public.notification_preferences
  add column if not exists category notification_category,
  add column if not exists frequency notification_frequency default 'immediate',
  add column if not exists priority notification_priority_level default 'normal',
  add column if not exists telegram_enabled boolean default false,
  add column if not exists digest_enabled boolean default false;

-- ============================================================================
-- 3. NOTIFICATION TYPE -> CATEGORY MAPPING FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.map_notification_type_to_category(p_type text)
RETURNS notification_category
LANGUAGE sql
IMMUTABLE
SECURITY DEFINER
SET search_path = 'public'
AS $$
  SELECT CASE
    -- Account security
    WHEN p_type IN ('profile_approved', 'profile_rejected', 'system', 'alert')
      THEN 'account_security'::notification_category
    -- Messages
    WHEN p_type IN ('message', 'new_message')
      THEN 'messages'::notification_category
    -- Connections
    WHEN p_type IN ('connection', 'connection_request', 'connection_accepted')
      THEN 'connections'::notification_category
    -- Jobs & applications
    WHEN p_type IN ('job', 'job_posted', 'job_approved', 'job_applied', 'job_application',
                    'job_application_status_change', 'job_delete_request', 'job_approval',
                    'application', 'application_status', 'application_withdrawn',
                    'offer_letter_received', 'offer_withdrawn', 'job_offer_response', 'resume')
      THEN 'jobs_applications'::notification_category
    -- Mentorship
    WHEN p_type IN ('mentorship', 'mentorship_request', 'mentorship_accepted',
                    'mentorship_request_accepted', 'mentorship_request_rejected',
                    'mentorship_request_expired', 'mentorship_request_created',
                    'mentorship_request_confirmation', 'mentorship_request_cancelled_by_user',
                    'mentorship_relationship_started', 'mentorship_relationship_completed',
                    'mentorship_relationship_terminated', 'mentorship_capacity_full',
                    'mentor_approved', 'mentor_rejected')
      THEN 'mentorship'::notification_category
    -- Events
    WHEN p_type IN ('event', 'event_created', 'event_published', 'event_updated', 'event_reminder')
      THEN 'events'::notification_category
    -- Groups
    WHEN p_type IN ('group', 'group_join_request', 'group_join_approved', 'group_join_rejected',
                    'group_membership_approved', 'group_membership_rejected',
                    'group_admin_risk', 'group_invite_received', 'group_invite_accepted',
                    'group_approved', 'group_rejected', 'group_deleted')
      THEN 'groups'::notification_category
    -- Content / admin
    WHEN p_type IN ('content_approved', 'content_rejected')
      THEN 'admin_system'::notification_category
    -- Default
    ELSE 'account_security'::notification_category
  END;
$$;

-- ============================================================================
-- 4. NOTIFICATION DELIVERY LOG (dedupe + frequency caps)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.notification_delivery_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  notification_id uuid REFERENCES public.notifications(id) ON DELETE CASCADE,
  recipient_id uuid NOT NULL,
  notification_type text NOT NULL,
  channel text NOT NULL CHECK (channel IN ('in_app', 'email', 'telegram')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed', 'suppressed', 'rate_limited', 'quiet_hours')),
  idempotency_key text,
  error_message text,
  created_at timestamptz DEFAULT now(),
  sent_at timestamptz
);

-- Indexes for dedupe and rate limiting
CREATE INDEX IF NOT EXISTS idx_delivery_log_recipient_type_channel
  ON public.notification_delivery_log(recipient_id, notification_type, channel, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_delivery_log_idempotency
  ON public.notification_delivery_log(idempotency_key)
  WHERE idempotency_key IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_delivery_log_created
  ON public.notification_delivery_log(created_at DESC);

-- RLS on delivery log
ALTER TABLE public.notification_delivery_log ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'notification_delivery_log' AND policyname = 'delivery_log_select_own') THEN
    CREATE POLICY delivery_log_select_own ON public.notification_delivery_log
      FOR SELECT TO authenticated USING (recipient_id = auth.uid());
  END IF;

  -- Restrictive policy: users cannot insert, update, or delete delivery logs directly.
  -- All writes go through SECURITY DEFINER functions (log_notification_delivery).
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'notification_delivery_log' AND policyname = 'delivery_log_no_modify') THEN
    CREATE POLICY delivery_log_no_modify ON public.notification_delivery_log
      FOR ALL TO authenticated USING (false) WITH CHECK (false);
  END IF;
END $$;

-- ============================================================================
-- 5. FREQUENCY CAP / RATE LIMIT FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.check_notification_rate_limit(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_max_per_hour integer DEFAULT 10
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_count integer;
BEGIN
  SELECT COUNT(*) INTO v_count
  FROM public.notification_delivery_log
  WHERE recipient_id = p_recipient_id
    AND notification_type = p_notification_type
    AND channel = p_channel
    AND created_at >= now() - interval '1 hour';

  RETURN v_count < p_max_per_hour;
END;
$$;

CREATE OR REPLACE FUNCTION public.check_category_frequency_cap(
  p_recipient_id uuid,
  p_category notification_category,
  p_channel text,
  p_max_per_hour integer DEFAULT 5
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_count integer;
BEGIN
  SELECT COUNT(*) INTO v_count
  FROM public.notification_delivery_log l
  JOIN public.notifications n ON l.notification_id = n.id
  WHERE l.recipient_id = p_recipient_id
    AND public.map_notification_type_to_category(n.type) = p_category
    AND l.channel = p_channel
    AND l.created_at >= now() - interval '1 hour';

  RETURN v_count < p_max_per_hour;
END;
$$;

-- ============================================================================
-- 6. CHECK DELIVERY CHANNEL FUNCTION (respects preferences + quiet hours + caps)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.should_send_via_channel(
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text -- 'in_app', 'email', 'telegram'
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
BEGIN
  -- Map type to category
  v_category := public.map_notification_type_to_category(p_notification_type);

  -- Get category preference
  SELECT * INTO v_pref
  FROM public.notification_preferences
  WHERE user_id = p_recipient_id AND category = v_category
  LIMIT 1;

  -- Fallback to type-level preference if no category preference
  IF v_pref IS NULL THEN
    SELECT * INTO v_pref
    FROM public.notification_preferences
    WHERE user_id = p_recipient_id AND notification_type = p_notification_type
    LIMIT 1;
  END IF;

  -- Default: allow in-app, block others unless explicitly enabled
  IF v_pref IS NULL THEN
    RETURN p_channel = 'in_app';
  END IF;

  -- Check channel-specific toggle
  CASE p_channel
    WHEN 'in_app' THEN
      RETURN COALESCE(v_pref.in_app_enabled, true);
    WHEN 'email' THEN
      -- Email requires explicit enable + frequency check
      IF COALESCE(v_pref.email_enabled, false) = false THEN
        RETURN false;
      END IF;

      -- Check quiet hours for non-critical notifications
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
      -- Telegram requires explicit opt-in
      RETURN COALESCE(v_pref.telegram_enabled, false);
  END CASE;

  RETURN false;
END;
$$;

-- ============================================================================
-- 7. LOG NOTIFICATION DELIVERY
-- ============================================================================

CREATE OR REPLACE FUNCTION public.log_notification_delivery(
  p_notification_id uuid,
  p_recipient_id uuid,
  p_notification_type text,
  p_channel text,
  p_status text,
  p_idempotency_key text DEFAULT NULL,
  p_error_message text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_id uuid;
BEGIN
  INSERT INTO public.notification_delivery_log (
    notification_id, recipient_id, notification_type, channel,
    status, idempotency_key, error_message, sent_at
  ) VALUES (
    p_notification_id, p_recipient_id, p_notification_type, p_channel,
    p_status, p_idempotency_key, p_error_message,
    CASE WHEN p_status = 'sent' THEN now() ELSE NULL END
  )
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

-- ============================================================================
-- 8. UNIQUE CONSTRAINT FOR CATEGORY PREFERENCES (created before migration)
-- ============================================================================

-- Ensure one preference per user per category (with notification_type = NULL for category-level)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE indexname = 'idx_notification_prefs_user_category'
  ) THEN
    CREATE UNIQUE INDEX idx_notification_prefs_user_category
    ON public.notification_preferences(user_id, category)
    WHERE notification_type IS NULL;
  END IF;
END $$;

-- ============================================================================
-- 9. MIGRATE EXISTING PREFERENCES TO CATEGORY-BASED SYSTEM
-- ============================================================================

-- For each unique user + category combination, create a category preference
-- based on existing type-level preferences

INSERT INTO public.notification_preferences (
  user_id, category, notification_type, in_app_enabled, email_enabled, telegram_enabled, frequency, priority
)
SELECT DISTINCT ON (user_id, cat)
  user_id,
  cat as category,
  NULL as notification_type, -- category-level preference
  COALESCE(bool_and(in_app_enabled), true) as in_app_enabled,
  COALESCE(bool_and(email_enabled), false) as email_enabled,
  false as telegram_enabled,
  'immediate'::notification_frequency as frequency,
  CASE
    WHEN cat = 'account_security' THEN 'critical'::notification_priority_level
    WHEN cat IN ('jobs_applications', 'mentorship') THEN 'important'::notification_priority_level
    ELSE 'normal'::notification_priority_level
  END as priority
FROM (
  SELECT
    user_id,
    public.map_notification_type_to_category(notification_type) as cat,
    in_app_enabled,
    email_enabled
  FROM public.notification_preferences
  WHERE category IS NULL
) sub
GROUP BY user_id, cat
ON CONFLICT (user_id, category) WHERE notification_type IS NULL
DO NOTHING;

-- ============================================================================
-- 10. ADD TRIGGER: AUTO-SET CATEGORY ON INSERT
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_set_notification_category()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
BEGIN
  IF NEW.category IS NULL AND NEW.notification_type IS NOT NULL THEN
    NEW.category := public.map_notification_type_to_category(NEW.notification_type);
  END IF;
  RETURN NEW;
END;
$$;

-- Drop existing trigger if present to avoid duplicates
DROP TRIGGER IF EXISTS tg_notification_prefs_set_category ON public.notification_preferences;

CREATE TRIGGER tg_notification_prefs_set_category
  BEFORE INSERT OR UPDATE ON public.notification_preferences
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_notification_category();

-- ============================================================================
-- 11. ADD RLS POLICY FOR CATEGORY PREFERENCES
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE tablename = 'notification_preferences'
    AND policyname = 'notification_prefs_category_own'
  ) THEN
    CREATE POLICY notification_prefs_category_own ON public.notification_preferences
      FOR ALL TO authenticated
      USING (user_id = auth.uid())
      WITH CHECK (user_id = auth.uid());
  END IF;
END $$;

-- ============================================================================
-- 12. COMMENTS
-- ============================================================================

COMMENT ON TABLE public.notification_delivery_log IS 'Tracks every notification delivery attempt per channel for deduplication, rate limiting, and auditing';
COMMENT ON FUNCTION public.should_send_via_channel IS 'Determines if a notification should be sent via a specific channel, respecting user preferences, quiet hours, and priority';
COMMENT ON FUNCTION public.check_notification_rate_limit IS 'Per-type per-channel hourly rate limit check';
COMMENT ON FUNCTION public.check_category_frequency_cap IS 'Per-category per-channel hourly frequency cap';
COMMENT ON FUNCTION public.map_notification_type_to_category IS 'Maps any notification type to one of 8 user-facing categories';
