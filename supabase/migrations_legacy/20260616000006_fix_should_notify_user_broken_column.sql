-- ============================================================================
-- BUG FIX: should_notify_user references non-existent column
-- ============================================================================
--
-- Problem:
--   public.should_notify_user(p_user_id UUID, p_channel TEXT) tries to
--   SELECT notification_preferences FROM public.profiles, but that column
--   does not exist. It was replaced by the public.notification_preferences
--   table in an earlier overhaul (20260612_notification_preference_overhaul.sql).
--
-- Impact:
--   Any trigger that calls should_notify_user (e.g. trg_notify_new_job_application
--   on public.job_applications) hard-fails with:
--     column "notification_preferences" does not exist
--   This blocks all job application inserts.
--
-- Fix:
--   Rewrite should_notify_user to query the public.notification_preferences
--   table instead of the missing profiles column.
--   Default to TRUE (allow notifications) when no preferences exist.

CREATE OR REPLACE FUNCTION public.should_notify_user(p_user_id UUID, p_channel TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_email_enabled BOOLEAN;
  v_in_app_enabled BOOLEAN;
BEGIN
  -- Default: allow all if no prefs set
  IF p_user_id IS NULL THEN
    RETURN true;
  END IF;

  -- Check the new notification_preferences table for the user.
  -- We aggregate across all preference rows: if ANY row has the channel
  -- explicitly disabled, we respect it; otherwise default to true.
  SELECT
    bool_and(COALESCE(email_enabled, true)),
    bool_and(COALESCE(in_app_enabled, true))
  INTO v_email_enabled, v_in_app_enabled
  FROM public.notification_preferences
  WHERE user_id = p_user_id;

  -- No rows found -> default allow
  IF v_email_enabled IS NULL AND v_in_app_enabled IS NULL THEN
    RETURN true;
  END IF;

  -- Map channel to preference column
  CASE p_channel
    WHEN 'email' THEN
      RETURN COALESCE(v_email_enabled, true);
    WHEN 'push', 'in_app' THEN
      RETURN COALESCE(v_in_app_enabled, true);
    ELSE
      -- For unmapped channels (sms, job_alert, offer_letter), default allow
      RETURN true;
  END CASE;
END;
$$;

-- Fix the trigger function that inserts notifications with wrong column names
CREATE OR REPLACE FUNCTION public.notify_new_job_application()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_job_owner UUID;
  v_should_notify BOOLEAN;
BEGIN
  SELECT COALESCE(posted_by, created_by) INTO v_job_owner
  FROM public.jobs
  WHERE id = NEW.job_id;

  SELECT public.should_notify_user(v_job_owner, 'email') INTO v_should_notify;

  IF v_should_notify AND v_job_owner IS NOT NULL THEN
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'notifications') THEN
      INSERT INTO public.notifications (recipient_id, type, title, message, link, created_at)
      VALUES (
        v_job_owner,
        'job_application',
        'New Job Application',
        'Someone applied to your job posting.',
        '/jobs/' || NEW.job_id || '/manage',
        NOW()
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_new_job_application ON public.job_applications;
CREATE TRIGGER trg_notify_new_job_application
  AFTER INSERT ON public.job_applications
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_new_job_application();
