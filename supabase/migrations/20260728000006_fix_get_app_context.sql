-- Fix get_app_context entitlements join: package_features does not have
-- feature_key / is_included / is_addon columns; the canonical join is
-- package_features.feature_id -> feature_catalog.id.
CREATE OR REPLACE FUNCTION public.get_app_context()
RETURNS jsonb
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
  v_uid uuid := auth.uid();
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('authenticated', false);
  END IF;

  SELECT jsonb_build_object(
    'authenticated', true,
    'user_id', v_uid,
    'active_tenant_id', public.current_tenant_id(),
    'platform_roles', (
      SELECT jsonb_agg(jsonb_build_object(
        'role', pm.platform_role::text,
        'is_active', pm.is_active
      ))
      FROM public.platform_memberships pm
      WHERE pm.user_id = v_uid AND pm.is_active = true
    ),
    'tenant_roles', (
      SELECT jsonb_agg(jsonb_build_object(
        'tenant_id', tm.tenant_id,
        'role', tm.tenant_role::text,
        'is_default', tm.is_default,
        'is_active', tm.is_active
      ))
      FROM public.tenant_memberships tm
      WHERE tm.user_id = v_uid AND tm.is_active = true
    ),
    'permissions', (
      SELECT jsonb_agg(DISTINCT pc.name)
      FROM (
        SELECT pc.name
        FROM public.platform_memberships pm
        JOIN public.role_permissions rp ON rp.role_id = (
          SELECT rc.id FROM public.role_catalog rc WHERE rc.name = pm.platform_role::text
        )
        JOIN public.permission_catalog pc ON pc.id = rp.permission_id
        WHERE pm.user_id = v_uid AND pm.is_active = true
        UNION ALL
        SELECT pc.name
        FROM public.tenant_memberships tm
        JOIN public.role_permissions rp ON rp.role_id = (
          SELECT rc.id FROM public.role_catalog rc WHERE rc.name = tm.tenant_role::text
        )
        JOIN public.permission_catalog pc ON pc.id = rp.permission_id
        WHERE tm.user_id = v_uid AND tm.is_active = true
      ) pc
    ),
    'entitlements', (
      SELECT jsonb_agg(DISTINCT jsonb_build_object(
        'feature_key', fc.feature_key,
        'is_enabled', true,
        'is_addon', false,
        'display_name', fc.display_name
      ))
      FROM public.tenant_entitlements te
      JOIN public.package_features pf ON pf.package_id = te.package_id
      JOIN public.feature_catalog fc ON fc.id = pf.feature_id
      WHERE te.is_active = true
        AND te.tenant_id = public.current_tenant_id()
        AND (te.expires_at IS NULL OR te.expires_at > now())
        AND fc.is_active = true
    )
  ) INTO v_result;

  RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.get_app_context() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_app_context() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_app_context() TO service_role;
