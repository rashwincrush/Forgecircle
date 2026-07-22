-- Chunk 10: Tenant-scope public job feed and placement funnel views
-- Jira: CIRCLE-254 (v_jobs_feed_inr cross-tenant leak),
--        CIRCLE-255 / CIRCLE-276 (placement_funnel_mv restricted to admin/service),
--        CIRCLE-272 (v_jobs_feed_inr tenant filter or security invoker),
--        CIRCLE-275 (directory_profiles_public tenant filter or security invoker)
--
-- Reverse-engineering summary:
--   - directory_profiles_public: already SECURITY INVOKER with p.tenant_id = current_tenant_id() filter (Chunk 2). No change.
--   - v_jobs_feed_inr: SECURITY INVOKER but no explicit tenant filter. Relies only on jobs RLS, which is bypassed when the view is used inside SECURITY DEFINER functions or by roles with BYPASSRLS. Add explicit j.tenant_id = current_tenant_id() filter and scope the applicant-count subquery.
--   - placement_funnel_mv: SECURITY INVOKER, no explicit tenant filter, currently SELECTable by anon/authenticated. Used only by get_placement_funnel(), which is SECURITY DEFINER and currently leaks cross-tenant rows. Add explicit tenant filter, restrict direct SELECT to service_role, and preserve function access via postgres owner.

BEGIN;

-- 1. Scope the public job feed fallback view to the caller's tenant.
CREATE OR REPLACE VIEW public.v_jobs_feed_inr WITH (security_invoker = true) AS
SELECT
  j.id,
  j.title,
  j.created_at,
  j.updated_at,
  j.location,
  j.job_type,
  j.experience_level,
  j.salary_min,
  j.salary_max,
  COALESCE(j.application_deadline, j.deadline) AS application_deadline,
  COALESCE(j.is_active, true) AS is_active,
  j.is_approved,
  j.application_url,
  NULL::text AS source_type,
  j.company_id,
  COALESCE(c.name, j.company_name) AS company_name,
  COALESCE(j.logo_url, c.logo_url) AS company_logo_url,
  COALESCE(a.applicant_count, 0::bigint) AS applicant_count,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN (to_char(j.salary_min, 'FM999,999,999'::text) || ' - '::text) || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From '::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to '::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_range,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN (('₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)) || ' – ₹'::text) || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_display,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN (('₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)) || ' – ₹'::text) || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_display_inr,
  j.description,
  j.placement_drive_id,
  pd.title AS placement_drive_title
FROM public.jobs j
  LEFT JOIN public.companies c ON c.id = j.company_id
  LEFT JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
  LEFT JOIN (
    SELECT job_applications.job_id,
           count(*) AS applicant_count
    FROM public.job_applications
    WHERE job_applications.tenant_id = public.current_tenant_id()
    GROUP BY job_applications.job_id
  ) a ON a.job_id = j.id
WHERE COALESCE(j.is_active, true)
  AND (j.status IS NULL OR j.status = 'active'::text)
  AND (j.open_at IS NULL OR j.open_at <= now())
  AND (j.close_at IS NULL OR j.close_at >= now())
  AND (j.placement_drive_id IS NULL OR j.placement_visibility = 'all'::text)
  AND j.tenant_id = public.current_tenant_id();

ALTER VIEW public.v_jobs_feed_inr SET (security_invoker = true);

REVOKE ALL ON public.v_jobs_feed_inr FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.v_jobs_feed_inr TO anon, authenticated;

-- 2. Scope the placement funnel view to the caller's tenant and restrict direct access.
CREATE OR REPLACE VIEW public.placement_funnel_mv WITH (security_invoker = true) AS
SELECT
  pd.id AS drive_id,
  pd.title AS drive_title,
  pd.company_id,
  c.name AS company_name,
  pd.academic_year,
  pd.season,
  pd.status AS drive_status,
  j.id AS job_id,
  j.title AS job_title,
  j.department AS job_department,
  count(*) FILTER (WHERE ja.status IS NOT NULL OR ja.id IS NOT NULL) AS total_applied,
  count(*) FILTER (WHERE ja.status = ANY (ARRAY['under_review'::text, 'interviewing'::text, 'offered'::text])) AS in_screening_or_beyond,
  count(*) FILTER (WHERE ja.status = ANY (ARRAY['under_review'::text, 'interviewing'::text, 'offered'::text])) AS shortlisted,
  count(*) FILTER (WHERE ja.status = ANY (ARRAY['interviewing'::text, 'offered'::text])) AS interviewed,
  count(*) FILTER (WHERE ja.status = 'offered'::text) AS offered,
  count(*) FILTER (WHERE ja.status = 'offered'::text) AS hired,
  count(*) FILTER (WHERE ja.status = 'rejected'::text) AS rejected,
  count(*) FILTER (WHERE ja.withdrawn_at IS NOT NULL) AS withdrawn,
  max(ja.updated_at) AS last_activity_at
FROM public.placement_drives pd
  LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
  LEFT JOIN public.companies c ON c.id = pd.company_id
  LEFT JOIN public.job_applications ja ON ja.placement_drive_id = pd.id
WHERE COALESCE(pd.is_deleted, false) = false
  AND (pd.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
GROUP BY pd.id, pd.title, pd.company_id, c.name, pd.academic_year, pd.season, pd.status, j.id, j.title, j.department;

ALTER VIEW public.placement_funnel_mv SET (security_invoker = true);

REVOKE ALL ON public.placement_funnel_mv FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.placement_funnel_mv TO service_role;

-- 3. Confirm directory_profiles_public is already tenant-scoped and security-invoker.
--    The live definition already filters by p.tenant_id = current_tenant_id().
--    This statement is idempotent and documents the expected state.
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

COMMIT;
