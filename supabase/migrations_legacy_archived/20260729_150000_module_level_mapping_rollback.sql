-- Rollback for 20260729_150000_module_level_mapping
-- Resets app_core_enabled to hold all module feature RPCs/tables and clears module features.

BEGIN;

UPDATE public.feature_catalog
SET backend_bindings = jsonb_build_object(
      'rpcs', COALESCE((
        SELECT jsonb_agg(DISTINCT elem)
        FROM (
          SELECT jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
          FROM public.feature_catalog
          WHERE feature_key = 'app_core_enabled'
          UNION ALL
          SELECT jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
          FROM public.feature_catalog
          WHERE module NOT IN ('deprecated', 'legacy', 'core', 'i18n')
            AND readiness_status = 'ready'
        ) u
      ), '[]'::jsonb),
      'tables', COALESCE((
        SELECT jsonb_agg(DISTINCT elem)
        FROM (
          SELECT jsonb_array_elements_text(backend_bindings->'tables') AS elem
          FROM public.feature_catalog
          WHERE feature_key = 'app_core_enabled'
          UNION ALL
          SELECT jsonb_array_elements_text(backend_bindings->'tables') AS elem
          FROM public.feature_catalog
          WHERE module NOT IN ('deprecated', 'legacy', 'core', 'i18n')
            AND readiness_status = 'ready'
        ) u
      ), '[]'::jsonb),
      'rls_verified', true,
      'sync_note', 'Rolled back from module-level mapping.'
    )
WHERE feature_key = 'app_core_enabled';

UPDATE public.feature_catalog
SET backend_bindings = jsonb_build_object('rpcs', '[]'::jsonb, 'tables', '[]'::jsonb, 'rls_verified', true)
WHERE module NOT IN ('deprecated', 'legacy', 'core', 'i18n')
  AND readiness_status = 'ready';

COMMIT;
