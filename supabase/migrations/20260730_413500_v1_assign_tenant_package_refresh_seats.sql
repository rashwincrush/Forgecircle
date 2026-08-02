-- Migration: Hook assign_tenant_package to refresh tenant seat pool
-- Date: 2026-07-30

BEGIN;

CREATE OR REPLACE FUNCTION public.assign_tenant_package(
  p_tenant_id uuid,
  p_package_key text DEFAULT 'alumni_connect',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_configured_by uuid DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package_id uuid;
  v_package_type text;
  v_addon_key text;
  v_addon_id uuid;
  v_addon_package public.packages%ROWTYPE;
  v_period_end timestamptz;
  v_addon_keys text[] := p_addon_keys;
BEGIN
  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
  END IF;

  v_period_end := now() + CASE
    WHEN p_billing_cycle = 'monthly' THEN interval '1 month'
    ELSE interval '1 year'
  END;

  SELECT id, package_type INTO v_package_id, v_package_type
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;

  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

  -- Bundle discount: Complete Campus includes all active add-ons.
  IF p_package_key = 'complete_campus' THEN
    SELECT array_agg(package_key ORDER BY tier_order)
    INTO v_addon_keys
    FROM public.packages
    WHERE package_type = 'addon' AND is_active = true;

    IF v_addon_keys IS NULL THEN
      v_addon_keys := '{}'::text[];
    END IF;
  END IF;

  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, source, is_active, starts_at, expires_at, configured_by, configured_at
  ) VALUES (
    p_tenant_id, v_package_id, 'package_activation', true, now(), v_period_end, p_configured_by, now()
  )
  ON CONFLICT (tenant_id, package_id) DO UPDATE SET
    source = EXCLUDED.source,
    is_active = EXCLUDED.is_active,
    starts_at = EXCLUDED.starts_at,
    expires_at = EXCLUDED.expires_at,
    configured_by = EXCLUDED.configured_by,
    configured_at = EXCLUDED.configured_at;

  IF v_addon_keys IS NOT NULL AND array_length(v_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY v_addon_keys LOOP
      SELECT * INTO v_addon_package
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;

      IF v_addon_package.id IS NULL THEN
        RAISE EXCEPTION 'Invalid add-on package: %', v_addon_key USING ERRCODE = '23514';
      END IF;

      -- Natural add-on segmentation per Confluence.
      IF v_addon_package.package_key = 'alumni_giving' AND p_package_key NOT IN ('alumni_connect', 'complete_campus') THEN
        RAISE EXCEPTION 'Alumni Giving is only available with Alumni Connect or Complete Campus' USING ERRCODE = '23514';
      END IF;

      IF v_addon_package.package_key = 'accreditation' AND p_package_key NOT IN ('placements', 'complete_campus') THEN
        RAISE EXCEPTION 'Accreditation is only available with Placements or Complete Campus' USING ERRCODE = '23514';
      END IF;

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, source, is_active, starts_at, expires_at, configured_by, configured_at
      ) VALUES (
        p_tenant_id, v_addon_package.id, 'addon_activation', true, now(), v_period_end, p_configured_by, now()
      )
      ON CONFLICT (tenant_id, package_id) DO UPDATE SET
        source = EXCLUDED.source,
        is_active = EXCLUDED.is_active,
        starts_at = EXCLUDED.starts_at,
        expires_at = EXCLUDED.expires_at,
        configured_by = EXCLUDED.configured_by,
        configured_at = EXCLUDED.configured_at;
    END LOOP;
  END IF;

  -- Keep tenant seat pools in sync with the active base package.
  PERFORM public.refresh_tenant_seat_pool(p_tenant_id);
END;
$$;

COMMIT;
