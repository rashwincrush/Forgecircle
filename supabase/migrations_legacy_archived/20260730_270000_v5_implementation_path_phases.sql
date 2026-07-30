-- Migration: v5 Implementation Path (Phases 1-4)
-- Objective: Close gaps across the 6-phase implementation path:
--   - Phase 1: deprecated tenant roles are already hidden from canonical UI
--     constants; this migration marks them deprecated in role_catalog.
--   - Phase 2: wire feature_role_permissions for the 16 product features
--     across all 7 active tenant roles + 5 active platform roles.
--   - Phase 3: ensure assign_tenant_role sets/preserves module_scope default
--     ["all"] and expose an overload that accepts a scope array.
--   - Phase 4: add activate_package_for_tenant() to create entitlement and
--     refresh the tenant seat pool in a single call.

BEGIN;

-- 1. Phase 1: flag deprecated roles in role_catalog (no enum removal yet)
ALTER TABLE role_catalog ADD COLUMN IF NOT EXISTS is_deprecated boolean NOT NULL DEFAULT false;

UPDATE role_catalog
SET is_deprecated = true
WHERE name IN ('moderator', 'staff', 'faculty', 'recruiter', 'mentor', 'viewer');

-- 2. Phase 2: wire feature_role_permissions for the 16 product features
WITH product_features AS (
  SELECT feature_key FROM feature_catalog WHERE module = 'product'
),
active_roles AS (
  SELECT unnest(ARRAY[
    'institute_owner', 'tenant_admin', 'admin', 'placement_officer',
    'alumni', 'student', 'employer',
    'platform_owner', 'platform_admin', 'implementation_officer',
    'customer_success_manager', 'account_manager'
  ]) AS role
)
INSERT INTO feature_role_permissions (feature_key, role, permission_key)
SELECT pf.feature_key, ar.role, 'view'
FROM product_features pf
CROSS JOIN active_roles ar
ON CONFLICT ON CONSTRAINT feature_role_permissions_feature_key_role_permission_key_key
DO NOTHING;

-- 3. Phase 3: assign_tenant_role now sets/preserves module_scope
DROP FUNCTION IF EXISTS public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text);
DROP FUNCTION IF EXISTS public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text, jsonb);

CREATE OR REPLACE FUNCTION public.assign_tenant_role(
  p_tenant_id uuid,
  p_target_user_id uuid,
  p_new_role public.tenant_role_enum,
  p_reason text DEFAULT NULL,
  p_module_scope jsonb DEFAULT '["all"]'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role public.tenant_role_enum;
  v_module_scope jsonb := COALESCE(p_module_scope, '["all"]'::jsonb);
BEGIN
  IF NOT is_service_role() AND NOT can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority',
      p_new_role, p_tenant_id USING ERRCODE = '42501';
  END IF;

  SELECT tenant_role INTO v_previous_role
  FROM tenant_memberships
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id
    AND is_active = true
  LIMIT 1;

  INSERT INTO tenant_memberships (
    tenant_id, user_id, tenant_role, module_scope, granted_by, granted_at
  )
  VALUES (
    p_tenant_id, p_target_user_id, p_new_role, v_module_scope, v_assignor_id, now()
  )
  ON CONFLICT (tenant_id, user_id) WHERE is_active = true
  DO UPDATE SET
    tenant_role = EXCLUDED.tenant_role,
    module_scope = EXCLUDED.module_scope,
    granted_by = EXCLUDED.granted_by,
    granted_at = EXCLUDED.granted_at,
    updated_at = now();

  INSERT INTO role_assignment_log (
    tenant_id, target_user_id, assigned_role, previous_role, assigned_by,
    assignment_type, reason
  )
  VALUES (
    p_tenant_id, p_target_user_id, p_new_role::text, v_previous_role::text,
    v_assignor_id, 'grant', p_reason
  );
END;
$function$;

-- 4. Phase 4: package activation convenience function
CREATE OR REPLACE FUNCTION public.activate_package_for_tenant(
  p_tenant_id uuid,
  p_package_key text,
  p_billing_cycle text DEFAULT 'annual',
  p_is_addon boolean DEFAULT false
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_package_id uuid;
  v_entitlement_id uuid;
  v_period_end timestamptz;
BEGIN
  IF NOT is_service_role() AND NOT is_super_admin() THEN
    RAISE EXCEPTION 'Package activation requires super admin or service role'
      USING ERRCODE = '42501';
  END IF;

  SELECT id INTO v_package_id
  FROM packages
  WHERE package_key = p_package_key
  LIMIT 1;

  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Package not found: %', p_package_key
      USING ERRCODE = 'P0002';
  END IF;

  v_period_end := now() + CASE
    WHEN p_billing_cycle = 'monthly' THEN interval '1 month'
    ELSE interval '1 year'
  END;

  -- Deactivate any existing active base entitlement before activating a new one
  IF NOT p_is_addon THEN
    UPDATE tenant_entitlements te
    SET status = 'cancelled', updated_at = now()
    FROM packages p
    WHERE te.package_id = p.id
      AND te.tenant_id = p_tenant_id
      AND te.status = 'active'
      AND te.is_addon = false
      AND p.package_type = 'base';
  END IF;

  IF p_is_addon THEN
    INSERT INTO tenant_entitlements (
      tenant_id, package_id, status, billing_cycle, is_addon,
      current_period_start, current_period_end
    )
    VALUES (
      p_tenant_id, v_package_id, 'active', p_billing_cycle, true,
      now(), v_period_end
    )
    RETURNING id INTO v_entitlement_id;
  ELSE
    INSERT INTO tenant_entitlements (
      tenant_id, package_id, status, billing_cycle, is_addon,
      current_period_start, current_period_end
    )
    VALUES (
      p_tenant_id, v_package_id, 'active', p_billing_cycle, false,
      now(), v_period_end
    )
    ON CONFLICT (tenant_id, package_id) WHERE status = 'active' AND is_addon = false
    DO UPDATE SET
      status = 'active',
      billing_cycle = EXCLUDED.billing_cycle,
      is_addon = false,
      current_period_start = EXCLUDED.current_period_start,
      current_period_end = EXCLUDED.current_period_end,
      updated_at = now()
    RETURNING id INTO v_entitlement_id;
  END IF;

  PERFORM public.refresh_tenant_seat_pool(p_tenant_id);

  RETURN v_entitlement_id;
END;
$function$;

-- 5. Lock down new SECURITY DEFINER functions: do not allow anon/PUBLIC EXECUTE
REVOKE EXECUTE ON FUNCTION public.activate_package_for_tenant(uuid, text, text, boolean) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text, jsonb) FROM anon, PUBLIC;

-- 6. Refresh active tenant seat pools so new module_scope and activation logic are current
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT id FROM public.tenants LOOP
    PERFORM public.refresh_tenant_seat_pool(r.id);
  END LOOP;
END $$;

COMMIT;
