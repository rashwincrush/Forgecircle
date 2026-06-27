-- Rollback for search_jobs_with_education overload cleanup
-- Reverses: supabase/migrations/20260627_020000_cleanup_search_jobs_with_education_overloads.sql
--
-- Note: This recreates the three legacy overloads exactly as they existed in the
-- baseline schema (supabase/migrations/20241207_000000_baseline_schema.sql).
-- It does NOT touch the active boundary-aware overload.
-- If the exact prior definitions are no longer valid due to later schema changes,
-- a full restore from a pre-cleanup backup or migration repair may be required.

-- Create the jsonb overload first because the zero-arg wrapper depends on it.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(p_filters jsonb DEFAULT '{}'::jsonb)
  RETURNS jsonb
  LANGUAGE plpgsql SECURITY DEFINER
  SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_match_my_education boolean := COALESCE((p_filters->>'match_my_education')::boolean, false);
  v_tokens text[] := '{}';
  v_result jsonb;
BEGIN
  IF v_match_my_education AND v_profile_id IS NOT NULL THEN
    SELECT ARRAY(
             SELECT DISTINCT lower(trim(concat_ws(' ', pd.degree_code, pd.program_name)))
             FROM public.profile_degrees pd
             WHERE pd.profile_id = v_profile_id
               AND nullif(trim(concat_ws(' ', pd.degree_code, pd.program_name)), '') IS NOT NULL
           )
      INTO v_tokens;

    IF v_tokens IS NULL OR array_length(v_tokens, 1) IS NULL THEN
      SELECT ARRAY_REMOVE(ARRAY[
               lower(nullif(trim(p.degree), '')),
               lower(nullif(trim(p.degree_program), '')),
               lower(nullif(trim(p.major), '')),
               lower(nullif(trim(p.major_specialization), '')),
               lower(nullif(trim(p.department), '')),
               lower(nullif(trim(p.degree_code), ''))
             ], NULL)
        INTO v_tokens
        FROM public.profiles p
        WHERE p.id = v_profile_id;
    END IF;
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', j.id,
      'title', j.title,
      'company_name', j.company_name,
      'location', j.location,
      'job_type', j.job_type,
      'description', j.description,
      'salary_range', j.salary_range,
      'requirements', j.requirements,
      'education_requirements', j.education_requirements,
      'contact_name', CASE WHEN j.approval_status = 'approved' THEN j.contact_name END,
      'contact_email', CASE WHEN j.approval_status = 'approved' THEN j.contact_email END,
      'contact_phone', CASE WHEN j.approval_status = 'approved' THEN j.contact_phone END,
      'application_url', j.application_url,
      'created_at', j.created_at,
      'is_approved', j.is_approved,
      'approval_status', j.approval_status
    ) ORDER BY j.created_at DESC
  ), '[]'::jsonb)
  INTO v_result
  FROM public.jobs j
  WHERE j.approval_status = 'approved'
    AND COALESCE(j.is_active, true) = true
    AND (
      NOT v_match_my_education
      OR (array_length(v_tokens, 1) IS NOT NULL AND EXISTS (
          SELECT 1
          FROM unnest(v_tokens) t
          WHERE lower(COALESCE(j.requirements, '')) LIKE '%' || t || '%'
      ))
    );

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.search_jobs_with_education(p_filters jsonb) OWNER TO postgres;

-- Zero-arg wrapper that delegates to the jsonb overload above.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education()
  RETURNS jsonb
  LANGUAGE sql SECURITY DEFINER
  SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.search_jobs_with_education('{}'::jsonb);
$$;

ALTER FUNCTION public.search_jobs_with_education() OWNER TO postgres;

-- Legacy setof-jobs overload.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(p_match_education boolean DEFAULT false, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0)
  RETURNS SETOF public.jobs
  LANGUAGE sql STABLE
  SET search_path = 'public', 'pg_temp'
AS $$
WITH user_terms AS (
  SELECT DISTINCT lower(trim(term)) AS term
  FROM public.profile_degrees pd
  CROSS JOIN LATERAL (VALUES (pd.degree_code), (pd.program_name)) v(term)
  WHERE pd.profile_id = auth.uid()
    AND term IS NOT NULL
    AND trim(term) <> ''
),
filtered_jobs AS (
  SELECT j.*
  FROM public.jobs j
  WHERE j.is_active = true
    AND j.is_approved = true
    AND (
      p_match_education IS FALSE
      OR EXISTS (
        SELECT 1
        FROM user_terms ut
        WHERE j.requirements IS NOT NULL
          AND lower(j.requirements) LIKE ('%' || ut.term || '%')
      )
    )
)
SELECT * FROM filtered_jobs
ORDER BY created_at DESC
LIMIT p_limit OFFSET p_offset;
$$;

ALTER FUNCTION public.search_jobs_with_education(p_match_education boolean, p_limit integer, p_offset integer) OWNER TO postgres;

-- Restore baseline grants for the recreated legacy overloads.
GRANT ALL ON FUNCTION public.search_jobs_with_education() TO anon;
GRANT ALL ON FUNCTION public.search_jobs_with_education() TO authenticated;
GRANT ALL ON FUNCTION public.search_jobs_with_education() TO service_role;

GRANT ALL ON FUNCTION public.search_jobs_with_education(jsonb) TO anon;
GRANT ALL ON FUNCTION public.search_jobs_with_education(jsonb) TO authenticated;
GRANT ALL ON FUNCTION public.search_jobs_with_education(jsonb) TO service_role;

GRANT ALL ON FUNCTION public.search_jobs_with_education(boolean, integer, integer) TO anon;
GRANT ALL ON FUNCTION public.search_jobs_with_education(boolean, integer, integer) TO authenticated;
GRANT ALL ON FUNCTION public.search_jobs_with_education(boolean, integer, integer) TO service_role;
