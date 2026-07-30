-- Migration: 20260730_410000_v1_canonical_packages
-- Purpose: FOR-001 — Canonical package model from Confluence Structure v5.
--   - Rename base packages to alumni_connect, placements, complete_campus.
--   - Replace placeholder add-ons with alumni_giving, accreditation, languages.
--   - Re-seed package_features to match the 16-feature matrix (best-fit mapping
--     to the existing 28 feature flags; add-on features bundled into Complete Campus).
--   - Add a languages_enabled feature flag.
--   - Update tenants.plan for existing rows.
--   - Recreate assign_tenant_package and change_tenant_package with Confluence
--     upgrade paths, bundle discount, and add-on availability rules.

BEGIN;

-- 1. Rename base packages and align display names / descriptions / tier_order.
UPDATE public.packages
SET package_key = 'alumni_connect',
    display_name = 'Alumni Connect',
    description = 'Alumni directory, groups/chapters, events, news, messaging, alumni-alumni mentorship, and job portal referral mode.',
    tier_order = 10
WHERE package_key = 'starter';

UPDATE public.packages
SET package_key = 'placements',
    display_name = 'Placements',
    description = 'Placement drives, company CRM, applicant tracking, batch eligibility, placement reports, job portal ATS mode, groups, events, news, and messaging.',
    tier_order = 20
WHERE package_key = 'growth';

UPDATE public.packages
SET package_key = 'complete_campus',
    display_name = 'Complete Campus',
    description = 'Everything in Alumni Connect + everything in Placements + cross-module analytics, alumni-to-student mentorship, alumni job posting for students, and all add-ons included.',
    tier_order = 30
WHERE package_key = 'enterprise';

UPDATE public.packages
SET package_key = 'default',
    display_name = 'Default',
    description = 'Legacy default package; retained for the platform tenant only.',
    tier_order = 100
WHERE package_key = 'default';

-- 2. Add the languages feature flag so the languages add-on can be mapped.
INSERT INTO public.feature_catalog (feature_key, display_name, description, tenant_id)
VALUES ('languages_enabled', 'Languages', 'Multi-language support for the platform UI.', '00000000-0000-0000-0000-000000000001')
ON CONFLICT (feature_key) DO NOTHING;

-- 3. Drop placeholder add-on packages (no tenant entitlements reference them).
DELETE FROM public.package_features
WHERE package_id IN (
  SELECT id FROM public.packages WHERE package_key IN ('mentorship_plus', 'job_board_premium', 'alumni_giving_plus')
);

DELETE FROM public.packages
WHERE package_key IN ('mentorship_plus', 'job_board_premium', 'alumni_giving_plus');

-- 4. Seed canonical add-on packages.
INSERT INTO public.packages (package_key, display_name, description, package_type, tier_order, tenant_id)
VALUES
  ('alumni_giving', 'Alumni Giving', 'Donation campaigns, fundraising tracking, and giver recognition.', 'addon', 1, '00000000-0000-0000-0000-000000000001'),
  ('accreditation', 'Accreditation', 'NAAC/NBA compliance reports, evidence collection, and audit trails.', 'addon', 2, '00000000-0000-0000-0000-000000000001'),
  ('languages', 'Languages', 'Multi-language support for the platform UI.', 'addon', 3, '00000000-0000-0000-0000-000000000001')
ON CONFLICT (package_key) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  package_type = EXCLUDED.package_type,
  tier_order = EXCLUDED.tier_order,
  is_active = true;

-- 5. Backfill tenants.plan to canonical package keys.
UPDATE public.tenants
SET plan = CASE plan
  WHEN 'starter' THEN 'alumni_connect'
  WHEN 'growth' THEN 'placements'
  WHEN 'enterprise' THEN 'complete_campus'
  ELSE plan
END
WHERE plan IN ('starter', 'growth', 'enterprise');

-- 6. Clear and re-seed package_features with the canonical best-fit mapping.
DELETE FROM public.package_features
WHERE package_id IN (SELECT id FROM public.packages WHERE package_key IN ('alumni_connect', 'placements', 'complete_campus', 'alumni_giving', 'accreditation', 'languages'));

-- Alumni Connect features.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, f.id, '00000000-0000-0000-0000-000000000001'
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'alumni_connect'
  AND f.feature_key IN (
    'directory_enabled', 'groups_enabled', 'events_enabled', 'jobs_enabled',
    'mentorship_enabled', 'mentor_match_ai_enabled', 'notifications_enabled',
    'message_search_enabled', 'event_payments_enabled', 'content_reports_enabled',
    'viewProfileAsPreview', 'profile_genie_enabled', 'ai_features_enabled',
    'support_assistant_enabled', 'cookie_consent_enabled', 'gdpr_rights_enabled',
    'privacy_center_enabled', 'user_warnings_enabled', 'breach_workflow_enabled',
    'admin_console_enabled'
  )
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- Placements features.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, f.id, '00000000-0000-0000-0000-000000000001'
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'placements'
  AND f.feature_key IN (
    'groups_enabled', 'events_enabled', 'jobs_enabled', 'mentorship_enabled',
    'mentor_match_ai_enabled', 'placements_enabled', 'offer_letters_enabled',
    'career_fit_enabled', 'notifications_enabled', 'message_search_enabled',
    'event_payments_enabled', 'content_reports_enabled', 'viewProfileAsPreview',
    'profile_genie_enabled', 'ai_features_enabled', 'support_assistant_enabled',
    'cookie_consent_enabled', 'gdpr_rights_enabled', 'privacy_center_enabled',
    'user_warnings_enabled', 'breach_workflow_enabled', 'admin_console_enabled'
  )
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- Complete Campus — everything, including add-on features.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, f.id, '00000000-0000-0000-0000-000000000001'
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'complete_campus'
  AND f.is_active = true
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- Alumni Giving add-on features.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, f.id, '00000000-0000-0000-0000-000000000001'
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'alumni_giving'
  AND f.feature_key IN (
    'alumni_giving_enabled', 'alumni_giving_recurring_enabled',
    'alumni_giving_analytics_export_enabled', 'alumni_giving_audit_siem_export_enabled'
  )
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- Accreditation add-on features (compliance/audit-related).
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, f.id, '00000000-0000-0000-0000-000000000001'
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'accreditation'
  AND f.feature_key IN (
    'content_reports_enabled', 'breach_workflow_enabled', 'gdpr_rights_enabled',
    'privacy_center_enabled', 'cookie_consent_enabled', 'user_warnings_enabled'
  )
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- Languages add-on feature.
INSERT INTO public.package_features (package_id, feature_id, tenant_id)
SELECT p.id, f.id, '00000000-0000-0000-0000-000000000001'
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'languages'
  AND f.feature_key = 'languages_enabled'
ON CONFLICT (package_id, feature_id) DO NOTHING;

-- 7. Update assign_tenant_package with canonical defaults and add-on rules.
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
END;
$$;

-- 8. Update change_tenant_package with explicit Confluence upgrade paths.
CREATE OR REPLACE FUNCTION public.change_tenant_package(
  p_tenant_id uuid,
  p_new_package_key text,
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_force boolean DEFAULT false
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_current_package public.packages%ROWTYPE;
  v_new_package public.packages%ROWTYPE;
  v_current_entitlement public.tenant_entitlements%ROWTYPE;
  v_is_admin boolean;
  v_allowed_targets text[];
  v_addon_keys text[] := p_addon_keys;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.is_super_admin()
                OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage');

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only platform or tenant admins can change packages' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_new_package
  FROM public.packages
  WHERE package_key = p_new_package_key
    AND package_type = 'base'
    AND is_active = true
  LIMIT 1;

  IF v_new_package.id IS NULL THEN
    RAISE EXCEPTION 'Invalid target package: %', p_new_package_key USING ERRCODE = '23514';
  END IF;

  -- Find the currently active base entitlement, if any.
  SELECT te.* INTO v_current_entitlement
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.tenant_id = p_tenant_id
    AND p.package_type = 'base'
    AND te.is_active = true
  ORDER BY te.configured_at DESC
  LIMIT 1;

  IF v_current_entitlement.id IS NOT NULL THEN
    SELECT * INTO v_current_package
    FROM public.packages
    WHERE id = v_current_entitlement.package_id;

    -- Same package is a no-op (addons may still be updated).
    IF v_current_package.package_key = p_new_package_key THEN
      PERFORM public.assign_tenant_package(p_tenant_id, p_new_package_key, v_addon_keys, p_billing_cycle, v_user_id);
      RETURN;
    END IF;

    -- Confluence allowed upgrade paths:
    --   alumni_connect -> complete_campus
    --   placements     -> complete_campus
    --   default        -> any base (legacy migration)
    -- No direct alumni_connect -> placements and no downgrade.
    IF v_current_package.package_key = 'default' THEN
      v_allowed_targets := ARRAY['alumni_connect', 'placements', 'complete_campus'];
    ELSIF v_current_package.package_key = 'alumni_connect' THEN
      v_allowed_targets := ARRAY['complete_campus'];
    ELSIF v_current_package.package_key = 'placements' THEN
      v_allowed_targets := ARRAY['complete_campus'];
    ELSIF v_current_package.package_key = 'complete_campus' THEN
      v_allowed_targets := '{}'::text[];
    ELSE
      v_allowed_targets := '{}'::text[];
    END IF;

    IF NOT p_force AND NOT (p_new_package_key = ANY(v_allowed_targets)) THEN
      RAISE EXCEPTION 'Upgrade from % to % is not allowed. Allowed targets: %; use force=true to override.',
        v_current_package.package_key, p_new_package_key, array_to_string(v_allowed_targets, ', ')
        USING ERRCODE = '23514';
    END IF;

    -- Downgrade guard: complete_campus is the highest tier; any move down is blocked.
    IF NOT p_force AND v_new_package.tier_order < v_current_package.tier_order THEN
      RAISE EXCEPTION 'Downgrade from % to % is not allowed. Use force=true to override.',
        v_current_package.package_key, p_new_package_key USING ERRCODE = '23514';
    END IF;

    UPDATE public.tenant_entitlements
    SET is_active = false,
        expires_at = now()
    WHERE id = v_current_entitlement.id;
  END IF;

  -- Complete Campus bundle includes all add-ons.
  IF p_new_package_key = 'complete_campus' THEN
    SELECT array_agg(package_key ORDER BY tier_order)
    INTO v_addon_keys
    FROM public.packages
    WHERE package_type = 'addon' AND is_active = true;

    IF v_addon_keys IS NULL THEN
      v_addon_keys := '{}'::text[];
    END IF;
  END IF;

  PERFORM public.assign_tenant_package(p_tenant_id, p_new_package_key, v_addon_keys, p_billing_cycle, v_user_id);

  UPDATE public.tenants
  SET plan = p_new_package_key,
      updated_at = now()
  WHERE id = p_tenant_id;
END;
$$;

-- 9. Update provision_tenant_with_package default to canonical package.
CREATE OR REPLACE FUNCTION public.provision_tenant_with_package(
  p_slug text,
  p_name text,
  p_package_key text DEFAULT 'alumni_connect',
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

  INSERT INTO public.tenants (
    slug, name, plan, domain, status, primary_color, logo_url, settings
  ) VALUES (
    v_slug, p_name, p_package_key, p_domain, 'active', p_primary_color, p_logo_url,
    p_settings || jsonb_build_object('discipline', p_discipline)
  )
  RETURNING id INTO v_tenant_id;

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

-- 10. Update create_tenant default to canonical package.
CREATE OR REPLACE FUNCTION public.create_tenant(
  p_slug text,
  p_name text,
  p_plan text DEFAULT 'alumni_connect'::text,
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

-- 11. Update create_institution default to canonical package.
CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_logo_url text DEFAULT NULL::text,
  p_discipline text DEFAULT 'generic'::text,
  p_package_key text DEFAULT 'alumni_connect',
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
