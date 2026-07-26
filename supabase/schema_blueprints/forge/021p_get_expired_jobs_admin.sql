-- 021p_get_expired_jobs_admin.sql
-- Forge-schema version of get_expired_jobs_admin.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.get_expired_jobs_admin(
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0,
  p_search text DEFAULT NULL
)
RETURNS TABLE(
  id uuid, title text, description text, company_id uuid, company_name text,
  company_logo_url text, location text, job_type text, experience_level text,
  department text, application_deadline timestamptz, deadline timestamptz,
  expires_at timestamptz, status text, is_active boolean, is_approved boolean,
  posted_by uuid, created_by uuid, created_at timestamptz
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  WITH me AS (SELECT auth.uid() AS uid),
  gate AS (
    SELECT forge.get_user_role((SELECT uid FROM me)) IN ('admin','super_admin') AS ok
  ),
  base AS (
    SELECT
      j.id,
      j.title,
      j.description,
      j.company_id,
      c.name AS company_name,
      c.logo_url AS company_logo_url,
      j.location,
      j.job_type,
      j.experience_required AS experience_level,
      NULL::text AS department,
      j.application_deadline,
      COALESCE(j.closes_at, j.application_deadline) AS deadline,
      j.closes_at AS expires_at,
      j.status,
      j.is_active,
      j.is_approved,
      j.created_by AS posted_by,
      j.created_by,
      j.created_at
    FROM forge.jobs j
    LEFT JOIN forge.companies c ON c.id = j.company_id
    WHERE (
      j.application_deadline IS NOT NULL AND j.application_deadline < now()
      OR COALESCE(j.closes_at, j.application_deadline) < now()
    )
    AND (
      p_search IS NULL OR p_search = '' OR
      j.title ILIKE ('%' || p_search || '%') OR
      c.name ILIKE ('%' || p_search || '%')
    )
  )
  SELECT *
  FROM base
  WHERE (SELECT ok FROM gate)
  ORDER BY COALESCE(deadline, application_deadline, expires_at) DESC NULLS LAST
  OFFSET GREATEST(p_offset, 0)
  LIMIT GREATEST(p_limit, 1);
$$;

REVOKE ALL ON FUNCTION forge.get_expired_jobs_admin(integer, integer, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_expired_jobs_admin(integer, integer, text) TO authenticated, service_role;
