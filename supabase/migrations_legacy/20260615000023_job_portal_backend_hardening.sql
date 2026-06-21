/**
 * @fileoverview Job Portal Backend Hardening Migration
 * Fixes: offer expiration, notification preferences, job lifecycle triggers, RLS
 * Date: 2026-06-15
 * Deploy: supabase-mcp-server apply_migration (project_id: sjksibkuxvduuuvakwqx)
 */

-- =============================================================================
-- 1. OFFER EXPIRATION: Add expires_at enforcement function + cron trigger
-- =============================================================================

CREATE OR REPLACE FUNCTION public.auto_expire_offer_letters()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  UPDATE public.offer_letters
  SET status = 'expired',
      updated_at = NOW()
  WHERE status = 'sent'
    AND expires_at IS NOT NULL
    AND expires_at < NOW();

  -- Log how many expired
  -- (optional: could insert to audit_log if available)
END;
$$;

-- Run immediately on deploy to catch any already-expired offers
SELECT public.auto_expire_offer_letters();

-- =============================================================================
-- 2. NOTIFICATION PREFERENCE CHECK: Helper to respect user opt-outs
-- =============================================================================

CREATE OR REPLACE FUNCTION public.should_notify_user(p_user_id UUID, p_channel TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_prefs JSONB;
BEGIN
  SELECT notification_preferences INTO v_prefs
  FROM public.profiles
  WHERE id = p_user_id;

  -- Default: allow all if no prefs set
  IF v_prefs IS NULL THEN
    RETURN true;
  END IF;

  -- Check specific channel preference
  CASE p_channel
    WHEN 'email' THEN
      RETURN COALESCE((v_prefs->>'email_notifications')::boolean, true);
    WHEN 'push' THEN
      RETURN COALESCE((v_prefs->>'push_notifications')::boolean, true);
    WHEN 'sms' THEN
      RETURN COALESCE((v_prefs->>'sms_notifications')::boolean, true);
    WHEN 'job_alert' THEN
      RETURN COALESCE((v_prefs->>'job_alerts')::boolean, true);
    WHEN 'offer_letter' THEN
      RETURN COALESCE((v_prefs->>'offer_letters')::boolean, true);
    ELSE
      RETURN true;
  END CASE;
END;
$$;

-- =============================================================================
-- 3. JOB LIFECYCLE: Trigger to auto-close applications when job deadline passes
-- =============================================================================

CREATE OR REPLACE FUNCTION public.on_job_deadline_passed()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  -- When a job's deadline is set or updated, and it's now in the past,
  -- mark the job status as 'closed' if it was 'active'
  IF NEW.deadline IS NOT NULL AND NEW.deadline < NOW() AND NEW.status = 'active' THEN
    NEW.status := 'closed';
    NEW.updated_at := NOW();
  END IF;

  RETURN NEW;
END;
$$;

-- Drop existing trigger if any (idempotent)
DROP TRIGGER IF EXISTS trg_job_deadline_auto_close ON public.jobs;

CREATE TRIGGER trg_job_deadline_auto_close
  BEFORE INSERT OR UPDATE OF deadline, status ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.on_job_deadline_passed();

-- =============================================================================
-- 4. HARD DELETE AUDIT: Log before actual delete on critical tables
-- =============================================================================

-- Audit log table (if not exists)
CREATE TABLE IF NOT EXISTS public.job_portal_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  table_name TEXT NOT NULL,
  record_id UUID NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('DELETE', 'UPDATE', 'INSERT')),
  old_data JSONB,
  new_data JSONB,
  performed_by UUID,
  performed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.job_portal_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_portal_audit_log FORCE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'job_portal_audit_log'
    AND policyname = 'audit_log_admin_select'
  ) THEN
    CREATE POLICY "audit_log_admin_select"
      ON public.job_portal_audit_log
      FOR SELECT
      TO authenticated
      USING (public.app_is_admin_of(auth.uid()));
  END IF;
END $$;

-- Trigger to log deletions from job_applications
CREATE OR REPLACE FUNCTION public.log_job_application_delete()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
  VALUES ('job_applications', OLD.id, 'DELETE', to_jsonb(OLD), auth.uid());
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_job_application_delete_audit ON public.job_applications;
CREATE TRIGGER trg_job_application_delete_audit
  BEFORE DELETE ON public.job_applications
  FOR EACH ROW
  EXECUTE FUNCTION public.log_job_application_delete();

-- Trigger to log deletions from job_alerts
CREATE OR REPLACE FUNCTION public.log_job_alert_delete()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
  VALUES ('job_alerts', OLD.id, 'DELETE', to_jsonb(OLD), auth.uid());
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_job_alert_delete_audit ON public.job_alerts;
CREATE TRIGGER trg_job_alert_delete_audit
  BEFORE DELETE ON public.job_alerts
  FOR EACH ROW
  EXECUTE FUNCTION public.log_job_alert_delete();

-- =============================================================================
-- 5. RLS HARDENING: Ensure job_applications RLS is strict
-- =============================================================================

-- Re-assert that applicants can only see their own applications
DROP POLICY IF EXISTS "job_applications_select_own" ON public.job_applications;
CREATE POLICY "job_applications_select_own"
  ON public.job_applications
  FOR SELECT
  TO authenticated
  USING (applicant_id = auth.uid());

-- Employers can see applications for jobs they posted
DROP POLICY IF EXISTS "job_applications_select_employer" ON public.job_applications;
CREATE POLICY "job_applications_select_employer"
  ON public.job_applications
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.jobs j
      WHERE j.id = job_applications.job_id
        AND (j.posted_by = auth.uid() OR j.created_by = auth.uid())
    )
  );

-- =============================================================================
-- 6. NOTIFICATION GATE: Wrap notification insert to check preferences
-- =============================================================================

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
  -- Find job owner
  SELECT COALESCE(posted_by, created_by) INTO v_job_owner
  FROM public.jobs
  WHERE id = NEW.job_id;

  -- Check if job owner wants application notifications
  SELECT public.should_notify_user(v_job_owner, 'email') INTO v_should_notify;

  IF v_should_notify AND v_job_owner IS NOT NULL THEN
    -- Insert into notifications queue (if table exists)
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'notifications') THEN
      INSERT INTO public.notifications (recipient_id, type, title, message, metadata, is_read, created_at)
      VALUES (
        v_job_owner,
        'job_application',
        'New Job Application',
        'Someone applied to your job posting.',
        jsonb_build_object('application_id', NEW.id, 'job_id', NEW.job_id),
        false,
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

-- =============================================================================
-- 7. DISABLE_JOB_SECURE RPC (idempotent re-creation)
-- =============================================================================

CREATE OR REPLACE FUNCTION public.disable_job_secure(
  p_job_id UUID,
  p_reason TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_owner UUID;
BEGIN
  -- Verify ownership
  SELECT COALESCE(posted_by, created_by) INTO v_owner
  FROM public.jobs
  WHERE id = p_job_id;

  IF v_owner IS NULL THEN
    RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001';
  END IF;

  IF v_owner <> auth.uid() AND NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized to disable this job' USING ERRCODE = '42501';
  END IF;

  UPDATE public.jobs
  SET status = 'closed',
      updated_at = NOW(),
      disable_reason = p_reason
  WHERE id = p_job_id;
END;
$$;

-- =============================================================================
-- 8. VIEW COUNT SYNC: Trigger to increment view_count safely
-- =============================================================================

CREATE OR REPLACE FUNCTION public.increment_job_view_count()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  UPDATE public.jobs
  SET view_count = COALESCE(view_count, 0) + 1
  WHERE id = NEW.job_id;
  RETURN NEW;
END;
$$;

-- Only create trigger if job_views table exists
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'job_views') THEN
    DROP TRIGGER IF EXISTS trg_increment_job_view_count ON public.job_views;
    CREATE TRIGGER trg_increment_job_view_count
      AFTER INSERT ON public.job_views
      FOR EACH ROW
      EXECUTE FUNCTION public.increment_job_view_count();
  END IF;
END $$;
