-- ============================================================================
-- MASTER RPC SCHEMA REPAIR: Fix all notifications + activity_logs column drift
-- ============================================================================
--
-- Problem: Multiple RPC functions still reference obsolete columns:
--   notifications.user_id  -> should be recipient_id
--   notifications.read   -> should be is_read
--   notifications.related_id -> does not exist
--   activity_logs.user_id -> should be profile_id
--   activity_logs.entity_id -> should be text (cast uuid values)
--
-- This migration overrides ALL affected job-portal functions with correct columns.

-- =============================================================================
-- 1. set_application_status (from 20260610_fix_set_application_status_activity_log_columns.sql)
-- =============================================================================
CREATE OR REPLACE FUNCTION public.set_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL::text,
  p_rejection_reason text DEFAULT NULL::text,
  p_internal_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, j.posted_by, ja.status
    INTO v_applicant_id, v_job_id, v_job_poster, v_old_status
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    UPDATE public.job_applications
    SET
        status = p_status,
        rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

    IF p_status NOT IN ('submitted', 'applied') THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at
        ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object('application_id', p_application_id, 'new_status', p_status, 'has_rejection_reason', p_rejection_reason IS NOT NULL),
            NOW()
        );
    END IF;

    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at
    ) VALUES (
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
        NOW()
    );
END;
$function$;

-- =============================================================================
-- 2. respond_to_offer (from 20260603_fix_offer_letter_critical_gaps.sql)
-- =============================================================================
DROP FUNCTION IF EXISTS public.respond_to_offer(uuid, text);
CREATE OR REPLACE FUNCTION public.respond_to_offer(
  p_offer_id uuid,
  p_response text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_offer_id uuid;
  v_application_id uuid;
  v_job_id uuid;
  v_employer_id uuid;
  v_job_title text;
  v_new_job_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Verify offer belongs to current user and get related data
  SELECT ol.id, ol.application_id, ol.job_id, ol.employer_id, j.title
  INTO v_offer_id, v_application_id, v_job_id, v_employer_id, v_job_title
  FROM public.offer_letters ol
  JOIN public.jobs j ON ol.job_id = j.id
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.status = 'sent';

  IF v_offer_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or already responded to');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  -- Update offer letter status
  UPDATE public.offer_letters
  SET status = p_response,
      updated_at = now()
  WHERE id = v_offer_id;

  -- Update job application status based on response
  v_new_job_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    ELSE 'withdrawn'
  END;

  UPDATE public.job_applications
  SET status = v_new_job_status,
      updated_at = now()
  WHERE id = p_application_id
  AND applicant_id = v_user_id;

  -- Send notification to employer
  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, created_at
  ) VALUES (
    v_employer_id,
    'job_offer_response',
    'Offer ' || CASE p_response WHEN 'accepted' THEN 'Accepted' ELSE 'Declined' END || ': ' || COALESCE(v_job_title, 'Position'),
    CASE
      WHEN p_response = 'accepted' THEN 'The applicant has accepted your offer!'
      ELSE 'The applicant has declined your offer.'
    END,
    '/jobs/' || v_job_id || '/applications',
    jsonb_build_object(
      'offer_id', v_offer_id,
      'application_id', p_application_id,
      'job_id', v_job_id,
      'response', p_response
    ),
    NOW()
  );

  -- Log activity
  INSERT INTO public.activity_logs (
    profile_id, action, entity_type, entity_id, details, created_at
  ) VALUES (
    v_user_id,
    'offer_' || p_response,
    'job_application',
    p_application_id::text,
    jsonb_build_object(
      'offer_id', v_offer_id,
      'job_id', v_job_id,
      'employer_id', v_employer_id
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', CASE
      WHEN p_response = 'accepted' THEN 'Offer accepted successfully'
      ELSE 'Offer declined'
    END,
    'new_status', v_new_job_status
  );
END;
$$;

-- =============================================================================
-- 3. withdraw_offer (from 20260603_add_offer_withdrawal_and_expiration.sql)
-- =============================================================================
DROP FUNCTION IF EXISTS public.withdraw_offer(uuid, text);
CREATE OR REPLACE FUNCTION public.withdraw_offer(
  p_offer_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_employer_id uuid;
  v_applicant_id uuid;
  v_application_id uuid;
  v_job_id uuid;
  v_job_title text;
  v_offer_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Get offer details and verify ownership
  SELECT ol.employer_id, ol.applicant_id, ol.application_id, ol.job_id, j.title, ol.status
  INTO v_employer_id, v_applicant_id, v_application_id, v_job_id, v_job_title, v_offer_status
  FROM public.offer_letters ol
  JOIN public.jobs j ON ol.job_id = j.id
  WHERE ol.id = p_offer_id;

  IF v_employer_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;

  IF v_employer_id != v_user_id AND NOT public.is_site_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized. Only the employer can withdraw their offers.');
  END IF;

  -- Validate offer can be withdrawn (not already finalized)
  IF v_offer_status IN ('accepted', 'declined', 'withdrawn') THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'Offer cannot be withdrawn. Current status: ' || v_offer_status
    );
  END IF;

  -- Update offer status to withdrawn
  UPDATE public.offer_letters
  SET
    status = 'withdrawn',
    notes = COALESCE(p_reason, notes),
    updated_at = NOW()
  WHERE id = p_offer_id;

  -- Send notification to applicant
  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, created_at
  ) VALUES (
    v_applicant_id,
    'offer_withdrawn',
    'Offer Withdrawn: ' || COALESCE(v_job_title, 'Position'),
    CASE
      WHEN p_reason IS NOT NULL THEN
        'The employer has withdrawn their offer. Reason: ' || p_reason
      ELSE
        'The employer has withdrawn their offer.'
    END,
    '/my-applications',
    jsonb_build_object(
      'offer_id', p_offer_id,
      'application_id', v_application_id,
      'job_id', v_job_id,
      'reason', p_reason
    ),
    NOW()
  );

  -- Log activity
  INSERT INTO public.activity_logs (
    profile_id, action, entity_type, entity_id, details, created_at
  ) VALUES (
    v_user_id,
    'withdraw_offer',
    'offer_letter',
    p_offer_id::text,
    jsonb_build_object(
      'application_id', v_application_id,
      'job_id', v_job_id,
      'applicant_id', v_applicant_id,
      'reason', p_reason
    ),
    NOW()
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Offer withdrawn successfully',
    'offer_id', p_offer_id,
    'application_id', v_application_id
  );
END;
$$;

-- =============================================================================
-- 4. update_application_status (from 20260529_fix_job_application_workflow.sql)
-- =============================================================================
DROP FUNCTION IF EXISTS public.update_application_status(uuid, text, text, text, timestamptz, text);
CREATE OR REPLACE FUNCTION public.update_application_status(
    p_application_id UUID,
    p_new_status TEXT,
    p_rejection_reason TEXT DEFAULT NULL,
    p_internal_notes TEXT DEFAULT NULL,
    p_interview_scheduled_at TIMESTAMP WITH TIME ZONE DEFAULT NULL,
    p_interview_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_old_status TEXT;
    v_application RECORD;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    -- Get application details and verify ownership
    SELECT ja.*, j.posted_by, j.title as job_title
    INTO v_application
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_application.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Application not found');
    END IF;

    v_old_status := v_application.status;

    -- Verify user can update this application (job owner or admin)
    IF v_application.posted_by != v_user_id AND NOT public.is_site_admin() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
    END IF;

    -- Validate status transition
    IF p_new_status = v_old_status THEN
        RETURN jsonb_build_object('success', true, 'message', 'Status unchanged');
    END IF;

    -- Check if transition is valid
    IF NOT public.is_valid_status_transition(v_old_status, p_new_status) THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', format('Invalid status transition from %s to %s', v_old_status, p_new_status)
        );
    END IF;

    -- Update the application
    UPDATE public.job_applications
    SET
        status = p_new_status,
        rejection_reason = CASE WHEN p_new_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        interview_scheduled_at = p_interview_scheduled_at,
        interview_notes = p_interview_notes,
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

    -- Create notification for applicant
    INSERT INTO public.notifications (
        recipient_id, type, title, message, link, metadata, created_at
    ) VALUES (
        v_application.applicant_id,
        'job_application_status_change',
        'Job Application Update',
        format('Your application status has been updated to: %s', p_new_status),
        format('/jobs/%s', v_application.job_id),
        jsonb_build_object(
            'application_id', p_application_id,
            'old_status', v_old_status,
            'new_status', p_new_status,
            'job_id', v_application.job_id,
            'has_rejection_reason', p_rejection_reason IS NOT NULL
        ),
        NOW()
    );

    -- Log activity
    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at
    ) VALUES (
        v_user_id,
        'update_job_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object(
            'old_status', v_old_status,
            'new_status', p_new_status,
            'job_id', v_application.job_id
        ),
        NOW()
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Application status updated successfully',
        'application_id', p_application_id,
        'new_status', p_new_status
    );

EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;
