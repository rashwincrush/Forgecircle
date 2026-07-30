-- Migration: 20260731_002238_v1_fix_addon_catalog_and_flags
-- Date: 2026-07-31
-- Purpose:
--   - Add canonical add-on packages from PACKAGING_STRATEGY_PART1_VERDICT_AND_CATALOG.md
--     (accreditation, alumni_giving, lang_hi/lang_ta/lang_bn/lang_ar,
--      ai_features, privacy_center_pro).
--   - Deactivate any test/placeholder add-on packages.
--   - Set package flags (is_public, is_default) correctly.
--   - Update assign_tenant_package so complete_campus only auto-includes
--     public, default add-ons, and explicit add-ons must also be public.
-- Applied via: Supabase MCP apply_migration

BEGIN;

-- =============================================================================
-- 1. New feature keys for new add-ons
-- =============================================================================
INSERT INTO public.feature_catalog (feature_key, module, display_name, description, readiness_status, source_manifest_path)
VALUES
  ('ai_features_enabled', 'ai', 'AI Features', 'AI career fit, mentor match, and job assistant.', 'ready', 'src/features/ai/manifest.json'),
  ('privacy_center_pro_enabled', 'privacy_center', 'Privacy Center Pro', 'GDPR/DPDP breach workflow and advanced privacy controls.', 'ready', 'src/features/privacy_center/manifest.json')
ON CONFLICT (feature_key) DO NOTHING;

-- =============================================================================
-- 2. Insert missing canonical add-on packages with correct flags
-- =============================================================================
INSERT INTO public.packages (package_key, display_name, description, package_type, tier_order, is_public, is_default, is_active)
VALUES
  ('lang_hi', 'Hindi Language Add-on', 'Hindi language support for the platform UI.', 'addon', 10, true, true, true),
  ('lang_ta', 'Tamil Language Add-on', 'Tamil language support for the platform UI.', 'addon', 11, true, true, true),
  ('lang_bn', 'Bengali Language Add-on', 'Bengali language support for the platform UI.', 'addon', 12, true, true, true),
  ('lang_ar', 'Arabic Language Add-on', 'Arabic language support for the platform UI.', 'addon', 13, true, true, true),
  ('ai_features', 'AI Features', 'AI career fit, mentor match, and job assistant.', 'addon', 20, true, true, true),
  ('privacy_center_pro', 'Privacy Center Pro', 'GDPR/DPDP breach workflow and advanced privacy controls.', 'addon', 30, true, true, true)
ON CONFLICT (package_key, currency) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  package_type = EXCLUDED.package_type,
  tier_order = EXCLUDED.tier_order,
  is_public = EXCLUDED.is_public,
  is_default = EXCLUDED.is_default,
  is_active = EXCLUDED.is_active,
  updated_at = now();

-- =============================================================================
-- 3. Clean flags on existing add-ons
-- =============================================================================
UPDATE public.packages
SET is_public = true, is_default = true, is_active = true, updated_at = now()
WHERE package_key IN ('accreditation', 'alumni_giving')
  AND package_type = 'addon';

UPDATE public.packages
SET is_public = true, is_default = false, is_active = true, updated_at = now()
WHERE package_key = 'languages';

UPDATE public.packages
SET is_public = false, is_default = false, is_active = false, updated_at = now()
WHERE package_key LIKE 'test-%' OR package_key LIKE 'test_%';

-- =============================================================================
-- 4. Clean and re-seed package_features for language add-on
-- =============================================================================
DELETE FROM public.package_features
WHERE package_id = (SELECT id FROM public.packages WHERE package_key = 'languages');

INSERT INTO public.package_features (package_id, feature_key)
SELECT p.id, f.feature_key
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'languages'
  AND f.feature_key IN ('lang_hi', 'lang_ta', 'lang_bn', 'lang_ar')
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- =============================================================================
-- 5. Seed package_features for new add-ons
-- =============================================================================
INSERT INTO public.package_features (package_id, feature_key)
SELECT p.id, f.feature_key
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'lang_hi' AND f.feature_key = 'lang_hi'
  OR p.package_key = 'lang_ta' AND f.feature_key = 'lang_ta'
  OR p.package_key = 'lang_bn' AND f.feature_key = 'lang_bn'
  OR p.package_key = 'lang_ar' AND f.feature_key = 'lang_ar'
  OR p.package_key = 'ai_features' AND f.feature_key = 'ai_features_enabled'
  OR p.package_key = 'privacy_center_pro' AND f.feature_key = 'privacy_center_pro_enabled'
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- Also ensure complete_campus includes the new add-on features
INSERT INTO public.package_features (package_id, feature_key)
SELECT p.id, f.feature_key
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.package_key = 'complete_campus'
  AND f.feature_key IN ('lang_hi', 'lang_ta', 'lang_bn', 'lang_ar', 'ai_features_enabled', 'privacy_center_pro_enabled')
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- =============================================================================
-- 6. Update assign_tenant_package to respect package flags
-- =============================================================================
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
  v_package record;
  v_addon_key text;
  v_addon record;
  v_period_end timestamptz;
  v_addon_period_end timestamptz;
  v_addon_keys text[] := p_addon_keys;
  v_forever timestamptz := '9999-12-31 23:59:59+00'::timestamptz;
BEGIN
  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
  END IF;

  SELECT * INTO v_package
  FROM public.packages
  WHERE package_key = p_package_key
    AND package_type = 'base'
    AND is_active = true
    AND is_public = true
  LIMIT 1;

  IF v_package IS NULL THEN
    RAISE EXCEPTION 'Invalid base package: %', p_package_key USING ERRCODE = '23514';
  END IF;

  IF p_package_key = 'complete_campus' THEN
    SELECT array_agg(package_key ORDER BY tier_order)
    INTO v_addon_keys
    FROM public.packages
    WHERE package_type = 'addon'
      AND is_active = true
      AND is_public = true
      AND is_default = true;

    IF v_addon_keys IS NULL THEN
      v_addon_keys := '{}'::text[];
    END IF;
  END IF;

  v_period_end := CASE
    WHEN p_billing_cycle = 'monthly' AND COALESCE(v_package.price_monthly_cents, 0) > 0 THEN now() + interval '1 month'
    WHEN p_billing_cycle = 'annual' AND COALESCE(v_package.price_annual_cents, 0) > 0 THEN now() + interval '1 year'
    ELSE v_forever
  END;

  UPDATE public.tenant_entitlements
  SET status = 'cancelled',
      current_period_end = now(),
      updated_at = now()
  WHERE tenant_id = p_tenant_id
    AND is_addon = false
    AND status = 'active';

  INSERT INTO public.tenant_entitlements (
    tenant_id, package_id, status, billing_cycle, is_addon,
    current_period_start, current_period_end
  ) VALUES (
    p_tenant_id, v_package.id, 'active', p_billing_cycle, false,
    now(), v_period_end
  );

  IF v_addon_keys IS NOT NULL AND array_length(v_addon_keys, 1) > 0 THEN
    FOREACH v_addon_key IN ARRAY v_addon_keys LOOP
      SELECT * INTO v_addon
      FROM public.packages
      WHERE package_key = v_addon_key
        AND package_type = 'addon'
        AND is_active = true
        AND is_public = true
      LIMIT 1;

      IF v_addon IS NULL THEN
        RAISE EXCEPTION 'Invalid add-on package: %', v_addon_key USING ERRCODE = '23514';
      END IF;

      v_addon_period_end := CASE
        WHEN p_billing_cycle = 'monthly' AND COALESCE(v_addon.price_monthly_cents, 0) > 0 THEN now() + interval '1 month'
        WHEN p_billing_cycle = 'annual' AND COALESCE(v_addon.price_annual_cents, 0) > 0 THEN now() + interval '1 year'
        ELSE v_forever
      END;

      INSERT INTO public.tenant_entitlements (
        tenant_id, package_id, status, billing_cycle, is_addon,
        current_period_start, current_period_end
      ) VALUES (
        p_tenant_id, v_addon.id, 'active', p_billing_cycle, true,
        now(), v_addon_period_end
      );
    END LOOP;
  END IF;

  PERFORM public.refresh_tenant_seat_pool(p_tenant_id);
END;
$$;

COMMIT;
