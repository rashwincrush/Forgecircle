-- Phase 6: Runtime Enforcement — safe fallback for can_access_feature
--
-- If no role permissions are defined for a catalogued feature, allow access.
-- This preserves pre-Phase 6 behavior while the feature registry is being
-- populated, preventing accidental feature lockouts during the transition.
--
-- Applied via Supabase MCP on 2026-07-13.
-- Archived per migration workflow (already live in production).

CREATE OR REPLACE FUNCTION public.can_access_feature(
  p_feature_key text,
  p_action text DEFAULT 'view'
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_user_role text;
  v_tenant_id uuid;
  v_is_catalogued boolean;
  v_global_enabled boolean;
  v_is_entitled boolean;
  v_permission_count int;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT role INTO v_user_role
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_user_role IS NULL THEN
    RETURN false;
  END IF;

  IF v_user_role IN ('admin', 'super_admin') THEN
    RETURN true;
  END IF;

  SELECT enabled INTO v_global_enabled
  FROM public.feature_flags
  WHERE key = p_feature_key;

  IF v_global_enabled IS NOT true THEN
    RETURN false;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.feature_catalog WHERE feature_key = p_feature_key
  ) INTO v_is_catalogued;

  IF NOT v_is_catalogued THEN
    RETURN true;
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN false;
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
    RETURN false;
  END IF;

  -- Phase 6 safety fallback: if no role permissions are defined for this feature,
  -- allow access (preserves pre-Phase 6 behavior). This lets us wire the function
  -- everywhere without breaking features that haven't been permissioned yet.
  SELECT COUNT(*) INTO v_permission_count
  FROM public.feature_role_permissions
  WHERE feature_key = p_feature_key;

  IF v_permission_count = 0 THEN
    RETURN true;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.feature_role_permissions
    WHERE feature_key = p_feature_key
      AND role = v_user_role
      AND permission_key = p_action
  );
END;
$$;

COMMENT ON FUNCTION public.can_access_feature(text, text) IS
  'Unified feature access check. Admins bypass. For catalogued features, checks global flag + tenant entitlement + role permission. If no role permissions are defined for a feature, access is allowed (safe fallback). For legacy non-catalogued flags, checks global flag only.';
