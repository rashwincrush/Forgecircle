-- ============================================================================
-- FC-P0-1B Batch 2: Feature-flag + tier guards for high-confidence mutation RPCs
-- Description: Adds feature-flag and plan-tier enforcement to inspected RPCs
--              across Groups, Mentorship, Jobs, Events, and Alumni Giving.
-- Date: 2026-07-03
-- Scope: Non-production ForgeCircle project only
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- Groups Module
-- ---------------------------------------------------------------------------

-- report_group_post: gate behind groups_enabled + group_posts_enabled tier
CREATE OR REPLACE FUNCTION public.report_group_post(
  p_post_id uuid,
  p_reason text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE v_report_id uuid;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('groups_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Group posting tier not available for your plan';
  END IF;

  PERFORM public.increment_group_rate_limit('report_post', 10, '1 day');
  INSERT INTO public.group_post_reports(post_id, reporter_id, reason, status)
  VALUES (p_post_id, auth.uid(), p_reason, 'open') RETURNING id INTO v_report_id;
  RETURN v_report_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- Mentorship Module
-- ---------------------------------------------------------------------------

-- mentorship_request_create: add tier gate to existing mentorship_enabled flag
CREATE OR REPLACE FUNCTION public.mentorship_request_create(
  p_mentor_id uuid,
  p_message text,
  p_goals text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_mentee_id uuid := auth.uid();
  v_mentee_role text;
  v_mentee_ok boolean;
  v_mentor_ok boolean;
  v_programs_ok boolean;
  v_recent_count integer;
  v_has_active_rel boolean;
  v_request_id uuid;
begin
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');

  -- FC-P0-1B: tier gate
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  if v_mentee_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  v_mentee_role := public.get_actor_role(v_mentee_id)::text;
  if v_mentee_role not in ('alumni','student') then
    raise exception 'Only alumni and students can request mentorship' using errcode = '42501';
  end if;

  select (approval_status = 'approved' and coalesce(is_deleted, false) = false and coalesce(is_active, true) = true)
    into v_mentee_ok
    from public.profiles
    where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).' using errcode = 'P0001';
  end if;

  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours';

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  insert into public.mentorship_requests (
    mentee_id, mentor_id, status, message, goals
  ) values (
    v_mentee_id, p_mentor_id, 'pending', p_message, p_goals
  ) returning id into v_request_id;

  return v_request_id;
end;
$$;

-- submit_mentorship_feedback: gate behind mentorship_enabled + tier
CREATE OR REPLACE FUNCTION public.submit_mentorship_feedback(
  p_relationship_id uuid,
  p_feedback text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_relationship record;
  v_other_feedback_exists boolean;
  v_all_goals_achieved boolean;
  v_auto_completed boolean := false;
  v_action text;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Mentorship tier not available for your plan');
  END IF;

  SELECT mentor_id, mentee_id, mentor_feedback, mentee_feedback, goals, status
  INTO v_relationship
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_relationship IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  v_is_mentor := (v_relationship.mentor_id = v_user_id);
  v_is_mentee := (v_relationship.mentee_id = v_user_id);

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can submit feedback');
    END IF;
  END IF;

  IF v_is_mentor OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
    UPDATE public.mentorship_relationships SET mentor_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id;
    v_other_feedback_exists := (v_relationship.mentee_feedback IS NOT NULL);
    v_action := 'mentor_feedback_submitted';
  ELSE
    UPDATE public.mentorship_relationships SET mentee_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id;
    v_other_feedback_exists := (v_relationship.mentor_feedback IS NOT NULL);
    v_action := 'mentee_feedback_submitted';
  END IF;

  v_all_goals_achieved := NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(COALESCE(v_relationship.goals, '[]'::jsonb)) AS goal WHERE (goal->>'achieved')::boolean = false
  );

  IF v_other_feedback_exists AND v_all_goals_achieved AND v_relationship.status = 'active' THEN
    UPDATE public.mentorship_relationships SET status = 'completed', end_date = now(), completion_date = now(), updated_at = now() WHERE id = p_relationship_id;
    v_auto_completed := true;
    INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
    VALUES (v_user_id, 'mentorship_auto_completed', 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('reason', 'both_feedback_and_all_goals_achieved'), now());
  END IF;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, v_action, 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('feedback_length', length(p_feedback)), now());

  RETURN jsonb_build_object('success', true, 'message', 'Feedback submitted successfully', 'auto_completed', v_auto_completed);
END;
$$;

-- toggle_goal_achieved: gate behind mentorship_enabled + tier
CREATE OR REPLACE FUNCTION public.toggle_goal_achieved(
  p_relationship_id uuid,
  p_goal_id text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_mentor BOOLEAN;
  v_is_mentee BOOLEAN;
  v_goals JSONB;
  v_new_goals JSONB;
  v_goal_index INTEGER;
  v_current_achieved BOOLEAN;
  v_progress INTEGER;
  v_total INTEGER;
  v_achieved INTEGER;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Mentorship tier not available for your plan');
  END IF;

  SELECT
    (mentor_id = v_user_id),
    (mentee_id = v_user_id)
  INTO v_is_mentor, v_is_mentee
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can update goals');
    END IF;
  END IF;

  SELECT goals INTO v_goals
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_goals IS NULL OR jsonb_array_length(v_goals) = 0 THEN
    RETURN jsonb_build_object('success', false, 'error', 'No goals found for this relationship');
  END IF;

  SELECT (ordinality - 1) INTO v_goal_index
  FROM jsonb_array_elements(v_goals) WITH ORDINALITY AS elem
  WHERE elem->>'id' = p_goal_id
  LIMIT 1;

  IF v_goal_index IS NULL THEN
    BEGIN
      v_goal_index := p_goal_id::int;
    EXCEPTION WHEN OTHERS THEN
      RETURN jsonb_build_object('success', false, 'error', 'Goal not found');
    END;
  END IF;

  v_current_achieved := (v_goals->v_goal_index->>'achieved')::boolean;

  v_new_goals := jsonb_set(
    v_goals,
    ARRAY[v_goal_index::text, 'achieved'],
    to_jsonb(NOT v_current_achieved)
  );

  v_total := jsonb_array_length(v_new_goals);
  v_achieved := (
    SELECT COUNT(*)::int
    FROM jsonb_array_elements(v_new_goals) AS goal
    WHERE (goal->>'achieved')::boolean = true
  );
  v_progress := LEAST(100, (v_achieved * 100 / v_total));

  UPDATE public.mentorship_relationships
  SET goals = v_new_goals,
      progress_percentage = v_progress,
      updated_at = NOW()
  WHERE id = p_relationship_id;

  INSERT INTO public.activity_logs (user_id, action, details)
  VALUES (v_user_id, 'mentorship_goal_toggled', jsonb_build_object(
    'relationship_id', p_relationship_id,
    'goal_id', p_goal_id,
    'new_achieved', NOT v_current_achieved,
    'progress', v_progress
  ));

  RETURN jsonb_build_object(
    'success', true,
    'achieved', NOT v_current_achieved,
    'progress_percentage', v_progress,
    'total_goals', v_total,
    'achieved_goals', v_achieved
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Jobs Module
-- ---------------------------------------------------------------------------

-- create_job_validated: gate behind jobs_enabled
CREATE OR REPLACE FUNCTION public.create_job_validated(p_job_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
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
    title, company_name, location, job_type, description, requirements,
    salary_range, salary_min, salary_max, application_url, deadline,
    application_deadline, skills, contact_name, contact_email, contact_phone,
    logo_url, posted_by, created_by, is_active, is_approved, status
  ) VALUES (
    v_title, v_company_name, v_location, v_job_type, v_description, v_requirements,
    v_salary_range, v_salary_min, v_salary_max, v_application_url, v_deadline,
    v_deadline, v_skills, v_contact_name, v_contact_email, v_contact_phone,
    v_logo_url, v_user_id, v_user_id, true,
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
$$;

-- update_job_validated: gate behind jobs_enabled
CREATE OR REPLACE FUNCTION public.update_job_validated(
  p_job_id uuid,
  p_job_data jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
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
$$;

-- job_apply: gate behind jobs_enabled
CREATE OR REPLACE FUNCTION public.job_apply(
  p_job_id uuid,
  p_resume_path text,
  p_cover_letter text DEFAULT NULL::text
)
RETURNS job_applications
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid             uuid := auth.uid();
  v_role            text;
  v_row             public.job_applications;
  v_already_applied boolean;
  v_job             record;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('jobs_enabled');

  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  v_role := public.get_user_role(v_uid);
  IF v_role NOT IN ('alumni','student') THEN
    RAISE EXCEPTION 'Only alumni and students can apply to jobs'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_uid) THEN
    RAISE EXCEPTION 'Your account is not fully approved to apply for jobs'
      USING ERRCODE = '42501';
  END IF;

  SELECT
    j.id, j.source_type, j.application_url, j.external_url, j.apply_url,
    j.is_rejected, j.is_approved, j.is_active, j.deadline, j.expires_at, j.status
  INTO v_job
  FROM public.jobs j
  WHERE j.id = p_job_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_rejected, false) = true THEN
    RAISE EXCEPTION 'Job has been rejected'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_approved, false) = false THEN
    RAISE EXCEPTION 'Job is not approved'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.is_active IS NOT NULL AND v_job.is_active = false THEN
    RAISE EXCEPTION 'Job is not active'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.status IS NOT NULL AND lower(v_job.status) <> 'active' THEN
    RAISE EXCEPTION 'Job is not open for applications'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.deadline IS NOT NULL AND v_job.deadline < now() THEN
    RAISE EXCEPTION 'Job application deadline has passed'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.expires_at IS NOT NULL AND v_job.expires_at < now() THEN
    RAISE EXCEPTION 'Job has expired'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.source_type = 'quick_link' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.application_url, '') <> ''
     OR COALESCE(v_job.external_url, '') <> ''
     OR COALESCE(v_job.apply_url, '') <> '' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.job_applications ja
    WHERE ja.job_id = p_job_id
      AND ja.applicant_id = v_uid
  ) INTO v_already_applied;

  IF v_already_applied THEN
    RAISE EXCEPTION 'You have already applied to this job'
      USING ERRCODE = '23505';
  END IF;

  INSERT INTO public.job_applications (
    job_id, applicant_id, resume_url, cover_letter
  )
  VALUES (
    p_job_id, v_uid, p_resume_path, NULLIF(p_cover_letter, '')
  )
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

-- apply_job_ratelimited: gate behind jobs_enabled
CREATE OR REPLACE FUNCTION public.apply_job_ratelimited(
  p_job_id uuid,
  p_applicant_id uuid DEFAULT NULL::uuid,
  p_cover_letter text DEFAULT NULL::text,
  p_resume_path text DEFAULT NULL::text,
  p_full_name text DEFAULT NULL::text,
  p_email text DEFAULT NULL::text,
  p_phone text DEFAULT NULL::text,
  p_current_company text DEFAULT NULL::text,
  p_current_title text DEFAULT NULL::text,
  p_years_experience integer DEFAULT NULL::integer,
  p_skills text[] DEFAULT NULL::text[],
  p_portfolio_url text DEFAULT NULL::text,
  p_linkedin_url text DEFAULT NULL::text,
  p_expected_salary integer DEFAULT NULL::integer,
  p_notice_period_days integer DEFAULT NULL::integer,
  p_referral_source text DEFAULT NULL::text,
  p_custom_questions jsonb DEFAULT NULL::jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := COALESCE(p_applicant_id, auth.uid());
  v_rate JSONB;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('jobs_enabled');

  v_rate := public.check_rate_limit(v_user_id, 'apply_job', 20, 3600);
  IF NOT (v_rate->>'allowed')::BOOLEAN THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Max 20 applications per hour.');
  END IF;
  RETURN public.apply_job(p_job_id, p_applicant_id, p_cover_letter, p_resume_path, p_full_name, p_email, p_phone, p_current_company, p_current_title, p_years_experience, p_skills, p_portfolio_url, p_linkedin_url, p_expected_salary, p_notice_period_days, p_referral_source, p_custom_questions);
END;
$$;

-- create_job_alert: add feature-flag gate to existing tier gate
CREATE OR REPLACE FUNCTION public.create_job_alert(
  p_alert_name text,
  p_keywords text[],
  p_location text DEFAULT NULL::text,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_min_salary integer DEFAULT NULL::integer,
  p_max_salary integer DEFAULT NULL::integer,
  p_frequency text DEFAULT 'weekly'::text,
  p_is_active boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_result UUID;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('job_alerts_enabled');

  IF NOT public.require_plan_tier(v_user_id, ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Upgrade to Plus plan required to create job alerts');
  END IF;

  IF (SELECT COUNT(*) FROM public.job_alerts WHERE user_id = v_user_id) >= 10 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Maximum 10 job alerts allowed. Delete an existing alert first.');
  END IF;

  INSERT INTO public.job_alerts (
    user_id, alert_name, keywords, location, job_type, experience_level,
    min_salary, max_salary, frequency, is_active
  ) VALUES (
    v_user_id, p_alert_name, p_keywords, p_location, p_job_type, p_experience_level,
    p_min_salary, p_max_salary, p_frequency, p_is_active
  ) RETURNING id INTO v_result;

  RETURN jsonb_build_object('success', true, 'alert_id', v_result);
END;
$$;

-- update_job_alert: add feature-flag + tier gate
CREATE OR REPLACE FUNCTION public.update_job_alert(
  p_id uuid,
  p_alert_name text DEFAULT NULL::text,
  p_keywords text[] DEFAULT NULL::text[],
  p_location text DEFAULT NULL::text,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_min_salary integer DEFAULT NULL::integer,
  p_max_salary integer DEFAULT NULL::integer,
  p_frequency text DEFAULT NULL::text,
  p_is_active boolean DEFAULT NULL::boolean
)
RETURNS SETOF job_alerts
LANGUAGE plpgsql
SET search_path TO 'public'
AS $$
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('job_alerts_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Job alerts tier not available for your plan';
  END IF;

  RETURN QUERY
  UPDATE job_alerts SET
    alert_name = COALESCE(p_alert_name, alert_name),
    keywords = COALESCE(p_keywords, keywords),
    location = COALESCE(p_location, location),
    job_type = COALESCE(p_job_type, job_type),
    experience_level = COALESCE(p_experience_level, experience_level),
    min_salary = COALESCE(p_min_salary, min_salary),
    max_salary = COALESCE(p_max_salary, max_salary),
    frequency = COALESCE(p_frequency, frequency),
    is_active = COALESCE(p_is_active, is_active),
    updated_at = now()
  WHERE id = p_id AND user_id = auth.uid()
  RETURNING *;
END;
$$;

-- ---------------------------------------------------------------------------
-- Events Module
-- ---------------------------------------------------------------------------

-- create_event_safe: add feature-flag gate (admin-only)
CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events'
      USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.events (
    title, description, long_description, category, event_type, start_date, end_date,
    registration_deadline, venue, address, virtual_link, max_attendees, cost, price,
    has_cost, sponsor_info, tags, agenda, requirements, amenities, is_published,
    is_public, approval_status, organizer_id, creator_id, created_by, user_id,
    organizer_name, organizer_email, organizer_phone, allow_volunteering, allow_waitlist,
    featured_image_url, featured_image_path, created_at, updated_at
  ) VALUES (
    COALESCE(p_event_data->>'title', ''),
    COALESCE(p_event_data->>'description', ''),
    COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', null),
    COALESCE(p_event_data->>'category', 'networking'),
    COALESCE(p_event_data->>'event_type', p_event_data->>'type', 'in-person'),
    COALESCE((p_event_data->>'start_date')::timestamptz, v_now),
    COALESCE((p_event_data->>'end_date')::timestamptz, v_now),
    NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL),
    COALESCE(p_event_data->>'venue', ''),
    COALESCE(p_event_data->>'address', ''),
    COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', null),
    NULLIF((p_event_data->>'max_attendees')::int, NULL),
    COALESCE(p_event_data->>'cost', '0'),
    NULLIF((p_event_data->>'price')::numeric, NULL),
    COALESCE((p_event_data->>'has_cost')::boolean, false),
    COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', null),
    CASE
      WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags'))
      WHEN p_event_data->>'tags' IS NOT NULL THEN
        string_to_array(p_event_data->>'tags', ',')
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda'
      WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda'
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements'))
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities'))
      ELSE NULL
    END,
    COALESCE((p_event_data->>'is_published')::boolean, true),
    COALESCE((p_event_data->>'is_public')::boolean, true),
    COALESCE((p_event_data->>'approval_status')::approval_status, 'pending'::approval_status),
    COALESCE(NULLIF((p_event_data->>'organizer_id')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'creator_id')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id),
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    v_now,
    v_now
  )
  RETURNING id INTO v_new_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) VALUES (
    v_caller_id,
    'create_event',
    'event',
    v_new_id,
    'Admin created event via RPC',
    jsonb_build_object(
      'title', p_event_data->>'title',
      'created_by_role', v_caller_role
    )
  );

  RETURN jsonb_build_object('id', v_new_id);
END;
$$;

-- create_event_with_agenda: add feature-flag gate (alternate event creation RPC)
CREATE OR REPLACE FUNCTION public.create_event_with_agenda(event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    new_event_id uuid;
    result jsonb;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('events_enabled');

  INSERT INTO public.events (
    title, description, start_date, end_date, location, is_virtual,
    creator_id, organizer_id, is_published, created_at, updated_at
  ) VALUES (
    event_data->>'title',
    event_data->>'description',
    (event_data->>'start_date')::timestamptz,
    (event_data->>'end_date')::timestamptz,
    event_data->>'location',
    (event_data->>'is_virtual')::boolean,
    (event_data->>'creator_id')::uuid,
    (event_data->>'creator_id')::uuid,
    (event_data->>'is_published')::boolean,
    COALESCE((event_data->>'created_at')::timestamptz, now()),
    now()
  ) RETURNING id INTO new_event_id;

  IF event_data ? 'organizer_id' AND event_data->>'organizer_id' IS NOT NULL THEN
    UPDATE public.events SET organizer_id = (event_data->>'organizer_id')::uuid WHERE id = new_event_id;
  ELSIF event_data ? 'creator_id' AND event_data->>'creator_id' IS NOT NULL THEN
    UPDATE public.events SET organizer_id = (event_data->>'creator_id')::uuid WHERE id = new_event_id;
  END IF;

  IF event_data ? 'creator_id' AND event_data->>'creator_id' IS NOT NULL THEN
    UPDATE public.events SET creator_id = (event_data->>'creator_id')::uuid WHERE id = new_event_id;
  END IF;

  IF event_data ? 'organizer_name' AND event_data->>'organizer_name' IS NOT NULL THEN
    UPDATE public.events SET organizer_name = event_data->>'organizer_name' WHERE id = new_event_id;
  END IF;

  IF event_data ? 'organizer_email' AND event_data->>'organizer_email' IS NOT NULL THEN
    UPDATE public.events SET organizer_email = event_data->>'organizer_email' WHERE id = new_event_id;
  END IF;

  IF event_data ? 'organizer_phone' AND event_data->>'organizer_phone' IS NOT NULL THEN
    UPDATE public.events SET organizer_phone = event_data->>'organizer_phone' WHERE id = new_event_id;
  END IF;

  IF event_data->>'agenda' IS NOT NULL THEN
    UPDATE public.events SET agenda = event_data->>'agenda' WHERE id = new_event_id;
  END IF;

  IF event_data->>'cost' IS NOT NULL THEN
    UPDATE public.events SET cost = event_data->>'cost' WHERE id = new_event_id;
  END IF;

  IF event_data->>'sponsors' IS NOT NULL THEN
    UPDATE public.events SET sponsors = event_data->>'sponsors' WHERE id = new_event_id;
  END IF;

  IF event_data->>'virtual_meeting_link' IS NOT NULL THEN
    UPDATE public.events SET virtual_meeting_link = event_data->>'virtual_meeting_link' WHERE id = new_event_id;
  END IF;

  IF event_data->>'event_type' IS NOT NULL THEN
    UPDATE public.events SET event_type = event_data->>'event_type' WHERE id = new_event_id;
  END IF;

  IF event_data->>'max_attendees' IS NOT NULL THEN
    UPDATE public.events SET max_attendees = (event_data->>'max_attendees')::INTEGER WHERE id = new_event_id;
  END IF;

  IF event_data->>'registration_deadline' IS NOT NULL THEN
    UPDATE public.events SET registration_deadline = (event_data->>'registration_deadline')::TIMESTAMP WITH TIME ZONE WHERE id = new_event_id;
  END IF;

  IF event_data->>'image_url' IS NOT NULL THEN
    UPDATE public.events SET featured_image_url = event_data->>'image_url' WHERE id = new_event_id;
  END IF;

  SELECT row_to_json(e)::jsonb INTO result
  FROM public.events e
  WHERE id = new_event_id;

  RETURN result;
END;
$$;

-- admin_approve_event: add feature-flag gate
CREATE OR REPLACE FUNCTION public.admin_approve_event(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can approve events'
      USING ERRCODE = '42501';
  END IF;

  SELECT id, title, created_by, approval_status INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_event.approval_status = 'approved' THEN
    RAISE EXCEPTION 'Event is already approved'
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.events
  SET approval_status = 'approved',
      reviewed_by = v_caller_id,
      reviewed_at = now()
  WHERE id = p_event_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) VALUES (
    v_caller_id,
    'approve_event',
    'event',
    p_event_id,
    'Admin approved event',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'previous_status', v_event.approval_status
    )
  );
END;
$$;

-- admin_reject_event: add feature-flag gate
CREATE OR REPLACE FUNCTION public.admin_reject_event(
  p_event_id uuid,
  p_reason text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can reject events'
      USING ERRCODE = '42501';
  END IF;

  SELECT id, title, created_by, approval_status INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_event.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Event is already rejected'
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.events
  SET approval_status = 'rejected',
      rejection_reason = p_reason,
      reviewed_by = v_caller_id,
      reviewed_at = now()
  WHERE id = p_event_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) VALUES (
    v_caller_id,
    'reject_event',
    'event',
    p_event_id,
    'Admin rejected event',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'previous_status', v_event.approval_status,
      'rejection_reason', p_reason
    )
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Alumni Giving Module
-- ---------------------------------------------------------------------------

-- create_alumni_giving_item: add tier gate to existing feature-flag + admin guard
CREATE OR REPLACE FUNCTION public.create_alumni_giving_item(
  p_title text,
  p_description text DEFAULT NULL::text,
  p_purpose_type text DEFAULT 'institution_general'::text,
  p_goal_amount numeric DEFAULT NULL::numeric,
  p_currency text DEFAULT 'INR'::text,
  p_payment_mode text DEFAULT 'manual'::text,
  p_manual_instructions text DEFAULT NULL::text,
  p_reference_label text DEFAULT 'Transaction Reference / UTR'::text,
  p_requires_proof boolean DEFAULT true,
  p_is_refundable boolean DEFAULT false,
  p_refund_policy text DEFAULT NULL::text,
  p_allow_anonymous boolean DEFAULT false,
  p_allow_students boolean DEFAULT false,
  p_allow_employers boolean DEFAULT false,
  p_compliance_disclaimer text DEFAULT NULL::text,
  p_starts_at timestamp with time zone DEFAULT NULL::timestamp with time zone,
  p_ends_at timestamp with time zone DEFAULT NULL::timestamp with time zone
)
RETURNS alumni_giving_items
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('alumni_giving_enabled');

  -- FC-P0-1B: tier gate
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Alumni Giving tier not available for your plan';
  END IF;

  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to create giving items';
  END IF;

  INSERT INTO public.alumni_giving_items (
    title, description, purpose_type, goal_amount, currency, payment_mode,
    manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
    allow_anonymous, allow_students, allow_employers,
    compliance_disclaimer, status, starts_at, ends_at, created_by
  ) VALUES (
    p_title, p_description, p_purpose_type::public.alumni_giving_item_purpose_type,
    p_goal_amount, p_currency, p_payment_mode::public.alumni_giving_payment_mode,
    p_manual_instructions, COALESCE(p_reference_label, 'Transaction Reference / UTR'),
    COALESCE(p_requires_proof, true), COALESCE(p_is_refundable, false), p_refund_policy,
    COALESCE(p_allow_anonymous, false), COALESCE(p_allow_students, false), COALESCE(p_allow_employers, false),
    COALESCE(p_compliance_disclaimer, v_default_disclaimer), 'draft', p_starts_at, p_ends_at, auth.uid()
  )
  RETURNING * INTO v_item;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label, new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'item_created', 'Alumni giving item created',
    jsonb_build_object('title', v_item.title, 'purpose_type', v_item.purpose_type, 'status', v_item.status),
    'rpc'
  );

  RETURN v_item;
END;
$$;

-- Re-apply EXECUTE grants for the functions that were replaced
GRANT EXECUTE ON FUNCTION public.report_group_post(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mentorship_request_create(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_mentorship_feedback(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.toggle_goal_achieved(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_job_validated(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_job_validated(uuid, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.job_apply(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.apply_job_ratelimited(uuid, uuid, text, text, text, text, text, text, text, integer, text[], text, text, integer, integer, text, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_job_alert(text, text[], text, text, text, integer, integer, text, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_job_alert(uuid, text, text[], text, text, text, integer, integer, text, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_event_safe(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_event_with_agenda(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_approve_event(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_reject_event(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_alumni_giving_item(text, text, text, numeric, text, text, text, text, boolean, boolean, text, boolean, boolean, boolean, text, timestamp with time zone, timestamp with time zone) TO authenticated;

COMMIT;
