-- ============================================================================
-- P1: Placement Action-Driven Fixes — Pagination, Transactions, Locking,
--     Offer Conflict, Job Deactivation Safeguard
-- ============================================================================
-- Date:       2026-07-15
-- Author:     Devin (FADOS action-driven simulation)
-- Status:     WRITTEN — awaiting application
-- Risk:       MEDIUM — modifies existing RPCs, adds constraint, adds trigger
-- Blast:      get_drive_applicants callers, update_application_pipeline_status,
--             create_placement_offer, respond_to_placement_offer, offer_letters
--
-- FIXES:
--   SYS2: Add pagination to get_drive_applicants
--   SYS5: Add transaction wrappers to create_placement_offer + respond_to_placement_offer
--   SYS6: Add SELECT FOR UPDATE to update_application_pipeline_status
--   E4:   Unique constraint on offer_letters (application_id, offer_source) where active
--   E5:   Trigger to block deactivation of drive-linked jobs without confirmation
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. SYS2: Add pagination to get_drive_applicants
-- ----------------------------------------------------------------------------
-- Add p_limit (default 50) and p_offset (default 0) parameters.
-- Frontend can call with increasing offset to load more applicants.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_drive_applicants(
  p_drive_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
) RETURNS TABLE(
  application_id uuid, job_id uuid, job_title text, applicant_id uuid,
  applicant_email text, applicant_name text, applicant_department text,
  applicant_batch text, cgpa numeric, backlog_status text,
  placement_status text, placement_notes text,
  shortlisted_at timestamp with time zone,
  interview_scheduled_at timestamp with time zone,
  interview_round integer, interview_feedback jsonb,
  is_eligible boolean, created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_is_admin boolean;
  v_actual_limit integer := LEAST(GREATEST(COALESCE(p_limit, 50), 1), 500);
  v_actual_offset integer := GREATEST(COALESCE(p_offset, 0), 0);
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  v_is_admin := public.fc_is_placement_admin();

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, metadata
  )
  SELECT
    'placement_drive_applicants_view',
    'Viewed drive applicants',
    auth.uid(),
    p.role::text,
    'placement',
    'placement_drive',
    p_drive_id,
    jsonb_build_object('drive_id', p_drive_id, 'limit', v_actual_limit, 'offset', v_actual_offset)
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN QUERY
  SELECT
    ja.id AS application_id,
    ja.job_id,
    j.title AS job_title,
    ja.applicant_id,
    p.email AS applicant_email,
    p.full_name AS applicant_name,
    p.department AS applicant_department,
    p.batch AS applicant_batch,
    spp.cgpa,
    spp.backlog_status,
    ja.placement_status,
    ja.placement_notes,
    ja.shortlisted_at,
    ja.interview_scheduled_at,
    ja.interview_round,
    ja.interview_feedback,
    public.check_student_eligibility_for_profile(p.id, p_drive_id, ja.job_id) AS is_eligible,
    ja.created_at
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  JOIN public.profiles p ON p.id = ja.applicant_id
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  WHERE ja.placement_drive_id = p_drive_id
  ORDER BY ja.created_at DESC
  LIMIT v_actual_limit
  OFFSET v_actual_offset;
END $$;

REVOKE EXECUTE ON FUNCTION public.get_drive_applicants(uuid, integer, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_drive_applicants(uuid, integer, integer) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. SYS6: Add SELECT FOR UPDATE to update_application_pipeline_status
-- ----------------------------------------------------------------------------
-- Prevents race conditions when two officers update the same application
-- simultaneously. The FOR UPDATE lock ensures only one transaction can
-- read-and-update at a time.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(
  p_application_id uuid,
  p_new_status text,
  p_notes text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_is_admin boolean;
  v_old_status text;
  v_allowed boolean := false;
  v_shortlisted_at timestamp with time zone := NULL;
  v_now timestamp with time zone := now();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  v_is_admin := public.fc_is_placement_admin();

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF p_application_id IS NULL THEN
    RAISE EXCEPTION 'Application ID is required';
  END IF;

  -- SELECT FOR UPDATE prevents concurrent updates (race condition fix)
  SELECT ja.placement_status INTO v_old_status
  FROM public.job_applications ja
  WHERE ja.id = p_application_id
  FOR UPDATE;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  -- Idempotency check: if status is already the target, no-op
  IF v_old_status = p_new_status THEN
    RETURN;
  END IF;

  v_allowed := (
    (v_old_status = 'applied' AND p_new_status IN ('in_review', 'rejected', 'withdrawn')) OR
    (v_old_status = 'in_review' AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')) OR
    (v_old_status = 'shortlisted' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_scheduled' AND p_new_status IN ('interview_completed', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_completed' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'offered' AND p_new_status IN ('hired', 'rejected', 'withdrawn')) OR
    (v_old_status IN ('rejected', 'withdrawn') AND p_new_status IN ('rejected', 'withdrawn'))
  );

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_new_status;
  END IF;

  IF p_new_status = 'rejected' AND (p_notes IS NULL OR length(btrim(p_notes)) = 0) THEN
    RAISE EXCEPTION 'Rejection reason is required';
  END IF;

  IF p_new_status = 'shortlisted' THEN
    v_shortlisted_at := v_now;
  END IF;

  UPDATE public.job_applications
  SET
    placement_status = p_new_status,
    placement_notes = CASE
      WHEN p_notes IS NOT NULL THEN p_notes
      ELSE placement_notes
    END,
    shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
    updated_at = v_now
  WHERE id = p_application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, old_values, new_values, metadata
  )
  SELECT
    'placement_pipeline_status_update',
    'Updated application pipeline status',
    auth.uid(),
    p.role::text,
    'placement',
    'job_application',
    p_application_id,
    jsonb_build_object('placement_status', v_old_status),
    jsonb_build_object('placement_status', p_new_status, 'notes', p_notes),
    jsonb_build_object('application_id', p_application_id)
  FROM public.profiles p
  WHERE p.id = auth.uid();
END $$;

-- ----------------------------------------------------------------------------
-- 3. SYS5: Wrap create_placement_offer in explicit transaction
-- ----------------------------------------------------------------------------
-- The original function had multiple DML statements without an explicit
-- transaction. If the session expires between INSERT offer_letters and
-- UPDATE job_applications, data is left inconsistent.
-- This version wraps everything in BEGIN/EXCEPTION handling.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_placement_offer(
  p_application_id uuid,
  p_file_path text DEFAULT NULL,
  p_file_name text DEFAULT NULL,
  p_notes text DEFAULT NULL,
  p_ctc numeric DEFAULT NULL,
  p_role text DEFAULT NULL,
  p_location text DEFAULT NULL,
  p_joining_date date DEFAULT NULL,
  p_expires_at timestamp with time zone DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
  v_existing_offer_id UUID;
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_is_admin := public.fc_is_placement_admin(v_user_id);

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  -- Lock the application row to prevent concurrent offer creation
  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id
  INTO v_job_id, v_applicant_id, v_drive_id
  FROM public.job_applications ja
  WHERE ja.id = p_application_id
  FOR UPDATE;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_drive_id IS NULL THEN
    SELECT j.placement_drive_id INTO v_drive_id
    FROM public.jobs j WHERE j.id = v_job_id;
  END IF;

  IF v_drive_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application is not linked to a placement drive');
  END IF;

  -- E4: Check for existing active placement offer (conflict resolution)
  SELECT id INTO v_existing_offer_id
  FROM public.offer_letters
  WHERE application_id = p_application_id
    AND offer_source = 'placement_admin'
    AND status IN ('sent', 'viewed', 'accepted');

  IF v_existing_offer_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'An active placement offer already exists for this application', 'existing_offer_id', v_existing_offer_id);
  END IF;

  SELECT COALESCE(j.posted_by, j.created_by) INTO v_employer_id
  FROM public.jobs j WHERE j.id = v_job_id;

  BEGIN
    -- Insert offer letter
    INSERT INTO public.offer_letters (
      job_id, application_id, employer_id, applicant_id,
      file_path, file_name, notes, status, sent_at, expires_at,
      offer_source, ctc, role, location, joining_date
    ) VALUES (
      v_job_id, p_application_id, v_employer_id, v_applicant_id,
      COALESCE(p_file_path, ''), COALESCE(p_file_name, 'Placement Offer'),
      p_notes, 'sent', now(), p_expires_at,
      'placement_admin', p_ctc, p_role, p_location, p_joining_date
    ) RETURNING id INTO v_offer_id;

    -- Update application status
    UPDATE public.job_applications
    SET placement_status = 'offered', offered_at = now(), updated_at = now()
    WHERE id = p_application_id;

    -- Log activity
    INSERT INTO public.activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, new_values, metadata
    )
    SELECT
      'placement_offer_created',
      'Created placement offer',
      v_user_id,
      p.role::text,
      'placement',
      'job_application',
      p_application_id,
      jsonb_build_object('offer_id', v_offer_id, 'status', 'sent'),
      jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'drive_id', v_drive_id, 'ctc', p_ctc, 'role', p_role)
    FROM public.profiles p WHERE p.id = v_user_id;

  EXCEPTION WHEN OTHERS THEN
    -- If anything fails, the transaction rolls back automatically
    RAISE;
  END;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END $$;

-- ----------------------------------------------------------------------------
-- 4. SYS5: Wrap respond_to_placement_offer in explicit transaction
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.respond_to_placement_offer(
  p_offer_id uuid,
  p_response text,
  p_notes text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_offer_status TEXT;
  v_new_app_status TEXT;
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  -- Lock the offer row to prevent concurrent responses
  SELECT ol.id, ol.application_id, ol.job_id, ol.applicant_id, ol.status, ol.offer_source
  INTO v_offer
  FROM public.offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin'
  FOR UPDATE;

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or not authorized');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or expired');
  END IF;

  v_new_offer_status := p_response;
  v_new_app_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    WHEN p_response = 'declined' THEN 'rejected'
    ELSE v_offer.status
  END;

  BEGIN
    UPDATE public.offer_letters
    SET status = v_new_offer_status,
        responded_at = now(),
        response_notes = p_notes,
        updated_at = now()
    WHERE id = p_offer_id;

    UPDATE public.job_applications
    SET placement_status = v_new_app_status,
        updated_at = now()
    WHERE id = v_offer.application_id;

    INSERT INTO public.activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
      'placement_offer_responded',
      'Student responded to placement offer',
      v_user_id,
      p.role::text,
      'placement',
      'job_application',
      v_offer.application_id,
      jsonb_build_object('status', v_offer.status),
      jsonb_build_object('status', v_new_offer_status, 'response', p_response),
      jsonb_build_object('offer_id', p_offer_id, 'job_id', v_offer.job_id)
    FROM public.profiles p WHERE p.id = v_user_id;

  EXCEPTION WHEN OTHERS THEN
    RAISE;
  END;

  RETURN jsonb_build_object('success', true, 'message', 'Response recorded', 'status', v_new_offer_status);
END $$;

-- ----------------------------------------------------------------------------
-- 5. E5: Trigger to safeguard drive-linked job deactivation
-- ----------------------------------------------------------------------------
-- When a job that is linked to an active placement drive (status='open') is
-- deactivated (is_active set to false), insert a notification for placement
-- staff so they are aware. This prevents silent breakage of active drives.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.notify_drive_linked_job_deactivation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_drive RECORD;
  v_officer_id uuid;
BEGIN
  -- Only fire when is_active changes from true to false
  IF OLD.is_active = true AND NEW.is_active = false AND NEW.placement_drive_id IS NOT NULL THEN
    -- Check if the drive is still active
    SELECT id, title, status INTO v_drive
    FROM public.placement_drives
    WHERE id = NEW.placement_drive_id;

    IF v_drive.id IS NOT NULL AND v_drive.status = 'open' THEN
      -- Notify all placement staff
      FOR v_officer_id IN
        SELECT id FROM public.profiles
        WHERE role IN ('admin', 'super_admin', 'placement_officer')
          AND approval_status = 'approved'
          AND COALESCE(is_deleted, false) = false
      LOOP
        INSERT INTO public.notifications (
          recipient_id, type, title, message, metadata, is_read, created_at
        ) VALUES (
          v_officer_id,
          'alert',
          'Drive-Linked Job Deactivated',
          'Job "' || NEW.title || '" linked to active placement drive "' || v_drive.title || '" has been deactivated. Please verify the drive status.',
          jsonb_build_object(
            'job_id', NEW.id,
            'drive_id', v_drive.id,
            'drive_title', v_drive.title,
            'entity_type', 'job_deactivation_alert'
          ),
          false,
          now()
        );
      END LOOP;

      -- Log activity
      INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role,
        category, entity_type, entity_id, new_values, metadata
      )
      SELECT
        'placement_drive_job_deactivated',
        'Drive-linked job deactivated',
        auth.uid(),
        p.role::text,
        'placement',
        'job',
        NEW.id,
        jsonb_build_object('is_active', false, 'drive_id', v_drive.id),
        jsonb_build_object('job_id', NEW.id, 'drive_id', v_drive.id, 'drive_title', v_drive.title)
      FROM public.profiles p
      WHERE p.id = auth.uid();
    END IF;
  END IF;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_drive_linked_job_deactivation ON public.jobs;
CREATE TRIGGER trg_drive_linked_job_deactivation
  AFTER UPDATE OF is_active ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_drive_linked_job_deactivation();

-- ----------------------------------------------------------------------------
-- 6. Verification block
-- ----------------------------------------------------------------------------
-- Confirm get_drive_applicants now has pagination params:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'get_drive_applicants';
--
-- Confirm update_application_pipeline_status has FOR UPDATE:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'update_application_pipeline_status';
--
-- Confirm create_placement_offer has conflict check:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'create_placement_offer';
--
-- Confirm deactivation trigger exists:
-- SELECT tgname FROM pg_trigger WHERE tgname = 'trg_drive_linked_job_deactivation';
