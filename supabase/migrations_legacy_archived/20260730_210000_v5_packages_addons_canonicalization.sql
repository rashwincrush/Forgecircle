-- Migration: v5 Packages & Add-ons canonicalization
-- Objective: align packages table with the 3 v5 base packages + 3 v5 add-ons,
-- create missing add-on packages, consolidate language add-ons, and clean tenant entitlements.

BEGIN;

-- 1. Add package_type classification column
ALTER TABLE packages ADD COLUMN IF NOT EXISTS package_type text NOT NULL DEFAULT 'base';
ALTER TABLE packages DROP CONSTRAINT IF EXISTS packages_package_type_check;
ALTER TABLE packages ADD CONSTRAINT packages_package_type_check CHECK (package_type IN ('base','addon','individual','legacy'));

-- 2. Ensure canonical base packages are typed and have v5 display names/tiers
--    (keys stay 'starter'/'growth'/'enterprise' because many functions and profiles.plan rely on them)
UPDATE packages
SET package_type = 'base',
    display_name = 'Alumni Connect',
    description = 'Institutes focused on alumni engagement only',
    tier_order = 0,
    is_custom = false,
    metadata = '{"max_users":100}'::jsonb
WHERE package_key = 'starter' AND currency = 'USD' AND is_custom = false;

UPDATE packages
SET package_type = 'base',
    display_name = 'Placements',
    description = 'Institutes focused on campus placements only',
    tier_order = 1,
    is_custom = false,
    metadata = '{"max_users":1000}'::jsonb
WHERE package_key = 'growth' AND currency = 'USD' AND is_custom = false;

UPDATE packages
SET package_type = 'base',
    display_name = 'Complete Campus',
    description = 'Institutes that want both alumni + placements',
    tier_order = 2,
    is_custom = false,
    metadata = '{"sso":true,"custom_branding":true}'::jsonb
WHERE package_key = 'enterprise' AND currency = 'USD' AND is_custom = false;

-- 3. Create missing v5 add-on packages (Alumni Giving, Accreditation, Languages)
INSERT INTO packages (package_key, display_name, description, tier_order, price_monthly_cents, price_annual_cents, currency, is_active, is_custom, package_type, metadata)
VALUES
  ('alumni_giving', 'Alumni Giving', 'Donation campaigns, fundraising tracking, giver recognition', 0, 0, 0, 'USD', true, false, 'addon', '{}'),
  ('accreditation', 'Accreditation', 'NAAC/NBA compliance reports, evidence collection, audit trails', 0, 0, 0, 'USD', true, false, 'addon', '{}')
ON CONFLICT (package_key, currency) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  package_type = EXCLUDED.package_type,
  is_active = true,
  is_custom = false,
  metadata = EXCLUDED.metadata;

-- Rename the full language bundle to the single 'Languages' v5 add-on
UPDATE packages
SET package_key = 'languages',
    display_name = 'Languages',
    description = 'Multi-language support for the platform UI',
    package_type = 'addon',
    is_custom = false
WHERE package_key = 'lang_pack_full' AND currency = 'USD';

-- 4. Inactivate / reclassify legacy packages
UPDATE packages
SET package_type = 'legacy', is_active = false
WHERE package_key IN ('starter','growth','enterprise') AND (is_custom = true OR currency != 'USD');

UPDATE packages
SET package_type = 'legacy', is_active = false
WHERE package_key = 'plus';

UPDATE packages
SET package_type = 'legacy', is_active = false
WHERE package_key = 'employer_pro';

UPDATE packages
SET package_type = 'legacy', is_active = false
WHERE package_key IN ('lang_pack_india','lang_pack_uae')
   OR package_key LIKE 'lang_%_addon';

-- 5. Seed feature catalog / flag for Accreditation and ensure Alumni Giving flag exists
INSERT INTO feature_catalog (feature_key, module, display_name, description, routes, flag_key, backend_bindings, readiness_status, source_manifest_path)
VALUES (
  'accreditation_enabled',
  'accreditation',
  'Accreditation',
  'NAAC/NBA compliance reports, evidence collection, audit trails',
  '[]'::jsonb,
  'accreditation_enabled',
  '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb,
  'planned',
  'src/features/accreditation/manifest.json'
)
ON CONFLICT (feature_key) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  module = EXCLUDED.module,
  description = EXCLUDED.description,
  flag_key = EXCLUDED.flag_key,
  readiness_status = EXCLUDED.readiness_status;

INSERT INTO feature_flags (key, enabled) VALUES ('accreditation_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

INSERT INTO feature_flags (key, enabled) VALUES ('alumni_giving_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- 6. Seed package_features for new add-ons
WITH alumni_pkg AS (SELECT id FROM packages WHERE package_key = 'alumni_giving' AND currency = 'USD' LIMIT 1)
INSERT INTO package_features (package_id, feature_key, is_included)
SELECT alumni_pkg.id, 'alumni_giving_enabled', true FROM alumni_pkg
ON CONFLICT ON CONSTRAINT package_features_package_id_feature_key_key DO UPDATE SET is_included = true;

WITH acc_pkg AS (SELECT id FROM packages WHERE package_key = 'accreditation' AND currency = 'USD' LIMIT 1)
INSERT INTO package_features (package_id, feature_key, is_included)
SELECT acc_pkg.id, 'accreditation_enabled', true FROM acc_pkg
ON CONFLICT ON CONSTRAINT package_features_package_id_feature_key_key DO UPDATE SET is_included = true;

-- 7. Ensure 'languages' add-on has the same language pack features as the old full bundle
--    (the bundle had a complete set of lang_* features; nothing to change except package_key)

-- 8. Clean tenant entitlements: keep only one active base package per tenant (highest tier)
WITH base_ranked AS (
  SELECT te.id,
         ROW_NUMBER() OVER (
           PARTITION BY te.tenant_id
           ORDER BY p.tier_order DESC, p.is_custom ASC
         ) AS rn
  FROM tenant_entitlements te
  JOIN packages p ON p.id = te.package_id
  WHERE te.is_addon = false
    AND te.status = 'active'
    AND p.package_type = 'base'
)
UPDATE tenant_entitlements
SET status = 'cancelled'
FROM base_ranked
WHERE tenant_entitlements.id = base_ranked.id AND base_ranked.rn > 1;

-- 9. Collapse active language add-on entitlements into a single 'languages' entitlement
WITH languages_pkg AS (SELECT id FROM packages WHERE package_key = 'languages' AND currency = 'USD' LIMIT 1),
     tenant_langs AS (
       SELECT DISTINCT te.tenant_id, te.billing_cycle
       FROM tenant_entitlements te
       JOIN packages p ON p.id = te.package_id
       WHERE te.status = 'active'
         AND te.is_addon = true
         AND (
           p.package_key LIKE 'lang_%_addon'
           OR p.package_key IN ('lang_pack_india','lang_pack_uae','lang_pack_full')
         )
     )
INSERT INTO tenant_entitlements (tenant_id, package_id, status, is_addon, billing_cycle, current_period_start, current_period_end)
SELECT tl.tenant_id, lp.id, 'active', true, COALESCE(tl.billing_cycle, 'annual'), now(), now() + interval '1 year'
FROM tenant_langs tl
CROSS JOIN languages_pkg lp
WHERE NOT EXISTS (
  SELECT 1 FROM tenant_entitlements te2
  WHERE te2.tenant_id = tl.tenant_id
    AND te2.package_id = lp.id
    AND te2.is_addon = true
);

-- 10. Mark legacy language add-on entitlements inactive
UPDATE tenant_entitlements te
SET status = 'cancelled'
FROM packages p
WHERE te.package_id = p.id
  AND te.status = 'active'
  AND te.is_addon = true
  AND (
    p.package_key LIKE 'lang_%_addon'
    OR p.package_key IN ('lang_pack_india','lang_pack_uae','lang_pack_full')
  );

-- 11. Make get_tenant_billing_package package-type aware and order by tier
CREATE OR REPLACE FUNCTION public.get_tenant_billing_package(p_tenant_id uuid)
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT COALESCE(
    (
      SELECT te.package_id
      FROM public.tenant_entitlements te
      JOIN public.packages p ON p.id = te.package_id
      WHERE te.tenant_id = p_tenant_id
        AND te.is_addon = false
        AND te.status = 'active'
        AND p.package_type = 'base'
      ORDER BY p.tier_order DESC
      LIMIT 1
    ),
    (SELECT id FROM public.packages WHERE package_key = 'starter' AND package_type = 'base' AND is_custom = false LIMIT 1)
  );
$function$;

COMMIT;
