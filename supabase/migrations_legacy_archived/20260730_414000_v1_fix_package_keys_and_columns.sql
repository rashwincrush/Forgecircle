-- P0-4 + P0-5: Fix package key drift and add missing columns
-- Applied via MCP apply_migration on 2026-07-30
-- Verification: PASS (package_keys_canonical=3, packages_has_is_public=1, packages_has_is_default=1)

-- Step 1: Add missing columns to packages table
ALTER TABLE public.packages ADD COLUMN IF NOT EXISTS is_public boolean NOT NULL DEFAULT true;
ALTER TABLE public.packages ADD COLUMN IF NOT EXISTS is_default boolean NOT NULL DEFAULT false;

-- Step 2: Rename package keys to match canonical migration names
UPDATE public.packages SET package_key = 'alumni_connect' WHERE package_key = 'starter' AND package_type = 'base';
UPDATE public.packages SET package_key = 'placements' WHERE package_key = 'growth' AND package_type = 'base';
UPDATE public.packages SET package_key = 'complete_campus' WHERE package_key = 'enterprise' AND package_type = 'base';

-- Step 3: Update tenants.plan for existing tenants
UPDATE public.tenants SET plan = 'alumni_connect' WHERE plan = 'starter';
UPDATE public.tenants SET plan = 'placements' WHERE plan = 'growth';
UPDATE public.tenants SET plan = 'complete_campus' WHERE plan = 'enterprise';

-- Step 4: Update create_institution default + add rate limiting (P0-2)
CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic',
  p_package_key text DEFAULT 'alumni_connect',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly'
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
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
  v_tenant_count int;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  -- P0-2: Rate limiting — max 3 tenants per user per 24 hours
  SELECT count(*) INTO v_tenant_count
  FROM public.tenants t
  WHERE t.settings->>'self_serve_created_by' = v_user_id::text
    AND t.created_at > now() - interval '24 hours';
  IF v_tenant_count >= 3 THEN
    RAISE EXCEPTION 'Tenant creation rate limit exceeded. Maximum 3 tenants per 24 hours.' USING ERRCODE = '4294935';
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

  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %', p_billing_cycle;
  END IF;

  v_period_end := now() + CASE
    WHEN p_billing_cycle = 'monthly' THEN interval '1 month'
    ELSE interval '1 year'
  END;

  SELECT id INTO v_package_id
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;
  IF v_package_id IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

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
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now(), 'self_serve_created_by', v_user_id::text)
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
$$;

-- Step 5: Update provision_tenant_with_package default
CREATE OR REPLACE FUNCTION public.provision_tenant_with_package(
  p_slug text,
  p_name text,
  p_package_key text DEFAULT 'alumni_connect',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'annual',
  p_owner_email text DEFAULT NULL,
  p_owner_first_name text DEFAULT NULL,
  p_owner_last_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic',
  p_settings jsonb DEFAULT '{}'
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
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
$$;

-- Step 6: Update create_tenant default
CREATE OR REPLACE FUNCTION public.create_tenant(
  p_slug text,
  p_name text,
  p_plan text DEFAULT 'alumni_connect',
  p_primary_color text DEFAULT '#2563EB',
  p_domain text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_settings jsonb DEFAULT '{}',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly'
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  RETURN public.provision_tenant_with_package(
    p_slug, p_name, p_plan, p_addon_keys, p_billing_cycle,
    NULL, NULL, NULL, p_domain, p_primary_color, p_logo_url, 'generic', p_settings
  );
END;
$$;
