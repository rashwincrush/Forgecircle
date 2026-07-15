-- FC-SEC-P2: Revoke dangerous function access
-- P2-9: Restrict drop_all_policies + purge_old_logs to service_role only (revoke authenticated)
-- P2-1/2/3: Revoke anon EXECUTE on normalize_experience_level, normalize_job_type, enforce_job_posting_rate_limit
-- NOTE: fc_tenant_visible is intentionally left anon-executable — it is used by
--       anon/public SELECT policies (events_select_public_anon, jobs_select_public_anon,
--       profiles_select_public, groups_select_public_approved, companies_select_public).

-- P2-9: drop_all_policies — DANGEROUS, restrict to service_role only
REVOKE EXECUTE ON FUNCTION public.drop_all_policies(text) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.drop_all_policies(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.drop_all_policies(text) TO service_role;

-- P2-9: purge_old_logs — DANGEROUS, restrict to service_role only
REVOKE EXECUTE ON FUNCTION public.purge_old_logs(integer) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.purge_old_logs(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.purge_old_logs(integer) TO service_role;

-- P2-3: normalize_experience_level — pure helper, no data access, revoke anon
REVOKE EXECUTE ON FUNCTION public.normalize_experience_level(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.normalize_experience_level(text) FROM PUBLIC;

-- P2-3: normalize_job_type — pure helper, no data access, revoke anon
REVOKE EXECUTE ON FUNCTION public.normalize_job_type(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.normalize_job_type(text) FROM PUBLIC;

-- P2-1: enforce_job_posting_rate_limit — trigger function, revoke anon (triggers run as owner)
REVOKE EXECUTE ON FUNCTION public.enforce_job_posting_rate_limit() FROM anon;
REVOKE EXECUTE ON FUNCTION public.enforce_job_posting_rate_limit() FROM PUBLIC;
