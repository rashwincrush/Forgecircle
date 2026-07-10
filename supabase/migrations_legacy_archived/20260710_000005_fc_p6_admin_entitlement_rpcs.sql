-- ============================================================================
-- Phase 6: Admin RPCs for entitlement management
-- Adds admin-only RPCs for:
--   1. assign_tenant_entitlement(tenant_id, package_key, billing_cycle, is_addon)
--   2. revoke_tenant_entitlement(entitlement_id)
--   3. update_package_feature_mapping(package_key, feature_key, is_included, is_addon)
--   4. remove_package_feature_mapping(package_key, feature_key)
--
-- Security: All RPCs require super_admin role via require_super_admin()
-- ============================================================================

-- Helper: require_super_admin() — throws if caller is not super_admin
CREATE OR REPLACE FUNCTION public.require_super_admin()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_super_admin() THEN
    RAISE EXCEPTION 'Super admin access required'
      USING ERRCODE = '42501';
  END IF;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.require_super_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.require_super_admin() TO authenticated;

-- 1. assign_tenant_entitlement — assign a package to a tenant
CREATE OR REPLACE FUNCTION public.assign_tenant_entitlement(
  p_tenant_id uuid,
  p_package_key text,
  p_billing_cycle text DEFAULT 'monthly',
  p_is_addon boolean DEFAULT false,
  p_period_start timestamptz DEFAULT now(),
  p_period_end timestamptz DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_package_id uuid;
  v_entitlement_id uuid;
BEGIN
  PERFORM public.require_super_admin();

  -- Look up package
  SELECT id INTO v_package_id FROM public.packages WHERE package_key = p_package_key;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  -- Check for existing active entitlement (avoid duplicates)
  SELECT id INTO v_entitlement_id
  FROM public.tenant_entitlements
  WHERE tenant_id = p_tenant_id
    AND package_id = v_package_id
    AND status = 'active'
  LIMIT 1;

  IF v_entitlement_id IS NOT NULL THEN
    -- Already exists, return existing
    RETURN v_entitlement_id;
  END IF;

  -- Create new entitlement
  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start, current_period_end
  )
  VALUES (
    p_tenant_id, v_package_id, 'active', p_billing_cycle, p_is_addon,
    p_period_start, p_period_end
  )
  RETURNING id INTO v_entitlement_id;

  RETURN v_entitlement_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.assign_tenant_entitlement(uuid, text, text, boolean, timestamptz, timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.assign_tenant_entitlement(uuid, text, text, boolean, timestamptz, timestamptz) TO authenticated;

-- 2. revoke_tenant_entitlement — revoke (mark as cancelled) an entitlement
CREATE OR REPLACE FUNCTION public.revoke_tenant_entitlement(
  p_entitlement_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  PERFORM public.require_super_admin();

  UPDATE public.tenant_entitlements
  SET status = 'cancelled',
      current_period_end = now(),
      updated_at = now()
  WHERE id = p_entitlement_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.revoke_tenant_entitlement(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.revoke_tenant_entitlement(uuid) TO authenticated;

-- 3. update_package_feature_mapping — add or update a feature mapping for a package
CREATE OR REPLACE FUNCTION public.update_package_feature_mapping(
  p_package_key text,
  p_feature_key text,
  p_is_included boolean DEFAULT true,
  p_is_addon boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_package_id uuid;
BEGIN
  PERFORM public.require_super_admin();

  SELECT id INTO v_package_id FROM public.packages WHERE package_key = p_package_key;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
  VALUES (v_package_id, p_feature_key, p_is_included, p_is_addon)
  ON CONFLICT (package_id, feature_key)
  DO UPDATE SET is_included = EXCLUDED.is_included, is_addon = EXCLUDED.is_addon;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.update_package_feature_mapping(text, text, boolean, boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_package_feature_mapping(text, text, boolean, boolean) TO authenticated;

-- 4. remove_package_feature_mapping — remove a feature mapping from a package
CREATE OR REPLACE FUNCTION public.remove_package_feature_mapping(
  p_package_key text,
  p_feature_key text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_package_id uuid;
BEGIN
  PERFORM public.require_super_admin();

  SELECT id INTO v_package_id FROM public.packages WHERE package_key = p_package_key;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  DELETE FROM public.package_features
  WHERE package_id = v_package_id AND feature_key = p_feature_key;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.remove_package_feature_mapping(text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.remove_package_feature_mapping(text, text) TO authenticated;
