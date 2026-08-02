CREATE OR REPLACE FUNCTION public.can_access_feature(p_feature_key text, p_action text DEFAULT 'view'::text)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_platform_role text;
  v_tenant_id uuid;
  v_tenant_role text;
  v_effective_role text;
  v_is_catalogued boolean;
  v_global_enabled boolean;
  v_is_entitled boolean;
  v_permission_count int;
  v_multi_tenant_enabled boolean;
  v_has_feature_perm boolean;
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

  -- Canonical: platform role from platform_memberships
  SELECT pm.platform_role::text INTO v_platform_role
  FROM platform_memberships pm
  WHERE pm.user_id = v_user_id AND pm.is_active = true
  ORDER BY CASE pm.platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 ELSE 3 END
  LIMIT 1;

  v_tenant_id := current_tenant_id();

  -- Canonical: tenant role from tenant_memberships
  SELECT tm.tenant_role::text INTO v_tenant_role
  FROM tenant_memberships tm
  WHERE tm.user_id = v_user_id
    AND tm.tenant_id = v_tenant_id
    AND tm.is_active = true;

  v_effective_role := COALESCE(v_tenant_role, v_platform_role);

  IF v_effective_role IS NULL THEN
    v_result := false;
    v_reason := 'no_active_membership';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  -- Admin bypass: platform owner and tenant admins always have access
  IF v_platform_role = 'platform_owner'
     OR v_tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN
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

  -- Platform staff (non-owner) and platform support: require at least one feature permission
  IF v_platform_role IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM feature_permission_requirements fpr
      JOIN permission_catalog pc ON pc.id = fpr.permission_id
      WHERE fpr.feature_key = p_feature_key
        AND pc.name IN (
          SELECT jsonb_array_elements_text(COALESCE(get_my_permissions(v_tenant_id)->'permissions', '[]'::jsonb))
        )
    ) INTO v_has_feature_perm;

    IF v_has_feature_perm THEN
      v_result := true;
      v_reason := 'platform_permission_granted';
      BEGIN
        INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
        VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
      EXCEPTION WHEN OTHERS THEN NULL; END;
      RETURN v_result;
    END IF;

    SELECT COUNT(*) INTO v_permission_count
    FROM feature_permission_requirements
    WHERE feature_key = p_feature_key;

    IF v_permission_count = 0 THEN
      v_result := true;
      v_reason := 'no_feature_permission_requirements';
      BEGIN
        INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
        VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
      EXCEPTION WHEN OTHERS THEN NULL; END;
      RETURN v_result;
    END IF;

    v_result := false;
    v_reason := 'platform_permission_denied';
    BEGIN
      INSERT INTO feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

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

  -- Canonical entitlement check: tenant_entitlements -> package_features
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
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

  -- feature_role_permissions is a derived, non-authoritative projection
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
