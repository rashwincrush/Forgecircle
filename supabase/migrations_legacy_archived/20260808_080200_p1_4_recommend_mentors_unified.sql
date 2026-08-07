-- P1-4 Layer 3/3: Unified mentor discovery — mentorship hub RPC
--
-- Rewrites recommend_mentors_for_user to use public.mentor_directory_unified
-- as its source of approved mentors with available capacity, so the mentorship
-- hub and the directory now discover the same mentor set.
--
-- Also adds `current_mentees_count` and `is_available_for_mentorship` to the
-- output so the FindMentorsPanel can stop relying on stale `mentors` table data.

CREATE OR REPLACE FUNCTION public.recommend_mentors_for_user(
  p_user_id uuid DEFAULT NULL::uuid,
  p_limit integer DEFAULT 10,
  p_offset integer DEFAULT 0
)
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
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  WITH base AS (
    SELECT *
    FROM public.mentor_directory_unified m
    WHERE v_tenant_id IS NULL OR m.tenant_id = v_tenant_id
  ),
  scored AS (
    SELECT
      b.user_id,
      b.full_name,
      b.avatar_url,
      b.headline,
      b.current_position,
      b.current_company,
      b.company_name,
      b.industry AS mentor_industry,
      b.department AS mentor_department,
      b.location,
      b.graduation_year,
      b.areas_of_expertise,
      b.mentoring_statement,
      b.is_accepting_mentees,
      b.max_mentees,
      b.current_mentees_count,
      b.mentoring_capacity_hours,
      b.has_available_capacity,
      (
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND b.areas_of_expertise IS NOT NULL AND array_length(b.areas_of_expertise, 1) > 0
             THEN least(3, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) AS user_skill INTERSECT SELECT unnest(b.areas_of_expertise) AS mentor_expertise) overlap)) ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND b.industry IS NOT NULL AND lower(trim(b.industry)) = lower(trim(v_industry)) THEN 2
               WHEN v_industry IS NOT NULL AND b.industry IS NOT NULL AND (lower(trim(b.industry)) ILIKE '%' || lower(trim(v_industry)) || '%' OR lower(trim(v_industry)) ILIKE '%' || lower(trim(b.industry)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_department IS NOT NULL AND b.department IS NOT NULL AND lower(trim(b.department)) = lower(trim(v_department)) THEN 1 ELSE 0 END
        + CASE WHEN b.is_accepting_mentees = true THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND b.areas_of_expertise IS NOT NULL AND array_length(b.areas_of_expertise, 1) > 0
             AND (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) INTERSECT SELECT unnest(b.areas_of_expertise)) overlap) > 0
             THEN jsonb_build_object('field', 'expertise', 'label', 'Expertise match') END,
        CASE WHEN v_industry IS NOT NULL AND b.industry IS NOT NULL AND lower(trim(b.industry)) = lower(trim(v_industry))
             THEN jsonb_build_object('field', 'industry', 'label', 'Industry match: ' || b.industry) END,
        CASE WHEN v_department IS NOT NULL AND b.department IS NOT NULL AND lower(trim(b.department)) = lower(trim(v_department))
             THEN jsonb_build_object('field', 'department', 'label', 'Department match: ' || b.department) END,
        CASE WHEN b.is_accepting_mentees = true THEN jsonb_build_object('field', 'capacity', 'label', 'Accepting new mentees') END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM base b
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count
    FROM scored s
    WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.is_accepting_mentees DESC NULLS LAST
    OFFSET v_offset LIMIT v_limit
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
      'is_available_for_mentorship', r.has_available_capacity,
      'max_mentees', r.max_mentees,
      'current_mentees_count', r.current_mentees_count,
      'mentoring_capacity_hours', r.mentoring_capacity_hours,
      'match_score', r.match_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;
