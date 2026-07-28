-- ============================================================================
-- Phase 2: Package & Entitlement System
--
-- Creates the data model for sellable packages, their feature mappings, and
-- tenant entitlements. This is the bridge between the Feature Registry (Phase 1)
-- and the Tenant RLS Foundation (Phase 0.5).
--
-- Tables:
--   packages             — sellable packages (Starter, Growth, Enterprise, etc.)
--   package_features     — maps packages to feature_catalog entries
--   tenant_entitlements  — maps tenants to packages with billing state
--
-- RPC:
--   get_entitled_features() — returns effective feature set for current tenant
-- ============================================================================

-- ─── packages ───────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.packages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  package_key text NOT NULL UNIQUE,
  display_name text NOT NULL,
  description text,
  tier_order int NOT NULL DEFAULT 0,
  price_monthly_cents int NOT NULL DEFAULT 0,
  price_annual_cents int NOT NULL DEFAULT 0,
  currency text NOT NULL DEFAULT 'USD',
  is_active boolean NOT NULL DEFAULT true,
  is_custom boolean NOT NULL DEFAULT false,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_packages_tier_order ON public.packages (tier_order);
CREATE INDEX IF NOT EXISTS idx_packages_active ON public.packages (is_active);

-- ─── package_features ───────────────────────────────────────────────────────
-- Maps a package to features from feature_catalog.
-- Each row says "this package includes this feature".
-- A feature can be in multiple packages.
CREATE TABLE IF NOT EXISTS public.package_features (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id uuid NOT NULL REFERENCES public.packages (id) ON DELETE CASCADE,
  feature_key text NOT NULL REFERENCES public.feature_catalog (feature_key) ON DELETE CASCADE,
  is_included boolean NOT NULL DEFAULT true,
  is_addon boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (package_id, feature_key)
);

CREATE INDEX IF NOT EXISTS idx_package_features_package_id ON public.package_features (package_id);
CREATE INDEX IF NOT EXISTS idx_package_features_feature_key ON public.package_features (feature_key);

-- ─── tenant_entitlements ────────────────────────────────────────────────────
-- Maps a tenant to a package with billing/entitlement state.
-- A tenant can have one active package + multiple add-ons.
CREATE TABLE IF NOT EXISTS public.tenant_entitlements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants (id) ON DELETE CASCADE,
  package_id uuid NOT NULL REFERENCES public.packages (id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'suspended', 'expired', 'pending', 'cancelled')),
  billing_cycle text NOT NULL DEFAULT 'monthly'
    CHECK (billing_cycle IN ('monthly', 'annual', 'custom', 'trial')),
  current_period_start timestamptz,
  current_period_end timestamptz,
  trial_ends_at timestamptz,
  is_addon boolean NOT NULL DEFAULT false,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_tenant_entitlements_tenant_id ON public.tenant_entitlements (tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_entitlements_package_id ON public.tenant_entitlements (package_id);
CREATE INDEX IF NOT EXISTS idx_tenant_entitlements_status ON public.tenant_entitlements (status);
CREATE UNIQUE INDEX IF NOT EXISTS idx_tenant_entitlements_tenant_package_active
  ON public.tenant_entitlements (tenant_id, package_id)
  WHERE status = 'active' AND is_addon = false;

-- ─── Triggers: updated_at ───────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.trg_packages_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END; $$;

DROP TRIGGER IF EXISTS trg_packages_updated_at ON public.packages;
CREATE TRIGGER trg_packages_updated_at
  BEFORE UPDATE ON public.packages
  FOR EACH ROW EXECUTE FUNCTION public.trg_packages_updated_at();

CREATE OR REPLACE FUNCTION public.trg_tenant_entitlements_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END; $$;

DROP TRIGGER IF EXISTS trg_tenant_entitlements_updated_at ON public.tenant_entitlements;
CREATE TRIGGER trg_tenant_entitlements_updated_at
  BEFORE UPDATE ON public.tenant_entitlements
  FOR EACH ROW EXECUTE FUNCTION public.trg_tenant_entitlements_updated_at();

-- ============================================================================
-- RLS: admin-readable, service-role/super-admin-writable
-- ============================================================================

ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.package_features ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tenant_entitlements ENABLE ROW LEVEL SECURITY;

-- packages: all authenticated users can read (packages are public pricing info)
DROP POLICY IF EXISTS "packages_select_all" ON public.packages;
CREATE POLICY "packages_select_all"
  ON public.packages FOR SELECT
  TO authenticated
  USING (is_active = true OR public.is_admin_like(auth.uid()));

DROP POLICY IF EXISTS "packages_write_admin" ON public.packages;
CREATE POLICY "packages_write_admin"
  ON public.packages FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- package_features: all authenticated users can read (to know what their package includes)
DROP POLICY IF EXISTS "package_features_select_all" ON public.package_features;
CREATE POLICY "package_features_select_all"
  ON public.package_features FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS "package_features_write_admin" ON public.package_features;
CREATE POLICY "package_features_write_admin"
  ON public.package_features FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- tenant_entitlements: tenant members can read their own, admins can read all
DROP POLICY IF EXISTS "tenant_entitlements_select_own_or_admin" ON public.tenant_entitlements;
CREATE POLICY "tenant_entitlements_select_own_or_admin"
  ON public.tenant_entitlements FOR SELECT
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    OR public.is_tenant_admin()
  );

DROP POLICY IF EXISTS "tenant_entitlements_write_admin" ON public.tenant_entitlements;
CREATE POLICY "tenant_entitlements_write_admin"
  ON public.tenant_entitlements FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- ============================================================================
-- RPC: get_entitled_features()
-- Returns the effective feature set for the current tenant.
-- Merges: package features (from active entitlements) + tenant_feature_flags overrides.
-- Returns a JSONB map: { "feature_key": true/false, ... }
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_entitled_features()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_tenant_id uuid;
  v_result jsonb;
  v_package_features jsonb;
  v_tenant_overrides jsonb;
BEGIN
  v_tenant_id := public.current_tenant_id();
  
  -- If no tenant context, return empty (fail-closed)
  IF v_tenant_id IS NULL THEN
    RETURN '{}'::jsonb;
  END IF;

  -- 1. Get features from all active entitlements for this tenant
  SELECT COALESCE(jsonb_object_agg(pf.feature_key, pf.is_included), '{}'::jsonb)
  INTO v_package_features
  FROM public.package_features pf
  JOIN public.tenant_entitlements te ON te.package_id = pf.package_id
  WHERE te.tenant_id = v_tenant_id
    AND te.status = 'active';

  -- 2. Get tenant-specific overrides
  SELECT COALESCE(jsonb_object_agg(tff.flag_key, tff.enabled), '{}'::jsonb)
  INTO v_tenant_overrides
  FROM public.tenant_feature_flags tff
  WHERE tff.tenant_id = v_tenant_id
    AND tff.overrides_global = true;

  -- 3. Merge: package features as base, tenant overrides on top
  v_result := COALESCE(v_package_features, '{}'::jsonb) || COALESCE(v_tenant_overrides, '{}'::jsonb);

  RETURN v_result;
END;
$$;

COMMENT ON FUNCTION public.get_entitled_features() IS
  'Returns the effective feature set for the current tenant. Merges package features (from active entitlements) with tenant_feature_flags overrides. Returns empty JSONB if no tenant context (fail-closed).';

-- ============================================================================
-- Seed: Default packages
-- ============================================================================

INSERT INTO public.packages (package_key, display_name, description, tier_order, price_monthly_cents, price_annual_cents, is_custom, metadata)
VALUES
  ('starter', 'Starter', 'Free plan with core alumni network features.', 0, 0, 0, false, '{"max_users": 100}'::jsonb),
  ('growth', 'Growth', 'Growing institutions with advanced features.', 1, 4900, 49000, false, '{"max_users": 1000}'::jsonb),
  ('enterprise', 'Enterprise', 'Full platform with custom branding and SSO.', 2, 0, 0, true, '{"max_users": null, "sso": true, "custom_branding": true}'::jsonb),
  ('plus', 'Alumni Plus', 'Individual add-on for alumni power users.', 10, 900, 9000, false, '{"is_individual": true}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Employer add-on for job posting and candidate management.', 11, 4900, 49000, false, '{"is_individual": true}'::jsonb)
ON CONFLICT (package_key) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  tier_order = EXCLUDED.tier_order,
  price_monthly_cents = EXCLUDED.price_monthly_cents,
  price_annual_cents = EXCLUDED.price_annual_cents,
  is_custom = EXCLUDED.is_custom,
  metadata = EXCLUDED.metadata,
  updated_at = now();

-- Seed: Map starter package to core features
INSERT INTO public.package_features (package_id, feature_key, is_included)
SELECT p.id, fc.feature_key, true
FROM public.packages p, public.feature_catalog fc
WHERE p.package_key = 'starter'
  AND fc.feature_key IN ('directory_enabled', 'jobs_enabled', 'mentorship_enabled')
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- Seed: Entitle the default tenant to the starter package
INSERT INTO public.tenant_entitlements (tenant_id, package_id, status, billing_cycle, current_period_start)
SELECT t.id, p.id, 'active', 'monthly', now()
FROM public.tenants t, public.packages p
WHERE t.id = '00000000-0000-0000-0000-000000000001'::uuid
  AND p.package_key = 'starter'
ON CONFLICT DO NOTHING;

-- ============================================================================
-- Comments
-- ============================================================================
COMMENT ON TABLE public.packages IS 'Sellable packages (Starter, Growth, Enterprise, Plus, Employer Pro). RLS: all authenticated can read active packages; admin/service can write.';
COMMENT ON TABLE public.package_features IS 'Maps packages to feature_catalog entries. RLS: all authenticated can read; admin/service can write.';
COMMENT ON TABLE public.tenant_entitlements IS 'Maps tenants to packages with billing state. RLS: tenant members can read own; admin/service can write. Unique active non-addon entitlement per tenant+package.';
