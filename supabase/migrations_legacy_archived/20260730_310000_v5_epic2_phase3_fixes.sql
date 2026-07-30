-- Migration: Epic 2 Phase 3 fixes
-- Purpose: correct dashboard health tables, tenant list/detail pagination/limits,
--          free-package expiration, and active-package currency.

BEGIN;

-- Normalize active package currency to INR (matches existing price semantics)
UPDATE public.packages
SET currency = 'INR'
WHERE is_active = true
  AND currency = 'USD';

CREATE OR REPLACE FUNCTION public.get_platform_dashboard_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_total int;
  v_active int;
  v_mrr_cents bigint;
  v_mrr_currency text;
  v_churn_risk int;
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
  SELECT COUNT(*)::int INTO v_active FROM public.tenants WHERE status = 'active';

  -- MRR: only active, non-expired entitlements
  SELECT COALESCE(SUM(
    CASE
      WHEN te.billing_cycle = 'monthly' THEN p.price_monthly_cents
      ELSE p.price_annual_cents / 12
    END
  ), 0)::bigint,
  MIN(p.currency)
  INTO v_mrr_cents, v_mrr_currency
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.status = 'active'
    AND te.current_period_end > now();

  -- Churn risk: active tenants with no active, non-expired base package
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

  -- Package distribution: active, non-expired base packages
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object('package_key', c.package_key, 'display_name', c.display_name, 'count', c.cnt)
    ORDER BY c.cnt DESC
  ), '[]'::jsonb) INTO v_package_dist
  FROM (
    SELECT p.package_key, p.display_name, COUNT(*) AS cnt
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.status = 'active'
      AND p.package_type = 'base'
      AND te.current_period_end > now()
    GROUP BY p.package_key, p.display_name
  ) c;

  -- Recent tenants: keep inner ordering with a LATERAL single active base entitlement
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
    SELECT *
    FROM public.tenants
    ORDER BY created_at DESC
    LIMIT 5
  ) t
  LEFT JOIN LATERAL (
    SELECT te.current_period_end
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.tenant_id = t.id
      AND te.status = 'active'
      AND p.package_type = 'base'
      AND te.current_period_end > now()
    ORDER BY te.created_at DESC
    LIMIT 1
  ) te ON true;

  -- Health: use tables that actually exist
  SELECT jsonb_build_object(
    'open_support_tickets', (SELECT COUNT(*)::int FROM public.support_tickets WHERE status IN ('open','new')),
    'failed_logins_24h', (SELECT COALESCE(SUM(attempt_count), 0)::int FROM public.failed_login_attempts WHERE COALESCE(last_attempt_at, created_at) > now() - interval '24 hours'),
    'pending_mentor_approvals', (SELECT COUNT(*)::int FROM public.mentors WHERE status = 'pending'),
    'pending_deletion_requests', (SELECT COUNT(*)::int FROM public.account_deletion_requests WHERE status = 'pending')
  ) INTO v_health;

  RETURN jsonb_build_object(
    'total_tenants', v_total,
    'active_tenants', v_active,
    'mrr_cents', v_mrr_cents,
    'mrr_usd', round(v_mrr_cents / 100.0, 2),
    'mrr_currency', COALESCE(v_mrr_currency, 'INR'),
    'active_pct', CASE WHEN v_total > 0 THEN round(100.0 * v_active / v_total, 1) ELSE 0 END,
    'churn_risk_count', v_churn_risk,
    'package_distribution', v_package_dist,
    'recent_tenants', v_recent_tenants,
    'health', v_health
  );
END;
$function$;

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
      'base_package', te.display_name,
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
  LEFT JOIN LATERAL (
    SELECT p.display_name, te.billing_cycle
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.tenant_id = t.id
      AND te.status = 'active'
      AND te.is_addon = false
      AND te.current_period_end > now()
    ORDER BY te.created_at DESC
    LIMIT 1
  ) te ON true;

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
    RAISE EXCEPTION 'Tenant not found' USING ERRCODE = 'P0001';
  END IF;

  -- Surface discipline from settings since there is no dedicated column
  v_tenant := jsonb_set(
    v_tenant,
    '{discipline}',
    COALESCE(v_tenant #> '{settings,discipline}', '""'::jsonb)
  );

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', e.id,
      'package_key', e.package_key,
      'display_name', e.display_name,
      'package_type', e.package_type,
      'status', e.status,
      'billing_cycle', e.billing_cycle,
      'current_period_start', e.current_period_start,
      'current_period_end', e.current_period_end,
      'is_addon', e.is_addon
    ) ORDER BY e.package_type, e.tier_order
  ), '[]'::jsonb) INTO v_entitlements
  FROM (
    SELECT te.id, p.package_key, p.display_name, p.package_type, te.status, te.billing_cycle,
           te.current_period_start, te.current_period_end, te.is_addon, p.tier_order
    FROM public.tenant_entitlements te
    JOIN public.packages p ON p.id = te.package_id
    WHERE te.tenant_id = p_tenant_id
      AND te.status = 'active'
      AND te.current_period_end > now()
    ORDER BY p.package_type, p.tier_order
    LIMIT 50
  ) e;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', m.id,
      'user_id', m.user_id,
      'full_name', m.full_name,
      'email', m.email,
      'tenant_role', m.tenant_role,
      'is_active', m.is_active,
      'is_default', m.is_default,
      'created_at', m.created_at
    ) ORDER BY m.created_at DESC
  ), '[]'::jsonb) INTO v_members
  FROM (
    SELECT tm.id, tm.user_id, pr.full_name, pr.email, tm.tenant_role, tm.is_active, tm.is_default, tm.created_at
    FROM public.tenant_memberships tm
    LEFT JOIN public.profiles pr ON pr.id = tm.user_id
    WHERE tm.tenant_id = p_tenant_id AND tm.is_active = true
    ORDER BY tm.created_at DESC
    LIMIT 100
  ) m;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', a.id,
      'action', a.action,
      'entity_type', a.entity_type,
      'entity_id', a.entity_id,
      'details', a.details,
      'created_at', a.created_at,
      'actor_name', a.full_name,
      'actor_email', a.email
    ) ORDER BY a.created_at DESC
  ), '[]'::jsonb) INTO v_activity
  FROM (
    SELECT al.id, al.action, al.entity_type, al.entity_id, al.details, al.created_at, pr.full_name, pr.email
    FROM public.activity_logs al
    LEFT JOIN public.profiles pr ON pr.id = al.profile_id
    WHERE al.tenant_id = p_tenant_id
    ORDER BY al.created_at DESC
    LIMIT 50
  ) a;

  RETURN jsonb_build_object(
    'tenant', v_tenant,
    'entitlements', v_entitlements,
    'members', v_members,
    'activity', v_activity
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.provision_tenant_with_package(
  p_slug text,
  p_name text,
  p_package_key text DEFAULT 'starter'::text,
  p_addon_keys text[] DEFAULT '{}'::text[],
  p_billing_cycle text DEFAULT 'annual'::text,
  p_owner_email text DEFAULT NULL::text,
  p_owner_first_name text DEFAULT NULL::text,
  p_owner_last_name text DEFAULT NULL::text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_logo_url text DEFAULT NULL::text,
  p_discipline text DEFAULT 'generic'::text,
  p_settings jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_package_id uuid;
  v_package record;
  v_addon_key text;
  v_addon_id uuid;
  v_addon record;
  v_period_end timestamptz;
  v_invitation_id uuid;
  v_slug text;
  v_existing uuid;
  v_can_manage boolean;

  -- far-future date for free packages
  v_forever timestamptz := '9999-12-31 23:59:59+00'::timestamptz;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_can_manage := public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                  OR public.is_super_admin();

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform admins can provision tenants' USING ERRCODE = '42501';
  END IF;

  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
  END IF;

  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  SELECT * INTO v_package
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;

  IF v_package IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

  v_period_end := CASE
    WHEN p_billing_cycle = 'monthly' AND COALESCE(v_package.price_monthly_cents, 0) > 0 THEN now() + interval '1 month'
    WHEN p_billing_cycle = 'annual' AND COALESCE(v_package.price_annual_cents, 0) > 0 THEN now() + interval '1 year'
    ELSE v_forever
  END;

  IF p_addon_keys IS NOT NULL AND array_length(p_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY p_addon_keys LOOP
      SELECT * INTO v_addon
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;
      IF v_addon IS NULL THEN
        RAISE EXCEPTION 'Invalid add-on package: %', v_addon_key USING ERRCODE = '23514';
      END IF;
    END LOOP;
  END IF;

  INSERT INTO public.tenants (
    slug, name, plan, domain, primary_color, logo_url, settings
  ) VALUES (
    v_slug, p_name, p_package_key, p_domain, p_primary_color, p_logo_url,
    p_settings || jsonb_build_object('discipline', p_discipline)
  )
  RETURNING id INTO v_tenant_id;

  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value,
    updated_at = now();

  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start, current_period_end
  ) VALUES (
    v_tenant_id, v_package.id, 'active', p_billing_cycle, false,
    now(), v_period_end
  )
  ON CONFLICT (tenant_id, package_id) WHERE status = 'active' AND is_addon = false
  DO UPDATE SET
    status = 'active',
    billing_cycle = EXCLUDED.billing_cycle,
    is_addon = false,
    current_period_start = EXCLUDED.current_period_start,
    current_period_end = EXCLUDED.current_period_end,
    updated_at = now();

  IF p_addon_keys IS NOT NULL AND array_length(p_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY p_addon_keys LOOP
      SELECT * INTO v_addon
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;

      v_period_end := CASE
        WHEN p_billing_cycle = 'monthly' AND COALESCE(v_addon.price_monthly_cents, 0) > 0 THEN now() + interval '1 month'
        WHEN p_billing_cycle = 'annual' AND COALESCE(v_addon.price_annual_cents, 0) > 0 THEN now() + interval '1 year'
        ELSE v_forever
      END;

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, status, billing_cycle, is_addon,
        current_period_start, current_period_end
      ) VALUES (
        v_tenant_id, v_addon.id, 'active', p_billing_cycle, true,
        now(), v_period_end
      );
    END LOOP;
  END IF;

  PERFORM public.refresh_tenant_seat_pool(v_tenant_id);

  IF p_owner_email IS NOT NULL AND length(trim(p_owner_email)) > 0 THEN
    INSERT INTO public.tenant_invitations (
      tenant_id, email, role, first_name, last_name, invited_by
    ) VALUES (
      v_tenant_id,
      lower(trim(p_owner_email)),
      'institute_owner',
      coalesce(p_owner_first_name, ''),
      coalesce(p_owner_last_name, ''),
      v_user_id
    )
    RETURNING id INTO v_invitation_id;
  END IF;

  RETURN v_tenant_id;
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_platform_dashboard_summary() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenants_list(text, integer, integer) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_detail(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, text, jsonb) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_platform_dashboard_summary() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_tenants_list(text, integer, integer) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_tenant_detail(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, text, jsonb) FROM anon, PUBLIC;

COMMIT;
