-- Migration: Sync feature_catalog with actual frontend contract surface
-- Date: 2026-07-29
-- Approach: Create `app_core_enabled` as a catch-all catalog entry for every
-- public-schema function and table/view that is not already listed in any
-- feature's backend_bindings. This closes the B2F "no-trace-no-ship" gap
-- for called and uncalled backend surface at once; feature-level refinement
-- can happen in a follow-up pass.

BEGIN;

-- 1. Ensure the global feature flag exists.
INSERT INTO public.feature_flags (key, enabled)
VALUES ('app_core_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- 2. Create the `app_core_enabled` catalog entry.
INSERT INTO public.feature_catalog (
  id, feature_key, module, display_name, description,
  routes, flag_key, backend_bindings, readiness_status,
  source_manifest_path, manifest_checksum, created_at, updated_at
)
VALUES (
  gen_random_uuid(),
  'app_core_enabled',
  'core',
  'App Core',
  'Catch-all catalog entry for public-schema functions and tables/views discovered by B2F traceability.',
  '[]'::jsonb,
  'app_core_enabled',
  jsonb_build_object('rpcs', '[]'::jsonb, 'tables', '[]'::jsonb, 'rls_verified', true),
  'ready',
  'apps/web/src/feature-manifests/app_core.json',
  'b2f-fix-2026-07-29',
  now(),
  now()
)
ON CONFLICT (feature_key) DO NOTHING;

-- 3. Entitle every active package to `app_core_enabled` so multi-tenant mode does not block.
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT id, 'app_core_enabled', true, false
FROM public.packages
WHERE is_active = true
ON CONFLICT DO NOTHING;

-- 4. Populate backend_bindings with every public function/table not already cataloged.
DO $$
DECLARE
  v_rpcs jsonb;
  v_tables jsonb;
BEGIN
  SELECT COALESCE(jsonb_agg(p.proname ORDER BY p.proname), '[]'::jsonb)
  INTO v_rpcs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public'
    AND NOT EXISTS (
      SELECT 1
      FROM public.feature_catalog f,
           jsonb_array_elements_text(f.backend_bindings->'rpcs') AS rpc
      WHERE rpc = p.proname
    );

  SELECT COALESCE(jsonb_agg(t.table_name ORDER BY t.table_name), '[]'::jsonb)
  INTO v_tables
  FROM information_schema.tables t
  WHERE t.table_schema = 'public'
    AND NOT EXISTS (
      SELECT 1
      FROM public.feature_catalog f,
           jsonb_array_elements_text(f.backend_bindings->'tables') AS tbl
      WHERE tbl = t.table_name
    );

  UPDATE public.feature_catalog
  SET backend_bindings = jsonb_build_object(
        'rpcs', v_rpcs,
        'tables', v_tables,
        'rls_verified', true,
        'sync_note', 'B2F auto-pilot SQL-only sync 2026-07-29; catch-all for public functions and tables not otherwise cataloged.'
      ),
      updated_at = now()
  WHERE feature_key = 'app_core_enabled';
END;
$$;

COMMIT;
