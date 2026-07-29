-- Migration: 20260730_160000_canonicalize_v5_package_feature_matrix
-- Date: 2026-07-30
-- Purpose: FOR-001 — canonicalize the three v5 base packages (Alumni Connect,
--          Placements, Complete Campus) and seed package_features per the
--          approved 16-feature matrix.
-- Safety: Data migration; uses deterministic canonical selection, fail-closed
--          ON CONFLICT, and only touches package/package_features rows.

BEGIN;

-- 1. Select canonical active package for each v5 base key.
--    If multiple active packages share a key, the earliest-created one wins.
--    All others with the same key become is_custom=true (preserving entitlements).
WITH canonical AS (
  SELECT DISTINCT ON (package_key)
    id,
    package_key
  FROM public.packages
  WHERE package_key IN ('starter', 'growth', 'enterprise')
    AND is_active = true
  ORDER BY package_key, created_at, id
)
UPDATE public.packages
SET is_custom = false
WHERE id IN (SELECT id FROM canonical);

WITH canonical AS (
  SELECT DISTINCT ON (package_key)
    id,
    package_key
  FROM public.packages
  WHERE package_key IN ('starter', 'growth', 'enterprise')
    AND is_active = true
  ORDER BY package_key, created_at, id
)
UPDATE public.packages
SET is_custom = true
WHERE package_key IN ('starter', 'growth', 'enterprise')
  AND is_active = true
  AND is_custom = false
  AND id NOT IN (SELECT id FROM canonical);

-- 2. Mark legacy 'plus' packages as custom (not a v5 base package).
UPDATE public.packages
SET is_custom = true
WHERE package_key = 'plus' AND is_active = true AND is_custom = false;

-- 3. Update canonical v5 display names.
UPDATE public.packages
SET display_name = CASE package_key
  WHEN 'starter' THEN 'Alumni Connect'
  WHEN 'growth' THEN 'Placements'
  WHEN 'enterprise' THEN 'Complete Campus'
END
WHERE package_key IN ('starter', 'growth', 'enterprise')
  AND is_active = true
  AND is_custom = false;

-- 4. Resolve canonical package IDs into a temp table.
DROP TABLE IF EXISTS _v5_canonical_packages;
CREATE TEMP TABLE _v5_canonical_packages AS
SELECT package_key, id AS package_id
FROM public.packages
WHERE package_key IN ('starter', 'growth', 'enterprise')
  AND is_active = true
  AND is_custom = false;

-- 5. Remove old package_features for the canonical packages.
DELETE FROM public.package_features
WHERE package_id IN (SELECT package_id FROM _v5_canonical_packages);

-- 6. Seed the v5 16-feature matrix.
--    Core/admin features are included in all three base packages.
--    Alumni Connect (starter): directory + alumni giving.
--    Placements (growth): companies + placements + outcome evidence.
--    Complete Campus (enterprise): all non-language, non-deprecated features.
--    Language packs and deprecated/legacy features are excluded from base packages.
INSERT INTO public.package_features (
  package_id,
  feature_key,
  is_included,
  is_addon
)
SELECT
  cp.package_id,
  f.feature_key,
  CASE
    WHEN f.feature_key IN ('deprecated_dead_endpoints', 'legacy_uncalled_surface') THEN false
    WHEN f.module = 'i18n' THEN false
    WHEN cp.package_key = 'starter' AND f.feature_key IN (
      'app_core_enabled', 'profiles_enabled', 'admin_console_enabled',
      'directory_enabled', 'events_enabled', 'groups_enabled', 'jobs_enabled',
      'mentorship_enabled', 'messaging_enabled', 'news_enabled', 'notifications_enabled',
      'alumni_giving_enabled', 'privacy_center_enabled', 'support_assistant_enabled'
    ) THEN true
    WHEN cp.package_key = 'growth' AND f.feature_key IN (
      'app_core_enabled', 'profiles_enabled', 'admin_console_enabled',
      'companies_enabled', 'placements_enabled', 'outcome_evidence_center_enabled',
      'events_enabled', 'groups_enabled', 'jobs_enabled', 'mentorship_enabled',
      'messaging_enabled', 'news_enabled', 'notifications_enabled',
      'privacy_center_enabled', 'support_assistant_enabled'
    ) THEN true
    WHEN cp.package_key = 'enterprise' THEN true
    ELSE false
  END,
  false
FROM _v5_canonical_packages cp
CROSS JOIN public.feature_catalog f
ON CONFLICT (package_id, feature_key) DO UPDATE SET
  is_included = EXCLUDED.is_included,
  is_addon = EXCLUDED.is_addon;

DROP TABLE IF EXISTS _v5_canonical_packages;

COMMIT;
