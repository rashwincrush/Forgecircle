-- 021o_get_job_details.sql
-- Forge-schema version of get_job_details.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.get_job_details(p_id uuid)
RETURNS TABLE(
  id uuid, title text, description text, company_name text, company_logo_url text,
  logo_url text, location text, job_type text, department text, experience_level text,
  industry text, status text, is_active boolean, is_approved boolean, is_rejected boolean,
  deadline timestamptz, application_deadline timestamptz, expires_at timestamptz,
  posted_by uuid, created_by uuid, user_id uuid, company_id uuid, salary_min numeric,
  salary_max numeric, salary_range text, salary_display_inr text, skills text[],
  requirements text, application_url text, apply_url text, external_url text,
  source_type text, placement_drive_id uuid, placement_drive_title text
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT
    j.id,
    j.title,
    j.description,
    c.name AS company_name,
    c.logo_url AS company_logo_url,
    c.logo_url AS logo_url,
    j.location,
    j.job_type,
    NULL::text AS department,
    j.experience_required AS experience_level,
    NULL::text AS industry,
    j.status,
    j.is_active,
    j.is_approved,
    j.is_rejected,
    COALESCE(j.closes_at, j.application_deadline) AS deadline,
    j.application_deadline,
    j.closes_at AS expires_at,
    CASE WHEN forge.get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.created_by END AS posted_by,
    CASE WHEN forge.get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.created_by END AS created_by,
    CASE WHEN forge.get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.employer_owner_id END AS user_id,
    j.company_id,
    j.salary_min,
    j.salary_max,
    NULL::text AS salary_range,
    CASE
      WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN
        '₹' || to_char(j.salary_min, 'FM999,999,999') || ' – ₹' || to_char(j.salary_max, 'FM999,999,999')
      WHEN j.salary_min IS NOT NULL THEN 'From ₹' || to_char(j.salary_min, 'FM999,999,999')
      WHEN j.salary_max IS NOT NULL THEN 'Up to ₹' || to_char(j.salary_max, 'FM999,999,999')
      ELSE NULL
    END AS salary_display_inr,
    j.skills,
    j.requirements,
    j.application_url,
    j.apply_url,
    j.external_apply_url AS external_url,
    CASE
      WHEN COALESCE(j.apply_url, j.application_url, j.external_apply_url) IS NOT NULL THEN
        CASE
          WHEN j.apply_url IS NOT NULL OR j.application_url IS NOT NULL THEN 'in_app'
          ELSE 'quick_link'
        END
      ELSE NULL
    END AS source_type,
    j.placement_drive_id,
    pd.name AS placement_drive_title
  FROM forge.jobs j
  LEFT JOIN forge.companies c ON c.id = j.company_id
  LEFT JOIN forge.placement_drives pd ON pd.id = j.placement_drive_id
  WHERE j.id = p_id
    AND (
      forge.get_user_role(auth.uid()) IN ('admin','super_admin')
      OR j.created_by = auth.uid()
      OR j.employer_owner_id = auth.uid()
      OR (
        COALESCE(j.is_active, true)
        AND j.is_approved
        AND (
          COALESCE(j.closes_at, j.application_deadline) IS NULL
          OR COALESCE(j.closes_at, j.application_deadline) >= now()
        )
      )
      OR EXISTS (
        SELECT 1 FROM forge.job_applications ja
        WHERE ja.job_id = j.id AND ja.user_id = auth.uid()
      )
    );
$$;

REVOKE ALL ON FUNCTION forge.get_job_details(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_job_details(uuid) TO authenticated, service_role;
