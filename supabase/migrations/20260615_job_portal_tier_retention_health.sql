/**
 * @fileoverview Job Portal Tier Enforcement + Data Retention + Health Check
 * Date: 2026-06-15
 * Deploy: supabase-mcp-server apply_migration (project_id: sjksibkuxvduuuvakwqx)
 */

-- =============================================================================
-- 1. TIER ENFORCEMENT: Add plan checks to gated RPCs
-- =============================================================================

-- Helper: check if user has required tier
CREATE OR REPLACE FUNCTION public.require_plan_tier(p_user_id UUID, p_required_tiers TEXT[])
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_plan TEXT;
BEGIN
  SELECT COALESCE(plan, 'starter') INTO v_plan
  FROM public.profiles
  WHERE id = p_user_id;

  -- Admins bypass tier checks
  IF public.app_is_admin_of(p_user_id) THEN
    RETURN true;
  END IF;

  RETURN v_plan = ANY(p_required_tiers);
END;
$$;

-- Enforce tier on create_job_alert (Plus+ required)
CREATE OR REPLACE FUNCTION public.create_job_alert(
  p_alert_name TEXT,
  p_keywords TEXT[],
  p_location TEXT DEFAULT NULL,
  p_job_type TEXT DEFAULT NULL,
  p_experience_level TEXT DEFAULT NULL,
  p_min_salary INTEGER DEFAULT NULL,
  p_max_salary INTEGER DEFAULT NULL,
  p_frequency TEXT DEFAULT 'weekly',
  p_is_active BOOLEAN DEFAULT true
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  IF NOT public.require_plan_tier(v_user_id, ARRAY['plus', 'enterprise']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Upgrade to Plus plan required to create job alerts');
  END IF;

  -- Enforce max 10 alerts per user
  IF (SELECT COUNT(*) FROM public.job_alerts WHERE user_id = v_user_id) >= 10 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Maximum 10 job alerts allowed. Delete an existing alert first.');
  END IF;

  INSERT INTO public.job_alerts (
    user_id, alert_name, keywords, location, job_type, experience_level,
    min_salary, max_salary, frequency, is_active
  ) VALUES (
    v_user_id, p_alert_name, p_keywords, p_location, p_job_type, p_experience_level,
    p_min_salary, p_max_salary, p_frequency, p_is_active
  )
  RETURNING id INTO v_result;

  RETURN jsonb_build_object('success', true, 'alert_id', v_result);
END;
$$;

-- Enforce tier on send_offer_letter (Plus+ required)
CREATE OR REPLACE FUNCTION public.send_offer_letter(
  p_application_id UUID,
  p_file_path TEXT,
  p_file_name TEXT,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_job_owner UUID;
BEGIN
  IF NOT public.require_plan_tier(v_user_id, ARRAY['plus', 'enterprise']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Upgrade to Plus plan required to send offer letters');
  END IF;

  -- Verify ownership via job_applications -> jobs
  SELECT COALESCE(j.posted_by, j.created_by) INTO v_job_owner
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.id = p_application_id;

  IF v_job_owner IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_job_owner <> v_user_id AND NOT public.app_is_admin_of(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
  END IF;

  INSERT INTO public.offer_letters (application_id, file_path, file_name, notes, status, created_by)
  VALUES (p_application_id, p_file_path, p_file_name, p_notes, 'sent', v_user_id);

  RETURN jsonb_build_object('success', true, 'message', 'Offer letter sent');
END;
$$;

-- =============================================================================
-- 2. DATA RETENTION: Cron job to purge old expired offers and withdrawn apps
-- =============================================================================

CREATE OR REPLACE FUNCTION public.purge_expired_job_data()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_deleted_offers INTEGER := 0;
  v_deleted_applications INTEGER := 0;
BEGIN
  -- Delete expired offer letters older than 90 days
  DELETE FROM public.offer_letters
  WHERE status = 'expired'
    AND updated_at < NOW() - INTERVAL '90 days';
  GET DIAGNOSTICS v_deleted_offers = ROW_COUNT;

  -- Delete withdrawn/rejected applications older than 180 days
  DELETE FROM public.job_applications
  WHERE status IN ('withdrawn', 'rejected')
    AND updated_at < NOW() - INTERVAL '180 days';
  GET DIAGNOSTICS v_deleted_applications = ROW_COUNT;

  -- Log to audit table
  IF v_deleted_offers > 0 OR v_deleted_applications > 0 THEN
    INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
    VALUES ('retention_cleanup', gen_random_uuid(), 'DELETE',
            jsonb_build_object('deleted_offers', v_deleted_offers, 'deleted_applications', v_deleted_applications),
            NULL);
  END IF;
END;
$$;

-- Run immediately on deploy
SELECT public.purge_expired_job_data();

-- =============================================================================
-- 3. HEALTH CHECK RPC for Job Portal
-- =============================================================================

CREATE OR REPLACE FUNCTION public.job_portal_health_check()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_job_count INTEGER;
  v_alert_count INTEGER;
  v_application_count INTEGER;
  v_offer_count INTEGER;
  v_expired_offers INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_job_count FROM public.jobs WHERE status = 'active';
  SELECT COUNT(*) INTO v_alert_count FROM public.job_alerts WHERE is_active = true;
  SELECT COUNT(*) INTO v_application_count FROM public.job_applications WHERE status = 'submitted';
  SELECT COUNT(*) INTO v_offer_count FROM public.offer_letters WHERE status = 'sent';
  SELECT COUNT(*) INTO v_expired_offers FROM public.offer_letters WHERE status = 'expired' AND updated_at < NOW() - INTERVAL '7 days';

  RETURN jsonb_build_object(
    'status', 'healthy',
    'timestamp', NOW(),
    'metrics', jsonb_build_object(
      'active_jobs', v_job_count,
      'active_alerts', v_alert_count,
      'pending_applications', v_application_count,
      'sent_offers', v_offer_count,
      'stale_expired_offers', v_expired_offers
    )
  );
END;
$$;
