-- Migration: 20260730_408000_v1_change_tenant_package
-- Purpose: Implement the package upgrade/downgrade path for tenants. Changing
--          plan via update_tenant will now deactivate the old base entitlement
--          and activate the new one, with a no-downgrade guard (default package
--          excluded and a force flag for admin override).

BEGIN;

-- 1. change_tenant_package: migrate a tenant from one base package to another.
CREATE OR REPLACE FUNCTION public.change_tenant_package(
  p_tenant_id uuid,
  p_new_package_key text,
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_force boolean DEFAULT false
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_current_package public.packages%ROWTYPE;
  v_new_package public.packages%ROWTYPE;
  v_current_entitlement public.tenant_entitlements%ROWTYPE;
  v_is_admin boolean;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.is_super_admin()
                OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage');

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only platform or tenant admins can change packages' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_new_package
  FROM public.packages
  WHERE package_key = p_new_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;

  IF v_new_package.id IS NULL THEN
    RAISE EXCEPTION 'Invalid target package: %', p_new_package_key USING ERRCODE = '23514';
  END IF;

  -- Find the currently active base entitlement, if any.
  SELECT * INTO v_current_entitlement
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.tenant_id = p_tenant_id
    AND p.package_type = 'base'
    AND te.is_active = true
  ORDER BY te.configured_at DESC
  LIMIT 1;

  IF v_current_entitlement.id IS NOT NULL THEN
    SELECT * INTO v_current_package
    FROM public.packages
    WHERE id = v_current_entitlement.package_id;

    -- No-downgrade guard: do not allow moving to a lower-tier package unless
    -- the current package is the legacy default, an admin forces it, or the
    -- new package is the same tier/higher.
    IF v_current_package.package_key <> 'default'
       AND NOT p_force
       AND v_new_package.tier_order < v_current_package.tier_order THEN
      RAISE EXCEPTION 'Downgrade from % to % is not allowed. Use force=true to override.',
        v_current_package.package_key, p_new_package_key USING ERRCODE = '23514';
    END IF;

    UPDATE public.tenant_entitlements
    SET is_active = false,
        expires_at = now()
    WHERE id = v_current_entitlement.id;
  END IF;

  -- Activate the new base package (and any add-ons provided).
  PERFORM public.assign_tenant_package(p_tenant_id, p_new_package_key, p_addon_keys, p_billing_cycle, v_user_id);

  -- Keep the tenants row in sync.
  UPDATE public.tenants
  SET plan = p_new_package_key,
      updated_at = now()
  WHERE id = p_tenant_id;
END;
$$;

-- 2. update_tenant: wire plan changes through change_tenant_package.
CREATE OR REPLACE FUNCTION public.update_tenant(
  p_tenant_id uuid,
  p_name text DEFAULT NULL,
  p_plan text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_settings jsonb DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_current_plan text;
BEGIN
  IF NOT public.is_super_admin() THEN
    RAISE EXCEPTION 'Only super_admin can update tenants';
  END IF;

  IF p_plan IS NOT NULL THEN
    SELECT plan INTO v_current_plan FROM public.tenants WHERE id = p_tenant_id;
    IF v_current_plan IS DISTINCT FROM p_plan THEN
      PERFORM public.change_tenant_package(p_tenant_id, p_plan, '{}', 'monthly', false);
    END IF;
  END IF;

  UPDATE public.tenants
  SET
    name = COALESCE(p_name, name),
    legal_name = COALESCE(p_name, legal_name),
    display_name = COALESCE(p_name, display_name),
    plan = COALESCE(p_plan, plan),
    primary_color = COALESCE(p_primary_color, primary_color),
    logo_url = COALESCE(p_logo_url, logo_url),
    domain = COALESCE(p_domain, domain),
    primary_domain = COALESCE(p_domain, primary_domain),
    is_active = COALESCE(p_is_active, is_active),
    settings = COALESCE(p_settings, settings),
    updated_at = now()
  WHERE id = p_tenant_id;
END;
$$;

COMMIT;
