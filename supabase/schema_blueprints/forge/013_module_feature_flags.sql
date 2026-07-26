-- 013_module_feature_flags.sql
-- Module: global feature flags (compatibility bridge to canonical feature_catalog / tenant_entitlements)
-- This table is intentionally lightweight and tenant-agnostic.
-- It provides a backward-compatible key/value surface while the product migrates
-- toward forge.feature_catalog + forge.tenant_module_entitlements.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- Table: feature_flags
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.feature_flags (
  key     text PRIMARY KEY,
  enabled boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE forge.feature_flags IS 'Global on/off feature toggles. Temporary compatibility surface until full canonical entitlement migration.';

-- Enable RLS
ALTER TABLE forge.feature_flags ENABLE ROW LEVEL SECURITY;

-- Drop any existing policies to allow re-application
DO $$
DECLARE
  pol_name text;
BEGIN
  FOR pol_name IN
    SELECT policyname
    FROM pg_policies
    WHERE schemaname = 'forge' AND tablename = 'feature_flags'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON forge.feature_flags', pol_name);
  END LOOP;
END $$;

-- Authenticated users can read flags
CREATE POLICY feature_flags_read_authenticated
  ON forge.feature_flags
  FOR SELECT
  TO authenticated
  USING (true);

-- Platform administrators can manage flags
CREATE POLICY feature_flags_manage_platform_admin
  ON forge.feature_flags
  FOR ALL
  TO authenticated
  USING (forge.has_platform_permission('platform.tenants.manage'))
  WITH CHECK (forge.has_platform_permission('platform.tenants.manage'));

-- Service role bypass is implicit through auth.role() = 'service_role' bypass, but keep explicit
CREATE POLICY feature_flags_service_role
  ON forge.feature_flags
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ------------------------------------------------------------------------------
-- Seed: mirror public.feature_flags into forge so Edge Functions / admin API work
-- ------------------------------------------------------------------------------
INSERT INTO forge.feature_flags (key, enabled)
SELECT key, enabled FROM public.feature_flags
ON CONFLICT (key) DO UPDATE SET enabled = EXCLUDED.enabled;

-- ------------------------------------------------------------------------------
-- Indexes
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_feature_flags_enabled ON forge.feature_flags(enabled);
