-- Migration: v5 Platform Roles — add customer_success_manager and account_manager
-- Objective: Expand platform_role_enum from 3 to 5 roles, add role_catalog rows
-- and permission mappings, and broaden get_app_context() so all platform staff can
-- access the admin console (gated by permissions, not just legacy flags).

BEGIN;

-- 1. Add missing platform role enum values
ALTER TYPE platform_role_enum ADD VALUE IF NOT EXISTS 'customer_success_manager';
ALTER TYPE platform_role_enum ADD VALUE IF NOT EXISTS 'account_manager';

-- 2. Insert new platform roles into role_catalog
INSERT INTO role_catalog (name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority)
VALUES
  ('customer_success_manager', 'Customer Success Manager', 'Proactive tenant health, renewal management, engagement analysis, at-risk intervention, QBRs', 'platform', true, false, false, 35),
  ('account_manager', 'Account Manager', 'Commercial relationships — renewals, expansion, upsell, contracting, pricing negotiation', 'platform', true, false, false, 40)
ON CONFLICT (name) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  layer = EXCLUDED.layer,
  is_platform_role = true,
  is_tenant_role = false,
  is_persona = false,
  priority = EXCLUDED.priority,
  updated_at = now();

-- 3. Map permissions to the new roles
--    customer_success_manager: tenant health + support + communication
INSERT INTO role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM role_catalog rc
CROSS JOIN permission_catalog pc
WHERE rc.name = 'customer_success_manager'
  AND pc.name IN (
    'platform.tenants.manage',
    'platform.support.access',
    'platform.email.send',
    'platform.email.send_templated'
  )
ON CONFLICT (role_id, permission_id) DO NOTHING;

--    account_manager: commercial + entitlements + pricing + communication
INSERT INTO role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM role_catalog rc
CROSS JOIN permission_catalog pc
WHERE rc.name = 'account_manager'
  AND pc.name IN (
    'platform.tenants.manage',
    'platform.entitlements.manage',
    'platform.packages.manage',
    'platform.email.send',
    'platform.email.send_templated'
  )
ON CONFLICT (role_id, permission_id) DO NOTHING;

-- 4. Broaden get_app_context() is_platform_admin flag to include all active platform staff
CREATE OR REPLACE FUNCTION public.get_app_context()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_platform_role text;
  v_tenant_id uuid;
  v_tenant_role text;
  v_permissions jsonb;
  v_entitlements jsonb;
  v_tenant_status text;
  v_tenant_name text;
  v_entitlement_version bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('authenticated', false);
  END IF;

  SELECT pm.platform_role::text INTO v_platform_role
  FROM platform_memberships pm
  WHERE pm.user_id = v_user_id AND pm.is_active = true
  ORDER BY CASE pm.platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 ELSE 3 END
  LIMIT 1;

  SELECT current_tenant_id() INTO v_tenant_id;

  IF v_tenant_id IS NOT NULL THEN
    SELECT tm.tenant_role::text INTO v_tenant_role
    FROM tenant_memberships tm
    WHERE tm.user_id = v_user_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true
    LIMIT 1;

    SELECT t.status::text, t.name INTO v_tenant_status, v_tenant_name
    FROM tenants t WHERE t.id = v_tenant_id;
  END IF;

  SELECT get_my_permissions(v_tenant_id)->'permissions' INTO v_permissions;

  SELECT jsonb_agg(DISTINCT jsonb_build_object(
    'feature_key', pf.feature_key,
    'is_enabled', pf.is_included,
    'is_addon', pf.is_addon,
    'module', fc.module,
    'display_name', fc.display_name
  )) INTO v_entitlements
  FROM tenant_entitlements te
  JOIN package_features pf ON pf.package_id = te.package_id
  LEFT JOIN feature_catalog fc ON fc.feature_key = pf.feature_key
  WHERE te.tenant_id = v_tenant_id
    AND te.status = 'active'
    AND pf.is_included = true;

  SELECT COALESCE(max(extract(epoch from te.updated_at))::bigint, 0) INTO v_entitlement_version
  FROM tenant_entitlements te
  WHERE te.tenant_id = v_tenant_id AND te.status = 'active';

  RETURN jsonb_build_object(
    'authenticated', true,
    'user_id', v_user_id,
    'platform_role', v_platform_role,
    'tenant_id', v_tenant_id,
    'tenant_name', v_tenant_name,
    'tenant_status', v_tenant_status,
    'tenant_role', v_tenant_role,
    'permissions', COALESCE(v_permissions, '[]'::jsonb),
    'entitlements', COALESCE(v_entitlements, '[]'::jsonb),
    'entitlement_version', v_entitlement_version,
    'is_platform_owner', v_platform_role = 'platform_owner',
    'is_platform_admin', v_platform_role IS NOT NULL
  );
END;
$function$;

COMMIT;
