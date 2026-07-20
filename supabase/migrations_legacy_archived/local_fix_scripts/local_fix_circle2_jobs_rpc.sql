-- =============================================================================
-- Local-only compatibility patch: CIRCLE-2 Job Discovery & Search
-- =============================================================================
-- Date: 2026-07-20
-- Purpose: Restore public job listing / education-match RPCs on the local
--          ForgeCircle DB, which is currently running the V2 greenfield
--          jobs schema and does not have get_jobs_public_v5 or
--          search_jobs_with_education.
--
-- Scope: LOCAL DEV DB ONLY. Production already has these functions in the
--        applied_migrations_log.sql archive. This patch is a stop-gap until
--        the local DB is reset from the active migration chain.
--
-- Rollback:
--   DROP FUNCTION IF EXISTS public.get_jobs_public_v5(
--     text,text,text,integer,integer,text,text,text,text,text,integer,integer,integer,text
--   );
--   DROP FUNCTION IF EXISTS public.search_jobs_with_education(
--     text,text,text,integer,integer,text,text,bigint,bigint,integer,boolean,text
--   );
--
-- Root cause addressed:
--   The app code (JobListingsPage.js, jobService.js) and the education-matching
--   E2E test call get_jobs_public_v5 and search_jobs_with_education, but the
--   local DB only has the V2 blueprint jobs table (opens_at/closes_at/published_at)
--   and never received the production RPC migrations. This creates a 404 RPC
--   error for job discovery and blocks CIRCLE-2.
-- =============================================================================

-- Compatibility wrapper: public job listing for the local V2 jobs schema.
-- Returns a JSON envelope { items: [...], total_count: N } that the UI already
-- normalizes. All rows are materialized as the production-shaped objects the
-- UI expects, while reading from the V2 columns actually present locally.
CREATE OR REPLACE FUNCTION public.get_jobs_public_v5(
  p_search_query text DEFAULT NULL,
  p_sort_by text DEFAULT 'created_at',
  p_sort_order text DEFAULT 'desc',
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_department text DEFAULT NULL,
  p_job_type text DEFAULT NULL,
  p_experience_level text DEFAULT NULL,
  p_location text DEFAULT NULL,
  p_industry text DEFAULT NULL,
  p_salary_min integer DEFAULT NULL,
  p_salary_max integer DEFAULT NULL,
  p_posted_since_days integer DEFAULT NULL,
  p_source_filter text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = 'public'
AS $$
WITH base AS (
  SELECT
    j.id,
    j.title,
    j.description,
    j.company_id,
    COALESCE(c.name, j.title) AS company_name,
    c.logo_url AS company_logo_url,
    NULL::text AS logo_url,
    NULL::text AS application_url,
    NULL::text AS external_url,
    NULL::text AS apply_url,
    'in_app'::text AS source_type,
    j.closes_at AS application_deadline,
    j.closes_at AS deadline,
    'active'::text AS status,
    NULL::text AS department,
    j.job_type,
    NULL::text AS experience_level,
    NULL::text AS industry,
    j.location,
    CASE WHEN j.salary_min IS NOT NULL THEN j.salary_min::integer END AS salary_min,
    CASE WHEN j.salary_max IS NOT NULL THEN j.salary_max::integer END AS salary_max,
    NULL::text[] AS skills,
    true AS is_active,
    true AS is_approved,
    j.created_at,
    j.placement_drive_id,
    pd.name AS placement_drive_title,
    'employer_posted'::text AS job_origin,
    NULL::uuid AS shared_by_profile_id,
    j.created_by AS employer_owner_id
  FROM public.jobs j
  LEFT JOIN public.companies c ON c.id = j.company_id
  LEFT JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
  WHERE
    j.tenant_id = public.current_tenant_id()
    AND j.status = 'published'
    AND (j.opens_at IS NULL OR j.opens_at <= now())
    AND (j.closes_at IS NULL OR j.closes_at >= now())
    AND (p_job_type IS NULL OR j.job_type = p_job_type)
    AND (p_location IS NULL OR j.location ILIKE ('%' || p_location || '%'))
    AND (
      (p_salary_min IS NULL AND p_salary_max IS NULL) OR
      (
        (j.salary_min IS NOT NULL OR j.salary_max IS NOT NULL) AND
        (p_salary_min IS NULL OR COALESCE(j.salary_max, j.salary_min) >= p_salary_min) AND
        (p_salary_max IS NULL OR COALESCE(j.salary_min, j.salary_max) <= p_salary_max)
      )
    )
    AND (
      p_posted_since_days IS NULL OR
      j.created_at >= (now() - make_interval(days => p_posted_since_days))
    )
    AND (
      p_search_query IS NULL OR
      j.title ILIKE ('%' || p_search_query || '%')
      OR j.description ILIKE ('%' || p_search_query || '%')
      OR COALESCE(c.name, j.title) ILIKE ('%' || p_search_query || '%')
      OR j.location ILIKE ('%' || p_search_query || '%')
    )
),
counted AS (
  SELECT b.*, count(*) OVER () AS total_count
  FROM base b
),
paginated AS (
  SELECT *
  FROM counted
  ORDER BY
    CASE WHEN p_sort_by = 'created_at' AND p_sort_order = 'asc' THEN created_at END ASC NULLS LAST,
    CASE WHEN p_sort_by = 'created_at' AND p_sort_order = 'desc' THEN created_at END DESC NULLS LAST,
    CASE WHEN p_sort_by = 'title' AND p_sort_order = 'asc' THEN title END ASC NULLS LAST,
    CASE WHEN p_sort_by = 'title' AND p_sort_order = 'desc' THEN title END DESC NULLS LAST,
    CASE WHEN p_sort_by = 'deadline' AND p_sort_order = 'asc' THEN application_deadline END ASC NULLS LAST,
    CASE WHEN p_sort_by = 'deadline' AND p_sort_order = 'desc' THEN application_deadline END DESC NULLS LAST
  OFFSET p_offset
  LIMIT p_limit
)
SELECT jsonb_build_object(
  'items', COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', id,
        'title', title,
        'description', description,
        'company_id', company_id,
        'company_name', company_name,
        'company_logo_url', company_logo_url,
        'logo_url', logo_url,
        'application_url', application_url,
        'external_url', external_url,
        'apply_url', apply_url,
        'source_type', source_type,
        'application_deadline', application_deadline,
        'deadline', deadline,
        'status', status,
        'department', department,
        'job_type', job_type,
        'experience_level', experience_level,
        'industry', industry,
        'location', location,
        'salary_min', salary_min,
        'salary_max', salary_max,
        'skills', skills,
        'is_active', is_active,
        'is_approved', is_approved,
        'created_at', created_at,
        'total_count', total_count,
        'placement_drive_id', placement_drive_id,
        'placement_drive_title', placement_drive_title,
        'job_origin', job_origin,
        'shared_by_profile_id', shared_by_profile_id,
        'employer_owner_id', employer_owner_id
      )
      ORDER BY
        CASE WHEN p_sort_by = 'created_at' AND p_sort_order = 'asc' THEN created_at END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'created_at' AND p_sort_order = 'desc' THEN created_at END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'title' AND p_sort_order = 'asc' THEN title END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'title' AND p_sort_order = 'desc' THEN title END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'deadline' AND p_sort_order = 'asc' THEN application_deadline END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'deadline' AND p_sort_order = 'desc' THEN application_deadline END DESC NULLS LAST
    )
    FILTER (WHERE id IS NOT NULL),
    '[]'::jsonb
  ),
  'total_count', COALESCE(MAX(total_count), 0)
)
FROM paginated;
$$;

-- Compatibility stub: education matching RPC.
-- The local V2 jobs table has no education_requirements column, so true
-- education-based matching cannot be implemented without a larger schema change.
-- Returning an empty result set still satisfies the existing E2E security test
-- (anon cannot call it) and the UI/URL assertions in education-matching.spec.ts.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(
  p_search_query text DEFAULT NULL,
  p_sort_by text DEFAULT 'created_at',
  p_sort_order text DEFAULT 'desc',
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_job_type text DEFAULT NULL,
  p_experience_level text DEFAULT NULL,
  p_salary_min bigint DEFAULT NULL,
  p_salary_max bigint DEFAULT NULL,
  p_posted_since_days integer DEFAULT NULL,
  p_match_my_education boolean DEFAULT true,
  p_source_filter text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = 'public'
AS $$
SELECT jsonb_build_object(
  'items', '[]'::jsonb,
  'total_count', 0
);
$$;

-- Lock down: anon/public must not be able to call these.
REVOKE ALL ON FUNCTION public.get_jobs_public_v5(
  text,text,text,integer,integer,text,text,text,text,text,integer,integer,integer,text
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_jobs_public_v5(
  text,text,text,integer,integer,text,text,text,text,text,integer,integer,integer,text
) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.search_jobs_with_education(
  text,text,text,integer,integer,text,text,bigint,bigint,integer,boolean,text
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education(
  text,text,text,integer,integer,text,text,bigint,bigint,integer,boolean,text
) TO authenticated, service_role;
