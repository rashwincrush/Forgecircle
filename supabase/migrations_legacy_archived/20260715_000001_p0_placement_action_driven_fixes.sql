-- ============================================================================
-- P0: Placement Action-Driven Fixes — Drive Status Check + Alumni Referrals
--     Trigger + Companies Delete Policy Fix
-- ============================================================================
-- Date:       2026-07-15
-- Author:     Devin (FADOS action-driven simulation)
-- Status:     WRITTEN — awaiting application
-- Risk:       MEDIUM — new RPC, new trigger, policy change
-- Blast:      applyToPlacementDrive callers, job_applications INSERT path,
--             companies DELETE policy, alumni_referrals table
--
-- FIXES:
--   S3:  apply_to_placement_drive_secure RPC — validates drive status + deadline
--   AL1: Trigger on job_applications INSERT — populates alumni_referrals
--   AL4: converted_to_application_at set automatically when student applies
--   Round 1: companies_delete_admin — remove placement_officer from DELETE
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. S3: apply_to_placement_drive_secure RPC
-- ----------------------------------------------------------------------------
-- Replaces the client-side direct INSERT with a server-side RPC that:
--   - Validates drive exists and status = 'open'
--   - Validates close_at hasn't passed
--   - Validates job is linked to the drive
--   - Checks for duplicate applications
--   - Inserts with correct status
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.apply_to_placement_drive_secure(
  p_drive_id uuid,
  p_job_id uuid,
  p_applicant_id uuid
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_drive RECORD;
  v_job RECORD;
  v_existing_id uuid;
  v_application_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_drive_id IS NULL OR p_job_id IS NULL OR p_applicant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, Job ID, and Applicant ID are required');
  END IF;

  -- Verify the caller is the applicant
  IF v_user_id != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You can only apply as yourself');
  END IF;

  -- Check drive exists and is open
  SELECT id, status, open_at, close_at, is_deleted
  INTO v_drive
  FROM public.placement_drives
  WHERE id = p_drive_id;

  IF v_drive.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive not found');
  END IF;

  IF COALESCE(v_drive.is_deleted, false) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive has been removed');
  END IF;

  IF v_drive.status != 'open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'This placement drive is not accepting applications (status: ' || v_drive.status || ')');
  END IF;

  -- Check deadline
  IF v_drive.close_at IS NOT NULL AND now() > v_drive.close_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'The application deadline for this drive has passed');
  END IF;

  IF v_drive.open_at IS NOT NULL AND now() < v_drive.open_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'This drive is not yet open for applications');
  END IF;

  -- Check job exists and is linked to the drive
  SELECT id, placement_drive_id, placement_visibility, is_active
  INTO v_job
  FROM public.jobs
  WHERE id = p_job_id;

  IF v_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  IF v_job.placement_drive_id IS NULL OR v_job.placement_drive_id != p_drive_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is not linked to the specified placement drive');
  END IF;

  IF COALESCE(v_job.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is no longer active');
  END IF;

  -- Check for duplicate application
  SELECT id INTO v_existing_id
  FROM public.job_applications
  WHERE job_id = p_job_id
    AND applicant_id = p_applicant_id
    AND placement_drive_id = p_drive_id
    AND placement_status NOT IN ('withdrawn');

  IF v_existing_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'You have already applied to this job', 'existing_application_id', v_existing_id);
  END IF;

  -- Insert the application
  INSERT INTO public.job_applications (
    applicant_id, placement_drive_id, job_id,
    placement_status, status, created_at, updated_at
  ) VALUES (
    p_applicant_id, p_drive_id, p_job_id,
    'applied', 'submitted', now(), now()
  ) RETURNING id INTO v_application_id;

  -- Log activity
  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, new_values, metadata
  )
  SELECT
    'placement_application_submitted',
    'Student applied to placement drive',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_application_id,
    jsonb_build_object('placement_status', 'applied', 'drive_id', p_drive_id, 'job_id', p_job_id),
    jsonb_build_object('application_id', v_application_id)
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'application_id', v_application_id);
END $$;

REVOKE EXECUTE ON FUNCTION public.apply_to_placement_drive_secure(uuid, uuid, uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.apply_to_placement_drive_secure(uuid, uuid, uuid) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. AL1/AL4: Trigger on job_applications INSERT to populate alumni_referrals
-- ----------------------------------------------------------------------------
-- When a student applies to a job that was shared by an alumni (job_origin =
-- 'alumni_shared' and shared_by_profile_id IS NOT NULL), automatically create
-- or update the alumni_referrals record linking the alumni to the application.
-- This closes the referral tracking loop.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.populate_alumni_referral_on_apply()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_job RECORD;
  v_existing_referral_id uuid;
BEGIN
  -- Only process placement-related applications or alumni-shared jobs
  SELECT id, job_origin, shared_by_profile_id, placement_drive_id
  INTO v_job
  FROM public.jobs
  WHERE id = NEW.job_id;

  -- Skip if job not found or not alumni-shared
  IF v_job.id IS NULL THEN
    RETURN NEW;
  END IF;

  IF v_job.job_origin != 'alumni_shared' OR v_job.shared_by_profile_id IS NULL THEN
    RETURN NEW;
  END IF;

  -- Check if a referral record already exists for this job + applicant
  SELECT id INTO v_existing_referral_id
  FROM public.alumni_referrals
  WHERE job_id = NEW.job_id
    AND shared_by_profile_id = v_job.shared_by_profile_id
    AND (applicant_id = NEW.applicant_id OR applicant_id IS NULL);

  IF v_existing_referral_id IS NOT NULL THEN
    -- Update existing referral: link to application and mark as converted
    UPDATE public.alumni_referrals
    SET
      applicant_id = NEW.applicant_id,
      job_application_id = NEW.id,
      converted_to_application_at = now(),
      outcome_status = 'applied',
      updated_at = now()
    WHERE id = v_existing_referral_id;
  ELSE
    -- Create new referral record
    INSERT INTO public.alumni_referrals (
      job_id, shared_by_profile_id, applicant_id, job_application_id,
      converted_to_application_at, outcome_status, created_at, updated_at
    ) VALUES (
      NEW.job_id, v_job.shared_by_profile_id, NEW.applicant_id, NEW.id,
      now(), 'applied', now(), now()
    );
  END IF;

  RETURN NEW;
END $$;

-- Drop and recreate trigger (idempotent)
DROP TRIGGER IF EXISTS trg_populate_alumni_referral ON public.job_applications;
CREATE TRIGGER trg_populate_alumni_referral
  AFTER INSERT ON public.job_applications
  FOR EACH ROW
  EXECUTE FUNCTION public.populate_alumni_referral_on_apply();

-- ----------------------------------------------------------------------------
-- 3. AL1 supplement: Trigger to update alumni_referrals outcome on status change
-- ----------------------------------------------------------------------------
-- When a job_application's placement_status changes, update the linked
-- alumni_referrals record's outcome_status accordingly.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_alumni_referral_outcome()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_referral RECORD;
  v_new_outcome text;
BEGIN
  -- Only process if placement_status changed
  IF OLD.placement_status = NEW.placement_status THEN
    RETURN NEW;
  END IF;

  -- Map placement_status to alumni_referrals outcome_status
  v_new_outcome := CASE NEW.placement_status
    WHEN 'shortlisted' THEN 'shortlisted'
    WHEN 'offered' THEN 'offered'
    WHEN 'hired' THEN 'hired'
    WHEN 'rejected' THEN 'rejected'
    WHEN 'withdrawn' THEN 'withdrawn'
    ELSE 'applied'
  END;

  -- Update linked referral
  UPDATE public.alumni_referrals
  SET
    outcome_status = v_new_outcome,
    converted_to_offer_at = CASE WHEN NEW.placement_status = 'offered' THEN now() ELSE converted_to_offer_at END,
    updated_at = now()
  WHERE job_application_id = NEW.id;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_update_alumni_referral_outcome ON public.job_applications;
CREATE TRIGGER trg_update_alumni_referral_outcome
  AFTER UPDATE OF placement_status ON public.job_applications
  FOR EACH ROW
  EXECUTE FUNCTION public.update_alumni_referral_outcome();

-- ----------------------------------------------------------------------------
-- 4. Round 1: Fix companies_delete_admin — remove placement_officer
-- ----------------------------------------------------------------------------
-- placement_officer should NOT be able to delete companies. They can create,
-- read, and update company CRM entries, but deletion is admin/super_admin only.
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "companies_delete_admin" ON public.companies;
CREATE POLICY "companies_delete_admin" ON public.companies
  FOR DELETE TO authenticated
  USING (public.app_is_admin());

-- ----------------------------------------------------------------------------
-- 5. Verification block (run manually after applying)
-- ----------------------------------------------------------------------------
-- Confirm apply_to_placement_drive_secure exists:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'apply_to_placement_drive_secure';
--
-- Confirm triggers exist:
-- SELECT tgname FROM pg_trigger WHERE tgname IN ('trg_populate_alumni_referral', 'trg_update_alumni_referral_outcome');
--
-- Confirm companies_delete_admin no longer includes placement_officer:
-- SELECT polname, qual FROM pg_policies WHERE polname = 'companies_delete_admin';
--
-- Confirm anon cannot execute secure apply RPC:
-- SELECT has_function_privilege('anon', 'apply_to_placement_drive_secure(uuid, uuid, uuid)', 'EXECUTE');
-- -- Should return false
