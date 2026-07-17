-- ============================================================
-- Wave 4 SQL Migrations: M1, M2, H6, G4
-- Features 17-20 of the SQL Features Playbook
-- ============================================================

-- ============================================================
-- M1: NIRF Placement Report
-- Returns data formatted for NIRF accreditation reporting
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_nirf_placement_report(
  p_academic_year text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH nirf_data AS (
    SELECT
      p.department,
      p.graduation_year,
      count(*) AS total_students_graduated,
      count(*) FILTER (
        WHERE EXISTS (
          SELECT 1 FROM public.job_applications ja
          WHERE ja.applicant_id = p.id
            AND ja.placement_stage = 'hired'
        )
      ) AS total_placed,
      count(*) FILTER (
        WHERE p.current_company IS NOT NULL AND p.current_company != ''
      ) AS total_employed,
      count(*) FILTER (
        WHERE EXISTS (
          SELECT 1 FROM public.job_applications ja
          WHERE ja.applicant_id = p.id
            AND ja.placement_stage = 'offer'
        )
      ) AS total_offered,
      -- Median salary (approximate using avg as proxy)
      COALESCE(
        (SELECT avg((ja.offer_letter_url IS NOT NULL)::int * COALESCE(j.salary_max, j.salary_min, 0))
         FROM public.job_applications ja
         JOIN public.jobs j ON j.id = ja.job_id
         WHERE ja.applicant_id = p.id AND ja.placement_stage IN ('offer', 'hired')
         HAVING count(*) > 0),
        0
      ) AS avg_salary_offered,
      -- Higher studies
      count(*) FILTER (
        WHERE p.headline ILIKE '%master%' OR p.headline ILIKE '%phd%'
              OR p.headline ILIKE '%higher studies%' OR p.headline ILIKE '%research%'
      ) AS higher_studies_count
    FROM public.profiles p
    WHERE p.role IN ('alumni', 'student')
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
    GROUP BY p.department, p.graduation_year
  )
  SELECT jsonb_build_object(
    'report_year', COALESCE(p_academic_year, extract(year from now())::text),
    'departments', COALESCE(jsonb_agg(jsonb_build_object(
      'department', n.department,
      'graduation_year', n.graduation_year,
      'total_graduated', n.total_students_graduated,
      'total_placed', n.total_placed,
      'total_offered', n.total_offered,
      'total_employed', n.total_employed,
      'placement_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.total_placed::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'employment_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.total_employed::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'higher_studies_count', n.higher_studies_count,
      'higher_studies_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.higher_studies_count::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'avg_salary_offered', round(n.avg_salary_offered, 2)
    ) ORDER BY n.graduation_year DESC, n.department), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_graduated', sum(n.total_students_graduated),
      'total_placed', sum(n.total_placed),
      'total_offered', sum(n.total_offered),
      'total_employed', sum(n.total_employed),
      'total_higher_studies', sum(n.higher_studies_count),
      'overall_placement_pct', CASE WHEN sum(n.total_students_graduated) > 0
        THEN round((sum(n.total_placed)::numeric / sum(n.total_students_graduated)) * 100, 2) ELSE 0 END,
      'overall_employment_pct', CASE WHEN sum(n.total_students_graduated) > 0
        THEN round((sum(n.total_employed)::numeric / sum(n.total_students_graduated)) * 100, 2) ELSE 0 END
    )
  ) INTO v_result FROM nirf_data n;

  RETURN COALESCE(v_result, jsonb_build_object('departments', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$$;

REVOKE ALL ON FUNCTION public.get_nirf_placement_report(text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_nirf_placement_report(text) TO authenticated, service_role;

-- ============================================================
-- M2: NAAC Alumni Outcome Report
-- Returns data formatted for NAAC accreditation reporting
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_naac_alumni_outcome_report(
  p_academic_year text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH naac_data AS (
    SELECT
      p.graduation_year,
      count(*) AS total_alumni,
      count(*) FILTER (WHERE p.current_company IS NOT NULL AND p.current_company != '') AS employed,
      count(*) FILTER (WHERE p.linkedin_url IS NOT NULL AND p.linkedin_url != '') AS linkedin_connected,
      count(*) FILTER (WHERE p.avatar_url IS NOT NULL AND p.avatar_url != '') AS profile_with_photo,
      count(*) FILTER (WHERE p.headline IS NOT NULL AND p.headline != '') AS profile_with_headline,
      count(*) FILTER (WHERE p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array' AND jsonb_array_length(p.skills) > 0) AS profile_with_skills,
      -- Mentorship engagement
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentor_id = p.id
      )) AS alumni_as_mentors,
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentee_id = p.id
      )) AS alumni_as_mentees,
      -- Event participation
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.event_registrations er
        WHERE er.user_id = p.id
      )) AS event_participants,
      -- Job contributions
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.jobs j
        WHERE j.shared_by_profile_id = p.id
      )) AS job_contributors,
      -- Industry diversity
      count(DISTINCT p.industry) FILTER (WHERE p.industry IS NOT NULL) AS unique_industries,
      -- Geographic diversity
      count(DISTINCT p.location) FILTER (WHERE p.location IS NOT NULL) AS unique_locations
    FROM public.profiles p
    WHERE p.role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
    GROUP BY p.graduation_year
  )
  SELECT jsonb_build_object(
    'report_year', COALESCE(p_academic_year, extract(year from now())::text),
    'cohorts', COALESCE(jsonb_agg(jsonb_build_object(
      'graduation_year', n.graduation_year,
      'total_alumni', n.total_alumni,
      'employed', n.employed,
      'employment_rate', CASE WHEN n.total_alumni > 0
        THEN round((n.employed::numeric / n.total_alumni) * 100, 2) ELSE 0 END,
      'linkedin_connected', n.linkedin_connected,
      'linkedin_rate', CASE WHEN n.total_alumni > 0
        THEN round((n.linkedin_connected::numeric / n.total_alumni) * 100, 2) ELSE 0 END,
      'profile_completeness', CASE WHEN n.total_alumni > 0
        THEN round(((n.profile_with_photo + n.profile_with_headline + n.profile_with_skills)::numeric / (n.total_alumni * 3)) * 100, 2) ELSE 0 END,
      'alumni_as_mentors', n.alumni_as_mentors,
      'alumni_as_mentees', n.alumni_as_mentees,
      'event_participants', n.event_participants,
      'job_contributors', n.job_contributors,
      'unique_industries', n.unique_industries,
      'unique_locations', n.unique_locations,
      'engagement_score', CASE WHEN n.total_alumni > 0
        THEN round(((n.employed + n.linkedin_connected + n.alumni_as_mentors * 2 + n.event_participants + n.job_contributors * 2)::numeric / n.total_alumni) * 10, 1) ELSE 0 END
    ) ORDER BY n.graduation_year DESC), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_alumni', sum(n.total_alumni),
      'total_employed', sum(n.employed),
      'total_linkedin', sum(n.linkedin_connected),
      'total_mentors', sum(n.alumni_as_mentors),
      'total_event_participants', sum(n.event_participants),
      'total_job_contributors', sum(n.job_contributors),
      'overall_employment_rate', CASE WHEN sum(n.total_alumni) > 0
        THEN round((sum(n.employed)::numeric / sum(n.total_alumni)) * 100, 2) ELSE 0 END,
      'overall_linkedin_rate', CASE WHEN sum(n.total_alumni) > 0
        THEN round((sum(n.linkedin_connected)::numeric / sum(n.total_alumni)) * 100, 2) ELSE 0 END
    )
  ) INTO v_result FROM naac_data n;

  RETURN COALESCE(v_result, jsonb_build_object('cohorts', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$$;

REVOKE ALL ON FUNCTION public.get_naac_alumni_outcome_report(text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_naac_alumni_outcome_report(text) TO authenticated, service_role;

-- ============================================================
-- H6: Mentorship Effectiveness Report
-- Returns mentorship program effectiveness metrics
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_mentorship_effectiveness_report(
  p_academic_year text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH mentorship_stats AS (
    SELECT
      mr.mentor_id,
      p.full_name AS mentor_name,
      p.department AS mentor_department,
      p.graduation_year AS mentor_batch,
      p.current_company AS mentor_company,
      p.headline AS mentor_headline,
      count(*) AS total_mentees,
      count(*) FILTER (WHERE mr.status = 'active') AS active_mentees,
      count(*) FILTER (WHERE mr.status = 'completed') AS completed_mentees,
      count(*) FILTER (WHERE mr.status = 'cancelled') AS cancelled_mentees,
      -- Average relationship duration (for completed)
      COALESCE(
        avg(EXTRACT(EPOCH FROM (mr.updated_at - mr.created_at)) / 86400)
          FILTER (WHERE mr.status = 'completed'),
        0
      ) AS avg_duration_days,
      -- Mentee outcomes (how many mentees got placed)
      count(*) FILTER (
        WHERE mr.status IN ('active', 'completed')
          AND EXISTS (
            SELECT 1 FROM public.job_applications ja
            WHERE ja.applicant_id = mr.mentee_id
              AND ja.placement_stage = 'hired'
          )
      ) AS mentees_placed
    FROM public.mentorship_relationships mr
    JOIN public.profiles p ON p.id = mr.mentor_id
    WHERE p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
    GROUP BY mr.mentor_id, p.full_name, p.department, p.graduation_year, p.current_company, p.headline
  ),
  -- Overall program stats
  program_stats AS (
    SELECT
      count(DISTINCT mentor_id) AS total_mentors,
      sum(total_mentees) AS total_mentees,
      sum(active_mentees) AS total_active,
      sum(completed_mentees) AS total_completed,
      sum(cancelled_mentees) AS total_cancelled,
      sum(mentees_placed) AS total_placed,
      round(avg(avg_duration_days), 1) AS avg_program_duration
    FROM mentorship_stats
  )
  SELECT jsonb_build_object(
    'mentors', COALESCE(jsonb_agg(jsonb_build_object(
      'mentor_id', m.mentor_id,
      'mentor_name', m.mentor_name,
      'mentor_department', m.mentor_department,
      'mentor_batch', m.mentor_batch,
      'mentor_company', m.mentor_company,
      'mentor_headline', m.mentor_headline,
      'total_mentees', m.total_mentees,
      'active_mentees', m.active_mentees,
      'completed_mentees', m.completed_mentees,
      'cancelled_mentees', m.cancelled_mentees,
      'avg_duration_days', round(m.avg_duration_days, 1),
      'mentees_placed', m.mentees_placed,
      'effectiveness_score', CASE WHEN m.total_mentees > 0
        THEN round(((m.completed_mentees * 3 + m.mentees_placed * 5 + m.active_mentees * 2)::numeric / m.total_mentees) * 10, 1) ELSE 0 END,
      'placement_rate', CASE WHEN m.total_mentees > 0
        THEN round((m.mentees_placed::numeric / m.total_mentees) * 100, 1) ELSE 0 END,
      'completion_rate', CASE WHEN m.total_mentees > 0
        THEN round((m.completed_mentees::numeric / m.total_mentees) * 100, 1) ELSE 0 END
    ) ORDER BY (m.completed_mentees + m.mentees_placed) DESC NULLS LAST
    LIMIT 50), '[]'::jsonb),
    'program_summary', jsonb_build_object(
      'total_mentors', ps.total_mentors,
      'total_mentees', ps.total_mentees,
      'active_relationships', ps.total_active,
      'completed_relationships', ps.total_completed,
      'cancelled_relationships', ps.total_cancelled,
      'mentees_placed', ps.total_placed,
      'avg_duration_days', ps.avg_program_duration,
      'overall_completion_rate', CASE WHEN ps.total_mentees > 0
        THEN round((ps.total_completed::numeric / ps.total_mentees) * 100, 1) ELSE 0 END,
      'overall_placement_rate', CASE WHEN ps.total_mentees > 0
        THEN round((ps.total_placed::numeric / ps.total_mentees) * 100, 1) ELSE 0 END,
      'overall_effectiveness', CASE WHEN ps.total_mentees > 0
        THEN round(((ps.total_completed * 3 + ps.total_placed * 5 + ps.total_active * 2)::numeric / ps.total_mentees) * 10, 1) ELSE 0 END
    )
  ) INTO v_result
  FROM mentorship_stats m, program_stats ps;

  RETURN COALESCE(v_result, jsonb_build_object('mentors', '[]'::jsonb, 'program_summary', jsonb_build_object()));
END;
$$;

REVOKE ALL ON FUNCTION public.get_mentorship_effectiveness_report(text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_mentorship_effectiveness_report(text) TO authenticated, service_role;

-- ============================================================
-- G4: Placement Outcome Prediction
-- Statistical estimate of placement likelihood based on
-- profile attributes and historical placement data
-- ============================================================
CREATE OR REPLACE FUNCTION public.predict_placement_outcome(
  p_user_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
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
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get profile data
  SELECT p.* INTO v_profile
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Profile not found');
  END IF;

  -- Get CGPA from student placement profile
  SELECT spp.cgpa INTO v_cgpa
  FROM public.student_placement_profiles spp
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
  SELECT (public.calculate_profile_completeness_score(v_profile_id)->>'score')::integer
  INTO v_profile_completeness;

  -- Historical placement rate for this department
  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.applicant_id = p.id AND ja.placement_stage = 'hired'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_dept_placement_rate
  FROM public.profiles p
  WHERE p.department = v_department
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false;

  -- Historical placement rate for this cohort
  SELECT CASE WHEN count(*) > 0
    THEN (count(*) FILTER (WHERE EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.applicant_id = p.id AND ja.placement_stage = 'hired'
    ))::numeric / count(*)) * 100
    ELSE 0 END
  INTO v_historical_cohort_placement_rate
  FROM public.profiles p
  WHERE p.graduation_year = v_graduation_year
    AND p.role = 'alumni'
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
      'value', COALESCE(v_cgpa, 'Not set')::text,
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
$$;

REVOKE ALL ON FUNCTION public.predict_placement_outcome(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.predict_placement_outcome(uuid) TO authenticated, service_role;

COMMENT ON FUNCTION public.get_nirf_placement_report(text) IS
  'Feature M1: Returns NIRF placement report data by department with placement percentages, employment rates, and higher studies counts.';
COMMENT ON FUNCTION public.get_naac_alumni_outcome_report(text) IS
  'Feature M2: Returns NAAC alumni outcome report with employment rates, LinkedIn connectivity, mentorship engagement, and profile completeness.';
COMMENT ON FUNCTION public.get_mentorship_effectiveness_report(text) IS
  'Feature H6: Returns mentorship program effectiveness metrics including completion rates, placement rates, and per-mentor effectiveness scores.';
COMMENT ON FUNCTION public.predict_placement_outcome(uuid) IS
  'Feature G4: Statistical estimate of placement likelihood based on CGPA, skills, profile completeness, resume, LinkedIn, and historical placement rates.';
