-- ============================================================================
-- Feature Registry (Founder Control Plane, Phase 1)
--
-- File-based feature manifests (apps/legacy/src/features/<module>/manifest.json)
-- are synced into these tables by scripts/sync-features.ts. This is the
-- read model for the Feature Coverage Console admin page.
--
-- Deliberately NOT tenant-scoped: real multi-tenancy (tenant_feature_flags /
-- tenant_memberships) has RLS enabled with zero policies today and is
-- unreachable via the client. Adding tenant_id here would be a dead column.
-- Tenant scoping is a separate, later migration once that foundation is repaired.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.feature_catalog (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  feature_key text NOT NULL UNIQUE,
  module text NOT NULL,
  display_name text NOT NULL,
  description text,
  routes jsonb NOT NULL DEFAULT '[]'::jsonb,
  flag_key text,
  backend_bindings jsonb NOT NULL DEFAULT '{}'::jsonb,
  readiness_status text NOT NULL DEFAULT 'unknown'
    CHECK (readiness_status IN ('planned', 'in_progress', 'ready', 'deprecated', 'unknown')),
  source_manifest_path text NOT NULL,
  manifest_checksum text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_feature_catalog_module ON public.feature_catalog (module);

CREATE TABLE IF NOT EXISTS public.feature_dependencies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  feature_key text NOT NULL REFERENCES public.feature_catalog (feature_key) ON DELETE CASCADE,
  depends_on_feature_key text NOT NULL REFERENCES public.feature_catalog (feature_key) ON DELETE CASCADE,
  dependency_type text NOT NULL
    CHECK (dependency_type IN ('requires', 'recommends', 'conflicts_with', 'unsafe_without')),
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (feature_key, depends_on_feature_key, dependency_type)
);

CREATE INDEX IF NOT EXISTS idx_feature_dependencies_feature_key ON public.feature_dependencies (feature_key);
CREATE INDEX IF NOT EXISTS idx_feature_dependencies_depends_on_feature_key ON public.feature_dependencies (depends_on_feature_key);

CREATE TABLE IF NOT EXISTS public.feature_role_permissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  feature_key text NOT NULL REFERENCES public.feature_catalog (feature_key) ON DELETE CASCADE,
  role text NOT NULL,
  permission_key text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (feature_key, role, permission_key)
);

CREATE INDEX IF NOT EXISTS idx_feature_role_permissions_feature_key ON public.feature_role_permissions (feature_key);

-- ─── updated_at trigger (feature_catalog only — the other two are append/replace) ───
CREATE OR REPLACE FUNCTION public.trg_feature_catalog_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_feature_catalog_updated_at ON public.feature_catalog;
CREATE TRIGGER trg_feature_catalog_updated_at
  BEFORE UPDATE ON public.feature_catalog
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_feature_catalog_updated_at();

-- ============================================================================
-- RLS: admin-readable, service-role/super-admin-writable only.
-- The sync script writes as service_role (trusted by is_admin_or_super_admin_or_service()).
-- A plain admin can read the registry but cannot hand-edit it outside the manifest pipeline.
-- Note: is_admin_like(auth.uid()) is used with explicit arg to disambiguate from
-- the overloaded is_admin_like(p_user_id uuid DEFAULT auth.uid()) signature.
-- ============================================================================
ALTER TABLE public.feature_catalog ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feature_dependencies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feature_role_permissions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "feature_catalog_select_admin" ON public.feature_catalog;
CREATE POLICY "feature_catalog_select_admin"
  ON public.feature_catalog FOR SELECT
  TO authenticated
  USING (public.is_admin_like(auth.uid()));

DROP POLICY IF EXISTS "feature_catalog_write_service_or_super" ON public.feature_catalog;
CREATE POLICY "feature_catalog_write_service_or_super"
  ON public.feature_catalog FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

DROP POLICY IF EXISTS "feature_dependencies_select_admin" ON public.feature_dependencies;
CREATE POLICY "feature_dependencies_select_admin"
  ON public.feature_dependencies FOR SELECT
  TO authenticated
  USING (public.is_admin_like(auth.uid()));

DROP POLICY IF EXISTS "feature_dependencies_write_service_or_super" ON public.feature_dependencies;
CREATE POLICY "feature_dependencies_write_service_or_super"
  ON public.feature_dependencies FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

DROP POLICY IF EXISTS "feature_role_permissions_select_admin" ON public.feature_role_permissions;
CREATE POLICY "feature_role_permissions_select_admin"
  ON public.feature_role_permissions FOR SELECT
  TO authenticated
  USING (public.is_admin_like(auth.uid()));

DROP POLICY IF EXISTS "feature_role_permissions_write_service_or_super" ON public.feature_role_permissions;
CREATE POLICY "feature_role_permissions_write_service_or_super"
  ON public.feature_role_permissions FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

COMMENT ON TABLE public.feature_catalog IS 'Feature Registry (Founder Control Plane Phase 1) — synced from apps/legacy/src/features/*/manifest.json via scripts/sync-features.ts. Admin-readable, service-role/super-admin writable only.';
COMMENT ON TABLE public.feature_dependencies IS 'Declared dependency edges between features (requires/recommends/conflicts_with/unsafe_without), synced from manifests.';
COMMENT ON TABLE public.feature_role_permissions IS 'Declared role -> permission_key mappings per feature, synced from manifests.';
