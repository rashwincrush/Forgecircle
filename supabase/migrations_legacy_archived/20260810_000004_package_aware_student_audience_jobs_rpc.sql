-- Migration: 20260810_000004_package_aware_student_audience_jobs_rpc
-- Purpose: Add allow_students to create_job_validated and fix approve_job
--          so approved jobs become active and rejected jobs become inactive.

CREATE OR REPLACE FUNCTION public.create_job_validated(p_job_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_company_id_str text;
  v_company_id uuid;
  v_is_admin boolean;
  v_can_post boolean;
  v_is_alumni boolean;
  v_job_id uuid;
  v_title text;
  v_company_name text;
  v_location text;
  v_job_type text;
  v_description text;
  v_requirements text;
  v_salary_range text;
  v_salary_min bigint;
  v_salary_max bigint;
  v_application_url text;
  v_deadline timestamptz;
  v_skills text[];
  v_contact_name text;
  v_contact_email text;
  v_contact_phone text;
  v_logo_url text;
  v_approval_status public.approval_status;
  v_status text;
  v_job_origin text;
  v_app_mgmt_enabled boolean;
  v_allow_students boolean;
BEGIN
  PERFORM public.require_tenant_feature('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Authentication required'); END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected'); END IF;

  IF NOT EXISTS (SELECT 1 FROM public.tenant_memberships WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND is_active = true) THEN
    RETURN jsonb_build_object('success', false, 'error', 'You are not an active member of the selected tenant');
  END IF;

  IF public.is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;

  v_is_admin := public.fc_is_admin();
  v_can_post := v_is_admin
    OR public.has_any_tenant_permission_for_user(v_user_id, 'jobs.manage')
    OR public.has_any_tenant_permission_for_user(v_user_id, 'jobs.post');

  IF NOT v_can_post THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to post jobs');
  END IF;

  v_is_alumni := public.has_any_tenant_permission_for_user(v_user_id, 'jobs.post')
    AND NOT public.has_any_tenant_permission_for_user(v_user_id, 'jobs.manage')
    AND NOT v_is_admin;

  IF NOT v_is_admin AND NOT v_is_alumni AND public.has_any_tenant_permission_for_user(v_user_id, 'jobs.manage') THEN
    PERFORM public.require_tenant_feature('employer_jobs_enabled');
  END IF;

  IF NOT public.check_job_posting_rate_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Maximum 10 jobs per day.');
  END IF;

  v_title := trim(p_job_data->>'title');
  IF v_title IS NULL OR v_title = '' THEN RETURN jsonb_build_object('success', false, 'error', 'Job title is required'); END IF;
  IF length(v_title) > 200 THEN RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less'); END IF;

  v_company_name := trim(p_job_data->>'company_name');
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN v_company_name := left(v_company_name, 100); END IF;

  v_company_id_str := trim(p_job_data->>'company_id');
  IF v_company_id_str IS NOT NULL AND v_company_id_str != '' THEN
    BEGIN v_company_id := v_company_id_str::uuid; EXCEPTION WHEN OTHERS THEN v_company_id := NULL; END;
    IF NOT EXISTS (SELECT 1 FROM public.companies WHERE id = v_company_id AND tenant_id = v_tenant_id) THEN
      v_company_id := NULL;
    END IF;
  END IF;

  v_location := trim(p_job_data->>'location');
  IF v_location IS NULL OR v_location = '' THEN
    v_location := 'Not specified';
  END IF;

  v_job_type := lower(trim(p_job_data->>'job_type'));
  v_description := trim(p_job_data->>'description');
  v_requirements := trim(p_job_data->>'requirements');
  v_salary_range := trim(p_job_data->>'salary_range');

  BEGIN v_salary_min := (p_job_data->>'salary_min')::bigint; EXCEPTION WHEN OTHERS THEN v_salary_min := NULL; END;
  BEGIN v_salary_max := (p_job_data->>'salary_max')::bigint; EXCEPTION WHEN OTHERS THEN v_salary_max := NULL; END;

  IF NOT v_is_alumni AND v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;

  v_application_url := trim(p_job_data->>'application_url');
  IF NOT v_is_alumni AND v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT public.is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;

  BEGIN v_deadline := (p_job_data->>'deadline')::timestamptz; EXCEPTION WHEN OTHERS THEN v_deadline := NULL; END;

  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"')) INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  END IF;

  v_contact_name := trim(p_job_data->>'contact_name');
  v_contact_email := trim(p_job_data->>'contact_email');
  v_contact_phone := trim(p_job_data->>'contact_phone');
  v_logo_url := trim(p_job_data->>'logo_url');

  IF NOT v_is_alumni AND v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;

  IF v_is_admin THEN
    v_approval_status := 'approved'::public.approval_status;
    v_status := 'active';
    v_job_origin := 'admin_shared';
    v_app_mgmt_enabled := false;
  ELSIF v_is_alumni THEN
    v_approval_status := 'pending'::public.approval_status;
    v_status := 'draft';
    v_job_origin := 'alumni_shared';
    v_app_mgmt_enabled := false;
  ELSE
    v_approval_status := 'pending'::public.approval_status;
    v_status := 'draft';
    v_job_origin := 'employer_posted';
    v_app_mgmt_enabled := COALESCE((p_job_data->>'application_management_enabled')::boolean, false);
  END IF;

  v_allow_students := CASE
    WHEN NOT public.is_package_supporting_student_audience() THEN true
    ELSE COALESCE((p_job_data->>'allow_students')::boolean, false)
  END;

  INSERT INTO public.jobs (
    title, company_name, company_id, location, job_type, description, requirements,
    salary_range, salary_min, salary_max, application_url, deadline, application_deadline, skills,
    contact_name, contact_email, contact_phone, logo_url, posted_by, created_by, tenant_id,
    is_active, is_approved, status, job_origin, approval_status, application_management_enabled,
    allow_students
  ) VALUES (
    v_title, v_company_name, v_company_id, v_location, v_job_type, v_description, v_requirements,
    v_salary_range, v_salary_min, v_salary_max, v_application_url, v_deadline, v_deadline, v_skills,
    v_contact_name, v_contact_email, v_contact_phone, v_logo_url, v_user_id, v_user_id, v_tenant_id,
    true,
    CASE WHEN v_is_admin THEN true ELSE false END,
    v_status,
    v_job_origin,
    v_approval_status,
    v_app_mgmt_enabled,
    v_allow_students
  )
  RETURNING id INTO v_job_id;

  RETURN jsonb_build_object('success', true, 'job_id', v_job_id,
    'message', CASE WHEN v_is_admin THEN 'Job published successfully' ELSE 'Job submitted for approval' END);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.approve_job(p_job_id uuid, p_approved boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_role   text;
  v_status public.approval_status;
  v_tenant uuid := public.current_tenant_id();
BEGIN
  v_role := public.current_role_text();

  IF coalesce(v_role, '') NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Only admins and super_admins can approve jobs';
  END IF;

  IF NOT public.is_platform_admin() THEN
    IF NOT EXISTS (SELECT 1 FROM public.jobs j WHERE j.id = p_job_id AND j.tenant_id = v_tenant) THEN
      RAISE EXCEPTION 'Job not found in your tenant' USING ERRCODE = '42501';
    END IF;
  END IF;

  v_status := CASE
                WHEN coalesce(p_approved, true)
                  THEN 'approved'::public.approval_status
                ELSE 'rejected'::public.approval_status
              END;

  UPDATE public.jobs
  SET is_approved     = coalesce(p_approved, true),
      approval_status = v_status,
      is_rejected     = CASE WHEN coalesce(p_approved, true) THEN false ELSE true END,
      status          = CASE WHEN coalesce(p_approved, true) THEN 'active' ELSE 'draft' END,
      is_active       = coalesce(p_approved, true),
      reviewed_by     = auth.uid(),
      reviewed_at     = now()
  WHERE id = p_job_id
    AND (tenant_id = v_tenant OR public.is_platform_admin());
END;
$function$;
