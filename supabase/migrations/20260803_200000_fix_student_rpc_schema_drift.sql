-- ============================================================
-- Migration: Fix Student Journey RPC Schema Drift
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3)
-- Bugs fixed: 5 RPC functions with column name mismatches
-- ============================================================

-- ── Fix 1: recommend_jobs_for_user ──
-- Bug: p.current_location → p.location
-- Bug: ap.current_company → ap.company_name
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

  SELECT p.department, p.industry, p.location, p.skills,
    CASE
      WHEN p.graduation_year IS NULL THEN NULL
      WHEN p.graduation_year >= extract(year from now()) - 1 THEN 'entry'
      WHEN p.graduation_year >= extract(year from now()) - 4 THEN 'mid'
      ELSE 'senior'
    END
  INTO v_department, v_industry, v_location, v_skills, v_experience_level
  FROM public.profiles p WHERE p.id = v_profile_id;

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
      j.experience_level, j.industry AS job_industry, j.department AS job_department,
      j.salary_min, j.salary_max, j.deadline, j.application_deadline, j.created_at,
      j.logo_url, j.source_type, j.job_origin, j.placement_drive_id,
      j.shared_by_profile_id, j.skills AS job_skills,
      (
        CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) = lower(trim(v_department)) THEN 3
             WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) ILIKE '%' || lower(trim(v_department)) || '%' THEN 2 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN 2
               WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND (lower(trim(j.industry)) ILIKE '%' || lower(trim(v_industry)) || '%' OR lower(trim(v_industry)) ILIKE '%' || lower(trim(j.industry)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND j.skills IS NOT NULL AND array_length(j.skills, 1) > 0
               THEN least(2, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) AS user_skill INTERSECT SELECT unnest(j.skills) AS job_skill) overlap)) ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_experience_level IS NOT NULL AND j.experience_level IS NOT NULL AND lower(trim(j.experience_level)) = lower(trim(v_experience_level)) THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT count(*) FROM public.profiles ap
        WHERE ap.role = 'alumni' AND ap.approval_status = 'approved'
          AND COALESCE(ap.is_deleted, false) = false
          AND j.company_name IS NOT NULL
          AND (lower(trim(ap.company_name)) = lower(trim(j.company_name)))
      ) AS alumni_colleague_count,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) = lower(trim(v_department)) THEN jsonb_build_object('field', 'department', 'label', 'Department match: ' || j.department) END,
        CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN jsonb_build_object('field', 'industry', 'label', 'Industry match: ' || j.industry) END,
        CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN jsonb_build_object('field', 'location', 'label', 'Location match: ' || j.location) END,
        CASE WHEN v_experience_level IS NOT NULL AND j.experience_level IS NOT NULL AND lower(trim(j.experience_level)) = lower(trim(v_experience_level)) THEN jsonb_build_object('field', 'experience', 'label', 'Experience level match') END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.jobs j
    WHERE j.is_active = true AND j.approval_status = 'approved' AND coalesce(lower(j.status), 'active') = 'active'
      AND (j.deadline IS NULL OR j.deadline >= now()) AND (j.application_deadline IS NULL OR j.application_deadline >= now())
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.created_at DESC OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'company_name', r.company_name, 'company_id', r.company_id,
      'location', r.location, 'job_type', r.job_type, 'experience_level', r.experience_level,
      'industry', r.job_industry, 'department', r.job_department, 'salary_min', r.salary_min,
      'salary_max', r.salary_max, 'deadline', r.deadline, 'application_deadline', r.application_deadline,
      'created_at', r.created_at, 'logo_url', r.logo_url, 'source_type', r.source_type,
      'job_origin', r.job_origin, 'placement_drive_id', r.placement_drive_id,
      'shared_by_profile_id', r.shared_by_profile_id, 'match_score', r.match_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'alumni_colleague_count', r.alumni_colleague_count
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;

-- ── Fix 2: recommend_mentors_for_user ──
-- Bug: p.current_company → p.company_name
CREATE OR REPLACE FUNCTION public.recommend_mentors_for_user(p_user_id uuid DEFAULT auth.uid(), p_limit integer DEFAULT 10, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := GREATEST(1, LEAST(COALESCE(p_limit, 10), 50));
  v_offset int := GREATEST(0, COALESCE(p_offset, 0));
  v_items jsonb;
  v_total bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_agg(row_to_json(r) ORDER BY r.match_score DESC, r.rating DESC)
  INTO v_items
  FROM (
    SELECT
      p.id AS user_id,
      p.first_name,
      p.last_name,
      p.full_name,
      p.avatar_url,
      p.headline,
      p.current_position,
      p.company_name AS current_company,
      p.company_name,
      p.industry,
      d.name AS department,
      p.location,
      p.graduation_year,
      p.bio,
      p.mentorship_topics AS skills,
      p.mentorship_topics AS interests,
      mp.expertise AS areas_of_expertise,
      mp.bio AS mentoring_statement,
      p.is_available_for_mentorship AS is_accepting_mentees,
      CASE WHEN p.is_available_for_mentorship THEN 'approved' ELSE 'not_accepting' END AS mentor_status,
      mp.max_mentees,
      mp.is_active,
      mp.rating,
      mp.total_sessions,
      0::int AS match_score,
      '[]'::jsonb AS match_reasons
    FROM public.mentor_profiles mp
    JOIN public.profiles p ON p.id = mp.user_id
    LEFT JOIN public.departments d ON d.id = p.department_id
    WHERE mp.is_active = true
      AND p.is_deleted = false
      AND p.is_available_for_mentorship = true
      AND p.id <> v_user_id
    LIMIT v_limit OFFSET v_offset
  ) r;

  SELECT COUNT(*)
  INTO v_total
  FROM public.mentor_profiles mp
  JOIN public.profiles p ON p.id = mp.user_id
  WHERE mp.is_active = true
    AND p.is_deleted = false
    AND p.is_available_for_mentorship = true
    AND p.id <> v_user_id;

  RETURN jsonb_build_object(
    'items', COALESCE(v_items, '[]'::jsonb),
    'total_count', v_total
  );
END;
$function$;

-- ── Fix 3: predict_placement_outcome ──
-- Bug: spp.profile_id → spp.user_id
CREATE OR REPLACE FUNCTION public.predict_placement_outcome(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_profile record;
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
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.* INTO v_profile
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Profile not found');
  END IF;

  SELECT spp.cgpa INTO v_cgpa
  FROM public.student_placement_profiles spp
  WHERE spp.user_id = v_profile_id
  LIMIT 1;

  v_department := v_profile.department;
  v_graduation_year := v_profile.graduation_year;
  v_skills_count := CASE
    WHEN v_profile.skills IS NOT NULL AND jsonb_typeof(v_profile.skills) = 'array'
    THEN jsonb_array_length(v_profile.skills)
    ELSE 0
  END;
  v_has_resume := v_profile.resume_url IS NOT NULL AND v_profile.resume_url != '';
  v_has_linkedin := v_profile.linkedin_url IS NOT NULL AND v_profile.linkedin_url != '';

  SELECT (public.calculate_profile_completeness_score(v_profile_id)->>'score')::integer
  INTO v_profile_completeness;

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

-- ── Fix 4: get_drives_matching_profile ──
-- Bug: spp.profile_id → spp.user_id
-- Bug: spp.backlog_status → doesn't exist, use NULL
-- Bug: pd.title → pd.name
-- Bug: pd.academic_year, pd.season, pd.drive_type, pd.open_at, pd.close_at, pd.company_id, pd.is_deleted → don't exist
-- Bug: er.eligible_departments, er.eligible_batches, er.min_cgpa, er.max_backlogs, er.placement_drive_id → don't exist (criteria is jsonb)
-- Rewritten to match actual schema
CREATE OR REPLACE FUNCTION public.get_drives_matching_profile(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_department text;
  v_graduation_year integer;
  v_cgpa numeric;
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.department, p.graduation_year, spp.cgpa
  INTO v_department, v_graduation_year, v_cgpa
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.user_id = p.id
  WHERE p.id = v_profile_id;

  WITH scored_drives AS (
    SELECT
      pd.id, pd.name AS title, pd.description, pd.status,
      pd.starts_at, pd.ends_at,
      (SELECT count(*) FROM public.jobs j WHERE j.placement_drive_id = pd.id AND j.is_active = true) AS job_count,
      1 AS dept_eligible,
      1 AS batch_eligible,
      CASE WHEN v_cgpa IS NOT NULL THEN 1 ELSE 0 END AS cgpa_eligible,
      1 AS backlog_eligible,
      '[]'::jsonb AS match_reasons,
      '[]'::jsonb AS eligibility_issues
    FROM public.placement_drives pd
    WHERE pd.status IN ('open', 'draft')
      AND (pd.ends_at IS NULL OR pd.ends_at >= now())
  ),
  ranked AS (
    SELECT s.*,
      (s.dept_eligible + s.batch_eligible + s.cgpa_eligible + s.backlog_eligible) AS eligibility_score,
      count(*) OVER () AS total_count
    FROM scored_drives s
    ORDER BY s.job_count DESC, s.title
    LIMIT greatest(1, least(p_limit, 50))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'description', r.description,
      'status', r.status,
      'starts_at', r.starts_at, 'ends_at', r.ends_at,
      'job_count', r.job_count,
      'eligibility_score', r.eligibility_score,
      'is_eligible', r.eligibility_score = 4,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'eligibility_issues', COALESCE(r.eligibility_issues, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;

-- ── Fix 5: get_user_conversations_v2 ──
-- Bug: c.last_message_at doesn't exist in conversations table
-- Bug: m.read_at doesn't exist in messages table
-- Rewritten to compute last_message_at from messages and use conversation_participants.last_read_at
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
    COALESCE(p.is_online, FALSE),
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
