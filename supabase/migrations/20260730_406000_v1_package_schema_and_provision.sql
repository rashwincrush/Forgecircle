-- Migration: 20260730_406000_v1_package_schema_and_provision
-- Purpose: Align packages table with the TenantSetupWizard, seed v5 base/add-on
--          packages, and add the provision_tenant_with_package RPC. Update
--          create_institution and create_tenant to create tenant_entitlements.

BEGIN;

-- 1. Extend packages with the columns the platform wizard expects.
ALTER TABLE public.packages
  ADD COLUMN IF NOT EXISTS package_type text NOT NULL DEFAULT 'base',
  ADD COLUMN IF NOT EXISTS tier_order integer NOT NULL DEFAULT 0;

ALTER TABLE public.packages ALTER COLUMN package_type DROP DEFAULT;

ALTER TABLE public.packages
  ADD CONSTRAINT packages_package_type_check
    CHECK (package_type IN ('base', 'addon'));

-- 2. Normalize existing default package so wizard can still see it.
UPDATE public.packages
SET package_type = 'base', tier_order = 100
WHERE package_key = 'default';

-- 3. Seed v5 packages.
INSERT INTO public.packages (package_key, display_name, description, package_type, tier_order, tenant_id)
VALUES
  ('starter',  'Starter',  'Free alumni directory and core modules for small institutions.', 'base', 10, '00000000-0000-0000-0000-000000000001'),
  ('growth',   'Growth',   'Jobs, mentorship, and advanced engagement modules.',            'base', 20, '00000000-0000-0000-0000-000000000001'),
  ('enterprise', 'Enterprise', 'Full platform with placement, giving, analytics, and premium support.', 'base', 30, '00000000-0000-0000-0000-000000000001'),
  ('mentorship_plus', 'Mentorship Plus', 'AI-powered mentor-mentee matching and guided programs.', 'addon', 1, '00000000-0000-0000-0000-000000000001'),
  ('job_board_premium', 'Job Board Premium', 'Premium job board with offer letters and placement pipeline.', 'addon', 2, '00000000-0000-0000-0000-000000000001'),
  ('alumni_giving_plus', 'Alumni Giving Plus', 'Recurring giving, analytics export, and campaign tools.', 'addon', 3, '00000000-0000-0000-0000-000000000001')
ON CONFLICT (package_key) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  package_type = EXCLUDED.package_type,
  tier_order = EXCLUDED.tier_order,
  is_active = true;

-- 4. Copy the default package's full feature set to the three base packages.
--    This makes the packages functional immediately; gating can be refined later.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, pf.feature_id, p.tenant_id
FROM public.packages p
JOIN public.packages def ON def.package_key = 'default'
JOIN public.package_features pf ON pf.package_id = def.id
WHERE p.package_type = 'base' AND p.package_key <> 'default'
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- 5. Seed add-on package features.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT
  (SELECT id FROM public.packages WHERE package_key = 'mentorship_plus'),
  f.id,
  '00000000-0000-0000-0000-000000000001'
FROM public.feature_catalog f
WHERE f.feature_key IN ('mentorship_enabled', 'mentor_match_ai_enabled')
ON CONFLICT (package_id, feature_id) DO NOTHING;

INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT
  (SELECT id FROM public.packages WHERE package_key = 'job_board_premium'),
  f.id,
  '00000000-0000-0000-0000-000000000001'
FROM public.feature_catalog f
WHERE f.feature_key IN ('jobs_enabled', 'offer_letters_enabled', 'placements_enabled')
ON CONFLICT (package_id, feature_id) DO NOTHING;

INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT
  (SELECT id FROM public.packages WHERE package_key = 'alumni_giving_plus'),
  f.id,
  '00000000-0000-0000-0000-000000000001'
FROM public.feature_catalog f
WHERE f.feature_key IN (
  'alumni_giving_enabled',
  'alumni_giving_recurring_enabled',
  'alumni_giving_analytics_export_enabled',
  'alumni_giving_audit_siem_export_enabled'
)
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- 6. Helper to assign a base package and add-on entitlements to a tenant.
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

-- 7. provision_tenant_with_package — platform admin RPC used by TenantSetupWizard.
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
  v_period_end timestamptz;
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

  INSERT INTO public.tenants (
    slug, name, plan, domain, status, primary_color, logo_url, settings
  ) VALUES (
    v_slug, p_name, p_package_key, p_domain, 'active', p_primary_color, p_logo_url,
    p_settings || jsonb_build_object('discipline', p_discipline)
  )
  RETURNING id INTO v_tenant_id;

  -- Activate base package and add-ons.
  PERFORM public.assign_tenant_package(v_tenant_id, p_package_key, p_addon_keys, p_billing_cycle, v_user_id);

  -- Apply discipline template pack.
  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  -- Invite the first owner if an email is supplied.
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

-- 8. Update create_tenant to provision entitlements and accept package/add-on params.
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

  INSERT INTO public.tenants (
    slug, name, plan, domain, status, primary_color, logo_url, settings
  ) VALUES (
    v_slug, p_name, p_plan, p_domain, 'active', p_primary_color, p_logo_url, p_settings
  )
  RETURNING id INTO v_tenant_id;

  PERFORM public.assign_tenant_package(v_tenant_id, p_plan, p_addon_keys, p_billing_cycle, v_user_id);

  RETURN v_tenant_id;
END;
$$;

-- 9. Update create_institution to accept package/add-on params and assign entitlements.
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
    id, name, slug, domain, plan, status, primary_color, logo_url, settings
  ) VALUES (
    v_tenant_id, p_name, v_slug, p_domain, p_package_key, 'active',
    p_primary_color, p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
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
