-- Rollback for 20260729_130000_app_core_split
-- Moves all legacy_uncalled_surface RPCs/tables back into app_core_enabled.

BEGIN;

UPDATE public.feature_catalog
SET backend_bindings = jsonb_build_object(
      'rpcs', COALESCE((
        SELECT jsonb_agg(elem)
        FROM (
          SELECT jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
          FROM public.feature_catalog WHERE feature_key = 'app_core_enabled'
          UNION ALL
          SELECT jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
          FROM public.feature_catalog WHERE feature_key = 'legacy_uncalled_surface'
        ) u
      ), '[]'::jsonb),
      'tables', COALESCE((
        SELECT jsonb_agg(elem)
        FROM (
          SELECT jsonb_array_elements_text(backend_bindings->'tables') AS elem
          FROM public.feature_catalog WHERE feature_key = 'app_core_enabled'
          UNION ALL
          SELECT jsonb_array_elements_text(backend_bindings->'tables') AS elem
          FROM public.feature_catalog WHERE feature_key = 'legacy_uncalled_surface'
        ) u
      ), '[]'::jsonb),
      'rls_verified', true,
      'sync_note', 'Rolled back from legacy_uncalled_surface split.'
    )
WHERE feature_key = 'app_core_enabled';

DELETE FROM public.package_features
WHERE feature_key = 'legacy_uncalled_surface';

DELETE FROM public.feature_catalog
WHERE feature_key = 'legacy_uncalled_surface';

DELETE FROM public.feature_flags
WHERE key = 'legacy_uncalled_surface';

COMMIT;
