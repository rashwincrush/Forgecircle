-- ============================================================
-- Fix 5 PostgreSQL RPCs that reference the dropped profiles.role column
-- Replace .role with .primary_role on profiles table references
-- Replace super_admin with platform_admin where applicable
-- ============================================================

-- 1. predict_placement_outcome: p.role = 'alumni' -> p.primary_role = 'alumni' (2 places)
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
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get profile data
  SELECT p.* INTO v_profile
  FROM profiles p
  WHERE p.id = v_profile_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Profile not found');
  END IF;

  -- Get CGPA from student placement profile
  SELECT spp.cgpa INTO v_cgpa
  FROM student_placement_profiles spp
  WHERE spp.profile_id = v_profile_id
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

  -- Get profile completeness score
  SELECT (calculate_profile_completeness_score(v_profile_id)->>'score')::integer
  INTO v_profile_completeness;

  -- Historical placement rate for this department
  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM job_applications ja
      WHERE ja.applicant_id = p.id AND ja.status = 'offered'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_dept_placement_rate
  FROM profiles p
  WHERE p.department = v_department
    AND p.primary_role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  -- Historical placement rate for this cohort
  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM job_applications ja
      WHERE ja.applicant_id = p.id AND ja.status = 'offered'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_cohort_placement_rate
  FROM profiles p
  WHERE p.graduation_year = v_graduation_year
    AND p.primary_role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  -- ============================================================
  -- Prediction Model (weighted logistic-like estimate)
  -- ============================================================
  -- Base score from historical data: 30 pts max
  -- CGPA: 20 pts max (7.5+ = full, scaled below)
  -- Skills: 15 pts max (5+ skills = full)
  -- Profile completeness: 15 pts max
  -- Resume: 10 pts
  -- LinkedIn: 10 pts
  -- ============================================================

  v_prediction_score := 0;
  v_factors := '[]'::jsonb;
  v_recommendations := '[]'::jsonb;

  -- Historical department rate (30 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := least(30, v_historical_dept_placement_rate * 0.3);
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Department historical placement',
      'value', round(v_historical_dept_placement_rate, 1) || '%',
      'points', round(v_pts, 1)
    );
  END;

  -- CGPA (20 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE
      WHEN v_cgpa IS NULL THEN 0
      WHEN v_cgpa >= 8.5 THEN 20
      WHEN v_cgpa >= 7.5 THEN 15
      WHEN v_cgpa >= 6.5 THEN 10
      WHEN v_cgpa >= 6.0 THEN 5
      ELSE 0
    END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'CGPA',
      'value', COALESCE(v_cgpa::text, 'Not set'),
      'points', v_pts
    );
    IF v_cgpa IS NULL OR v_cgpa < 7.5 THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Improve CGPA to 7.5+',
        'potential_points', CASE WHEN v_cgpa IS NULL THEN 15 ELSE 20 - v_pts END
      );
    END IF;
  END;

  -- Skills (15 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE
      WHEN v_skills_count >= 5 THEN 15
      WHEN v_skills_count >= 3 THEN 10
      WHEN v_skills_count >= 1 THEN 5
      ELSE 0
    END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Skills',
      'value', v_skills_count || ' skills',
      'points', v_pts
    );
    IF v_skills_count < 5 THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Add ' || (5 - v_skills_count) || ' more skills (target: 5+)',
        'potential_points', 15 - v_pts
      );
    END IF;
  END;

  -- Profile completeness (15 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := round((v_profile_completeness::numeric / 100) * 15, 1);
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Profile completeness',
      'value', v_profile_completeness || '/100',
      'points', v_pts
    );
    IF v_profile_completeness < 80 THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Complete your profile to 80%+',
        'potential_points', round((80 - v_profile_completeness) * 0.15, 1)
      );
    END IF;
  END;

  -- Resume (10 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_has_resume THEN 10 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'Resume uploaded',
      'value', CASE WHEN v_has_resume THEN 'Yes' ELSE 'No' END,
      'points', v_pts
    );
    IF NOT v_has_resume THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Upload your resume',
        'potential_points', 10
      );
    END IF;
  END;

  -- LinkedIn (10 pts)
  DECLARE v_pts numeric; BEGIN
    v_pts := CASE WHEN v_has_linkedin THEN 10 ELSE 0 END;
    v_prediction_score := v_prediction_score + v_pts;
    v_factors := v_factors || jsonb_build_object(
      'factor', 'LinkedIn connected',
      'value', CASE WHEN v_has_linkedin THEN 'Yes' ELSE 'No' END,
      'points', v_pts
    );
    IF NOT v_has_linkedin THEN
      v_recommendations := v_recommendations || jsonb_build_object(
        'action', 'Connect your LinkedIn profile',
        'potential_points', 10
      );
    END IF;
  END;

  -- Cap at 100
  v_prediction_score := least(100, v_prediction_score);

  -- Confidence level
  v_confidence := CASE
    WHEN v_prediction_score >= 70 THEN 'High'
    WHEN v_prediction_score >= 50 THEN 'Moderate'
    WHEN v_prediction_score >= 30 THEN 'Developing'
    ELSE 'Needs improvement'
  END;

  -- Sort recommendations by potential points
  v_recommendations := (
    SELECT jsonb_agg(elem ORDER BY (elem->>'potential_points')::numeric DESC)
    FROM jsonb_array_elements(v_recommendations) AS elem
  );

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

-- 2. get_dashboard_summary_for_user: COALESCE(primary_role::text, role::text) -> primary_role::text
--    COALESCE(p.primary_role, p.role) = 'X' -> p.primary_role = 'X' (3 places)
CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_target uuid := COALESCE(p_user_id, auth.uid());
  v_role   text;
  v_is_deleted boolean;
  v_summary jsonb;
BEGIN
  IF v_target IS NULL THEN
    RETURN jsonb_build_object('error', 'Not authenticated');
  END IF;

  SELECT primary_role::text, COALESCE(is_deleted, false)
  INTO v_role, v_is_deleted
  FROM public.profiles
  WHERE id = v_target;

  IF v_is_deleted OR v_role IS NULL THEN
    RETURN jsonb_build_object('error', 'User not found or deleted');
  END IF;

  v_summary := jsonb_build_object(
    'role', v_role,
    'total_alumni', (SELECT count(*)::int FROM public.profiles p WHERE p.primary_role = 'alumni' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_students', (SELECT count(*)::int FROM public.profiles p WHERE p.primary_role = 'student' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_employers', (SELECT count(*)::int FROM public.profiles p WHERE p.primary_role = 'employer' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_users', (SELECT count(*)::int FROM public.profiles p WHERE COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true AND p.approval_status = 'approved'),
    'pending_approvals', (SELECT count(*)::int FROM public.profiles p WHERE p.approval_status = 'pending' AND COALESCE(p.is_deleted, false) = false),
    'security_alerts', (SELECT count(*)::int FROM public.system_alerts sa WHERE COALESCE(sa.is_resolved, false) = false),
    'active_mentors', (SELECT count(*)::int FROM public.mentor_profiles mp WHERE mp.is_accepting_mentees = true),
    'total_companies', (SELECT count(*)::int FROM public.companies c WHERE COALESCE(c.is_deleted, false) = false),
    'active_drives', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'open' AND COALESCE(pd.is_deleted, false) = false),
    'placement_outcomes', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'closed' AND COALESCE(pd.is_deleted, false) = false),
    'job_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
    'my_connections', (SELECT count(*)::int FROM public.connections c WHERE (c.requester_id = v_target OR c.recipient_id = v_target) AND c.status = 'accepted'),
    'upcoming_events', (SELECT count(*)::int FROM public.events e WHERE e.start_date >= CURRENT_DATE AND e.is_published = true AND e.approval_status = 'approved'),
    'active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.is_active = true AND j.is_approved = true),
    'unread_messages', (SELECT count(*)::int FROM public.messages m WHERE m.recipient_id = v_target AND m.read_at IS NULL)
  );

  -- Add role-specific data
  v_summary := v_summary || jsonb_build_object(
    'role_data', CASE
      WHEN v_role = 'employer' THEN jsonb_build_object(
        'my_active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.created_by = v_target AND j.is_active = true),
        'my_total_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
        'has_company_profile', EXISTS(SELECT 1 FROM public.companies c WHERE c.created_by = v_target AND COALESCE(c.is_deleted, false) = false)
      )
      WHEN v_role IN ('student', 'alumni') THEN jsonb_build_object(
        'my_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target),
        'my_pending_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target AND ja.status = 'pending')
      )
      ELSE jsonb_build_object()
    END
  );

  -- Add upcoming events list
  v_summary := v_summary || jsonb_build_object(
    'upcoming_events_list',
    COALESCE(
      (SELECT jsonb_agg(jsonb_build_object('id', e.id, 'title', e.title, 'start_date', e.start_date, 'start_time', e.start_at, 'location', e.location, 'event_type', e.event_type) ORDER BY e.start_date ASC, e.start_at ASC)
       FROM (SELECT id, title, start_date, start_at, location, event_type FROM public.events WHERE start_date >= CURRENT_DATE AND is_published = true AND approval_status = 'approved' ORDER BY start_date ASC, start_at ASC LIMIT 3) e),
      '[]'::jsonb
    )
  );

  -- Add recent jobs list
  v_summary := v_summary || jsonb_build_object(
    'recent_jobs',
    COALESCE(
      (SELECT jsonb_agg(jsonb_build_object('id', j.id, 'title', j.title, 'company_name', COALESCE(c.name, j.company_name), 'location', j.location, 'salary_range', CASE WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN j.salary_min::text || ' - ' || j.salary_max::text WHEN j.salary_min IS NOT NULL THEN 'From ' || j.salary_min::text ELSE 'Not specified' END, 'created_at', j.created_at) ORDER BY j.created_at DESC)
       FROM (SELECT id, title, company_id, company_name, location, salary_min, salary_max, created_at FROM public.jobs WHERE is_active = true AND is_approved = true ORDER BY created_at DESC LIMIT 3) j
       LEFT JOIN public.companies c ON c.id = j.company_id),
      '[]'::jsonb
    )
  );

  RETURN v_summary;
END;
$function$;

-- 3. recommend_mentors_for_user: p.role IN ('alumni', 'admin', 'super_admin') -> p.primary_role IN ('alumni', 'admin', 'platform_admin')
CREATE OR REPLACE FUNCTION public.recommend_mentors_for_user(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0)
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
  v_skills jsonb;
  v_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- P1-SEC: Get tenant_id for cross-tenant isolation
  SELECT p.department, p.industry, p.skills, p.tenant_id
  INTO v_department, v_industry, v_skills, v_tenant_id
  FROM profiles p WHERE p.id = v_profile_id;

  WITH scored AS (
    SELECT mp.user_id, p.full_name, p.avatar_url, p.headline, p.current_position,
      p.current_company, p.company_name, p.industry AS mentor_industry,
      p.department AS mentor_department, p.location, p.graduation_year,
      mp.areas_of_expertise, mp.mentoring_statement, mp.is_accepting_mentees,
      mp.max_mentees, mp.mentoring_capacity_hours,
      (
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND mp.areas_of_expertise IS NOT NULL AND array_length(mp.areas_of_expertise, 1) > 0
             THEN least(3, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) AS user_skill INTERSECT SELECT unnest(mp.areas_of_expertise) AS mentor_expertise) overlap)) ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL AND lower(trim(p.industry)) = lower(trim(v_industry)) THEN 2
               WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL AND (lower(trim(p.industry)) ILIKE '%' || lower(trim(v_industry)) || '%' OR lower(trim(v_industry)) ILIKE '%' || lower(trim(p.industry)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL AND lower(trim(p.department)) = lower(trim(v_department)) THEN 1 ELSE 0 END
        + CASE WHEN mp.is_accepting_mentees = true THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND mp.areas_of_expertise IS NOT NULL AND array_length(mp.areas_of_expertise, 1) > 0
             AND (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) INTERSECT SELECT unnest(mp.areas_of_expertise)) overlap) > 0
             THEN jsonb_build_object('field', 'expertise', 'label', 'Expertise match') END,
        CASE WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL AND lower(trim(p.industry)) = lower(trim(v_industry))
             THEN jsonb_build_object('field', 'industry', 'label', 'Industry match: ' || p.industry) END,
        CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL AND lower(trim(p.department)) = lower(trim(v_department))
             THEN jsonb_build_object('field', 'department', 'label', 'Department match: ' || p.department) END,
        CASE WHEN mp.is_accepting_mentees = true THEN jsonb_build_object('field', 'capacity', 'label', 'Accepting new mentees') END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM mentor_profiles mp
    JOIN profiles p ON p.id = mp.user_id
    WHERE p.primary_role IN ('alumni', 'admin', 'platform_admin') AND p.mentor_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true
      AND (v_tenant_id IS NULL OR p.tenant_id = v_tenant_id)  -- P1-SEC: tenant isolation
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.is_accepting_mentees DESC NULLS LAST OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'user_id', r.user_id, 'full_name', r.full_name, 'avatar_url', r.avatar_url, 'headline', r.headline,
      'current_position', r.current_position, 'current_company', r.current_company, 'company_name', r.company_name,
      'industry', r.mentor_industry, 'department', r.mentor_department, 'location', r.location,
      'graduation_year', r.graduation_year, 'areas_of_expertise', to_jsonb(r.areas_of_expertise),
      'mentoring_statement', r.mentoring_statement, 'is_accepting_mentees', r.is_accepting_mentees,
      'max_mentees', r.max_mentees, 'mentoring_capacity_hours', r.mentoring_capacity_hours,
      'match_score', r.match_score, 'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;

-- 4. recommend_jobs_for_user: ap.role = 'alumni' -> ap.primary_role = 'alumni'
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
  v_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- P1-SEC: Get user's tenant_id for cross-tenant isolation
  SELECT p.department, p.industry, COALESCE(p.current_location, p.location), p.skills,
    CASE
      WHEN p.graduation_year IS NULL THEN NULL
      WHEN p.graduation_year >= extract(year from now()) - 1 THEN 'entry'
      WHEN p.graduation_year >= extract(year from now()) - 4 THEN 'mid'
      ELSE 'senior'
    END,
    p.tenant_id
  INTO v_department, v_industry, v_location, v_skills, v_experience_level, v_tenant_id
  FROM profiles p WHERE p.id = v_profile_id;

  IF v_industry IS NULL OR v_location IS NULL THEN
    SELECT
      CASE WHEN v_industry IS NULL AND array_length(rp.desired_industries, 1) > 0
           THEN array_to_string(rp.desired_industries, ',') END,
      CASE WHEN v_location IS NULL AND array_length(rp.preferred_locations, 1) > 0
           THEN array_to_string(rp.preferred_locations, ',') END
    INTO v_industry, v_location
    FROM resume_profiles rp WHERE rp.user_id = v_profile_id LIMIT 1;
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
      (SELECT count(*) FROM profiles ap
        WHERE ap.primary_role = 'alumni' AND ap.approval_status = 'approved'
          AND COALESCE(ap.is_deleted, false) = false
          AND j.company_name IS NOT NULL
          AND (lower(trim(ap.current_company)) = lower(trim(j.company_name))
               OR lower(trim(ap.company_name)) = lower(trim(j.company_name)))
      ) AS alumni_colleague_count,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL AND lower(trim(j.department)) = lower(trim(v_department)) THEN jsonb_build_object('field', 'department', 'label', 'Department match: ' || j.department) END,
        CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN jsonb_build_object('field', 'industry', 'label', 'Industry match: ' || j.industry) END,
        CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN jsonb_build_object('field', 'location', 'label', 'Location match: ' || j.location) END,
        CASE WHEN v_experience_level IS NOT NULL AND j.experience_level IS NOT NULL AND lower(trim(j.experience_level)) = lower(trim(v_experience_level)) THEN jsonb_build_object('field', 'experience', 'label', 'Experience level match') END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM jobs j
    WHERE j.is_active = true AND j.approval_status = 'approved' AND coalesce(lower(j.status), 'active') = 'active'
      AND (j.deadline IS NULL OR j.deadline >= now()) AND (j.application_deadline IS NULL OR j.application_deadline >= now())
      AND (v_tenant_id IS NULL OR j.tenant_id = v_tenant_id)  -- P1-SEC: tenant isolation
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

-- 5. get_alumni_at_company: p.role = 'alumni' -> p.primary_role = 'alumni'
CREATE OR REPLACE FUNCTION public.get_alumni_at_company(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 5)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_company text;
  v_department text;
  v_batch integer;
  v_result jsonb;
BEGIN
  IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get the current user's company
  SELECT COALESCE(p.current_company, p.company_name), p.department, p.graduation_year
  INTO v_company, v_department, v_batch
  FROM profiles p
  WHERE p.id = v_profile_id;

  IF v_company IS NULL OR trim(v_company) = '' THEN
    RETURN jsonb_build_object('items', '[]'::jsonb, 'total_count', 0, 'company', null);
  END IF;

  WITH alumni AS (
    SELECT
      p.id, p.full_name, p.headline, p.current_position, p.current_company,
      p.company_name, p.department, p.graduation_year, p.avatar_url,
      p.location, p.skills, p.linkedin_url,
      CASE
        WHEN p.department IS NOT NULL AND v_department IS NOT NULL
             AND lower(trim(p.department)) = lower(trim(v_department)) THEN 1
        ELSE 0
      END AS same_department,
      CASE
        WHEN p.graduation_year IS NOT NULL AND v_batch IS NOT NULL
             AND p.graduation_year = v_batch THEN 1
        ELSE 0
      END AS same_batch,
      (
        SELECT count(*) FROM connections c
        WHERE c.status = 'accepted'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_connected
    FROM profiles p
    WHERE p.id != v_profile_id
      AND p.primary_role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND (
        lower(trim(COALESCE(p.current_company, ''))) = lower(trim(v_company))
        OR lower(trim(COALESCE(p.company_name, ''))) = lower(trim(v_company))
      )
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', a.id, 'full_name', a.full_name, 'headline', a.headline,
      'current_position', a.current_position, 'company', COALESCE(a.current_company, a.company_name),
      'department', a.department, 'graduation_year', a.graduation_year,
      'avatar_url', a.avatar_url, 'location', a.location,
      'same_department', a.same_department, 'same_batch', a.same_batch,
      'is_connected', a.is_connected > 0
    ) ORDER BY (a.same_department + a.same_batch) DESC, a.full_name), '[]'::jsonb),
    'total_count', count(*),
    'company', v_company
  ) INTO v_result FROM alumni a;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0, 'company', v_company));
END;
$function$;
