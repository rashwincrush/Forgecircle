-- Phase 3B: Placement Offer RPCs (reuse offer_letters table)
-- SECURITY INVOKER with role checks inside function body
-- All modifying operations log to activity_events

-- ---------------------------------------------------------------------------
-- 1. create_placement_offer
-- Admin creates a placement offer by reusing offer_letters table.
-- Requires admin/super_admin role.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_placement_offer(
  p_application_id UUID,
  p_file_path TEXT DEFAULT NULL,
  p_file_name TEXT DEFAULT NULL,
  p_notes TEXT DEFAULT NULL,
  p_ctc NUMERIC(12,2) DEFAULT NULL,
  p_role TEXT DEFAULT NULL,
  p_location TEXT DEFAULT NULL,
  p_joining_date DATE DEFAULT NULL,
  p_expires_at TIMESTAMPTZ DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Verify admin
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_user_id
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  -- Get application details and verify it belongs to a placement drive
  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id
  INTO v_job_id, v_applicant_id, v_drive_id
  FROM public.job_applications ja
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_drive_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application is not linked to a placement drive');
  END IF;

  -- Get job owner for notification
  SELECT COALESCE(j.posted_by, j.created_by) INTO v_employer_id
  FROM public.jobs j WHERE j.id = v_job_id;

  -- Create offer letter row
  INSERT INTO public.offer_letters (
    job_id,
    application_id,
    employer_id,
    applicant_id,
    file_path,
    file_name,
    notes,
    status,
    sent_at,
    expires_at,
    offer_source,
    ctc,
    role,
    location,
    joining_date
  ) VALUES (
    v_job_id,
    p_application_id,
    v_employer_id,
    v_applicant_id,
    COALESCE(p_file_path, ''),
    COALESCE(p_file_name, 'Placement Offer'),
    p_notes,
    'sent',
    now(),
    p_expires_at,
    'placement_admin',
    p_ctc,
    p_role,
    p_location,
    p_joining_date
  )
  RETURNING id INTO v_offer_id;

  -- Update application status to offered
  UPDATE public.job_applications
  SET
    placement_status = 'offered',
    offered_at = now(),
    updated_at = now()
  WHERE id = p_application_id;

  -- Log activity
  INSERT INTO public.activity_events (
    action_code,
    action_label,
    actor_id,
    actor_role,
    category,
    entity_type,
    entity_id,
    new_values,
    metadata
  )
  SELECT
    'placement_offer_created',
    'Created placement offer',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    p_application_id,
    jsonb_build_object(
      'placement_status', 'offered',
      'ctc', p_ctc,
      'role', p_role,
      'location', p_location,
      'joining_date', p_joining_date
    ),
    jsonb_build_object(
      'application_id', p_application_id,
      'offer_id', v_offer_id,
      'drive_id', v_drive_id
    )
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Placement offer created',
    'offer_id', v_offer_id
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 2. respond_to_placement_offer
-- Student accepts/declines a placement offer.
-- Updates offer_letters.status AND job_applications.placement_status.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.respond_to_placement_offer(
  p_offer_id UUID,
  p_response TEXT,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_placement_status TEXT;
  v_new_job_status TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  -- Fetch offer and verify ownership
  SELECT ol.id, ol.application_id, ol.job_id, ol.applicant_id, ol.status, ol.offer_source
  INTO v_offer
  FROM public.offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or not authorized');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or expired');
  END IF;

  -- Determine new statuses
  v_new_placement_status := CASE p_response
    WHEN 'accepted' THEN 'hired'
    ELSE 'rejected'
  END;

  v_new_job_status := CASE p_response
    WHEN 'accepted' THEN 'hired'
    ELSE 'withdrawn'
  END;

  -- Update offer letter
  UPDATE public.offer_letters
  SET
    status = p_response,
    updated_at = now()
  WHERE id = p_offer_id;

  -- Update job application placement status
  UPDATE public.job_applications
  SET
    placement_status = v_new_placement_status,
    offer_response_status = p_response,
    offer_response_timestamp = now(),
    updated_at = now()
  WHERE id = v_offer.application_id
    AND applicant_id = v_user_id;

  -- Update alumni_referrals outcome if applicable
  UPDATE public.alumni_referrals
  SET outcome_status = v_new_placement_status
  WHERE job_application_id = v_offer.application_id;

  -- Log activity
  INSERT INTO public.activity_events (
    action_code,
    action_label,
    actor_id,
    actor_role,
    category,
    entity_type,
    entity_id,
    old_values,
    new_values,
    metadata
  )
  SELECT
    CASE p_response
      WHEN 'accepted' THEN 'placement_offer_accepted'
      ELSE 'placement_offer_declined'
    END,
    CASE p_response
      WHEN 'accepted' THEN 'Accepted placement offer'
      ELSE 'Declined placement offer'
    END,
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_offer.application_id,
    jsonb_build_object('placement_status', 'offered'),
    jsonb_build_object('placement_status', v_new_placement_status),
    jsonb_build_object(
      'offer_id', p_offer_id,
      'application_id', v_offer.application_id,
      'job_id', v_offer.job_id,
      'response', p_response
    )
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object(
    'success', true,
    'message', CASE p_response
      WHEN 'accepted' THEN 'Offer accepted successfully'
      ELSE 'Offer declined'
    END,
    'new_status', v_new_placement_status
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 3. withdraw_placement_offer
-- Admin withdraws a placement offer before student responds.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.withdraw_placement_offer(
  p_offer_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_offer RECORD;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_user_id
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT id, application_id, job_id, status
  INTO v_offer
  FROM public.offer_letters
  WHERE id = p_offer_id
    AND offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw: offer already responded to');
  END IF;

  UPDATE public.offer_letters
  SET status = 'withdrawn', updated_at = now()
  WHERE id = p_offer_id;

  UPDATE public.job_applications
  SET placement_status = 'rejected', updated_at = now()
  WHERE id = v_offer.application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, new_values, metadata
  )
  SELECT
    'placement_offer_withdrawn',
    'Withdrew placement offer',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_offer.application_id,
    jsonb_build_object('placement_status', 'rejected'),
    jsonb_build_object('offer_id', p_offer_id, 'application_id', v_offer.application_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. get_placement_offer_for_applicant
-- Student views own placement offer (extends get_offer_letter_for_applicant).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_placement_offer_for_applicant(
  p_application_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer_record JSONB;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT jsonb_build_object(
    'id', ol.id,
    'job_id', ol.job_id,
    'application_id', ol.application_id,
    'applicant_id', ol.applicant_id,
    'file_path', ol.file_path,
    'file_name', ol.file_name,
    'sent_at', ol.sent_at,
    'viewed_at', ol.viewed_at,
    'status', ol.status,
    'notes', ol.notes,
    'expires_at', ol.expires_at,
    'ctc', ol.ctc,
    'role', ol.role,
    'location', ol.location,
    'joining_date', ol.joining_date,
    'offer_source', ol.offer_source,
    'created_at', ol.created_at
  ) INTO v_offer_record
  FROM public.offer_letters ol
  WHERE ol.application_id = p_application_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin'
  ORDER BY ol.created_at DESC
  LIMIT 1;

  IF v_offer_record IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement offer not found');
  END IF;

  -- Mark as viewed
  UPDATE public.offer_letters
  SET viewed_at = COALESCE(viewed_at, now()),
      status = CASE WHEN status = 'sent' THEN 'viewed' ELSE status END
  WHERE application_id = p_application_id
    AND applicant_id = v_user_id
    AND offer_source = 'placement_admin'
    AND viewed_at IS NULL;

  RETURN jsonb_build_object('success', true, 'offer', v_offer_record);
END;
$$;

-- ---------------------------------------------------------------------------
-- 5. Report RPCs (admin-only, reuse existing tables)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_department_placement_report(
  p_drive_id UUID
)
RETURNS TABLE (
  department TEXT,
  total_applications BIGINT,
  total_shortlisted BIGINT,
  total_offered BIGINT,
  total_hired BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.department, 'Unknown') AS department,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.department
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_batch_placement_report(
  p_drive_id UUID
)
RETURNS TABLE (
  batch TEXT,
  total_applications BIGINT,
  total_shortlisted BIGINT,
  total_offered BIGINT,
  total_hired BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.batch, 'Unknown') AS batch,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.batch
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_company_hiring_report(
  p_drive_id UUID
)
RETURNS TABLE (
  company_name TEXT,
  total_jobs BIGINT,
  total_applications BIGINT,
  total_offered BIGINT,
  total_hired BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(j.company_name, 'Unknown') AS company_name,
    COUNT(DISTINCT j.id) AS total_jobs,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.jobs j
  LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    AND ja.placement_drive_id = p_drive_id
  WHERE j.placement_drive_id = p_drive_id
  GROUP BY j.company_name
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_unplaced_students(
  p_drive_id UUID
)
RETURNS TABLE (
  profile_id UUID,
  full_name TEXT,
  email TEXT,
  department TEXT,
  batch TEXT,
  cgpa NUMERIC
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    p.id AS profile_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
    p.email,
    p.department,
    p.batch,
    spp.cgpa
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
    AND ja.id IS NULL
  ORDER BY p.department, p.batch, p.full_name;
END;
$$;

-- ---------------------------------------------------------------------------
-- Grant execute permissions
-- ---------------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION public.create_placement_offer(UUID, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, DATE, TIMESTAMPTZ) TO authenticated;
GRANT EXECUTE ON FUNCTION public.respond_to_placement_offer(UUID, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.withdraw_placement_offer(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_placement_offer_for_applicant(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_department_placement_report(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_batch_placement_report(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_company_hiring_report(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_unplaced_students(UUID) TO authenticated;
