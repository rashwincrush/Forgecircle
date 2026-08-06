-- P0 directory RPC security fixes
-- 1. Harden get_directory_public_profile_by_id with tenant/approval/visibility/role checks and correct columns.
-- 2. Fix update_connection_status to use recipient_id instead of the unpopulated addressee_id.
-- 3. Harden request_connection with caller/recipient approval, active, blocked, hidden, and employer checks.

CREATE OR REPLACE FUNCTION public.get_directory_public_profile_by_id(p_profile_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile record;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT
    id,
    first_name,
    last_name,
    full_name,
    headline,
    COALESCE(about, bio, '') AS about,
    avatar_url,
    cover_image,
    location,
    location_city,
    location_country,
    graduation_year,
    expected_graduation_year,
    degree_program,
    degree,
    degree_code,
    degree_department,
    department,
    department_id,
    current_job_title,
    current_position,
    company_name,
    current_company,
    batch_year,
    batch,
    education,
    work_experience,
    experience,
    skills,
    achievements,
    interests,
    languages,
    social_links,
    is_verified,
    is_mentor,
    is_available_for_mentorship,
    mentor_topics,
    mentorship_topics,
    created_at,
    updated_at,
    plan
  INTO v_profile
  FROM public.profiles
  WHERE id = p_profile_id
    AND tenant_id = public.current_tenant_id()
    AND COALESCE(is_deleted, false) = false
    AND COALESCE(is_active, true) = true
    AND COALESCE(show_in_directory, true) = true
    AND approval_status = 'approved'::public.profile_approval_status
    AND COALESCE(primary_role, '') <> 'employer';

  IF v_profile.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not found or not publicly visible');
  END IF;

  RETURN jsonb_build_object('success', true, 'profile', row_to_json(v_profile));
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_connection_status(p_connection_id uuid, p_new_status text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant uuid := public.current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  UPDATE public.connections
  SET status = p_new_status, updated_at = now()
  WHERE id = p_connection_id
    AND (requester_id = v_user_id OR recipient_id = v_user_id)
    AND tenant_id = v_tenant;
END;
$function$;

CREATE OR REPLACE FUNCTION public.request_connection(p_recipient uuid)
RETURNS TABLE(connection_id uuid, status text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_id uuid;
  v_status text;
  v_tenant uuid := public.current_tenant_id();
  v_caller_role text;
  v_recipient_role text;
  v_caller record;
  v_recipient record;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  IF p_recipient IS NULL OR p_recipient = auth.uid() THEN
    RAISE EXCEPTION 'Invalid or self connection' USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_caller
  FROM public.profiles
  WHERE id = auth.uid() AND tenant_id = v_tenant;

  IF v_caller.id IS NULL THEN
    RAISE EXCEPTION 'Caller profile not found' USING ERRCODE = 'P0002';
  END IF;

  IF COALESCE(v_caller.is_deleted, false) = true
     OR COALESCE(v_caller.is_active, true) = false
     OR v_caller.approval_status <> 'approved'::public.profile_approval_status
     OR v_caller.blocked_at IS NOT NULL THEN
    RAISE EXCEPTION 'Caller cannot send connection requests' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_recipient
  FROM public.profiles
  WHERE id = p_recipient
    AND tenant_id = v_tenant
    AND COALESCE(is_deleted, false) = false
    AND COALESCE(is_active, true) = true
    AND COALESCE(show_in_directory, true) = true
    AND approval_status = 'approved'::public.profile_approval_status;

  IF v_recipient.id IS NULL THEN
    RAISE EXCEPTION 'Recipient not found or not visible' USING ERRCODE = 'P0002';
  END IF;

  IF COALESCE(v_recipient.is_hidden, false) = true
     OR COALESCE(v_recipient.privacy_settings, '{}'::jsonb)->>'connections' = 'none' THEN
    RAISE EXCEPTION 'Recipient is not accepting connections' USING ERRCODE = '42501';
  END IF;

  v_caller_role := v_caller.primary_role::text;
  v_recipient_role := v_recipient.primary_role::text;

  -- Employers can only connect to alumni/students who applied to their jobs.
  IF v_caller_role = 'employer' AND v_recipient_role IN ('alumni', 'student') THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.job_applications ja
      JOIN public.jobs j ON j.id = ja.job_id
      WHERE j.posted_by = auth.uid()
        AND ja.applicant_id = p_recipient
        AND ja.tenant_id = v_tenant
    ) THEN
      RAISE EXCEPTION 'Employers can only connect with alumni/students who have applied to their jobs' USING ERRCODE = '42501';
    END IF;
  END IF;

  -- General users cannot connect to employers through this path (use request_connection_for_job).
  IF v_recipient_role = 'employer' THEN
    RAISE EXCEPTION 'Cannot send connection request to an employer through this path' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.connections AS c (requester_id, recipient_id, status, tenant_id)
  VALUES (auth.uid(), p_recipient, 'pending', v_tenant)
  ON CONFLICT DO NOTHING
  RETURNING c.id, c.status INTO v_id, v_status;

  IF v_id IS NULL THEN
    SELECT c.id, c.status INTO v_id, v_status
    FROM public.connections c
    WHERE c.requester_id = auth.uid()
      AND c.recipient_id = p_recipient
      AND c.tenant_id = v_tenant
    LIMIT 1;
  END IF;

  RETURN QUERY SELECT v_id, v_status;
END;
$function$;
