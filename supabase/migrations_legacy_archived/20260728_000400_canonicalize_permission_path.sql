-- Migration: 20260728_000400_canonicalize_permission_path
-- Purpose: FW1-FW4 — Complete the canonical permission path.
--
-- Changes:
--   FW1: Add assign_platform_role RPC (uses can_manage_platform_role from P2)
--   FW2: Drop dead authorize() function
--   FW3: Rewrite get_my_permissions to use permission_catalog + role_catalog
--        (was reading legacy permissions/roles tables — SSOT violation)
--   FW4: Drop dead get_user_permissions and check_user_permission_bypass_rls
--        (not called from frontend, edge functions, or other DB functions)
--
-- Context: The canonical helpers (has_tenant_permission_for_user, etc.) already
--   use role_catalog + permission_catalog. But get_my_permissions (the function
--   that feeds permissions to the frontend via AuthContext) was still reading
--   the legacy permissions (16 rows) and roles (12 rows) tables instead of
--   permission_catalog (65 rows) and role_catalog (16 rows). This meant the
--   frontend was receiving an incomplete permission list.
--
-- Rollback: restore functions from git history; recreate authorize if needed.

-- FW1: assign_platform_role RPC ------------------------------------------------
CREATE OR REPLACE FUNCTION public.assign_platform_role(p_target_user_id uuid, p_new_role platform_role_enum, p_assigned_tenant_id uuid DEFAULT NULL::uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role platform_role_enum;
BEGIN
  -- Canonical hierarchy gate (uses can_manage_platform_role from P2).
  IF NOT is_service_role() AND NOT can_manage_platform_role(p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign platform role % — insufficient authority',
      p_new_role USING ERRCODE = '42501';
  END IF;

  -- Get previous role for audit (highest-priority active platform role)
  SELECT platform_role INTO v_previous_role
  FROM platform_memberships
  WHERE user_id = p_target_user_id
    AND is_active = true
  ORDER BY CASE platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 ELSE 3 END
  LIMIT 1;

  -- Deactivate all existing active platform memberships for this user
  -- (platform_memberships unique index is on (user_id, platform_role), so a
  -- user could have multiple roles; "assign" semantics = replace, not add)
  UPDATE platform_memberships
  SET is_active = false, revoked_at = now(), updated_at = now()
  WHERE user_id = p_target_user_id
    AND is_active = true;

  -- Insert the new membership
  INSERT INTO platform_memberships (user_id, platform_role, assigned_tenant_id, granted_by, granted_at)
  VALUES (p_target_user_id, p_new_role, p_assigned_tenant_id, v_assignor_id, now());

  -- Log the assignment (tenant_id = NULL for platform-level)
  INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)
  VALUES (NULL, p_target_user_id, p_new_role::text, v_previous_role::text, v_assignor_id, 'platform_grant', p_reason);
END;
$function$;

-- FW2: Drop dead authorize() function -----------------------------------------
DROP FUNCTION IF EXISTS public.authorize(text, uuid, uuid);

-- FW3: Rewrite get_my_permissions to use canonical catalog tables --------------
CREATE OR REPLACE FUNCTION public.get_my_permissions(p_tenant_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_platform_role platform_role_enum;
  v_tenant_role tenant_role_enum;
  v_permissions jsonb := '[]'::jsonb;
  v_effective_tenant_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN '[]'::jsonb;
  END IF;

  -- Canonical: platform role from platform_memberships
  SELECT platform_role INTO v_platform_role
  FROM platform_memberships
  WHERE user_id = v_user_id AND is_active = true
  ORDER BY CASE platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 WHEN 'implementation_officer' THEN 3 END
  LIMIT 1;

  -- Platform owner gets ALL canonical permissions
  IF v_platform_role = 'platform_owner' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog;
    RETURN jsonb_build_object(
      'platform_role', v_platform_role,
      'tenant_role', null,
      'permissions', v_permissions,
      'is_platform_owner', true,
      'is_platform_admin', v_platform_role IN ('platform_owner','platform_admin')
    );
  END IF;

  -- Platform admin gets all platform-level permissions
  IF v_platform_role = 'platform_admin' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions
    FROM permission_catalog WHERE is_platform_level = true;
    RETURN jsonb_build_object(
      'platform_role', v_platform_role,
      'tenant_role', null,
      'permissions', v_permissions,
      'is_platform_owner', false,
      'is_platform_admin', true
    );
  END IF;

  v_effective_tenant_id := COALESCE(p_tenant_id, current_tenant_id());

  -- Canonical: tenant role from tenant_memberships
  SELECT tm.tenant_role INTO v_tenant_role
  FROM tenant_memberships tm
  WHERE tm.user_id = v_user_id AND tm.tenant_id = v_effective_tenant_id AND tm.is_active = true
  LIMIT 1;

  -- Admin-like tenant roles get ALL canonical permissions
  IF v_tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog;
  -- Other roles get their specific permissions via canonical catalog
  ELSIF v_tenant_role IS NOT NULL THEN
    SELECT jsonb_agg(DISTINCT pc.name) INTO v_permissions
    FROM role_permissions rp
    JOIN permission_catalog pc ON pc.id = rp.permission_id
    JOIN role_catalog rc ON rc.id = rp.role_id
    WHERE rc.name = v_tenant_role::text;
  END IF;

  -- If user also has a platform role (e.g. implementation_officer), merge platform perms
  IF v_platform_role = 'implementation_officer' AND v_permissions IS NULL THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions
    FROM permission_catalog WHERE is_platform_level = true;
  ELSIF v_platform_role = 'implementation_officer' THEN
    SELECT v_permissions || COALESCE((
      SELECT jsonb_agg(DISTINCT name) FROM permission_catalog WHERE is_platform_level = true
    ), '[]'::jsonb) INTO v_permissions;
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

-- FW4: Drop dead get_user_permissions and check_user_permission_bypass_rls -----
DROP FUNCTION IF EXISTS public.get_user_permissions(uuid);
DROP FUNCTION IF EXISTS public.check_user_permission_bypass_rls(uuid, text);

-- Grants ----------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION public.assign_platform_role(uuid, platform_role_enum, uuid, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_my_permissions(uuid) TO authenticated, service_role;
