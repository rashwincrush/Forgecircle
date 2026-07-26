-- 028_forge_grants.sql
-- Comprehensive table/sequence/function grants and anon read access for
-- catalog tables so the Vite dev server and E2E tests can load the app.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- Schema usage grants (idempotent)
-- -----------------------------------------------------------------------------

GRANT USAGE ON SCHEMA forge TO anon, authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Existing tables: grant authenticated/service_role full DML, anon SELECT on
-- reference catalogs, tenant defaults, and feature flags.
-- RLS policies (below) enforce the actual row-level access.
-- -----------------------------------------------------------------------------

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA forge TO authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA forge TO service_role;

GRANT SELECT ON TABLE forge.feature_catalog,
                    forge.module_catalog,
                    forge.packages,
                    forge.permission_catalog,
                    forge.role_catalog,
                    forge.feature_flags,
                    forge.tenants
               TO anon;

-- -----------------------------------------------------------------------------
-- Existing sequences
-- -----------------------------------------------------------------------------

GRANT SELECT, UPDATE ON ALL SEQUENCES IN SCHEMA forge TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Existing functions (anon is intentionally NOT granted functions broadly;
-- specific public helper grants are handled elsewhere.)
-- -----------------------------------------------------------------------------

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA forge TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Default privileges for objects created later in this schema
-- -----------------------------------------------------------------------------

ALTER DEFAULT PRIVILEGES IN SCHEMA forge
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO authenticated;

ALTER DEFAULT PRIVILEGES IN SCHEMA forge
  GRANT ALL ON TABLES TO service_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA forge
  GRANT SELECT, UPDATE ON SEQUENCES TO authenticated, service_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA forge
  GRANT EXECUTE ON FUNCTIONS TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Anon read policies for non-sensitive catalog / reference tables
-- (must be granted SELECT above for RLS to evaluate)
-- -----------------------------------------------------------------------------

ALTER POLICY feature_catalog_select ON forge.feature_catalog TO authenticated, anon;
ALTER POLICY module_catalog_select ON forge.module_catalog TO authenticated, anon;
ALTER POLICY packages_select ON forge.packages TO authenticated, anon;
ALTER POLICY permission_catalog_select ON forge.permission_catalog TO authenticated, anon;
ALTER POLICY role_catalog_select ON forge.role_catalog TO authenticated, anon;

DROP POLICY IF EXISTS feature_flags_read_anon ON forge.feature_flags;
CREATE POLICY feature_flags_read_anon ON forge.feature_flags
  FOR SELECT TO anon USING (true);

DROP POLICY IF EXISTS tenants_select_anon ON forge.tenants;
CREATE POLICY tenants_select_anon ON forge.tenants
  FOR SELECT TO anon USING (id = '00000000-0000-0000-0000-000000000001'::uuid);

-- -----------------------------------------------------------------------------
-- Helper used by TenantContext on the unauthenticated / public login path.
-- -----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION forge.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'forge', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT true
     FROM forge.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = forge.current_tenant_id()
       AND tm.is_active = true
       AND tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin')
     LIMIT 1),
    false
  );
$$;

REVOKE ALL ON FUNCTION forge.is_tenant_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION forge.is_tenant_admin() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION forge.current_tenant_id() TO anon, authenticated, service_role;

