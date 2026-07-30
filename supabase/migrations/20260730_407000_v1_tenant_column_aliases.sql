-- Migration: 20260730_407000_v1_tenant_column_aliases
-- Purpose: Add the missing columns the app and RPCs expect on tenants (name,
--          plan, primary_color, logo_url, domain) and backfill them from the
--          canonical baseline columns (display_name/legal_name, primary_domain,
--          settings). Recreate tenant-mutating RPCs so they insert/update the
--          real table without errors.

BEGIN;

-- 1. Add the columns the app tier expects.
ALTER TABLE public.tenants
  ADD COLUMN IF NOT EXISTS name text,
  ADD COLUMN IF NOT EXISTS plan text,
  ADD COLUMN IF NOT EXISTS primary_color text,
  ADD COLUMN IF NOT EXISTS logo_url text,
  ADD COLUMN IF NOT EXISTS domain text;

-- 2. Backfill from existing canonical data where missing.
UPDATE public.tenants
SET
  name = COALESCE(name, display_name, legal_name),
  plan = COALESCE(plan, 'default'),
  primary_color = COALESCE(primary_color, '#2563EB'),
  domain = COALESCE(domain, primary_domain),
  logo_url = COALESCE(logo_url, settings->>'logo_url');

-- 3. Drop overloaded old signatures that don't include package/add-on params
--    so PostgREST can call the canonical ones.
DROP FUNCTION IF EXISTS public.create_institution(
  text, text, text, text, text, text
);
DROP FUNCTION IF EXISTS public.create_tenant(
  text, text, text, text, text, text, jsonb
);

-- 4. Canonical helper: assign base package + add-on entitlements to a tenant.
CREATE OR REPLACE FUNCTION public.assign_tenant_package(
  p_tenant_id uuid,
  p_package_key text DEFAULT 'starter',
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
  v_addon_key text;
  v_addon_id uuid;
  v_period_end timestamptz;
BEGIN
  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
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

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, source, is_active, starts_at, expires_at, configured_by, configured_at
      ) VALUES (
        p_tenant_id, v_addon_id, 'addon_activation', true, now(), v_period_end, p_configured_by, now()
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
END;
$$;

-- 5. update_tenant: manage tenant details from platform admin.
CREATE OR REPLACE FUNCTION public.update_tenant(
  p_tenant_id uuid,
  p_name text DEFAULT NULL,
  p_plan text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_settings jsonb DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT public.is_super_admin() THEN
    RAISE EXCEPTION 'Only super_admin can update tenants';
  END IF;

  UPDATE public.tenants
  SET
    name = COALESCE(p_name, name),
    legal_name = COALESCE(p_name, legal_name),
    display_name = COALESCE(p_name, display_name),
    plan = COALESCE(p_plan, plan),
    primary_color = COALESCE(p_primary_color, primary_color),
    logo_url = COALESCE(p_logo_url, logo_url),
    domain = COALESCE(p_domain, domain),
    primary_domain = COALESCE(p_domain, primary_domain),
    is_active = COALESCE(p_is_active, is_active),
    settings = COALESCE(p_settings, settings),
    updated_at = now()
  WHERE id = p_tenant_id;
END;
$$;

-- 6. update_institution_branding: self-serve branding + discipline change.
CREATE OR REPLACE FUNCTION public.update_institution_branding(
  p_tenant_id uuid DEFAULT NULL,
  p_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_sidebar_background text DEFAULT NULL,
  p_discipline text DEFAULT NULL
) RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_tenant public.tenants%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := coalesce(p_tenant_id, public.current_tenant_id());
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No institution context found' USING ERRCODE = '23503';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND is_active = true
      AND tenant_role IN ('admin', 'super_admin', 'institute_owner', 'tenant_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can update branding' USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenants
  SET
    name = coalesce(p_name, name),
    legal_name = coalesce(p_name, legal_name),
    display_name = coalesce(p_name, display_name),
    domain = coalesce(p_domain, domain),
    primary_domain = coalesce(p_domain, primary_domain),
    primary_color = coalesce(p_primary_color, primary_color),
    logo_url = coalesce(p_logo_url, logo_url),
    settings = case
      when p_discipline is null then settings
      when p_sidebar_background is null then settings || jsonb_build_object('discipline', p_discipline)
      else settings || jsonb_build_object('discipline', p_discipline, 'sidebar_background', p_sidebar_background)
    end,
    updated_at = now()
  WHERE id = v_tenant_id
  RETURNING * INTO v_tenant;

  IF p_discipline IS NOT NULL THEN
    PERFORM public.apply_template_pack(v_tenant_id, p_discipline);
  END IF;

  RETURN v_tenant;
END;
$$;

-- 7. create_tenant: platform admin creates a tenant.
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
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT (public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') OR public.is_super_admin()) THEN
    RAISE EXCEPTION 'Only platform administrators can create tenants' USING ERRCODE = '42501';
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

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id, tenant_id, slug, name, legal_name, display_name, plan, domain, primary_domain,
    status, primary_color, logo_url, settings, created_by, activated_at
  ) VALUES (
    v_tenant_id, v_tenant_id, v_slug, p_name, p_name, p_name, p_plan, p_domain, p_domain,
    'active', p_primary_color, p_logo_url, p_settings, v_user_id, now()
  );

  PERFORM public.assign_tenant_package(v_tenant_id, p_plan, p_addon_keys, p_billing_cycle, v_user_id);

  RETURN v_tenant_id;
END;
$$;

-- 8. provision_tenant_with_package: full tenant provisioning with owner invite.
CREATE OR REPLACE FUNCTION public.provision_tenant_with_package(
  p_slug text,
  p_name text,
  p_package_key text DEFAULT 'starter',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_owner_email text DEFAULT NULL,
  p_owner_first_name text DEFAULT NULL,
  p_owner_last_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic',
  p_settings jsonb DEFAULT '{}'::jsonb
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_can_manage boolean;
  v_invitation_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_can_manage := public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                  OR public.is_super_admin();

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform admins can provision tenants' USING ERRCODE = '42501';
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

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id, tenant_id, slug, name, legal_name, display_name, plan, domain, primary_domain,
    status, primary_color, logo_url, settings, created_by, activated_at
  ) VALUES (
    v_tenant_id, v_tenant_id, v_slug, p_name, p_name, p_name, p_package_key, p_domain, p_domain,
    'active', p_primary_color, p_logo_url,
    p_settings || jsonb_build_object('discipline', p_discipline),
    v_user_id, now()
  );

  PERFORM public.assign_tenant_package(v_tenant_id, p_package_key, p_addon_keys, p_billing_cycle, v_user_id);

  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  IF p_owner_email IS NOT NULL AND length(trim(p_owner_email)) > 0 THEN
    INSERT INTO public.tenant_invitations (
      tenant_id, email, role, invited_by, status
    ) VALUES (
      v_tenant_id,
      lower(trim(p_owner_email)),
      'institute_owner',
      v_user_id,
      'pending'
    )
    RETURNING id INTO v_invitation_id;
  END IF;

  RETURN v_tenant_id;
END;
$$;

-- 9. create_institution: self-serve institution creation.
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
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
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

  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id, tenant_id, slug, name, legal_name, display_name, plan, domain, primary_domain,
    status, primary_color, logo_url, settings, created_by, onboarding_owner_id, activated_at
  ) VALUES (
    v_tenant_id, v_tenant_id, v_slug, p_name, p_name, p_name, p_package_key, p_domain, p_domain,
    'active', p_primary_color, p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now()),
    v_user_id, v_user_id, now()
  );

  PERFORM public.assign_tenant_package(v_tenant_id, p_package_key, p_addon_keys, p_billing_cycle, v_user_id);

  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, tenant_role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'institute_owner', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    tenant_role = 'institute_owner',
    is_default = true,
    is_active = true,
    granted_at = now();

  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  RETURN v_tenant_id;
END;
$$;

COMMIT;
