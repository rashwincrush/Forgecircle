-- Fix: provision_tenant_with_package was referencing non-existent
-- tenant_invitations.first_name and last_name columns.
-- Store owner names in metadata instead.

BEGIN;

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
  v_package record;
  v_addon_key text;
  v_addon record;
  v_period_end timestamptz;
  v_invitation_id uuid;
  v_slug text;
  v_existing uuid;
  v_can_manage boolean;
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
      tenant_id, email, role, invited_by, metadata
    ) VALUES (
      v_tenant_id,
      lower(trim(p_owner_email)),
      'institute_owner',
      v_user_id,
      jsonb_build_object(
        'first_name', coalesce(p_owner_first_name, ''),
        'last_name', coalesce(p_owner_last_name, '')
      )
    )
    RETURNING id INTO v_invitation_id;
  END IF;

  RETURN v_tenant_id;
END;
$function$;

GRANT EXECUTE ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, text, jsonb) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, text, jsonb) FROM anon, PUBLIC;

COMMIT;
