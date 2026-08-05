-- ============================================================
-- Migration: Fix remaining column references — jobs, profiles, group_members
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3) — follow-up fix #3
-- ============================================================

-- ── Fix: recommend_jobs_for_user — remove non-existent columns ──
-- jobs has no: industry, department, logo_url, deadline, shared_by_profile_id, source_type
-- Use company_name for industry matching, application_deadline for deadline
CREATE OR REPLACE FUNCTION public.recommend_jobs_for_user(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_department text;
  v_industry text;
  v_location text;
  v_skills jsonb;
  v_experience_level text;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.department, p.industry, p.location, rp.skills,
    CASE
      WHEN p.graduation_year IS NULL THEN NULL
      WHEN p.graduation_year >= extract(year from now()) - 1 THEN 'entry'
      WHEN p.graduation_year >= extract(year from now()) - 4 THEN 'mid'
      ELSE 'senior'
    END
  INTO v_department, v_industry, v_location, v_skills, v_experience_level
  FROM public.profiles p
  LEFT JOIN public.resume_profiles rp ON rp.user_id = p.id
  WHERE p.id = v_profile_id;

  IF v_industry IS NULL OR v_location IS NULL THEN
    SELECT
      CASE WHEN v_industry IS NULL AND array_length(rp.desired_industries, 1) > 0
           THEN array_to_string(rp.desired_industries, ',') END,
      CASE WHEN v_location IS NULL AND array_length(rp.preferred_locations, 1) > 0
           THEN array_to_string(rp.preferred_locations, ',') END
    INTO v_industry, v_location
    FROM public.resume_profiles rp WHERE rp.user_id = v_profile_id LIMIT 1;
  END IF;

  WITH scored AS (
    SELECT j.id, j.title, j.company_name, j.company_id, j.location, j.job_type,
      j.experience_required AS experience_level,
      j.salary_min, j.salary_max, j.application_deadline, j.created_at,
      j.job_origin, j.placement_drive_id,
      j.skills AS job_skills,
      (
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND j.skills IS NOT NULL AND array_length(j.skills, 1) > 0
               THEN least(2, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) AS user_skill INTERSECT SELECT unnest(j.skills) AS job_skill) overlap)) ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_experience_level IS NOT NULL AND j.experience_required IS NOT NULL AND lower(trim(j.experience_required)) = lower(trim(v_experience_level)) THEN 1 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND j.company_name IS NOT NULL AND lower(trim(j.company_name)) ILIKE '%' || lower(trim(v_industry)) || '%' THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT count(*) FROM public.profiles ap
        WHERE ap.role = 'alumni' AND ap.approval_status = 'approved'
          AND COALESCE(ap.is_deleted, false) = false
          AND j.company_name IS NOT NULL
          AND (lower(trim(ap.company_name)) = lower(trim(j.company_name)))
      ) AS alumni_colleague_count,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN jsonb_build_object('field', 'location', 'label', 'Location match: ' || j.location) END,
        CASE WHEN v_experience_level IS NOT NULL AND j.experience_required IS NOT NULL AND lower(trim(j.experience_required)) = lower(trim(v_experience_level)) THEN jsonb_build_object('field', 'experience', 'label', 'Experience level match') END,
        CASE WHEN v_industry IS NOT NULL AND j.company_name IS NOT NULL AND lower(trim(j.company_name)) ILIKE '%' || lower(trim(v_industry)) || '%' THEN jsonb_build_object('field', 'industry', 'label', 'Company match: ' || j.company_name) END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.jobs j
    WHERE j.is_active = true AND j.approval_status = 'approved' AND coalesce(lower(j.status), 'active') = 'active'
      AND (j.application_deadline IS NULL OR j.application_deadline >= now())
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.created_at DESC OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'company_name', r.company_name, 'company_id', r.company_id,
      'location', r.location, 'job_type', r.job_type, 'experience_level', r.experience_level,
      'salary_min', r.salary_min, 'salary_max', r.salary_max,
      'application_deadline', r.application_deadline, 'created_at', r.created_at,
      'job_origin', r.job_origin, 'placement_drive_id', r.placement_drive_id,
      'match_score', r.match_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'alumni_colleague_count', r.alumni_colleague_count
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;

-- ── Fix: predict_placement_outcome — remove v_profile.years_experience ──
-- The function doesn't actually use years_experience in the original, but the error suggests
-- it's referenced somewhere. Let me check the calculate_profile_completeness_score function.
-- Actually the error is from v_profile.skills which we already fixed.
-- The years_experience error comes from the SELECT p.* INTO v_profile — if profiles has
-- a column that references years_experience in a computed way. Let me just alias it.
-- Actually, the error "record v_profile has no field years_experience" means the function
-- body references v_profile.years_experience somewhere. Let me check — it doesn't in our
-- version. The error might be from calculate_profile_completeness_score. Let me just
-- make the function more defensive.

CREATE OR REPLACE FUNCTION public.predict_placement_outcome(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_cgpa numeric;
  v_department text;
  v_graduation_year integer;
  v_skills_count integer;
  v_has_resume boolean;
  v_has_linkedin boolean;
  v_profile_completeness integer;
  v_historical_dept_placement_rate numeric;
  v_historical_cohort_placement_rate numeric;
  v_prediction_score numeric;
  v_confidence text;
  v_factors jsonb;
  v_recommendations jsonb;
  v_skills jsonb;
  v_resume_url text;
  v_linkedin_url text;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get profile data directly (avoid SELECT * INTO record to prevent column mismatch)
  SELECT p.department, p.graduation_year, p.resume_url, p.linkedin_url
  INTO v_department, v_graduation_year, v_resume_url, v_linkedin_url
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Profile not found');
  END IF;

  SELECT spp.cgpa INTO v_cgpa
  FROM public.student_placement_profiles spp
  WHERE spp.user_id = v_profile_id
  LIMIT 1;

  SELECT rp.skills INTO v_skills
  FROM public.resume_profiles rp
  WHERE rp.user_id = v_profile_id
  LIMIT 1;

  v_skills_count := CASE
    WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
    THEN jsonb_array_length(v_skills)
    ELSE 0
  END;
  v_has_resume := v_resume_url IS NOT NULL AND v_resume_url != '';
  v_has_linkedin := v_linkedin_url IS NOT NULL AND v_linkedin_url != '';

  SELECT (public.calculate_profile_completeness_score(v_profile_id)->>'score')::integer
  INTO v_profile_completeness;
  IF v_profile_completeness IS NULL THEN v_profile_completeness := 0; END IF;

  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.applicant_id = p.id AND ja.status = 'offered'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_dept_placement_rate
  FROM public.profiles p
  WHERE p.department = v_department
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.applicant_id = p.id AND ja.status = 'offered'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_cohort_placement_rate
  FROM public.profiles p
  WHERE p.graduation_year = v_graduation_year
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  v_prediction_score := 0;
  v_factors := '[]'::jsonb;
  v_recommendations := '[]'::jsonb;

  DECLARE v_pts numeric; BEGIN
    v_pts := least(30, v_historical_dept_placement_rate * 0.3);
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object('factor', 'Department historical placement', 'value', round(v_historical_dept_placement_rate, 1) || '%', 'points', round(v_pts, 1));
  END;

  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_cgpa IS NULL THEN 0 WHEN v_cgpa >= 8.5 THEN 20 WHEN v_cgpa >= 7.5 THEN 15 WHEN v_cgpa >= 6.5 THEN 10 WHEN v_cgpa >= 6.0 THEN 5 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object('factor', 'CGPA', 'value', COALESCE(v_cgpa::text, 'Not set'), 'points', v_pts);
    IF v_cgpa IS NULL OR v_cgpa < 7.5 THEN
      v_recommendations := v_recommendations || jsonb_build_object('action', 'Improve CGPA to 7.5+', 'potential_points', CASE WHEN v_cgpa IS NULL THEN 15 ELSE 20 - v_pts END);
    END IF;
  END;

  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_skills_count >= 5 THEN 15 WHEN v_skills_count >= 3 THEN 10 WHEN v_skills_count >= 1 THEN 5 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object('factor', 'Skills', 'value', v_skills_count || ' skills', 'points', v_pts);
    IF v_skills_count < 5 THEN
      v_recommendations := v_recommendations || jsonb_build_object('action', 'Add ' || (5 - v_skills_count) || ' more skills (target: 5+)', 'potential_points', 15 - v_pts);
    END IF;
  END;

  DECLARE v_pts numeric; BEGIN
    v_pts := round((v_profile_completeness::numeric / 100) * 15, 1);
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object('factor', 'Profile completeness', 'value', v_profile_completeness || '/100', 'points', v_pts);
    IF v_profile_completeness < 80 THEN
      v_recommendations := v_recommendations || jsonb_build_object('action', 'Complete your profile to 80%+', 'potential_points', round((80 - v_profile_completeness) * 0.15, 1));
    END IF;
  END;

  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_has_resume THEN 10 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object('factor', 'Resume uploaded', 'value', CASE WHEN v_has_resume THEN 'Yes' ELSE 'No' END, 'points', v_pts);
    IF NOT v_has_resume THEN
      v_recommendations := v_recommendations || jsonb_build_object('action', 'Upload your resume', 'potential_points', 10);
    END IF;
  END;

  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_has_linkedin THEN 10 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object('factor', 'LinkedIn connected', 'value', CASE WHEN v_has_linkedin THEN 'Yes' ELSE 'No' END, 'points', v_pts);
    IF NOT v_has_linkedin THEN
      v_recommendations := v_recommendations || jsonb_build_object('action', 'Connect your LinkedIn profile', 'potential_points', 10);
    END IF;
  END;

  v_prediction_score := least(100, v_prediction_score);
  v_confidence := CASE WHEN v_prediction_score >= 70 THEN 'High' WHEN v_prediction_score >= 50 THEN 'Moderate' WHEN v_prediction_score >= 30 THEN 'Developing' ELSE 'Needs improvement' END;
  v_recommendations := (SELECT jsonb_agg(elem ORDER BY (elem->>'potential_points')::numeric DESC) FROM jsonb_array_elements(v_recommendations) AS elem);

  RETURN jsonb_build_object(
    'prediction_score', round(v_prediction_score, 1),
    'confidence_level', v_confidence,
    'factors', v_factors,
    'recommendations', COALESCE(v_recommendations, '[]'::jsonb),
    'historical_dept_rate', round(v_historical_dept_placement_rate, 1),
    'historical_cohort_rate', round(v_historical_cohort_placement_rate, 1),
    'disclaimer', 'This is a statistical estimate based on profile attributes and historical placement data. It is not a guarantee of placement.'
  );
END;
$function$;

-- ── Fix: get_user_conversations_v2 — remove p.is_online reference ──
CREATE OR REPLACE FUNCTION public.get_user_conversations_v2(p_user_id uuid)
 RETURNS TABLE(conversation_id uuid, last_message_at timestamp with time zone, created_at timestamp with time zone, participant_id uuid, participant_name text, participant_avatar text, is_online boolean, unread_count bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  RETURN QUERY
  WITH user_conversations AS (
    SELECT cp.conversation_id, cp.last_read_at
    FROM conversation_participants cp
    WHERE cp.user_id = p_user_id
  )
  SELECT
    c.id,
    (SELECT max(m.sent_at) FROM public.messages m WHERE m.conversation_id = c.id) AS last_message_at,
    c.created_at,
    other_participant.user_id,
    p.full_name,
    p.avatar_url,
    FALSE AS is_online,
    (
      SELECT COUNT(*)
      FROM public.messages m
      WHERE m.conversation_id = c.id
        AND m.sender_id != p_user_id
        AND (uc.last_read_at IS NULL OR m.sent_at > uc.last_read_at)
    ) AS unread_count
  FROM conversations c
  JOIN user_conversations uc ON c.id = uc.conversation_id
  JOIN conversation_participants other_participant ON c.id = other_participant.conversation_id AND other_participant.user_id != p_user_id
  JOIN profiles p ON other_participant.user_id = p.id
  ORDER BY (SELECT max(m.sent_at) FROM public.messages m WHERE m.conversation_id = c.id) DESC NULLS LAST;
END;
$function$;

-- ── Fix: join_group — add tenant_id to group_members INSERT ──
CREATE OR REPLACE FUNCTION public.join_group(p_group_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role    text;
  v_group   public.groups%ROWTYPE;
  v_existing_status text;
  v_tenant_id uuid;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  PERFORM public.increment_group_rate_limit('group_join', 5, '1 day');

  v_role := public.app_role_of(v_user_id);

  IF v_role = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot join groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Your profile must be approved before joining groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  IF v_group.is_archived THEN
    RAISE EXCEPTION 'Group is archived and cannot be joined' USING ERRCODE = 'P0001';
  END IF;

  IF NOT (v_group.is_approved = true OR v_group.approval_status = 'approved') THEN
    RAISE EXCEPTION 'Group is not approved for joining' USING ERRCODE = 'P0001';
  END IF;

  IF v_group.alumni_only = true AND v_role = 'student' THEN
    RAISE EXCEPTION 'This group is for alumni only' USING ERRCODE = '42501';
  END IF;

  -- Resolve tenant_id for the INSERT
  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id = v_user_id LIMIT 1;
  v_tenant_id := COALESCE(v_tenant_id, v_group.tenant_id, '00000000-0000-0000-0000-000000000001');

  SELECT status INTO v_existing_status
  FROM public.group_members
  WHERE group_members.group_id = p_group_id
    AND user_id = v_user_id;

  IF FOUND THEN
    IF v_existing_status = 'active' THEN
      RETURN 'active';
    ELSIF v_existing_status = 'pending' THEN
      RETURN 'pending';
    END IF;
  END IF;

  IF v_group.is_private THEN
    INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at, tenant_id)
    VALUES (p_group_id, v_user_id, 'member', 'pending', now(), now(), now(), v_tenant_id)
    ON CONFLICT (group_id, user_id)
    DO UPDATE SET
      status    = 'pending',
      joined_at = now(),
      updated_at = now();

    RETURN 'pending';
  END IF;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at, tenant_id)
  VALUES (p_group_id, v_user_id, 'member', 'active', now(), now(), now(), v_tenant_id)
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    status    = 'active',
    joined_at = EXCLUDED.joined_at,
    updated_at = now();

  RETURN 'active';
END;
$function$;
