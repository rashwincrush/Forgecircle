-- 03_global_catalogs.sql
-- Final V2 migration for global catalogs:
--   feature_catalog, packages, package_features, template_packs,
--   degrees, departments, degree_programs.
-- Source schema: live (loaded from forgecircle_live snapshot)
-- Target schema: public (V2 blueprint)
-- Load order: 03 (run after 02_identity_core)
--
-- Rollback note:
--   To undo this file, delete from public.feature_catalog, public.packages,
--   public.package_features, public.template_packs, public.degrees,
--   public.departments, and public.degree_programs for ids/codes that came
--   from live.* (or restore the V2 public schema from the pre-migration snapshot).

SET search_path = live, public;

-- ---------------------------------------------------------------------------
-- feature_catalog (source: live.feature_catalog -> public.feature_catalog)
--
-- Decisions:
--   - V2 feature_catalog.name is populated from source display_name, falling
--     back to feature_key.
--   - source.module maps to V2 category (text).
--   - readiness_status is a text column with values planned, in_progress,
--     ready, deprecated, unknown. Use an explicit CASE: ready -> true;
--     deprecated -> false; all other values -> true.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'feature_catalog', 'before');

INSERT INTO public.feature_catalog (
  id, feature_key, name, description, category, is_active, created_at, updated_at
)
SELECT
  s.id,
  s.feature_key,
  COALESCE(NULLIF(TRIM(s.display_name),''), s.feature_key)::text,
  s.description,
  s.module::text,
  CASE s.readiness_status
    WHEN 'ready'      THEN true
    WHEN 'deprecated' THEN false
    ELSE true
  END,
  s.created_at,
  s.updated_at
FROM feature_catalog s
WHERE s.id IS NOT NULL
  AND s.feature_key IS NOT NULL
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  category = EXCLUDED.category,
  is_active = EXCLUDED.is_active,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'feature_catalog',
  s.id::text,
  'missing source id or feature_key',
  to_jsonb(s)
FROM feature_catalog s
WHERE s.id IS NULL
   OR s.feature_key IS NULL;

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'feature_catalog', 'after');

-- ---------------------------------------------------------------------------
-- packages (source: live.packages -> public.packages)
--
-- Decisions:
--   - Pricing columns (tier_order, price_monthly_cents, price_annual_cents,
--     currency) and is_custom/metadata were removed in V2; pricing is handled
--     in package_features / billing tables.
--   - code is derived from package_key, falling back to display_name.
--   - name is derived from display_name, falling back to package_key.
--   - is_public is defaulted to false because the legacy table had no public
--     visibility flag.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'packages', 'before');

INSERT INTO public.packages (
  id, code, name, description, is_active, is_public, created_at, updated_at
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
WHERE s.package_key IS NOT NULL
   OR s.display_name IS NOT NULL
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  is_public = EXCLUDED.is_public,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'packages',
  s.id::text,
  'missing package_key and display_name; cannot derive code or name',
  to_jsonb(s)
FROM packages s
WHERE s.package_key IS NULL
  AND s.display_name IS NULL;

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'packages', 'after');

-- ---------------------------------------------------------------------------
-- package_features (source: live.package_features -> public.package_features)
--
-- Decisions:
--   - quota and notes are omitted; V2 defaults apply.
--   - feature_id is resolved by looking up public.feature_catalog.feature_key
--     (run after feature_catalog is loaded).
--   - Rows without a matching package or feature are quarantined.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'package_features', 'before');

INSERT INTO public.package_features (
  id, package_id, feature_id, is_included, is_active, created_at, updated_at
)
SELECT
  s.id,
  s.package_id,
  (SELECT f.id FROM public.feature_catalog f WHERE f.feature_key = s.feature_key LIMIT 1),
  COALESCE(s.is_included, true),
  COALESCE(s.is_included, true),
  s.created_at,
  COALESCE(s.created_at, now())
FROM package_features s
WHERE s.package_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.packages p WHERE p.id = s.package_id)
  AND EXISTS (SELECT 1 FROM public.feature_catalog f WHERE f.feature_key = s.feature_key)
ON CONFLICT (package_id, feature_id) DO UPDATE SET
  is_active = EXCLUDED.is_active,
  is_included = EXCLUDED.is_included,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'package_features',
  s.id::text,
  'missing package_id in public.packages or feature_key in public.feature_catalog',
  to_jsonb(s)
FROM package_features s
WHERE s.package_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.packages p WHERE p.id = s.package_id)
   OR NOT EXISTS (SELECT 1 FROM public.feature_catalog f WHERE f.feature_key = s.feature_key);

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'package_features', 'after');

-- ---------------------------------------------------------------------------
-- template_packs (source: live.template_packs -> public.template_packs)
--
-- Decisions:
--   - code is derived from pack_key, falling back to display_name.
--   - name is derived from display_name, falling back to pack_key.
--   - is_public is defaulted to false (legacy table had no public flag).
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'template_packs', 'before');

INSERT INTO public.template_packs (
  id, code, name, description, is_active, is_public, created_at, updated_at
)
SELECT
  s.id,
  COALESCE(s.pack_key, s.display_name)::text,
  COALESCE(NULLIF(TRIM(s.display_name),''), s.pack_key)::text,
  s.description,
  s.is_active,
  false,
  s.created_at,
  s.updated_at
FROM template_packs s
WHERE s.pack_key IS NOT NULL
   OR s.display_name IS NOT NULL
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  is_public = EXCLUDED.is_public,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'template_packs',
  s.id::text,
  'missing pack_key and display_name; cannot derive code or name',
  to_jsonb(s)
FROM template_packs s
WHERE s.pack_key IS NULL
  AND s.display_name IS NULL;

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'template_packs', 'after');

-- ---------------------------------------------------------------------------
-- degrees (source: live.degrees -> public.degrees)
--
-- Decisions:
--   - The legacy degrees table has only code and label; V2 id is generated.
--   - V2 level has no source equivalent. Use an explicit CASE over code and
--     label to infer doctoral/postgraduate/undergraduate.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'degrees', 'before');

INSERT INTO public.degrees (
  id, code, name, level, is_active, created_at, updated_at
)
SELECT
  gen_random_uuid(),
  s.code,
  COALESCE(s.label, s.code)::text,
  CASE
    WHEN s.code   ~* 'phd|doctor|doctoral' OR s.label ~* 'phd|doctor|doctoral' THEN 'doctoral'
    WHEN s.code   ~* 'master|mba|m\.tech|msc|m\.sc|post.?grad' OR s.label ~* 'master|mba|m\.tech|msc|m\.sc|post.?grad' THEN 'postgraduate'
    ELSE 'undergraduate'
  END::text,
  true,
  now(),
  now()
FROM degrees s
WHERE s.code IS NOT NULL
ON CONFLICT (code) DO UPDATE SET
  name = EXCLUDED.name,
  level = EXCLUDED.level,
  is_active = EXCLUDED.is_active,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'degrees',
  s.code::text,
  'missing degree code',
  to_jsonb(s)
FROM degrees s
WHERE s.code IS NULL;

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'degrees', 'after');

-- ---------------------------------------------------------------------------
-- departments (source: live.departments -> public.departments)
--
-- Decisions:
--   - Added based on V2 schema evidence and legacy source table
--     (degree_code, name, tenant_id). Source degree_code maps to V2 code.
--   - parent_department_id has no legacy source; left NULL.
--   - Rows are only migrated when the tenant exists in public.tenants and the
--     referenced degree_code exists in public.degrees.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'departments', 'before');

INSERT INTO public.departments (
  id, tenant_id, name, code, parent_department_id, is_active, created_at, updated_at
)
SELECT
  s.id,
  s.tenant_id,
  s.name,
  s.degree_code::text,
  NULL::uuid,
  true,
  s.created_at,
  s.updated_at
FROM departments s
WHERE s.tenant_id IS NOT NULL
  AND s.name IS NOT NULL
  AND s.degree_code IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND EXISTS (SELECT 1 FROM public.degrees d WHERE d.code = s.degree_code)
ON CONFLICT (tenant_id, name) DO UPDATE SET
  code = EXCLUDED.code,
  is_active = EXCLUDED.is_active,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'departments',
  s.id::text,
  'missing tenant_id in public.tenants, name, or degree_code in public.degrees',
  to_jsonb(s)
FROM departments s
WHERE s.tenant_id IS NULL
   OR s.name IS NULL
   OR s.degree_code IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR NOT EXISTS (SELECT 1 FROM public.degrees d WHERE d.code = s.degree_code);

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'departments', 'after');

-- ---------------------------------------------------------------------------
-- degree_programs (source: live.degree_programs -> public.degree_programs)
--
-- Decisions:
--   - The legacy degree_programs table has only code and label; V2 id is
--     generated.
--   - degree_id is resolved by matching source code to public.degrees.code
--     (run after degrees is loaded).
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('03_global_catalogs.sql', 'live', 'degree_programs', 'before');

INSERT INTO public.degree_programs (
  id, degree_id, code, name, is_active, created_at, updated_at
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
WHERE s.code IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.degrees d WHERE d.code = s.code)
ON CONFLICT (degree_id, code) DO UPDATE SET
  name = EXCLUDED.name,
  is_active = EXCLUDED.is_active,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '03_global_catalogs.sql',
  'degree_programs',
  s.code::text,
  'missing code or no matching degree in public.degrees',
  to_jsonb(s)
FROM degree_programs s
WHERE s.code IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.degrees d WHERE d.code = s.code);

SELECT public.migration_log_count('03_global_catalogs.sql', 'public', 'degree_programs', 'after');
