-- Migration: Platform dashboard, tenant list, and tenant detail RPCs
-- Date: 2026-07-30

BEGIN;

-- 1. Platform dashboard summary
CREATE OR REPLACE FUNCTION public.get_platform_dashboard_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_total_tenants integer;
  v_active_tenants integer;
  v_total_users integer;
  v_mrr_cents integer;
  v_churn_risk integer;
  v_package_dist jsonb;
  v_health jsonb;
BEGIN
  IF NOT (
    public.has_platform_permission('platform.tenants.manage')
    OR public.has_platform_permission('platform.entitlements.manage')
    OR public.has_platform_permission('platform.packages.manage')
  ) THEN
    RAISE EXCEPTION 'Permission denied' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*), COUNT(*) FILTER (WHERE status = 'active')
  INTO v_total_tenants, v_active_tenants
  FROM public.tenants;

  SELECT COUNT(*)
  INTO v_total_users
  FROM public.profiles
  WHERE (is_deleted = false OR is_deleted IS NULL);

  -- MRR: monthly recurring revenue from active base entitlements
  -- For annual billing, approximate by price_annual_cents / 12
  SELECT COALESCE(SUM(
    CASE
      WHEN te.billing_cycle = 'monthly' THEN p.price_monthly_cents
      WHEN te.billing_cycle = 'annual' THEN p.price_annual_cents / 12
      ELSE p.price_monthly_cents
    END
  ), 0)::integer
  INTO v_mrr_cents
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.is_active = true
    AND p.package_type = 'base'
    AND p.is_default = false
    AND p.is_custom = false;

  -- Churn risk: active tenants whose base entitlement has expired
  SELECT COUNT(DISTINCT te.tenant_id)
  INTO v_churn_risk
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.is_active = true
    AND p.package_type = 'base'
    AND te.expires_at IS NOT NULL
    AND te.expires_at < now();

  -- Package distribution: public, sellable packages only
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'package_key', p.package_key,
    'display_name', p.display_name,
    'count', COALESCE(c.cnt, 0)
  )), '[]'::jsonb)
  INTO v_package_dist
  FROM public.packages p
  LEFT JOIN (
    SELECT te.package_id, COUNT(DISTINCT te.tenant_id) AS cnt
    FROM public.tenant_entitlements te
    WHERE te.is_active = true
    GROUP BY te.package_id
  ) c ON c.package_id = p.id
  WHERE p.is_active = true
    AND p.is_public = true
    AND p.is_default = false
    AND p.is_custom = false;

  -- Health snapshot (simplified — can be enriched later)
  SELECT jsonb_build_object(
    'open_support_tickets', (SELECT COUNT(*) FROM public.support_tickets WHERE status IN ('open', 'pending')),
    'pending_approvals', (SELECT COUNT(*) FROM public.profiles WHERE approval_status = 'pending' AND (is_deleted = false OR is_deleted IS NULL)),
    'failed_payments', (SELECT COUNT(*) FROM public.payment_verifications WHERE status = 'failed'),
    'total_users', v_total_users
  ) INTO v_health;

  RETURN jsonb_build_object(
    'total_tenants', v_total_tenants,
    'active_tenants', v_active_tenants,
    'active_pct', CASE WHEN v_total_tenants > 0 THEN ROUND((v_active_tenants::numeric / v_total_tenants) * 100) ELSE 0 END,
    'mrr_cents', v_mrr_cents,
    'mrr_currency', 'INR',
    'churn_risk_count', v_churn_risk,
    'package_distribution', v_package_dist,
    'health', v_health
  );
END;
$$;

-- 2. Tenant list with pagination and search
CREATE OR REPLACE FUNCTION public.get_tenants_list(
  p_query text DEFAULT NULL,
  p_limit integer DEFAULT 25,
  p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_total integer;
  v_items jsonb;
BEGIN
  IF NOT (
    public.has_platform_permission('platform.tenants.manage')
    OR public.has_platform_permission('platform.entitlements.manage')
  ) THEN
    RAISE EXCEPTION 'Permission denied' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*)
  INTO v_total
  FROM public.tenants
  WHERE (
    p_query IS NULL
    OR name ILIKE '%' || p_query || '%'
    OR slug ILIKE '%' || p_query || '%'
    OR display_name ILIKE '%' || p_query || '%'
  );

  SELECT jsonb_agg(row_to_json(t))
  INTO v_items
  FROM (
    SELECT
      t.id,
      COALESCE(t.display_name, t.name) AS name,
      t.name AS internal_name,
      t.display_name,
      t.slug,
      t.status,
      t.domain,
      t.primary_color,
      t.logo_url,
      t.created_at,
      (SELECT p.display_name
       FROM public.tenant_entitlements te
       JOIN public.packages p ON p.id = te.package_id
       WHERE te.tenant_id = t.id AND te.is_active = true AND p.package_type = 'base'
       ORDER BY te.configured_at DESC
       LIMIT 1) AS base_package,
      (SELECT COUNT(*) FROM public.tenant_memberships tm WHERE tm.tenant_id = t.id AND tm.is_active = true) AS member_count
    FROM public.tenants t
    WHERE (
      p_query IS NULL
      OR t.name ILIKE '%' || p_query || '%'
      OR t.slug ILIKE '%' || p_query || '%'
      OR t.display_name ILIKE '%' || p_query || '%'
    )
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) t;

  RETURN jsonb_build_object('total', v_total, 'items', COALESCE(v_items, '[]'::jsonb));
END;
$$;

-- 3. Tenant detail with members and entitlements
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
        'created_at', tm.created_at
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
        'status', te.status,
        'billing_cycle', te.billing_cycle,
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

-- 4. Lock down from anon/public
REVOKE EXECUTE ON FUNCTION public.get_platform_dashboard_summary FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_tenants_list FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_tenant_detail FROM anon, PUBLIC;

COMMIT;
