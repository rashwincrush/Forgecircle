-- Migration: Epic 2 Phase 3 — Tenant List + Detail
-- Objective: Provide platform staff with tenant list and detail views.

BEGIN;

CREATE OR REPLACE FUNCTION public.get_tenants_list(
  p_query text DEFAULT NULL,
  p_limit integer DEFAULT 25,
  p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_total integer;
  v_items jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') THEN
    RAISE EXCEPTION 'Insufficient permissions' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*)::int INTO v_total
  FROM public.tenants
  WHERE (p_query IS NULL OR p_query = '' OR name ILIKE '%' || p_query || '%' OR slug ILIKE '%' || p_query || '%');

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', t.id,
      'name', t.name,
      'slug', t.slug,
      'plan', t.plan,
      'status', t.status,
      'primary_color', t.primary_color,
      'created_at', t.created_at,
      'updated_at', t.updated_at,
      'domain', t.domain,
      'base_package', p.display_name,
      'billing_cycle', te.billing_cycle,
      'owner_count', (SELECT COUNT(*)::int FROM public.tenant_memberships tm WHERE tm.tenant_id = t.id AND tm.tenant_role = 'institute_owner' AND tm.is_active = true),
      'member_count', (SELECT COUNT(*)::int FROM public.tenant_memberships tm WHERE tm.tenant_id = t.id AND tm.is_active = true)
    ) ORDER BY t.created_at DESC
  ), '[]'::jsonb) INTO v_items
  FROM (
    SELECT *
    FROM public.tenants
    WHERE (p_query IS NULL OR p_query = '' OR name ILIKE '%' || p_query || '%' OR slug ILIKE '%' || p_query || '%')
    ORDER BY created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) t
  LEFT JOIN public.tenant_entitlements te ON te.tenant_id = t.id AND te.status = 'active' AND te.is_addon = false
  LEFT JOIN public.packages p ON p.id = te.package_id;

  RETURN jsonb_build_object('total', v_total, 'items', v_items, 'limit', p_limit, 'offset', p_offset);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_tenant_detail(p_tenant_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant jsonb;
  v_entitlements jsonb;
  v_members jsonb;
  v_activity jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') THEN
    RAISE EXCEPTION 'Insufficient permissions' USING ERRCODE = '42501';
  END IF;

  SELECT to_jsonb(t) INTO v_tenant
  FROM public.tenants t
  WHERE t.id = p_tenant_id;

  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant not found' USING ERRCODE = '23503';
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', te.id,
      'package_key', p.package_key,
      'display_name', p.display_name,
      'package_type', p.package_type,
      'status', te.status,
      'billing_cycle', te.billing_cycle,
      'current_period_start', te.current_period_start,
      'current_period_end', te.current_period_end,
      'is_addon', te.is_addon
    ) ORDER BY p.package_type, p.tier_order
  ), '[]'::jsonb) INTO v_entitlements
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.tenant_id = p_tenant_id;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', tm.id,
      'user_id', tm.user_id,
      'full_name', pr.full_name,
      'email', pr.email,
      'tenant_role', tm.tenant_role,
      'is_active', tm.is_active,
      'is_default', tm.is_default,
      'created_at', tm.created_at
    ) ORDER BY tm.created_at DESC
  ), '[]'::jsonb) INTO v_members
  FROM public.tenant_memberships tm
  LEFT JOIN public.profiles pr ON pr.id = tm.user_id
  WHERE tm.tenant_id = p_tenant_id AND tm.is_active = true;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', al.id,
      'action', al.action,
      'entity_type', al.entity_type,
      'entity_id', al.entity_id,
      'details', al.details,
      'created_at', al.created_at,
      'actor_name', pr.full_name,
      'actor_email', pr.email
    ) ORDER BY al.created_at DESC
  ), '[]'::jsonb) INTO v_activity
  FROM public.activity_logs al
  LEFT JOIN public.profiles pr ON pr.id = al.profile_id
  WHERE al.tenant_id = p_tenant_id
  LIMIT 50;

  RETURN jsonb_build_object(
    'tenant', v_tenant,
    'entitlements', v_entitlements,
    'members', v_members,
    'activity', v_activity
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_tenants_list(text, integer, integer) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_detail(uuid) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.get_tenants_list(text, integer, integer) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_tenant_detail(uuid) FROM anon, PUBLIC;

COMMIT;
