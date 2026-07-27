-- Migration: core_auth_membership_functions
-- Date: 2026-07-27
-- Purpose: Rewrite core authorization, app-context and tenant-membership functions
--   in forgecircle_ssot to reference the target schema natively and use the
--   canonical permission model (platform_memberships.platform_role,
--   tenant_memberships.tenant_role, role_permissions, permissions, etc.).

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

-- 1. App context -----------------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.get_app_context()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public'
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
    'feature_key', tff.flag_key,
    'is_enabled', tff.enabled,
    'tier', NULL
  )) INTO v_entitlements
  FROM tenant_feature_flags tff
  WHERE tff.tenant_id = v_tenant_id AND tff.enabled = true;

  SELECT COALESCE(max(extract(epoch from tff.created_at))::bigint, 0) INTO v_entitlement_version
  FROM tenant_feature_flags tff WHERE tff.tenant_id = v_tenant_id;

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
    'is_platform_admin', v_platform_role IN ('platform_owner', 'platform_admin')
  );
END;
$function$;

-- 2. Permission aggregation --------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.get_my_permissions(p_tenant_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public'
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

  SELECT platform_role INTO v_platform_role
  FROM platform_memberships
  WHERE user_id = v_user_id AND is_active = true
  ORDER BY CASE platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 WHEN 'implementation_officer' THEN 3 END
  LIMIT 1;

  IF v_platform_role = 'platform_owner' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permissions;
    RETURN jsonb_build_object(
      'platform_role', v_platform_role,
      'tenant_role', null,
      'permissions', v_permissions,
      'is_platform_owner', true,
      'is_platform_admin', v_platform_role IN ('platform_owner','platform_admin')
    );
  END IF;

  v_effective_tenant_id := COALESCE(p_tenant_id, current_tenant_id());

  SELECT tm.tenant_role INTO v_tenant_role
  FROM tenant_memberships tm
  WHERE tm.user_id = v_user_id AND tm.tenant_id = v_effective_tenant_id AND tm.is_active = true
  LIMIT 1;

  IF v_tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permissions;
  ELSEIF v_tenant_role IS NOT NULL THEN
    SELECT jsonb_agg(DISTINCT p.name) INTO v_permissions
    FROM role_permissions rp
    JOIN permissions p ON p.id = rp.permission_id
    JOIN roles r ON r.id = rp.role_id
    WHERE r.name = v_tenant_role::text;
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

-- 3. Tenant admin checks -----------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
SET row_security TO 'off'
AS $function$
  SELECT COALESCE(
    (SELECT true
     FROM tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = current_tenant_id()
       AND tm.is_active = true
       AND tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin')),
    false
  );
$function$;

CREATE OR REPLACE FUNCTION forgecircle_ssot.is_institute_owner(p_user_id uuid DEFAULT NULL::uuid, p_tenant_id uuid DEFAULT NULL::uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM tenant_memberships tm
    WHERE tm.user_id = COALESCE(p_user_id, auth.uid())
      AND tm.tenant_id = COALESCE(p_tenant_id, current_tenant_id())
      AND tm.tenant_role = 'institute_owner'
      AND tm.is_active = true
  );
$function$;

-- 4. Tenant context switch ---------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.set_current_tenant(p_tenant_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_has_access boolean := false;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN false;
  END IF;

  IF is_platform_admin(v_user_id) THEN
    v_has_access := true;
  ELSE
    SELECT EXISTS (
      SELECT 1 FROM tenant_memberships tm
      WHERE tm.user_id = v_user_id
        AND tm.tenant_id = p_tenant_id
        AND tm.is_active = true
    ) INTO v_has_access;
  END IF;

  IF NOT v_has_access THEN
    RETURN false;
  END IF;

  PERFORM set_config('app.current_tenant_id', p_tenant_id::text, true);
  RETURN true;
END;
$function$;

-- 5. authorize --------------------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.authorize(p_permission text, p_tenant_id uuid DEFAULT NULL::uuid, p_resource_tenant_id uuid DEFAULT NULL::uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_service_role boolean := false;
  v_platform_role platform_role_enum;
  v_tenant_role tenant_role_enum;
  v_module_scope jsonb;
  v_effective_tenant_id uuid;
BEGIN
  BEGIN
    v_is_service_role := (current_setting('request.jwt.claims', true)::jsonb ->> 'role') = 'service_role';
  EXCEPTION WHEN OTHERS THEN
    v_is_service_role := false;
  END;

  IF v_is_service_role THEN
    RETURN true;
  END IF;

  IF v_user_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT platform_role INTO v_platform_role
  FROM platform_memberships
  WHERE user_id = v_user_id AND is_active = true
  ORDER BY CASE platform_role
    WHEN 'platform_owner' THEN 1
    WHEN 'platform_admin' THEN 2
    WHEN 'implementation_officer' THEN 3
  END
  LIMIT 1;

  IF v_platform_role = 'platform_owner' THEN
    RETURN true;
  END IF;

  IF v_platform_role = 'platform_admin' AND p_tenant_id IS NULL THEN
    RETURN true;
  END IF;

  v_effective_tenant_id := COALESCE(p_resource_tenant_id, p_tenant_id);

  IF v_effective_tenant_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT tm.tenant_role, tm.module_scope INTO v_tenant_role, v_module_scope
  FROM tenant_memberships tm
  WHERE tm.user_id = v_user_id
    AND tm.tenant_id = v_effective_tenant_id
    AND tm.is_active = true
  LIMIT 1;

  IF v_tenant_role IS NULL THEN
    IF v_platform_role = 'implementation_officer' THEN
      SELECT pm.assigned_tenant_id INTO v_effective_tenant_id
      FROM platform_memberships pm
      WHERE pm.user_id = v_user_id
        AND pm.platform_role = 'implementation_officer'
        AND pm.is_active = true
        AND pm.assigned_tenant_id = v_effective_tenant_id
      LIMIT 1;
      IF FOUND THEN
        v_tenant_role := 'admin'::tenant_role_enum;
      ELSE
        RETURN false;
      END IF;
    ELSE
      RETURN false;
    END IF;
  END IF;

  IF v_tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN
    RETURN true;
  END IF;

  IF v_tenant_role IS NOT NULL AND p_permission IS NOT NULL THEN
    IF EXISTS (
      SELECT 1 FROM role_permissions rp
      JOIN roles r ON r.id = rp.role_id
      WHERE r.name = v_tenant_role::text
        AND rp.permission_id IN (
          SELECT id FROM permissions WHERE name = p_permission
        )
    ) THEN
      RETURN true;
    END IF;

    IF EXISTS (
      SELECT 1 FROM feature_role_permissions frp
      WHERE frp.role = v_tenant_role::text
        AND frp.permission_key = p_permission
    ) THEN
      RETURN true;
    END IF;
  END IF;

  RETURN false;
END;
$function$;

-- 6. can_access_feature ----------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.can_access_feature(p_feature_key text, p_action text DEFAULT 'view'::text)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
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
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason)
      VALUES (NULL, p_feature_key, p_action, false, v_reason);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT role INTO v_user_role
  FROM profiles
  WHERE id = v_user_id;

  IF v_user_role IS NULL THEN
    v_result := false;
    v_reason := 'profile_not_found';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  v_tenant_id := current_tenant_id();
  SELECT tenant_role INTO v_effective_role
  FROM tenant_memberships
  WHERE user_id = v_user_id
    AND tenant_id = v_tenant_id
    AND is_active = true;

  v_effective_role := COALESCE(v_effective_role, v_user_role);

  IF v_user_role IN ('admin', 'super_admin') OR v_effective_role IN ('admin', 'super_admin', 'tenant_admin', 'institute_owner') THEN
    v_result := true;
    v_reason := 'admin_bypass';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT enabled INTO v_global_enabled
  FROM feature_flags
  WHERE key = p_feature_key;

  IF v_global_enabled IS NOT true THEN
    v_result := false;
    v_reason := 'feature_disabled';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM feature_catalog WHERE feature_key = p_feature_key
  ) INTO v_is_catalogued;

  IF NOT v_is_catalogued THEN
    v_result := true;
    v_reason := 'uncatalogued_global_enabled';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT COALESCE(enabled, false) INTO v_multi_tenant_enabled
  FROM feature_flags
  WHERE key = 'multi_tenant_enabled';

  IF NOT v_multi_tenant_enabled THEN
    v_result := true;
    v_reason := 'single_tenant_catalogued';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  IF v_tenant_id IS NULL THEN
    v_result := false;
    v_reason := 'no_tenant_context';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, NULL);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.status = 'active'
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  ) INTO v_is_entitled;

  IF NOT v_is_entitled THEN
    v_result := false;
    v_reason := 'not_entitled';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT COUNT(*) INTO v_permission_count
  FROM feature_role_permissions
  WHERE feature_key = p_feature_key;

  IF v_permission_count = 0 THEN
    v_result := true;
    v_reason := 'no_role_permissions_defined';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  v_result := EXISTS (
    SELECT 1
    FROM feature_role_permissions
    WHERE feature_key = p_feature_key
      AND role = v_effective_role
      AND (permission_key = p_action OR permission_key LIKE p_action || ':%')
  );
  v_reason := CASE WHEN v_result THEN 'role_permission_granted' ELSE 'role_permission_denied' END;
  BEGIN
    INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
    VALUES (v_user_id, p_feature_key, p_action, v_result, v_reason, v_tenant_id);
  EXCEPTION WHEN OTHERS THEN NULL; END;

  RETURN v_result;
END;
$function$;

-- 7. Tenant member management ------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.add_tenant_member(p_tenant_id uuid, p_user_id uuid, p_role text DEFAULT 'member'::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
DECLARE
  v_tenant_role tenant_role_enum;
BEGIN
  IF NOT (is_platform_admin() OR is_admin_like() OR authorize('tenant.members.manage', p_tenant_id)) THEN
    RAISE EXCEPTION 'Only admins can add tenant members';
  END IF;

  v_tenant_role := CASE p_role
    WHEN 'admin' THEN 'tenant_admin'::tenant_role_enum
    WHEN 'member' THEN 'alumni'::tenant_role_enum
    ELSE p_role::tenant_role_enum
  END;

  INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role)
  VALUES (p_tenant_id, p_user_id, v_tenant_role)
  ON CONFLICT (tenant_id, user_id) DO UPDATE
    SET tenant_role = EXCLUDED.tenant_role;
END;
$function$;

CREATE OR REPLACE FUNCTION forgecircle_ssot.remove_tenant_member(p_tenant_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT (is_platform_admin() OR is_admin_like() OR authorize('tenant.members.manage', p_tenant_id)) THEN
    RAISE EXCEPTION 'Only admins can remove tenant members';
  END IF;

  DELETE FROM tenant_memberships
  WHERE tenant_id = p_tenant_id AND user_id = p_user_id;
END;
$function$;

DROP FUNCTION IF EXISTS forgecircle_ssot.create_tenant_invitation(uuid, text, text);

CREATE FUNCTION forgecircle_ssot.create_tenant_invitation(p_tenant_id uuid, p_email text, p_role text DEFAULT 'member'::text)
RETURNS tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation tenant_invitations%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501'; END IF;
  IF NOT check_ip_rate_limit('tenant_invite_' || v_user_id::text, 10, 60) THEN
    RAISE EXCEPTION 'Rate limit exceeded for invitations' USING ERRCODE = '42901';
  END IF;
  SELECT EXISTS (SELECT 1 FROM tenant_memberships WHERE user_id = v_user_id AND tenant_id = p_tenant_id AND is_active = true AND tenant_role IN ('tenant_admin','institute_owner','admin')) INTO v_is_admin;
  IF NOT v_is_admin THEN RAISE EXCEPTION 'Only institution admins can invite members' USING ERRCODE = '42501'; END IF;
  INSERT INTO tenant_invitations (tenant_id, email, role, invited_by)
  VALUES (p_tenant_id, lower(trim(p_email)), p_role, v_user_id)
  RETURNING * INTO v_invitation;
  RETURN v_invitation;
END;
$function$;

-- 8. Triggers ---------------------------------------------------------------
CREATE OR REPLACE FUNCTION forgecircle_ssot.trg_ensure_default_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NOT EXISTS (
      SELECT 1 FROM tenant_memberships
      WHERE user_id = NEW.user_id AND is_default = true
    ) THEN
      NEW.is_default := true;
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.is_default = true AND NEW.is_default = false THEN
      IF NOT EXISTS (
        SELECT 1 FROM tenant_memberships
        WHERE user_id = NEW.user_id
          AND is_default = true
          AND id <> NEW.id
      ) THEN
        NEW.is_default := true;
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION forgecircle_ssot.handle_new_user_tenant_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_tenant_id uuid;
  v_role text;
  v_tenant_role tenant_role_enum;
  v_existing_count integer;
BEGIN
  v_role := COALESCE(NEW.role::text, 'student');
  v_tenant_role := CASE v_role
    WHEN 'super_admin' THEN 'tenant_admin'::tenant_role_enum
    WHEN '_deprecated_mentor' THEN 'mentor'::tenant_role_enum
    ELSE v_role::tenant_role_enum
  END;
  v_tenant_id := COALESCE(NEW.tenant_id, v_default_tenant);

  SELECT count(*) INTO v_existing_count
  FROM tenant_memberships tm
  WHERE tm.tenant_id = v_tenant_id
    AND tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role, is_active)
      VALUES (v_tenant_id, NEW.id, v_tenant_role, true)
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'handle_new_user_tenant_membership failed for user_id=% error=% sqlstate=%',
        NEW.id, SQLERRM, SQLSTATE;
    END;
  END IF;

  RETURN NEW;
END;
$function$;

-- Grants for recreated SECURITY DEFINER functions
REVOKE EXECUTE ON FUNCTION forgecircle_ssot.create_tenant_invitation(uuid, text, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.create_tenant_invitation(uuid, text, text) TO authenticated, service_role;
