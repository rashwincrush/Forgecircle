-- global_catalogs.sql
-- Generated: 2026-07-19T10:36:43.459709+00:00Z
-- Source DB: postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live
-- Target DB: postgresql://postgres:postgres@127.0.0.1:54322/postgres
--
-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.
-- DO NOT run directly against production until reviewed, tested, and approved.

-- Migration stub: feature_catalog
-- Source: feature_catalog (live)  ->  Target: feature_catalog (V2)
--
-- Notes:

INSERT INTO public.feature_catalog (
  id,
  feature_key,
  name,
  description,
  category,
  is_active,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.feature_key,
  COALESCE(NULLIF(TRIM(s.display_name),''), s.feature_key)::text,
  s.description,
  s.module::text,
  COALESCE(s.readiness_status = 'ready', true),
  s.created_at,
  s.updated_at
FROM feature_catalog s
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, is_active=EXCLUDED.is_active, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.feature_catalog' AS source, COUNT(*) AS source_rows FROM live.feature_catalog;
SELECT 'v2.feature_catalog' AS target, COUNT(*) AS target_rows FROM public.feature_catalog;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: packages
-- Source: packages (live)  ->  Target: packages (V2)
--
-- Notes:
--   packages currency/pricing columns removed in V2; pricing moved to package_features or billing tables

INSERT INTO public.packages (
  id,
  code,
  name,
  description,
  is_active,
  is_public,
  created_at,
  updated_at
)
SELECT
  s.id,
  COALESCE(s.package_key, s.display_name)::text,
  COALESCE(NULLIF(TRIM(s.display_name),''), s.package_key)::text,
  s.description,
  s.is_active,
  false,
  s.created_at,
  s.updated_at
FROM packages s
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, is_public=EXCLUDED.is_public, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.packages' AS source, COUNT(*) AS source_rows FROM live.packages;
SELECT 'v2.packages' AS target, COUNT(*) AS target_rows FROM public.packages;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: package_features
-- Source: package_features (live)  ->  Target: package_features (V2)
--
-- Notes:
--   package_features.quota omitted; uses target default or NULL
--   package_features.notes omitted; uses target default or NULL
--   package_features.feature_id mapped via feature_catalog.feature_key lookup; run after feature_catalog is loaded.

INSERT INTO public.package_features (
  id,
  package_id,
  feature_id,
  is_included,
  is_active,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.package_id,
  (SELECT f.id FROM feature_catalog f WHERE f.feature_key = s.feature_key LIMIT 1),
  s.is_included,
  s.is_included,
  s.created_at,
  COALESCE(s.created_at, now())
FROM package_features s
ON CONFLICT (package_id, feature_id) DO UPDATE SET is_active=EXCLUDED.is_active, is_included=EXCLUDED.is_included, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.package_features' AS source, COUNT(*) AS source_rows FROM live.package_features;
SELECT 'v2.package_features' AS target, COUNT(*) AS target_rows FROM public.package_features;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: template_packs
-- Source: template_packs (live)  ->  Target: template_packs (V2)
--
-- Notes:

INSERT INTO public.template_packs (
  id,
  code,
  name,
  description,
  is_active,
  is_public,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.pack_key::text,
  COALESCE(NULLIF(TRIM(s.display_name),''), s.pack_key)::text,
  s.description,
  s.is_active,
  false,
  s.created_at,
  s.updated_at
FROM template_packs s
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, is_public=EXCLUDED.is_public, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.template_packs' AS source, COUNT(*) AS source_rows FROM live.template_packs;
SELECT 'v2.template_packs' AS target, COUNT(*) AS target_rows FROM public.template_packs;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: degrees
-- Source: degrees (live)  ->  Target: degrees (V2)
--
-- Notes:
--   degrees.description omitted; uses target default or NULL
--   Source degrees table has only code/label and no UUID id. V2 id is synthetic; degree_programs.degree_id must be looked up by degrees.code.

INSERT INTO public.degrees (
  id,
  code,
  name,
  level,
  is_active,
  created_at,
  updated_at
)
SELECT
  gen_random_uuid(),
  s.code,
  COALESCE(s.label, s.code)::text,
  'undergraduate'::text,
  true,
  now(),
  now()
FROM degrees s
ON CONFLICT (code) DO UPDATE SET name=EXCLUDED.name, is_active=EXCLUDED.is_active, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.degrees' AS source, COUNT(*) AS source_rows FROM live.degrees;
SELECT 'v2.degrees' AS target, COUNT(*) AS target_rows FROM public.degrees;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: degree_programs
-- Source: degree_programs (live)  ->  Target: degree_programs (V2)
--
-- Notes:
--   degree_programs.duration_months omitted; uses target default or NULL
--   degree_programs.description omitted; uses target default or NULL
--   degree_programs.degree_id is guessed by matching source code to degrees.code; verify domain semantics.

INSERT INTO public.degree_programs (
  id,
  degree_id,
  code,
  name,
  is_active,
  created_at,
  updated_at
)
SELECT
  gen_random_uuid(),
  (SELECT d.id FROM public.degrees d WHERE d.code = s.code LIMIT 1),
  s.code::text,
  COALESCE(s.label, s.code)::text,
  true,
  now(),
  now()
FROM degree_programs s
ON CONFLICT (degree_id, code) DO UPDATE SET name=EXCLUDED.name, is_active=EXCLUDED.is_active, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.degree_programs' AS source, COUNT(*) AS source_rows FROM live.degree_programs;
SELECT 'v2.degree_programs' AS target, COUNT(*) AS target_rows FROM public.degree_programs;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.
