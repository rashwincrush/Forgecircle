-- 021q_get_my_expired_jobs.sql
-- Forge-schema version of get_my_expired_jobs.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.get_my_expired_jobs(
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0,
  p_search text DEFAULT NULL
)
RETURNS TABLE(
  id uuid, title text, company_name text, location text, job_type text,
  deadline timestamptz, is_approved boolean, is_active boolean, created_at timestamptz,
  total_count bigint
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  WITH mine AS (
    SELECT
      j.id,
      j.title,
      c.name AS company_name,
      j.location,
      j.job_type,
      COALESCE(j.closes_at, j.application_deadline) AS deadline,
      j.is_approved,
      j.is_active,
      j.created_at
    FROM forge.jobs j
    LEFT JOIN forge.companies c ON c.id = j.company_id
    WHERE (j.created_by = auth.uid() OR j.employer_owner_id = auth.uid())
      AND COALESCE(j.closes_at, j.application_deadline) < now()
      AND (
        p_search IS NULL
        OR j.title ILIKE '%' || p_search || '%'
        OR c.name ILIKE '%' || p_search || '%'
      )
  )
  SELECT *, count(*) OVER() AS total_count
  FROM mine
  ORDER BY deadline DESC NULLS LAST
  LIMIT p_limit OFFSET p_offset;
$$;

REVOKE ALL ON FUNCTION forge.get_my_expired_jobs(integer, integer, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_my_expired_jobs(integer, integer, text) TO authenticated, service_role;
