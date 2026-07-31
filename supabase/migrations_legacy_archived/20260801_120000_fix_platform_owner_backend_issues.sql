-- Fix 3 backend issues found during real-data validation against production
-- 1. get_platform_health() — wrapper called public_legacy.get_platform_health() which does not exist
-- 2. get_tenant_health_summary() — same wrapper-to-public_legacy issue
-- 3. assign_platform_role() — two issues:
--    a. role_assignment_log.tenant_id was NOT NULL but platform assignments have no tenant_id
--    b. role_assignment_log.assignment_type check constraint didn't allow 'platform_grant'
--
-- Applied to production: 2026-08-01 via supabase db query --linked
-- Verified with real JWT: platform.owner@forgecircle.in

-- ============================================================================
-- FIX 1: Rewrite get_platform_health() to inline logic instead of delegating
--        to public_legacy.get_platform_health() which does not exist
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_platform_health()
  RETURNS TABLE(
    total_tenants integer,
    active_tenants integer,
    total_users integer,
    billable_seats integer,
    total_revenue_cents bigint,
    avg_seat_utilization_pct numeric,
    tenants_with_warnings integer,
    tenants_with_errors integer
  )
  LANGUAGE plpgsql
  STABLE SECURITY DEFINER
  SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id uuid := auth.uid();
  v_total_tenants integer;
  v_active_tenants integer;
  v_total_users integer;
  v_billable_seats integer;
  v_total_revenue_cents bigint;
  v_avg_seat_utilization_pct numeric;
  v_tenants_with_warnings integer;
  v_tenants_with_errors integer;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF NOT public.is_admin_like(v_caller_id) THEN
    RAISE EXCEPTION 'Only admins can view platform health' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*), COUNT(*) FILTER (WHERE status = 'active' AND is_active = true)
  INTO v_total_tenants, v_active_tenants
  FROM public.tenants WHERE is_active = true;

  SELECT COUNT(*) INTO v_total_users FROM public.profiles;

  SELECT COUNT(*) INTO v_billable_seats
  FROM public.tenant_memberships tm
  JOIN public.tenants t ON t.id = tm.tenant_id
  WHERE tm.is_active = true AND t.is_active = true;

  SELECT COALESCE(SUM(
    CASE WHEN p.price_monthly_cents > 0 THEN p.price_monthly_cents
         ELSE p.price_annual_cents / 12 END
  ), 0)::bigint INTO v_total_revenue_cents
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.is_active = true AND p.package_type = 'base'
    AND p.is_default = false AND p.is_custom = false;

  v_avg_seat_utilization_pct := 0;
  IF v_billable_seats > 0 AND v_total_tenants > 0 THEN
    v_avg_seat_utilization_pct := ROUND((v_billable_seats::numeric / GREATEST(v_total_tenants, 1)) * 100, 2);
  END IF;

  SELECT COUNT(DISTINCT t.id) INTO v_tenants_with_warnings
  FROM public.tenants t
  WHERE t.status = 'active' AND t.is_active = true
    AND NOT EXISTS (SELECT 1 FROM public.tenant_entitlements te WHERE te.tenant_id = t.id AND te.is_active = true);

  SELECT COUNT(DISTINCT t.id) INTO v_tenants_with_errors
  FROM public.tenants t
  WHERE t.is_active = false
    AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.tenant_id = t.id AND tm.is_active = true);

  RETURN QUERY SELECT v_total_tenants, v_active_tenants, v_total_users, v_billable_seats, v_total_revenue_cents, v_avg_seat_utilization_pct, v_tenants_with_warnings, v_tenants_with_errors;
END;
$function$;

-- ============================================================================
-- FIX 2: Rewrite get_tenant_health_summary() to inline logic instead of
--        delegating to public_legacy.get_tenant_health_summary()
--        Note: COUNT(*) returns bigint, must cast to integer to match return type
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_tenant_health_summary()
  RETURNS TABLE(
    tenant_id uuid,
    tenant_name text,
    tenant_slug text,
    is_active boolean,
    user_count integer,
    billable_seats integer,
    seat_limit integer,
    seat_utilization_pct numeric,
    package_name text,
    last_activity timestamp with time zone,
    health_status text
  )
  LANGUAGE plpgsql
  STABLE SECURITY DEFINER
  SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id uuid := auth.uid();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF NOT public.is_admin_like(v_caller_id) THEN
    RAISE EXCEPTION 'Only admins can view tenant health' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    t.id AS tenant_id,
    t.name AS tenant_name,
    t.slug AS tenant_slug,
    t.is_active AS is_active,
    COALESCE(uc.user_count, 0)::integer AS user_count,
    COALESCE(uc.user_count, 0)::integer AS billable_seats,
    NULL::integer AS seat_limit,
    0::numeric AS seat_utilization_pct,
    pkg.display_name AS package_name,
    t.updated_at AS last_activity,
    CASE
      WHEN NOT t.is_active THEN 'error'
      WHEN NOT EXISTS (SELECT 1 FROM public.tenant_entitlements te WHERE te.tenant_id = t.id AND te.is_active = true) THEN 'warning'
      ELSE 'healthy'
    END AS health_status
  FROM public.tenants t
  LEFT JOIN LATERAL (
    SELECT COUNT(*)::integer AS user_count
    FROM public.tenant_memberships tm
    WHERE tm.tenant_id = t.id AND tm.is_active = true
  ) uc ON true
  LEFT JOIN LATERAL (
    SELECT p.display_name
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.tenant_id = t.id AND te.is_active = true AND p.package_type = 'base'
    ORDER BY te.created_at DESC
    LIMIT 1
  ) pkg ON true
  ORDER BY t.created_at DESC;
END;
$function$;

-- ============================================================================
-- FIX 3a: Make role_assignment_log.tenant_id nullable for platform-level
--         assignments (which have no tenant)
-- ============================================================================

ALTER TABLE public.role_assignment_log ALTER COLUMN tenant_id DROP NOT NULL;

-- ============================================================================
-- FIX 3b: Add 'platform_grant' and 'platform_revoke' to the assignment_type
--         check constraint (was only: grant, revoke, transfer, self_service)
-- ============================================================================

ALTER TABLE public.role_assignment_log DROP CONSTRAINT role_assignment_log_assignment_type_check;
ALTER TABLE public.role_assignment_log ADD CONSTRAINT role_assignment_log_assignment_type_check
  CHECK (assignment_type = ANY (ARRAY['grant'::text, 'revoke'::text, 'transfer'::text, 'self_service'::text, 'platform_grant'::text, 'platform_revoke'::text]));
