-- Migration: Sync get_platform_dashboard_summary() health payload with PlatformDashboard.jsx
-- Date: 2026-07-31
-- Issue: UI expected health.failed_logins_24h, health.pending_mentor_approvals,
--        health.pending_deletion_requests, plus health.open_support_tickets.
--        The active v1_platform_ops_rpcs function was missing the 3 derived counts.

BEGIN;

CREATE OR REPLACE FUNCTION public.get_platform_dashboard_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_total_tenants integer;
  v_active_tenants integer;
  v_mrr_cents integer;
  v_churn_risk integer;
  v_package_dist jsonb;
  v_recent_tenants jsonb;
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
  FROM public.tenants
  WHERE is_active = true;

  SELECT COALESCE(SUM(
    CASE
      WHEN p.price_monthly_cents > 0 THEN p.price_monthly_cents
      ELSE p.price_annual_cents / 12
    END
  ), 0)::int INTO v_mrr_cents
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.is_active = true
    AND p.package_type = 'base'
    AND p.is_default = false
    AND p.is_custom = false;

  SELECT COUNT(DISTINCT t.id) INTO v_churn_risk
  FROM public.tenants t
  WHERE t.status = 'active'
    AND t.is_active = true
    AND NOT EXISTS (
      SELECT 1
      FROM public.tenant_entitlements te
      JOIN public.packages p ON p.id = te.package_id
      WHERE te.tenant_id = t.id
        AND te.is_active = true
        AND p.package_type = 'base'
        AND te.expires_at IS NOT NULL
        AND te.expires_at > now()
    );

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object('package_key', p.package_key, 'display_name', p.display_name, 'count', COALESCE(c.cnt, 0))
    ORDER BY c.cnt DESC
  ), '[]'::jsonb) INTO v_package_dist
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
    AND p.is_custom = false
    AND p.package_type = 'base';

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', t.id,
      'name', COALESCE(t.display_name, t.name),
      'slug', t.slug,
      'plan', t.plan,
      'status', t.status,
      'created_at', t.created_at,
      'current_period_end', te.expires_at
    ) ORDER BY t.created_at DESC
  ), '[]'::jsonb) INTO v_recent_tenants
  FROM (
    SELECT *
    FROM public.tenants
    ORDER BY created_at DESC
    LIMIT 5
  ) t
  LEFT JOIN LATERAL (
    SELECT te.expires_at
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.tenant_id = t.id
      AND te.is_active = true
      AND p.package_type = 'base'
    ORDER BY te.configured_at DESC
    LIMIT 1
  ) te ON true;

  -- Health snapshot aligned with PlatformDashboard.jsx health widget
  SELECT jsonb_build_object(
    'open_support_tickets', (
      SELECT COUNT(*)::int
      FROM public.support_tickets
      WHERE status IN ('open', 'pending')
    ),
    'failed_logins_24h', (
      SELECT COUNT(*)::int
      FROM public.failed_login_attempts
      WHERE last_attempt_at > now() - interval '24 hours'
    ),
    'pending_mentor_approvals', (
      SELECT COUNT(*)::int
      FROM public.mentors
      WHERE status = 'pending'
    ),
    'pending_deletion_requests', (
      SELECT COUNT(*)::int
      FROM public.user_data_deletion_requests
      WHERE status = 'pending'
    )
  ) INTO v_health;

  RETURN jsonb_build_object(
    'total_tenants', v_total_tenants,
    'active_tenants', v_active_tenants,
    'active_pct', CASE WHEN v_total_tenants > 0 THEN ROUND((v_active_tenants::numeric / v_total_tenants) * 100) ELSE 0 END,
    'mrr_cents', v_mrr_cents,
    'mrr_usd', round(v_mrr_cents / 100.0, 2),
    'mrr_currency', 'INR',
    'churn_risk_count', v_churn_risk,
    'package_distribution', v_package_dist,
    'recent_tenants', v_recent_tenants,
    'health', v_health
  );
END;
$$;

-- Ensure grants stay aligned with the previous definition
REVOKE EXECUTE ON FUNCTION public.get_platform_dashboard_summary() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_platform_dashboard_summary() TO authenticated, service_role;

COMMIT;
