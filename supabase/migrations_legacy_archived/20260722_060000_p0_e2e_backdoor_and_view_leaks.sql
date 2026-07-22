-- CIRCLE-249: P0 — E2E backdoor & cross-tenant security-definer view leaks

BEGIN;

-- 1. Remove E2E/test backdoor functions from production.
DROP FUNCTION IF EXISTS public.create_e2e_test_users();
DROP FUNCTION IF EXISTS public.create_e2e_test_users(integer);
DROP FUNCTION IF EXISTS public.create_e2e_test_profiles();
DROP FUNCTION IF EXISTS public.create_e2e_test_profiles(integer);
DROP FUNCTION IF EXISTS public.create_test_users();

-- 2. Remove any residual E2E test users.
DELETE FROM public.profiles WHERE email LIKE 'e2e.%@forgecircle.test';
DELETE FROM auth.users WHERE email LIKE 'e2e.%@forgecircle.test';

-- 3. Convert leaky views to security-invoker so underlying RLS policies apply.
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);
ALTER VIEW public.v_jobs_feed_inr SET (security_invoker = true);

-- 4. Replace the materialized view (cannot use security_invoker / RLS) with a
--    regular security-invoker view. The columns and name are unchanged.
DROP VIEW IF EXISTS public.placement_funnel_mv;
CREATE OR REPLACE VIEW public.placement_funnel_mv WITH (security_invoker = true) AS
 SELECT pd.id AS drive_id,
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
   FROM placement_drives pd
     LEFT JOIN jobs j ON j.placement_drive_id = pd.id
     LEFT JOIN companies c ON c.id = pd.company_id
     LEFT JOIN job_applications ja ON ja.placement_drive_id = pd.id
  WHERE COALESCE(pd.is_deleted, false) = false
  GROUP BY pd.id, pd.title, pd.company_id, c.name, pd.academic_year, pd.season, pd.status, j.id, j.title, j.department;

-- 5. Strip write/TRIGGER/TRUNCATE grants from the views; keep only SELECT.
REVOKE ALL ON public.directory_profiles_public FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.directory_profiles_public TO anon, authenticated;

REVOKE ALL ON public.v_jobs_feed_inr FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.v_jobs_feed_inr TO anon, authenticated;

REVOKE ALL ON public.placement_funnel_mv FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.placement_funnel_mv TO anon, authenticated;

COMMIT;
