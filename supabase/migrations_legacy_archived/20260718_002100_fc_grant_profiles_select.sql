-- ============================================================================
-- Gate 1 P0 Follow-up: grant SELECT on public.profiles to authenticated.
--
-- FADOS verification found authenticated had INSERT/UPDATE/DELETE but not SELECT,
-- causing the restrictive profiles_tenant_scope RLS policy to deny all reads.
-- The policy is the row-level filter; the table-level SELECT grant is the
-- prerequisite that makes RLS work for authenticated users.
--
-- All other RLS-protected tables that authenticated needs to read already have
-- SELECT grants; only profiles was missing after the Gate 1 migration.
-- ============================================================================

GRANT SELECT ON public.profiles TO authenticated;
