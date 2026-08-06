-- Migration: 20260808_000001_package_role_exclusion_placement_officer
-- Purpose: Exclude placement_officer from the alumni_connect package while
--          preserving access in placements, complete_campus, and any other
--          active package that does not exclude the role.
--
-- Approach: Use packages.metadata.excluded_roles JSONB array. Entitlement
--           functions are updated to treat a feature as unavailable for a role
--           when every active package that includes the feature excludes that
--           role.

DO $$
DECLARE
  v_can_def text;
  v_get_def text;
  v_old_can text;
  v_new_can text;
  v_old_get text;
  v_new_get text;
BEGIN
  -- 1. Add excluded_roles metadata to the alumni_connect package
  UPDATE public.packages
  SET metadata = jsonb_set(
    COALESCE(metadata, '{}'::jsonb),
    '{excluded_roles}',
    '["placement_officer"]'::jsonb,
    true
  )
  WHERE package_key = 'alumni_connect';

  -- 2. Patch can_access_feature to respect package-level role exclusions
  v_can_def := pg_get_functiondef('public.can_access_feature(text, text)'::regprocedure);

  v_old_can := $old_can$
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  ) INTO v_is_entitled;
$old_can$;

  v_new_can := $new_can$
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    JOIN packages p ON p.id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
      AND NOT (
        p.metadata ? 'excluded_roles'
        AND v_effective_role IS NOT NULL
        AND p.metadata->'excluded_roles' ? v_effective_role
      )
  ) INTO v_is_entitled;
$new_can$;

  IF position(v_old_can in v_can_def) = 0 THEN
    RAISE EXCEPTION 'can_access_feature old entitlement block not found';
  END IF;

  EXECUTE replace(v_can_def, v_old_can, v_new_can);

  -- 3. Patch get_app_context entitlements query
  v_get_def := pg_get_functiondef('public.get_app_context()'::regprocedure);

  v_old_get := $old_get$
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
    AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
    AND pf.is_included = true;
$old_get$;

  v_new_get := $new_get$
  SELECT jsonb_agg(DISTINCT jsonb_build_object(
    'feature_key', pf.feature_key,
    'is_enabled', pf.is_included,
    'is_addon', pf.is_addon,
    'module', fc.module,
    'display_name', fc.display_name
  )) INTO v_entitlements
  FROM tenant_entitlements te
  JOIN package_features pf ON pf.package_id = te.package_id
  JOIN packages p ON p.id = te.package_id
  LEFT JOIN feature_catalog fc ON fc.feature_key = pf.feature_key
  WHERE te.tenant_id = v_tenant_id
    AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
    AND pf.is_included = true
    AND NOT (
      p.metadata ? 'excluded_roles'
      AND COALESCE(v_tenant_role, v_platform_role) IS NOT NULL
      AND p.metadata->'excluded_roles' ? COALESCE(v_tenant_role, v_platform_role)
    );
$new_get$;

  IF position(v_old_get in v_get_def) = 0 THEN
    RAISE EXCEPTION 'get_app_context old entitlements block not found';
  END IF;

  EXECUTE replace(v_get_def, v_old_get, v_new_get);
END $$;

-- 4. Replace get_entitled_features with a role-aware version
CREATE OR REPLACE FUNCTION public.get_entitled_features()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_tenant_role text;
  v_platform_role text;
  v_effective_role text;
  v_result jsonb;
  v_package_features jsonb;
  v_tenant_overrides jsonb;
BEGIN
  v_tenant_id := current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN '{}'::jsonb;
  END IF;

  IF v_user_id IS NOT NULL THEN
    SELECT tm.tenant_role::text INTO v_tenant_role
    FROM tenant_memberships tm
    WHERE tm.user_id = v_user_id
      AND tm.tenant_id = v_tenant_id
      AND tm.is_active = true
    LIMIT 1;

    SELECT pm.platform_role::text INTO v_platform_role
    FROM platform_memberships pm
    WHERE pm.user_id = v_user_id AND pm.is_active = true
    ORDER BY CASE pm.platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 ELSE 3 END
    LIMIT 1;
  END IF;

  v_effective_role := COALESCE(v_tenant_role, v_platform_role);

  SELECT COALESCE(jsonb_object_agg(pf.feature_key, pf.is_included), '{}'::jsonb)
  INTO v_package_features
  FROM package_features pf
  JOIN tenant_entitlements te ON te.package_id = pf.package_id
  JOIN packages p ON p.id = te.package_id
  WHERE te.tenant_id = v_tenant_id
    AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
    AND NOT (
      p.metadata ? 'excluded_roles'
      AND v_effective_role IS NOT NULL
      AND p.metadata->'excluded_roles' ? v_effective_role
    );

  SELECT COALESCE(jsonb_object_agg(tff.flag_key, tff.enabled), '{}'::jsonb)
  INTO v_tenant_overrides
  FROM tenant_feature_flags tff
  WHERE tff.tenant_id = v_tenant_id
    AND tff.overrides_global = true;

  v_result := COALESCE(v_package_features, '{}'::jsonb) || COALESCE(v_tenant_overrides, '{}'::jsonb);
  RETURN v_result;
END;
$function$;
