-- ============================================================
-- P1-8: Tenant anon grant drift fix
-- ============================================================
--
-- CONTEXT:
--   The baseline schema file
--   (20241207_000000_baseline_schema.sql) still ships with
--   anon grants on tenant-scoped objects:
--     * GRANT ALL ON FUNCTION public.get_tenant_feature_flags(uuid) TO anon
--     * GRANT SELECT ON TABLE public.tenant_feature_flags TO anon
--     * GRANT SELECT ON TABLE public.tenant_memberships TO anon
--     * GRANT SELECT ON TABLE public.tenants TO anon
--
--   The P22 audit fix revoked these in the LIVE database via the
--   Supabase MCP connection, but that change was never backported
--   into the migration files. As a result, a fresh `supabase db
--   reset` from baseline would silently re-expose these anon
--   grants, recreating the drift.
--
-- PURPOSE:
--   Close the drift between the baseline schema file and the live
--   DB by revoking the anon grants and restoring the intended
--   authenticated/service_role-only access on
--   get_tenant_feature_flags.
--
-- Idempotent: uses IF EXISTS / IF NOT EXISTS where supported and
-- tolerates already-revoked grants (REVOKE is a no-op if the
-- grant is absent).
--
-- Do NOT run against production without explicit approval.
-- ============================================================

BEGIN;

-- 1. Revoke anon + PUBLIC access on get_tenant_feature_flags.
--    The function is SECURITY DEFINER and reads tenant overrides,
--    so it must never be executable by unauthenticated callers.
REVOKE ALL ON FUNCTION public.get_tenant_feature_flags(uuid) FROM anon;
REVOKE ALL ON FUNCTION public.get_tenant_feature_flags(uuid) FROM PUBLIC;

-- Strip any excess grants from authenticated/service_role before
-- re-granting EXECUTE only, so we don't leave ALL in place.
REVOKE ALL ON FUNCTION public.get_tenant_feature_flags(uuid) FROM authenticated;
REVOKE ALL ON FUNCTION public.get_tenant_feature_flags(uuid) FROM service_role;

-- 2. Revoke anon SELECT on tenant-scoped tables. RLS still gates
--    authenticated access; anon should have no direct table read.
REVOKE SELECT ON TABLE public.tenant_feature_flags FROM anon;
REVOKE SELECT ON TABLE public.tenant_memberships FROM anon;
REVOKE SELECT ON TABLE public.tenants FROM anon;

-- 3. Restore the intended least-privilege grants on
--    get_tenant_feature_flags: EXECUTE only, for authenticated
--    and service_role.
GRANT EXECUTE ON FUNCTION public.get_tenant_feature_flags(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_feature_flags(uuid) TO service_role;

COMMIT;
