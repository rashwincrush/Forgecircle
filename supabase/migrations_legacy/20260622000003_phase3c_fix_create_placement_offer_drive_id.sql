-- Phase 3C: Patch create_placement_offer to derive placement_drive_id from job
-- when application row does not have it set (common when applying via job portal)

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

  -- Get application details
  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id
  INTO v_job_id, v_applicant_id, v_drive_id
  FROM public.job_applications ja
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  -- Derive drive_id from job if not set on application (job portal applications don't set it)
  IF v_drive_id IS NULL THEN
    SELECT j.placement_drive_id INTO v_drive_id
    FROM public.jobs j WHERE j.id = v_job_id;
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
    jsonb_build_object('offer_id', v_offer_id, 'status', 'sent'),
    jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'drive_id', v_drive_id, 'ctc', p_ctc, 'role', p_role)
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END $$;
