-- Migration: v5 Platform Operations foundation — provision tenant with package
-- Objective: Replace the 20-step hidden-page tenant creation flow with a
-- single provision RPC that creates a tenant, activates the selected package
-- and add-ons, refreshes the seat pool, and optionally invites the first owner.

BEGIN;

-- 1. Create canonical provision RPC
CREATE OR REPLACE FUNCTION public.provision_tenant_with_package(
  p_slug text,
  p_name text,
  p_package_key text DEFAULT 'starter',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'annual',
  p_owner_email text DEFAULT NULL,
  p_owner_first_name text DEFAULT NULL,
  p_owner_last_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic',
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
  v_addon_key text;
  v_addon_id uuid;
  v_period_end timestamptz;
  v_invitation_id uuid;
  v_slug text;
  v_existing uuid;
  v_can_manage boolean;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_can_manage := public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                  OR public.is_super_admin();

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform admins can provision tenants' USING ERRCODE = '42501';
  END IF;

  -- Validate billing cycle
  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
  END IF;

  v_period_end := now() + CASE
    WHEN p_billing_cycle = 'monthly' THEN interval '1 month'
    ELSE interval '1 year'
  END;

  -- Normalize and validate slug
  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  -- Validate base package
  SELECT id INTO v_package_id
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;

  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

  -- Validate add-ons
  IF p_addon_keys IS NOT NULL AND array_length(p_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY p_addon_keys LOOP
      SELECT id INTO v_addon_id
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;
      IF v_addon_id IS NULL THEN
        RAISE EXCEPTION 'Invalid add-on package: %', v_addon_key USING ERRCODE = '23514';
      END IF;
    END LOOP;
  END IF;

  -- Create tenant. The legacy 'plan' column stays in sync with base package for
  -- backwards compatibility until Phase 6 deprecation cleanup.
  INSERT INTO public.tenants (
    slug, name, plan, domain, primary_color, logo_url, settings
  ) VALUES (
    v_slug, p_name, p_package_key, p_domain, p_primary_color, p_logo_url,
    p_settings || jsonb_build_object('discipline', p_discipline)
  )
  RETURNING id INTO v_tenant_id;

  -- Seed default tenant customizations for the setup wizard
  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value,
    updated_at = now();

  -- Activate base package entitlement
  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start, current_period_end
  ) VALUES (
    v_tenant_id, v_package_id, 'active', p_billing_cycle, false,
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

  -- Activate add-on entitlements
  IF p_addon_keys IS NOT NULL AND array_length(p_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY p_addon_keys LOOP
      SELECT id INTO v_addon_id
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, status, billing_cycle, is_addon,
        current_period_start, current_period_end
      ) VALUES (
        v_tenant_id, v_addon_id, 'active', p_billing_cycle, true,
        now(), v_period_end
      );
    END LOOP;
  END IF;

  -- Refresh seat pool for the new tenant
  PERFORM public.refresh_tenant_seat_pool(v_tenant_id);

  -- Invite the first owner if an email is supplied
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

-- 2. Update create_tenant to use canonical package logic and support add-ons.
--    The signature is extended with optional package/addon/billing-cycle params
--    with defaults so existing 7-argument callers continue to work.
DROP FUNCTION IF EXISTS public.create_tenant(
  text, text, text, text, text, text, jsonb
);

CREATE OR REPLACE FUNCTION public.create_tenant(
  p_slug text,
  p_name text,
  p_plan text DEFAULT 'starter'::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_domain text DEFAULT NULL::text,
  p_logo_url text DEFAULT NULL::text,
  p_settings jsonb DEFAULT '{}'::jsonb,
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  RETURN public.provision_tenant_with_package(
    p_slug, p_name, p_plan, p_addon_keys, p_billing_cycle,
    NULL, NULL, NULL, p_domain, p_primary_color, p_logo_url, 'generic', p_settings
  );
END;
$function$;

-- 3. Update create_institution to accept package and add-on selection for the
--    self-serve wizard, while preserving the existing 6-argument call shape.
DROP FUNCTION IF EXISTS public.create_institution(text, text, text, text, text, text);

CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_logo_url text DEFAULT NULL::text,
  p_discipline text DEFAULT 'generic'::text,
  p_package_key text DEFAULT 'starter',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_package_id uuid;
  v_addon_key text;
  v_addon_id uuid;
  v_period_end timestamptz;
  v_slug text;
  v_existing uuid;
  v_profile_exists boolean;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  -- Normalize and validate slug
  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %', p_billing_cycle;
  END IF;

  v_period_end := now() + CASE
    WHEN p_billing_cycle = 'monthly' THEN interval '1 month'
    ELSE interval '1 year'
  END;

  -- Validate base package
  SELECT id INTO v_package_id
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

  -- Validate add-ons
  IF p_addon_keys IS NOT NULL AND array_length(p_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY p_addon_keys LOOP
      SELECT id INTO v_addon_id
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;
      IF v_addon_id IS NULL THEN
        RAISE EXCEPTION 'Invalid add-on package: %', v_addon_key USING ERRCODE = '23514';
      END IF;
    END LOOP;
  END IF;

  INSERT INTO public.tenants (
    id, name, slug, domain, plan, status, primary_color, logo_url, settings
  ) VALUES (
    gen_random_uuid(), p_name, v_slug, p_domain, p_package_key, 'active',
    p_primary_color, p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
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
    v_tenant_id, v_package_id, 'active', p_billing_cycle, false,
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
      SELECT id INTO v_addon_id
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
      LIMIT 1;

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, status, billing_cycle, is_addon,
        current_period_start, current_period_end
      ) VALUES (
        v_tenant_id, v_addon_id, 'active', p_billing_cycle, true,
        now(), v_period_end
      );
    END LOOP;
  END IF;

  PERFORM public.refresh_tenant_seat_pool(v_tenant_id);

  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, tenant_role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'institute_owner', true, true)
  ON CONFLICT (tenant_id, user_id) WHERE is_active = true
  DO UPDATE SET
    tenant_role = 'institute_owner',
    is_default = true,
    is_active = true,
    updated_at = now();

  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  RETURN v_tenant_id;
END;
$function$;

-- 4. Lock down new SECURITY DEFINER functions from anon/PUBLIC
REVOKE EXECUTE ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, text, jsonb) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_tenant(text, text, text, text, text, text, jsonb, text[], text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_institution(text, text, text, text, text, text, text, text[], text) FROM anon, PUBLIC;

COMMIT;
