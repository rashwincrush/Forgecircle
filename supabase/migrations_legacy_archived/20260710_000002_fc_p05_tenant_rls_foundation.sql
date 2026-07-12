-- ============================================================================
-- Phase 0.5: Tenant RLS Foundation Repair
--
-- Problem:
--   tenants:          RLS enabled, 1 policy with `qual: true` (open read, no scoping)
--   tenant_memberships:    RLS enabled, 0 policies (dead — unreachable by client)
--   tenant_feature_flags:  RLS enabled, 0 policies (dead — unreachable by client)
--
-- Solution:
--   1. Create current_tenant_id() helper that resolves the caller's tenant
--      - Returns default tenant ID when multi_tenant_enabled = false
--      - Returns tenant from tenant_memberships when multi_tenant_enabled = true
--      - Returns NULL when user has no membership (denying access)
--   2. Replace the open-read policy on tenants with scoped policies
--   3. Add full RLS policies to tenant_memberships and tenant_feature_flags
--
-- Safety:
--   - Single-tenant mode is preserved: the default tenant is always readable
--   - useTenantConfig.js continues to work (reads default tenant)
--   - When multi_tenant_enabled flips to true, isolation is automatic
--   - profiles table is NOT modified (no tenant_id column added — that's a later phase)
-- ============================================================================

-- ─── Helper: current_tenant_id() ────────────────────────────────────────────
-- Resolves the caller's tenant context.
-- Returns the default tenant UUID when multi_tenant_enabled = false.
-- Returns the tenant from tenant_memberships when multi_tenant_enabled = true.
-- Returns NULL when the user has no membership (RLS will deny).
CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT CASE
    -- Single-tenant mode: always return the default tenant
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    ) THEN '00000000-0000-0000-0000-000000000001'::uuid
    -- Multi-tenant mode: resolve from membership
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
      ORDER BY tm.created_at ASC
      LIMIT 1
    )
  END;
$$;

COMMENT ON FUNCTION public.current_tenant_id() IS
  'Resolves the caller''s tenant context. Returns default tenant when multi_tenant_enabled=false, otherwise resolves from tenant_memberships. Returns NULL if user has no membership (RLS denies).';

-- ─── Helper: is_tenant_admin() ──────────────────────────────────────────────
-- Checks if the caller is an admin of their current tenant.
-- In single-tenant mode, this is equivalent to is_admin_like().
CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT COALESCE(
    public.is_admin_like(auth.uid()),
    false
  );
$$;

COMMENT ON FUNCTION public.is_tenant_admin() IS
  'Checks if the caller is an admin of their current tenant. In single-tenant mode, equivalent to is_admin_like(auth.uid()).';

-- ============================================================================
-- RLS: tenants table
-- ============================================================================

-- Drop the existing open-read policy
DROP POLICY IF EXISTS "tenants_read_authenticated" ON public.tenants;

-- SELECT: users can read their own tenant + the default tenant (for single-tenant mode)
DROP POLICY IF EXISTS "tenants_select_own_or_default" ON public.tenants;
CREATE POLICY "tenants_select_own_or_default"
  ON public.tenants FOR SELECT
  TO authenticated
  USING (
    id = public.current_tenant_id()
    OR id = '00000000-0000-0000-0000-000000000001'::uuid  -- default tenant always readable
    OR public.is_tenant_admin()
  );

-- WRITE: admin/super_admin/service_role only
DROP POLICY IF EXISTS "tenants_write_admin" ON public.tenants;
CREATE POLICY "tenants_write_admin"
  ON public.tenants FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- ============================================================================
-- RLS: tenant_memberships table
-- ============================================================================

-- SELECT: users can read their own memberships; admins can read all
DROP POLICY IF EXISTS "tenant_memberships_select_own_or_admin" ON public.tenant_memberships;
CREATE POLICY "tenant_memberships_select_own_or_admin"
  ON public.tenant_memberships FOR SELECT
  TO authenticated
  USING (
    user_id = auth.uid()
    OR public.is_tenant_admin()
  );

-- WRITE: admin/super_admin/service_role only
DROP POLICY IF EXISTS "tenant_memberships_write_admin" ON public.tenant_memberships;
CREATE POLICY "tenant_memberships_write_admin"
  ON public.tenant_memberships FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- ============================================================================
-- RLS: tenant_feature_flags table
-- ============================================================================

-- SELECT: users can read flags for their own tenant; admins can read all
DROP POLICY IF EXISTS "tenant_feature_flags_select_own_or_admin" ON public.tenant_feature_flags;
CREATE POLICY "tenant_feature_flags_select_own_or_admin"
  ON public.tenant_feature_flags FOR SELECT
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    OR public.is_tenant_admin()
  );

-- WRITE: admin/super_admin/service_role only
DROP POLICY IF EXISTS "tenant_feature_flags_write_admin" ON public.tenant_feature_flags;
CREATE POLICY "tenant_feature_flags_write_admin"
  ON public.tenant_feature_flags FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- ============================================================================
-- Indexes for performance
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_tenant_memberships_user_id ON public.tenant_memberships (user_id);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_tenant_id ON public.tenant_memberships (tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_feature_flags_tenant_id ON public.tenant_feature_flags (tenant_id);

-- ============================================================================
-- Comments
-- ============================================================================

COMMENT ON TABLE public.tenants IS 'Tenant registry. RLS: users can read their own tenant + the default tenant; admins can read all; admin/super_admin/service can write.';
COMMENT ON TABLE public.tenant_memberships IS 'Maps users to tenants with a role. RLS: users can read their own memberships; admins can read all; admin/super_admin/service can write.';
COMMENT ON TABLE public.tenant_feature_flags IS 'Per-tenant feature flag overrides. RLS: users can read flags for their own tenant; admins can read all; admin/super_admin/service can write.';
