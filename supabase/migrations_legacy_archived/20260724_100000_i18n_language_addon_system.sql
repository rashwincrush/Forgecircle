-- ============================================================
-- Migration: i18n Language Add-On System
-- Date: 2026-07-24
-- Purpose: Enable per-tenant language add-ons (English default + 1 add-on language)
-- Model: Tenant admin purchases a language pack → sets it as the institution's
--        second language → all users can toggle between English and that language.
-- ============================================================

-- ─── Section 1: Register 14 language features in feature_catalog ───────────
-- Each language is a feature that can be included in packages and provisioned
-- to tenants via tenant_entitlements.

INSERT INTO public.feature_catalog (feature_key, module, display_name, description, routes, flag_key, readiness_status, source_manifest_path)
VALUES
  ('lang_hi', 'i18n', 'Hindi Language Pack', 'Hindi (हिन्दी) — full UI translation', '[]', 'lang_hi_enabled', 'ready', 'i18n/manifest.json'),
  ('lang_ar', 'i18n', 'Arabic Language Pack', 'Arabic (العربية) — full UI translation + RTL layout', '[]', 'lang_ar_enabled', 'ready', 'i18n/manifest.json'),
  ('lang_bn', 'i18n', 'Bengali Language Pack', 'Bengali (বাংলা) — full UI translation', '[]', 'lang_bn_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_te', 'i18n', 'Telugu Language Pack', 'Telugu (తెలుగు) — full UI translation', '[]', 'lang_te_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_mr', 'i18n', 'Marathi Language Pack', 'Marathi (मराठी) — full UI translation', '[]', 'lang_mr_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_ta', 'i18n', 'Tamil Language Pack', 'Tamil (தமிழ்) — full UI translation', '[]', 'lang_ta_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_ur', 'i18n', 'Urdu Language Pack', 'Urdu (اردو) — full UI translation + RTL layout', '[]', 'lang_ur_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_gu', 'i18n', 'Gujarati Language Pack', 'Gujarati (ગુજરાતી) — full UI translation', '[]', 'lang_gu_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_kn', 'i18n', 'Kannada Language Pack', 'Kannada (ಕನ್ನಡ) — full UI translation', '[]', 'lang_kn_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_ml', 'i18n', 'Malayalam Language Pack', 'Malayalam (മലയാളം) — full UI translation', '[]', 'lang_ml_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_pa', 'i18n', 'Punjabi Language Pack', 'Punjabi (ਪੰਜਾਬੀ) — full UI translation', '[]', 'lang_pa_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_or', 'i18n', 'Odia Language Pack', 'Odia (ଓଡ଼ିଆ) — full UI translation', '[]', 'lang_or_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_fil', 'i18n', 'Filipino Language Pack', 'Filipino — full UI translation', '[]', 'lang_fil_enabled', 'planned', 'i18n/manifest.json'),
  ('lang_fa', 'i18n', 'Persian Language Pack', 'Persian (فارسی) — full UI translation + RTL layout', '[]', 'lang_fa_enabled', 'planned', 'i18n/manifest.json')
ON CONFLICT (feature_key) DO NOTHING;

-- ─── Section 2: Create language add-on packages ────────────────────────────
-- Individual language add-ons (per-language pricing) + regional bundles.
-- English is always free/included — no package needed.

INSERT INTO public.packages (package_key, display_name, description, tier_order, price_monthly_cents, price_annual_cents, currency, is_active, is_custom, metadata)
VALUES
  -- Individual add-ons (P0 — ready now)
  ('lang_hi_addon', 'Hindi Language Add-on', 'Enable Hindi (हिन्दी) for your institution', 0, 2500, 25000, 'INR', true, false, '{"type": "language_addon", "locale": "hi"}'),
  ('lang_ar_addon', 'Arabic Language Add-on', 'Enable Arabic (العربية) + RTL for your institution', 0, 2000, 20000, 'AED', true, false, '{"type": "language_addon", "locale": "ar"}'),
  -- Individual add-ons (P1 — planned, pricing set)
  ('lang_bn_addon', 'Bengali Language Add-on', 'Enable Bengali (বাংলা) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "bn"}'),
  ('lang_te_addon', 'Telugu Language Add-on', 'Enable Telugu (తెలుగు) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "te"}'),
  ('lang_mr_addon', 'Marathi Language Add-on', 'Enable Marathi (मराठी) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "mr"}'),
  ('lang_ta_addon', 'Tamil Language Add-on', 'Enable Tamil (தமிழ்) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "ta"}'),
  ('lang_ur_addon', 'Urdu Language Add-on', 'Enable Urdu (اردو) + RTL for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "ur"}'),
  ('lang_gu_addon', 'Gujarati Language Add-on', 'Enable Gujarati (ગુજરાતી) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "gu"}'),
  ('lang_kn_addon', 'Kannada Language Add-on', 'Enable Kannada (ಕನ್ನಡ) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "kn"}'),
  ('lang_ml_addon', 'Malayalam Language Add-on', 'Enable Malayalam (മലയാളം) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "ml"}'),
  ('lang_pa_addon', 'Punjabi Language Add-on', 'Enable Punjabi (ਪੰਜਾਬੀ) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "pa"}'),
  ('lang_or_addon', 'Odia Language Add-on', 'Enable Odia (ଓଡ଼ିଆ) for your institution', 0, 2000, 20000, 'INR', true, false, '{"type": "language_addon", "locale": "or"}'),
  ('lang_fil_addon', 'Filipino Language Add-on', 'Enable Filipino for your institution', 0, 1500, 15000, 'AED', true, false, '{"type": "language_addon", "locale": "fil"}'),
  ('lang_fa_addon', 'Persian Language Add-on', 'Enable Persian (فارسی) + RTL for your institution', 0, 1500, 15000, 'AED', true, false, '{"type": "language_addon", "locale": "fa"}'),
  -- Regional bundles
  ('lang_pack_india', 'India Language Bundle (8 languages)', 'Hindi, Bengali, Telugu, Marathi, Tamil, Gujarati, Kannada, Malayalam', 0, 7500, 75000, 'INR', true, false, '{"type": "language_bundle", "locales": ["hi","bn","te","mr","ta","gu","kn","ml"]}'),
  ('lang_pack_uae', 'UAE Language Bundle (4 languages)', 'Arabic, Hindi, Urdu, Malayalam', 0, 5000, 50000, 'AED', true, false, '{"type": "language_bundle", "locales": ["ar","hi","ur","ml"]}'),
  ('lang_pack_full', 'Complete Language Bundle (14 languages)', 'All 14 India + UAE languages', 0, 12000, 120000, 'USD', true, false, '{"type": "language_bundle", "locales": ["hi","bn","te","mr","ta","ur","gu","kn","or","ml","pa","ar","fil","fa"]}')
ON CONFLICT (package_key, currency) DO NOTHING;

-- ─── Section 3: Map packages to features ───────────────────────────────────
-- Individual add-ons → single language feature
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, CONCAT('lang_', p.metadata->>'locale'), true, true
FROM public.packages p
WHERE p.metadata->>'type' = 'language_addon'
  AND NOT EXISTS (
    SELECT 1 FROM public.package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = CONCAT('lang_', p.metadata->>'locale')
  );

-- Bundles → multiple language features
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, CONCAT('lang_', locale)::text, true, true
FROM public.packages p
CROSS JOIN jsonb_array_elements_text(p.metadata->'locales') AS locale
WHERE p.metadata->>'type' = 'language_bundle'
  AND NOT EXISTS (
    SELECT 1 FROM public.package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = CONCAT('lang_', locale)
  );

-- ─── Section 4: Add preferred_locale to profiles ───────────────────────────
-- Stores the user's language choice: 'en' (default) or the tenant's add-on locale.
-- NULL = use tenant default (English). User can toggle between en and the add-on locale.

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS preferred_locale text DEFAULT NULL;

COMMENT ON COLUMN public.profiles.preferred_locale IS 'User UI language preference. NULL = English (default). Otherwise must match a locale enabled by the tenant''s language add-on entitlements.';

-- ─── Section 5: Add second_locale to tenants.settings ──────────────────────
-- The tenant admin selects ONE second language for the institution.
-- Stored in tenants.settings JSONB as: {"second_locale": "hi"}
-- This is set by the admin after purchasing the language add-on.
-- The admin can only set this to a locale they have an active entitlement for.

-- Helper function: get tenant's second locale (returns NULL if not set)
CREATE OR REPLACE FUNCTION public.get_tenant_second_locale(p_tenant_id uuid)
RETURNS text
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT NULLIF(settings->>'second_locale', '') FROM public.tenants WHERE id = p_tenant_id;
$$;

COMMENT ON FUNCTION public.get_tenant_second_locale(uuid) IS 'Returns the tenant''s configured second language locale code (e.g., ''hi'', ''ar''). NULL if not configured or English-only.';

-- Helper function: get tenant's available locales (always includes 'en' + second_locale if entitled)
CREATE OR REPLACE FUNCTION public.get_tenant_available_locales(p_tenant_id uuid)
RETURNS text[]
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_second_locale text;
  v_has_entitlement boolean;
BEGIN
  -- Always have English
  -- Check if tenant has a second locale configured
  v_second_locale := public.get_tenant_second_locale(p_tenant_id);

  IF v_second_locale IS NULL OR v_second_locale = 'en' THEN
    RETURN ARRAY['en'];
  END IF;

  -- Verify the tenant has an active entitlement for this locale
  SELECT EXISTS (
    SELECT 1
    FROM public.tenant_entitlements te
    JOIN public.package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = p_tenant_id
      AND te.status = 'active'
      AND te.is_addon = true
      AND pf.feature_key = CONCAT('lang_', v_second_locale)
      AND pf.is_included = true
  ) INTO v_has_entitlement;

  IF v_has_entitlement THEN
    RETURN ARRAY['en', v_second_locale];
  ELSE
    -- Entitlement expired or removed — fall back to English only
    RETURN ARRAY['en'];
  END IF;
END;
$$;

COMMENT ON FUNCTION public.get_tenant_available_locales(uuid) IS 'Returns array of locale codes available to this tenant. Always includes ''en''. Includes second_locale only if the tenant has an active entitlement for it.';

-- ─── Section 6: RPC for tenant admin to set second locale ──────────────────
-- Tenant admin calls this to set the institution's second language.
-- Validates that the tenant has an active entitlement for the requested locale.

CREATE OR REPLACE FUNCTION public.set_tenant_second_locale(p_locale text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_tenant_id uuid;
  v_has_entitlement boolean;
BEGIN
  -- Get caller's tenant
  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id = auth.uid();
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No tenant found for current user';
  END IF;

  -- Only admin or super_admin can set this
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Only admins can set the institution language';
  END IF;

  -- 'en' or NULL means "English only" — always allowed
  IF p_locale IS NULL OR p_locale = 'en' THEN
    UPDATE public.tenants
    SET settings = settings - 'second_locale'
    WHERE id = v_tenant_id;
    RETURN;
  END IF;

  -- Verify entitlement for the requested locale
  SELECT EXISTS (
    SELECT 1
    FROM public.tenant_entitlements te
    JOIN public.package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.status = 'active'
      AND te.is_addon = true
      AND pf.feature_key = CONCAT('lang_', p_locale)
      AND pf.is_included = true
  ) INTO v_has_entitlement;

  IF NOT v_has_entitlement THEN
    RAISE EXCEPTION 'Your institution does not have an active subscription for the % language. Please purchase the language add-on first.', p_locale;
  END IF;

  -- Set the second locale
  UPDATE public.tenants
  SET settings = jsonb_set(settings, '{second_locale}', to_jsonb(p_locale)),
      updated_at = now()
  WHERE id = v_tenant_id;
END;
$$;

COMMENT ON FUNCTION public.set_tenant_second_locale(text) IS 'Sets the institution''s second language. Admin-only. Validates active entitlement. Pass NULL or ''en'' to reset to English-only.';

-- ─── Section 7: RPC for user to set their preferred locale ─────────────────
-- User calls this to toggle between English and the tenant's second language.
-- Validates that the requested locale is available to the tenant.

CREATE OR REPLACE FUNCTION public.set_user_preferred_locale(p_locale text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_tenant_id uuid;
  v_available_locales text[];
BEGIN
  -- Get caller's tenant
  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id = auth.uid();
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No tenant found for current user';
  END IF;

  -- Get available locales for this tenant
  v_available_locales := public.get_tenant_available_locales(v_tenant_id);

  -- Validate the requested locale is available
  IF p_locale IS NULL OR p_locale = 'en' THEN
    -- English is always allowed — set to NULL (default)
    UPDATE public.profiles SET preferred_locale = NULL WHERE id = auth.uid();
    RETURN;
  END IF;

  IF NOT p_locale = ANY(v_available_locales) THEN
    RAISE EXCEPTION 'Language % is not available for your institution. Available languages: %', p_locale, array_to_string(v_available_locales, ', ');
  END IF;

  -- Set the user's preferred locale
  UPDATE public.profiles SET preferred_locale = p_locale WHERE id = auth.uid();
END;
$$;

COMMENT ON FUNCTION public.set_user_preferred_locale(text) IS 'Sets the user''s UI language preference. Validates that the locale is available to the user''s tenant. Pass NULL or ''en'' for English.';

-- ─── Section 8: RLS policies for new column ────────────────────────────────
-- preferred_locale is user-owned (users can read/write their own)
-- The column is on profiles which already has RLS — no new policy needed
-- since existing policies cover all columns.

-- ─── Section 9: Grant execute on new functions ─────────────────────────────
GRANT EXECUTE ON FUNCTION public.get_tenant_second_locale(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_available_locales(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_tenant_second_locale(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_user_preferred_locale(text) TO authenticated;

-- Revoke from anon and PUBLIC (these are authenticated-only operations)
REVOKE EXECUTE ON FUNCTION public.get_tenant_second_locale(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_tenant_available_locales(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.set_tenant_second_locale(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.set_user_preferred_locale(text) FROM anon;

REVOKE EXECUTE ON FUNCTION public.get_tenant_second_locale(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_tenant_available_locales(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.set_tenant_second_locale(text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.set_user_preferred_locale(text) FROM PUBLIC;

-- ─── Done ──────────────────────────────────────────────────────────────────
-- Summary:
--   14 language features registered in feature_catalog
--   17 language packages created (14 individual + 3 bundles)
--   package_features mappings created
--   profiles.preferred_locale column added
--   4 helper RPCs created (get_second_locale, get_available_locales, set_second_locale, set_user_locale)
--   All functions granted to authenticated, revoked from anon
