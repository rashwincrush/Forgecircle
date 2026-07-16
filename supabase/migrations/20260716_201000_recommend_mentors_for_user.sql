-- Migration: recommend_mentors_for_user
-- Purpose: Deterministic mentor recommendation engine (pure SQL, zero AI cost)
-- Scoring weights:
--   expertise overlap    ×3
--   industry match       ×2
--   department match     ×1
--   capacity score       ×1 (bonus for accepting mentees with capacity)
-- Security: SECURITY DEFINER, runs as caller identity via auth.uid()
-- Grants: authenticated + service_role only (anon revoked)

CREATE OR REPLACE FUNCTION public.recommend_mentors_for_user(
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
  v_skills jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Load user profile attributes for scoring
  SELECT p.department, p.industry, p.skills
  INTO v_department, v_industry, v_skills
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  WITH scored AS (
    SELECT
      mp.user_id,
      p.full_name,
      p.avatar_url,
      p.headline,
      p.current_position,
      p.current_company,
      p.company_name,
      p.industry AS mentor_industry,
      p.department AS mentor_department,
      p.location,
      p.graduation_year,
      mp.areas_of_expertise,
      mp.mentoring_statement,
      mp.is_accepting_mentees,
      mp.max_mentees,
      mp.mentoring_capacity_hours,
      (
        -- Expertise overlap ×3 (user skills vs mentor areas_of_expertise)
        CASE
          WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
               AND mp.areas_of_expertise IS NOT NULL AND array_length(mp.areas_of_expertise, 1) > 0
          THEN least(3, (
            SELECT count(*) FROM (
              SELECT jsonb_array_elements_text(v_skills) AS user_skill
              INTERSECT
              SELECT unnest(mp.areas_of_expertise) AS mentor_expertise
            ) overlap
          ))
          ELSE 0
        END
        +
        -- Industry match ×2
        CASE
          WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL
               AND lower(trim(p.industry)) = lower(trim(v_industry))
          THEN 2
          WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL
               AND (lower(trim(p.industry)) ILIKE '%' || lower(trim(v_industry)) || '%'
                 OR lower(trim(v_industry)) ILIKE '%' || lower(trim(p.industry)) || '%')
          THEN 1
          ELSE 0
        END
        +
        -- Department match ×1
        CASE
          WHEN v_department IS NOT NULL AND p.department IS NOT NULL
               AND lower(trim(p.department)) = lower(trim(v_department))
          THEN 1
          ELSE 0
        END
        +
        -- Capacity score ×1 (bonus if accepting mentees)
        CASE
          WHEN mp.is_accepting_mentees = true THEN 1
          ELSE 0
        END
      ) AS match_score,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(
        jsonb_build_array(
          CASE
            WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                 AND mp.areas_of_expertise IS NOT NULL AND array_length(mp.areas_of_expertise, 1) > 0
                 AND (
                   SELECT count(*) FROM (
                     SELECT jsonb_array_elements_text(v_skills) AS user_skill
                     INTERSECT
                     SELECT unnest(mp.areas_of_expertise) AS mentor_expertise
                   ) overlap
                 ) > 0
            THEN jsonb_build_object('field', 'expertise', 'label', 'Expertise match')
          END,
          CASE
            WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL
                 AND lower(trim(p.industry)) = lower(trim(v_industry))
            THEN jsonb_build_object('field', 'industry', 'label', 'Industry match: ' || p.industry)
          END,
          CASE
            WHEN v_department IS NOT NULL AND p.department IS NOT NULL
                 AND lower(trim(p.department)) = lower(trim(v_department))
            THEN jsonb_build_object('field', 'department', 'label', 'Department match: ' || p.department)
          END,
          CASE
            WHEN mp.is_accepting_mentees = true
            THEN jsonb_build_object('field', 'capacity', 'label', 'Accepting new mentees')
          END
        )
      ) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.mentor_profiles mp
    JOIN public.profiles p ON p.id = mp.user_id
    WHERE p.role IN ('alumni', 'admin', 'super_admin')
      AND p.mentor_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND COALESCE(p.is_active, true) = true
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count
    FROM scored s
    WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.is_accepting_mentees DESC NULLS LAST
    OFFSET v_offset
    LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'user_id', r.user_id,
      'full_name', r.full_name,
      'avatar_url', r.avatar_url,
      'headline', r.headline,
      'current_position', r.current_position,
      'current_company', r.current_company,
      'company_name', r.company_name,
      'industry', r.mentor_industry,
      'department', r.mentor_department,
      'location', r.location,
      'graduation_year', r.graduation_year,
      'areas_of_expertise', to_jsonb(r.areas_of_expertise),
      'mentoring_statement', r.mentoring_statement,
      'is_accepting_mentees', r.is_accepting_mentees,
      'max_mentees', r.max_mentees,
      'mentoring_capacity_hours', r.mentoring_capacity_hours,
      'match_score', r.match_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  )
  INTO v_result
  FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.recommend_mentors_for_user(uuid, integer, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.recommend_mentors_for_user(uuid, integer, integer) TO authenticated, service_role;
