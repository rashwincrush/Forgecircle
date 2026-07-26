-- 021n_get_jobs_public_v5.sql
-- Forge-schema version of get_jobs_public_v5.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.get_jobs_public_v5(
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
  p_posted_since_days integer DEFAULT NULL
)
RETURNS TABLE(
  id uuid, title text, description text, company_id uuid, company_name text,
  company_logo_url text, logo_url text, application_url text, external_url text,
  apply_url text, source_type text, application_deadline timestamptz,
  deadline timestamptz, status text, department text, job_type text,
  experience_level text, industry text, location text, salary_min numeric,
  salary_max numeric, skills text[], is_active boolean, is_approved boolean,
  created_at timestamptz, total_count bigint, placement_drive_id uuid,
  placement_drive_title text
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  WITH base AS (
    SELECT
      j.id,
      j.title,
      j.description,
      j.company_id,
      c.name AS company_name,
      c.logo_url AS company_logo_url,
      c.logo_url AS logo_url,
      j.application_url,
      j.external_apply_url AS external_url,
      j.apply_url,
      CASE
        WHEN COALESCE(j.apply_url, j.application_url, j.external_apply_url) IS NOT NULL THEN
          CASE
            WHEN j.apply_url IS NOT NULL OR j.application_url IS NOT NULL THEN 'in_app'
            ELSE 'quick_link'
          END
        ELSE NULL
      END AS source_type,
      j.application_deadline,
      COALESCE(j.closes_at, j.application_deadline) AS deadline,
      j.status,
      NULL::text AS department,
      j.job_type,
      j.experience_required AS experience_level,
      NULL::text AS industry,
      j.location,
      j.salary_min,
      j.salary_max,
      j.skills,
      j.is_active,
      j.is_approved,
      j.created_at,
      j.placement_drive_id,
      pd.name AS placement_drive_title
    FROM forge.jobs j
    LEFT JOIN forge.companies c ON c.id = j.company_id
    LEFT JOIN forge.placement_drives pd ON pd.id = j.placement_drive_id
    WHERE
      j.is_active = true
      AND j.is_approved = true
      AND (p_job_type IS NULL OR j.job_type = p_job_type)
      AND (p_experience_level IS NULL OR j.experience_required = p_experience_level)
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
        p_search_query IS NULL OR (
          j.title ILIKE ('%' || p_search_query || '%')
          OR j.description ILIKE ('%' || p_search_query || '%')
          OR c.name ILIKE ('%' || p_search_query || '%')
          OR j.location ILIKE ('%' || p_search_query || '%')
          OR EXISTS (
            SELECT 1
            FROM unnest(j.skills) AS s(skill)
            WHERE s.skill ILIKE ('%' || p_search_query || '%')
          )
        )
      )
      AND (
        j.placement_drive_id IS NULL
        OR j.placement_visibility = 'all'
      )
  ),
  counted AS (
    SELECT b.*, count(*) OVER () AS total_count
    FROM base b
  )
  SELECT
    id, title, description, company_id, company_name, company_logo_url, logo_url,
    application_url, external_url, apply_url, source_type, application_deadline,
    deadline, status, department, job_type, experience_level, industry, location,
    salary_min, salary_max, skills, is_active, is_approved, created_at, total_count,
    placement_drive_id, placement_drive_title
  FROM counted
  ORDER BY
    CASE WHEN p_sort_by IN ('created_at') AND p_sort_order = 'asc'  THEN created_at END ASC  NULLS LAST,
    CASE WHEN p_sort_by IN ('created_at') AND p_sort_order = 'desc' THEN created_at END DESC NULLS LAST,
    CASE WHEN p_sort_by IN ('title')      AND p_sort_order = 'asc'  THEN title      END ASC  NULLS LAST,
    CASE WHEN p_sort_by IN ('title')      AND p_sort_order = 'desc' THEN title      END DESC NULLS LAST,
    CASE WHEN p_sort_by IN ('deadline')   AND p_sort_order = 'asc'  THEN deadline   END ASC  NULLS LAST,
    CASE WHEN p_sort_by IN ('deadline')   AND p_sort_order = 'desc' THEN deadline   END DESC NULLS LAST
  OFFSET p_offset
  LIMIT p_limit;
$$;

REVOKE ALL ON FUNCTION forge.get_jobs_public_v5(text, text, text, integer, integer, text, text, text, text, text, integer, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_jobs_public_v5(text, text, text, integer, integer, text, text, text, text, text, integer, integer, integer) TO authenticated, service_role;
