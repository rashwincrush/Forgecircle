-- Migration: Fix get_tenant_detail to use actual public.tenant_memberships and
-- public.tenant_entitlements columns (no created_at, status, or billing_cycle).
-- Date: 2026-07-31

BEGIN;

CREATE OR REPLACE FUNCTION public.get_tenant_detail(p_tenant_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF NOT (
    public.has_platform_permission('platform.tenants.manage')
    OR public.has_platform_permission('platform.entitlements.manage')
  ) THEN
    RAISE EXCEPTION 'Permission denied' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'tenant', row_to_json(t),
    'members', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id', tm.id,
        'full_name', p.full_name,
        'email', p.email,
        'tenant_role', tm.tenant_role,
        'created_at', tm.granted_at
      )), '[]'::jsonb)
      FROM public.tenant_memberships tm
      JOIN public.profiles p ON p.id = tm.user_id
      WHERE tm.tenant_id = p_tenant_id AND tm.is_active = true
    ),
    'entitlements', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id', te.id,
        'package_id', te.package_id,
        'package_key', pkg.package_key,
        'display_name', pkg.display_name,
        'package_type', pkg.package_type,
        'is_addon', pkg.package_type = 'addon',
        'status', CASE WHEN te.is_active THEN 'active' ELSE 'inactive' END,
        'billing_cycle', CASE
          WHEN te.expires_at IS NOT NULL
            AND te.starts_at IS NOT NULL
            AND (te.expires_at - te.starts_at) > interval '45 days'
          THEN 'annual'
          ELSE 'monthly'
        END,
        'current_period_end', te.expires_at
      )), '[]'::jsonb)
      FROM public.tenant_entitlements te
      JOIN public.packages pkg ON pkg.id = te.package_id
      WHERE te.tenant_id = p_tenant_id
    ),
    'activity', '[]'::jsonb
  )
  INTO v_result
  FROM public.tenants t
  WHERE t.id = p_tenant_id;

  RETURN v_result;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_tenant_detail(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_tenant_detail(uuid) TO authenticated, service_role;

COMMIT;
