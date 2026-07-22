-- Chunk 9a: tenant-scope job mutators
-- Targets: create_job_validated, update_job_validated
-- Jira: CIRCLE-249 / SECURITY DEFINER tenant-isolation sprint

BEGIN;

-- ============================================================================
-- create_job_validated: enforce caller tenant, validate optional company_id,
-- and explicitly write tenant_id into jobs.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.create_job_validated(p_job_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_company_id_str text;
  v_company_id uuid;
  v_is_admin boolean;
  v_is_employer_approved boolean;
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
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND is_active = true
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'You are not an active member of the selected tenant');
  END IF;

  IF is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;

  v_is_admin := fc_is_admin();
  v_is_employer_approved := fc_is_employer_approved(v_user_id);

  IF NOT v_is_admin AND NOT v_is_employer_approved THEN
    RETURN jsonb_build_object('success', false, 'error', 'You must be an approved employer to post jobs');
  END IF;

  IF NOT check_job_posting_rate_limit() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Maximum 10 jobs per day.');
  END IF;

  v_title := trim(p_job_data->>'title');
  IF v_title IS NULL OR v_title = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job title is required');
  END IF;
  IF length(v_title) > 200 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less');
  END IF;

  v_company_name := trim(p_job_data->>'company_name');
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN
    v_company_name := left(v_company_name, 100);
  END IF;

  v_company_id_str := trim(p_job_data->>'company_id');
  IF v_company_id_str IS NOT NULL AND v_company_id_str != '' THEN
    BEGIN
      v_company_id := v_company_id_str::uuid;
    EXCEPTION WHEN OTHERS THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid company ID');
    END;

    IF NOT EXISTS (
      SELECT 1 FROM public.companies
      WHERE id = v_company_id AND tenant_id = v_tenant_id
    ) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Company not found in selected tenant');
    END IF;
  END IF;

  v_location := trim(p_job_data->>'location');
  v_job_type := lower(trim(p_job_data->>'job_type'));
  v_description := trim(p_job_data->>'description');
  v_requirements := trim(p_job_data->>'requirements');
  v_salary_range := trim(p_job_data->>'salary_range');

  v_salary_min := (p_job_data->>'salary_min')::bigint;
  v_salary_max := (p_job_data->>'salary_max')::bigint;

  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;

  v_application_url := trim(p_job_data->>'application_url');
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;

  BEGIN
    v_deadline := (p_job_data->>'deadline')::timestamptz;
  EXCEPTION WHEN OTHERS THEN
    v_deadline := NULL;
  END;

  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"'))
    INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  END IF;

  v_contact_name := trim(p_job_data->>'contact_name');
  v_contact_email := trim(p_job_data->>'contact_email');
  v_contact_phone := trim(p_job_data->>'contact_phone');
  v_logo_url := trim(p_job_data->>'logo_url');

  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;

  INSERT INTO jobs (
    title, company_name, company_id, location, job_type, description, requirements,
    salary_range, salary_min, salary_max, application_url, deadline,
    application_deadline, skills, contact_name, contact_email, contact_phone,
    logo_url, posted_by, created_by, tenant_id, is_active, is_approved, status
  ) VALUES (
    v_title, v_company_name, v_company_id, v_location, v_job_type, v_description, v_requirements,
    v_salary_range, v_salary_min, v_salary_max, v_application_url, v_deadline,
    v_deadline, v_skills, v_contact_name, v_contact_email, v_contact_phone,
    v_logo_url, v_user_id, v_user_id, v_tenant_id, true,
    CASE WHEN v_is_admin THEN true ELSE false END,
    CASE WHEN v_is_admin THEN 'active' ELSE 'draft' END
  )
  RETURNING id INTO v_job_id;

  RETURN jsonb_build_object(
    'success', true,
    'job_id', v_job_id,
    'message', CASE WHEN v_is_admin THEN 'Job published successfully' ELSE 'Job submitted for approval' END
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- ============================================================================
-- update_job_validated: enforce the target job belongs to the caller's tenant
-- before allowing edits.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.update_job_validated(
  p_job_id uuid,
  p_job_data jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_is_owner boolean;
  v_existing_job jobs%ROWTYPE;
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
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('jobs_enabled');

  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  IF is_user_blocked(v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Your account is blocked');
  END IF;

  SELECT * INTO v_existing_job FROM jobs WHERE id = p_job_id;
  IF v_existing_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  v_tenant_id := public.current_tenant_id();

  IF NOT public.fc_tenant_visible(v_existing_job.tenant_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found or access denied');
  END IF;

  v_is_admin := fc_is_admin();
  v_is_owner := (v_existing_job.posted_by = v_user_id OR v_existing_job.created_by = v_user_id OR v_existing_job.user_id = v_user_id);

  IF NOT v_is_admin AND NOT v_is_owner THEN
    RETURN jsonb_build_object('success', false, 'error', 'You do not have permission to edit this job');
  END IF;

  v_title := COALESCE(NULLIF(trim(p_job_data->>'title'), ''), v_existing_job.title);
  IF length(v_title) > 200 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job title must be 200 characters or less');
  END IF;

  v_company_name := CASE
    WHEN p_job_data ? 'company_name' THEN trim(p_job_data->>'company_name')
    ELSE v_existing_job.company_name
  END;
  IF v_company_name IS NOT NULL AND length(v_company_name) > 100 THEN
    v_company_name := left(v_company_name, 100);
  END IF;

  v_location := CASE WHEN p_job_data ? 'location' THEN trim(p_job_data->>'location') ELSE v_existing_job.location END;
  v_job_type := CASE WHEN p_job_data ? 'job_type' THEN lower(trim(p_job_data->>'job_type')) ELSE v_existing_job.job_type END;
  v_description := CASE WHEN p_job_data ? 'description' THEN trim(p_job_data->>'description') ELSE v_existing_job.description END;
  v_requirements := CASE WHEN p_job_data ? 'requirements' THEN trim(p_job_data->>'requirements') ELSE v_existing_job.requirements END;
  v_salary_range := CASE WHEN p_job_data ? 'salary_range' THEN trim(p_job_data->>'salary_range') ELSE v_existing_job.salary_range END;

  v_salary_min := CASE WHEN p_job_data ? 'salary_min' THEN (p_job_data->>'salary_min')::bigint ELSE v_existing_job.salary_min END;
  v_salary_max := CASE WHEN p_job_data ? 'salary_max' THEN (p_job_data->>'salary_max')::bigint ELSE v_existing_job.salary_max END;

  IF v_salary_min IS NOT NULL AND v_salary_max IS NOT NULL AND v_salary_min > v_salary_max THEN
    RETURN jsonb_build_object('success', false, 'error', 'Minimum salary cannot exceed maximum salary');
  END IF;

  v_application_url := CASE WHEN p_job_data ? 'application_url' THEN trim(p_job_data->>'application_url') ELSE v_existing_job.application_url END;
  IF v_application_url IS NOT NULL AND v_application_url != '' THEN
    IF NOT is_safe_url(v_application_url) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid application URL. Must start with http://, https://, or mailto:');
    END IF;
  END IF;

  IF p_job_data ? 'deadline' THEN
    BEGIN
      v_deadline := (p_job_data->>'deadline')::timestamptz;
    EXCEPTION WHEN OTHERS THEN
      v_deadline := v_existing_job.deadline;
    END;
  ELSE
    v_deadline := v_existing_job.deadline;
  END IF;

  IF p_job_data ? 'skills' AND jsonb_typeof(p_job_data->'skills') = 'array' THEN
    SELECT array_agg(trim(elem::text, '"'))
    INTO v_skills
    FROM jsonb_array_elements_text(p_job_data->'skills') elem
    WHERE trim(elem) != '';
  ELSE
    v_skills := v_existing_job.skills;
  END IF;

  v_contact_name := CASE WHEN p_job_data ? 'contact_name' THEN trim(p_job_data->>'contact_name') ELSE v_existing_job.contact_name END;
  v_contact_email := CASE WHEN p_job_data ? 'contact_email' THEN trim(p_job_data->>'contact_email') ELSE v_existing_job.contact_email END;
  v_contact_phone := CASE WHEN p_job_data ? 'contact_phone' THEN trim(p_job_data->>'contact_phone') ELSE v_existing_job.contact_phone END;
  v_logo_url := CASE WHEN p_job_data ? 'logo_url' THEN trim(p_job_data->>'logo_url') ELSE v_existing_job.logo_url END;

  IF v_contact_email IS NOT NULL AND v_contact_email != '' THEN
    IF v_contact_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$' THEN
      RETURN jsonb_build_object('success', false, 'error', 'Invalid contact email format');
    END IF;
  END IF;

  UPDATE jobs SET
    title = v_title,
    company_name = v_company_name,
    location = v_location,
    job_type = v_job_type,
    description = v_description,
    requirements = v_requirements,
    salary_range = v_salary_range,
    salary_min = v_salary_min,
    salary_max = v_salary_max,
    application_url = v_application_url,
    deadline = v_deadline,
    application_deadline = v_deadline,
    skills = v_skills,
    contact_name = v_contact_name,
    contact_email = v_contact_email,
    contact_phone = v_contact_phone,
    logo_url = v_logo_url,
    updated_at = now()
  WHERE id = p_job_id;

  RETURN jsonb_build_object(
    'success', true,
    'job_id', p_job_id,
    'message', 'Job updated successfully'
  );

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

-- Revoke anon/PUBLIC execute on SECURITY DEFINER functions added/modified here.
REVOKE EXECUTE ON FUNCTION public.create_job_validated(jsonb) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.update_job_validated(uuid, jsonb) FROM anon, PUBLIC;

COMMIT;
