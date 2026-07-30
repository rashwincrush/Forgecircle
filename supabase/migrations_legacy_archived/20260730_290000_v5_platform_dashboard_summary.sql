-- Migration: Epic 2 Phase 1 — Platform Operations dashboard summary
-- Objective: Provide the new /platform dashboard with business metrics.

BEGIN;

CREATE OR REPLACE FUNCTION public.get_platform_dashboard_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_total integer;
  v_active integer;
  v_mrr_cents bigint;
  v_churn_risk integer;
  v_package_dist jsonb;
  v_recent_tenants jsonb;
  v_health jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') THEN
    RAISE EXCEPTION 'Insufficient permissions' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*)::int INTO v_total FROM public.tenants;

  SELECT COUNT(*)::int INTO v_active
  FROM public.tenants
  WHERE status = 'active';

  -- MRR = sum of active entitlements converted to monthly cents
  SELECT COALESCE(SUM(
    CASE
      WHEN te.billing_cycle = 'monthly' THEN p.price_monthly_cents
      ELSE p.price_annual_cents / 12
    END
  ), 0)::bigint INTO v_mrr_cents
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.status = 'active';

  -- Churn risk: active tenants with expired base package entitlement
  SELECT COUNT(DISTINCT t.id)::int INTO v_churn_risk
  FROM public.tenants t
  WHERE t.status = 'active'
    AND NOT EXISTS (
      SELECT 1
      FROM public.tenant_entitlements te
      JOIN public.packages p ON p.id = te.package_id
      WHERE te.tenant_id = t.id
        AND te.status = 'active'
        AND p.package_type = 'base'
        AND te.current_period_end > now()
    );

  -- Package distribution by active base package
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object('package_key', p.package_key, 'display_name', p.display_name, 'count', c.cnt)
    ORDER BY c.cnt DESC
  ), '[]'::jsonb) INTO v_package_dist
  FROM (
    SELECT p.package_key, p.display_name, COUNT(*) AS cnt
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.status = 'active'
      AND p.package_type = 'base'
    GROUP BY p.package_key, p.display_name
  ) c
  JOIN public.packages p ON p.package_key = c.package_key AND p.package_type = 'base' AND p.is_active = true;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', t.id,
      'name', t.name,
      'slug', t.slug,
      'plan', t.plan,
      'status', t.status,
      'created_at', t.created_at,
      'current_period_end', te.current_period_end
    ) ORDER BY t.created_at DESC
  ), '[]'::jsonb) INTO v_recent_tenants
  FROM (
    SELECT t.*
    FROM public.tenants t
    ORDER BY t.created_at DESC
    LIMIT 5
  ) t
  LEFT JOIN public.tenant_entitlements te ON te.tenant_id = t.id
    AND te.status = 'active'
    AND te.is_addon = false
  LIMIT 5;

  SELECT jsonb_build_object(
    'open_support_tickets', (SELECT COUNT(*)::int FROM public.support_tickets WHERE status IN ('open','new')),
    'failed_logins_24h', (SELECT COUNT(*)::int FROM public.auth_logs WHERE event = 'login_failure' AND created_at > now() - interval '24 hours'),
    'pending_mentor_approvals', (SELECT COUNT(*)::int FROM public.mentor_applications WHERE status = 'pending'),
    'pending_deletion_requests', (SELECT COUNT(*)::int FROM public.account_deletion_requests WHERE status = 'pending')
  ) INTO v_health;

  RETURN jsonb_build_object(
    'total_tenants', v_total,
    'active_tenants', v_active,
    'mrr_cents', v_mrr_cents,
    'mrr_usd', round(v_mrr_cents / 100.0, 2),
    'active_pct', CASE WHEN v_total > 0 THEN round(100.0 * v_active / v_total, 1) ELSE 0 END,
    'churn_risk_count', v_churn_risk,
    'package_distribution', v_package_dist,
    'recent_tenants', v_recent_tenants,
    'health', v_health
  );
END;
$function$;

-- Allow authenticated users and service role to call new platform functions,
-- while keeping anon/PUBLIC locked out.
GRANT EXECUTE ON FUNCTION public.get_platform_dashboard_summary() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, text, jsonb) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant(text, text, text, text, text, text, jsonb, text[], text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.create_institution(text, text, text, text, text, text, text, text[], text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.activate_package_for_tenant(uuid, text, text, boolean) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_platform_dashboard_summary() FROM anon, PUBLIC;

COMMIT;
