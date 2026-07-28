-- ============================================================================
-- Gate 1 P0 Hardening: fix multi-tenant signup, tenant_id NULL bypass,
-- tenant-admin access, and current_tenant_id/is_tenant_admin correctness.
-- ============================================================================
-- Personas consulted: @DatabaseRLS, @DebugDeep, @SecurityAudit, @QAEngineer,
-- @SaaSArchitect, @ClaimSafety. Councils: SecurityComplianceCouncil,
-- DatabaseDataCouncil, TechnicalAuditCouncil. Engine: ForgeBuild.
--
-- Problem statement from FADOS Gate 1 validation:
--   1. New user profile INSERT fails `profiles_tenant_scope` when
--      `multi_tenant_enabled = true` (P0-1).
--   2. `profiles_tenant_scope` `WITH CHECK` allows `tenant_id IS NULL`,
--      making NULL-tenant profiles visible to the default tenant via
--      `fc_tenant_visible()` (P0-2).
--   3. `can_access_feature()` admin bypass and role-permission check use the
--      global `profiles.role`, ignoring `tenant_memberships.role` (P0-3).
--   4. `can_access_feature()` grants access when `current_tenant_id()` is NULL
--      in multi-tenant mode (P1-1).
--   5. `current_tenant_id()` and `is_tenant_admin()` do not filter on
--      `tenant_memberships.is_active` (P1-2).
--
-- Fixes:
--   A. `current_tenant_id()`: require `is_active = true` on the default
--      membership.
--   B. `is_tenant_admin()`: require `is_active = true` and use the current
--      tenant explicitly.
--   C. `trg_profiles_set_tenant_id()`: fall back to the default tenant when
--      `current_tenant_id()` is NULL (brand-new user in multi-tenant mode).
--   D. `profiles_tenant_scope` RLS: close `tenant_id IS NULL` bypass on
--      `USING`; keep a safe `WITH CHECK` fallback for brand-new users.
--   E. `can_access_feature()`: tenant-membership role wins over profile role;
--      admin bypass honors tenant admins; deny NULL-tenant access in
--      multi-tenant mode.
--   F. `profiles.tenant_id` becomes `NOT NULL` with a hard default so no row
--      can ever leak via the NULL path again.
--
-- Safety:
--   - `multi_tenant_enabled` remains `false`; these fixes only prepare for it.
--   - All existing profiles have a non-NULL `tenant_id` (verified before
--     `SET NOT NULL`).
-- ============================================================================

-- ─── 1. current_tenant_id() with is_active filter ───────────────────────────

CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT CASE
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    ) THEN '00000000-0000-0000-0000-000000000001'::uuid
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_default = true
        AND tm.is_active = true
      LIMIT 1
    )
  END;
$$;

COMMENT ON FUNCTION public.current_tenant_id() IS
  'Returns the caller''s explicitly selected, active default tenant. Single-tenant mode returns the default tenant. Multi-tenant mode requires an active tenant_memberships row with is_default=true and is_active=true; returns NULL if none exists (RLS denies).';

-- ─── 2. is_tenant_admin() with is_active filter ─────────────────────────────

CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.is_active = true
       AND tm.role IN ('admin', 'super_admin')),
    false
  );
$$;

COMMENT ON FUNCTION public.is_tenant_admin() IS
  'True when the caller has an active admin or super_admin membership for the current tenant. Uses tenant_memberships, not the global profiles.role.';

-- ─── 3. Trigger sets tenant_id safely for brand-new users ───────────────────

CREATE OR REPLACE FUNCTION public.trg_profiles_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := COALESCE(
      public.current_tenant_id(),
      '00000000-0000-0000-0000-000000000001'::uuid
    );
  END IF;
  RETURN NEW;
END;
$$;

-- ─── 4. Close the tenant_id IS NULL RLS bypass ──────────────────────────────
--
-- USING: only rows whose tenant_id exactly matches the caller's current
--        tenant may be seen or chosen for UPDATE/DELETE.
-- WITH CHECK: the inserted/updated tenant_id must match the caller's current
--        tenant. A single safe exception is made for brand-new users who
--        have not yet received a tenant membership: their first insert may
--        target the default tenant. The AFTER INSERT trigger
--        `handle_new_user_tenant_membership` then creates that membership.

DROP POLICY IF EXISTS "profiles_tenant_scope" ON public.profiles;
CREATE POLICY "profiles_tenant_scope"
  ON public.profiles
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
  )
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    OR (
      public.current_tenant_id() IS NULL
      AND tenant_id = '00000000-0000-0000-0000-000000000001'::uuid
    )
  );

-- ─── 5. Harden can_access_feature() for tenant-aware role resolution ────────

CREATE OR REPLACE FUNCTION public.can_access_feature(p_feature_key text, p_action text DEFAULT 'view'::text)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id uuid;
  v_user_role text;
  v_effective_role text;
  v_tenant_id uuid;
  v_is_catalogued boolean;
  v_global_enabled boolean;
  v_is_entitled boolean;
  v_permission_count int;
  v_multi_tenant_enabled boolean;
  v_result boolean;
  v_reason text;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    v_result := false;
    v_reason := 'not_authenticated';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason)
      VALUES (NULL, p_feature_key, p_action, false, v_reason);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT role INTO v_user_role
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_user_role IS NULL THEN
    v_result := false;
    v_reason := 'profile_not_found';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  -- Resolve tenant context and the tenant-specific role (membership wins over global profile role).
  v_tenant_id := public.current_tenant_id();
  SELECT role INTO v_effective_role
  FROM public.tenant_memberships
  WHERE user_id = v_user_id
    AND tenant_id = v_tenant_id
    AND is_active = true;

  v_effective_role := COALESCE(v_effective_role, v_user_role);

  -- Global super-admin or active tenant admin bypass.
  IF v_user_role IN ('admin', 'super_admin') OR v_effective_role IN ('admin', 'super_admin') THEN
    v_result := true;
    v_reason := 'admin_bypass';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  -- Global feature flag must be enabled.
  SELECT enabled INTO v_global_enabled
  FROM public.feature_flags
  WHERE key = p_feature_key;

  IF v_global_enabled IS NOT true THEN
    v_result := false;
    v_reason := 'feature_disabled';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  -- Catalogued features need entitlement + role permission in multi-tenant mode.
  SELECT EXISTS (
    SELECT 1 FROM public.feature_catalog WHERE feature_key = p_feature_key
  ) INTO v_is_catalogued;

  IF NOT v_is_catalogued THEN
    v_result := true;
    v_reason := 'uncatalogued_global_enabled';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT COALESCE(enabled, false) INTO v_multi_tenant_enabled
  FROM public.feature_flags
  WHERE key = 'multi_tenant_enabled';

  IF NOT v_multi_tenant_enabled THEN
    v_result := true;
    v_reason := 'single_tenant_catalogued';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  -- Multi-tenant: a user without a tenant context cannot access catalogued features.
  IF v_tenant_id IS NULL THEN
    v_result := false;
    v_reason := 'no_tenant_context';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, NULL);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.tenant_entitlements te
    JOIN public.package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.status = 'active'
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  ) INTO v_is_entitled;

  IF NOT v_is_entitled THEN
    v_result := false;
    v_reason := 'not_entitled';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  -- Phase 6 safety fallback: if no role permissions are defined, allow access.
  SELECT COUNT(*) INTO v_permission_count
  FROM public.feature_role_permissions
  WHERE feature_key = p_feature_key;

  IF v_permission_count = 0 THEN
    v_result := true;
    v_reason := 'no_role_permissions_defined';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  v_result := EXISTS (
    SELECT 1
    FROM public.feature_role_permissions
    WHERE feature_key = p_feature_key
      AND role = v_effective_role
      AND permission_key = p_action
  );
  v_reason := CASE WHEN v_result THEN 'role_permission_granted' ELSE 'role_permission_denied' END;
  BEGIN
    INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
    VALUES (v_user_id, p_feature_key, p_action, v_result, v_reason, v_tenant_id);
  EXCEPTION WHEN OTHERS THEN NULL; END;

  RETURN v_result;
END;
$function$;

-- ─── 6. Lock in data integrity: tenant_id can never be NULL again ───────────
-- Backfill already completed in prior Gate 1 migrations; verify no NULLs.
DO $$
DECLARE
  v_null_count int;
BEGIN
  SELECT COUNT(*) INTO v_null_count FROM public.profiles WHERE tenant_id IS NULL;
  IF v_null_count > 0 THEN
    RAISE EXCEPTION 'profiles.tenant_id has % NULL rows; backfill before SET NOT NULL', v_null_count;
  END IF;
END $$;

ALTER TABLE public.profiles
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_profiles_tenant_id
  ON public.profiles (tenant_id);

-- Refresh PostgREST schema cache.
NOTIFY pgrst, 'reload schema';
