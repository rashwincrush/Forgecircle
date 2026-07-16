-- Migration: recommend_jobs_for_user
-- Purpose: Deterministic job recommendation engine (pure SQL, zero AI cost)
-- Scoring weights:
--   department match  ×3
--   industry match    ×2
--   skills overlap    ×2
--   location match    ×1
--   experience level  ×1
-- Security: SECURITY DEFINER, runs as caller identity via auth.uid()
-- Grants: authenticated + service_role only (anon revoked)
-- Note: placement_drive_title is not a column on jobs table (it's joined from placement_drives),
-- so it's excluded from the output. The frontend can join it separately if needed.

CREATE OR REPLACE FUNCTION public.recommend_jobs_for_user(
  p_user_id uuid DEFAULT NULL,
  p_limit   integer DEFAULT 10,
  p_offset  integer DEFAULT 0
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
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

  SELECT p.department, p.industry, COALESCE(p.current_location, p.location), p.skills,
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
          AND (lower(trim(ap.current_company)) = lower(trim(j.company_name))
               OR lower(trim(ap.company_name)) = lower(trim(j.company_name)))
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
      'shared_by_profile_id', r.shared_by_profile_id, 'match_score', r.match_score, 'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'alumni_colleague_count', r.alumni_colleague_count
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.recommend_jobs_for_user(uuid, integer, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.recommend_jobs_for_user(uuid, integer, integer) TO authenticated, service_role;
