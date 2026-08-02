-- Migration: 20260801_060000_platform_admin_authz_canonicalization
-- Purpose: Canonicalize get_my_permissions for platform_admin and platform staff;
--          allow platform.entitlements.manage to write tenant_entitlements.
-- Author: Devin under forge-router Fix Mode

-- 1. get_my_permissions: use role_permissions as the SSOT for platform staff,
--    not the blanket is_platform_level=true or all-permissions grants.
--    platform_owner still receives the full catalog by design.
CREATE OR REPLACE FUNCTION public.get_my_permissions(p_tenant_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_platform_role platform_role_enum;
  v_tenant_id uuid;
  v_tenant_role tenant_role_enum;
  v_permissions jsonb := '[]'::jsonb;
  v_tenant_perms jsonb;
  v_effective_tenant_id uuid;
BEGIN
  IF v_user_id IS NULL THEN RETURN '[]'::jsonb; END IF;

  SELECT platform_role INTO v_platform_role
  FROM platform_memberships
  WHERE user_id = v_user_id AND is_active = true
  ORDER BY CASE platform_role
    WHEN 'platform_owner' THEN 1
    WHEN 'platform_admin' THEN 2
    WHEN 'customer_success_manager' THEN 3
    WHEN 'account_manager' THEN 4
    WHEN 'implementation_officer' THEN 5
    WHEN 'platform_support' THEN 6
    ELSE 7
  END
  LIMIT 1;

  v_effective_tenant_id := COALESCE(p_tenant_id, current_tenant_id());

  IF v_effective_tenant_id IS NOT NULL THEN
    SELECT tenant_role INTO v_tenant_role
    FROM tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_effective_tenant_id
      AND is_active = true
    LIMIT 1;
  END IF;

  IF v_platform_role = 'platform_owner' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog;
  ELSIF v_platform_role IS NOT NULL THEN
    SELECT jsonb_agg(DISTINCT pc.name) INTO v_permissions
    FROM role_permissions rp
    JOIN role_catalog rc ON rc.id = rp.role_id
    JOIN permission_catalog pc ON pc.id = rp.permission_id
    WHERE rc.name = v_platform_role::text;
  END IF;

  IF v_tenant_role IS NOT NULL THEN
    SELECT jsonb_agg(DISTINCT pc.name) INTO v_tenant_perms
    FROM role_permissions rp
    JOIN role_catalog rc ON rc.id = rp.role_id
    JOIN permission_catalog pc ON pc.id = rp.permission_id
    WHERE rc.name = v_tenant_role::text;

    v_permissions := v_permissions || COALESCE(v_tenant_perms, '[]'::jsonb);

    -- Deduplicate after the merge
    SELECT jsonb_agg(DISTINCT elem) INTO v_permissions
    FROM jsonb_array_elements(v_permissions) AS elem;
  END IF;

  RETURN jsonb_build_object(
    'platform_role', v_platform_role,
    'tenant_role', v_tenant_role,
    'permissions', COALESCE(v_permissions, '[]'::jsonb),
    'is_platform_owner', v_platform_role = 'platform_owner',
    'is_platform_admin', v_platform_role IN ('platform_owner','platform_admin'),
    'tenant_id', v_effective_tenant_id
  );
END;
$function$;

-- 2. tenant_entitlements RLS: honor platform.entitlements.manage in addition to
--    tenant admin membership and service role.
ALTER POLICY tenant_entitlements_default_select
  ON public.tenant_entitlements
  USING (
    is_service_role()
    OR (
      EXISTS (
        SELECT 1
        FROM tenant_memberships tm
        WHERE tm.tenant_id = tenant_entitlements.tenant_id
          AND tm.user_id = (SELECT auth.uid())
          AND tm.is_active = true
      )
    )
    OR has_platform_permission('platform.entitlements.manage')
  );

ALTER POLICY tenant_entitlements_default_insert
  ON public.tenant_entitlements
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR has_platform_permission('platform.entitlements.manage')
  );

ALTER POLICY tenant_entitlements_default_update
  ON public.tenant_entitlements
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR has_platform_permission('platform.entitlements.manage')
  )
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR has_platform_permission('platform.entitlements.manage')
  );

ALTER POLICY tenant_entitlements_default_delete
  ON public.tenant_entitlements
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR has_platform_permission('platform.entitlements.manage')
  );
