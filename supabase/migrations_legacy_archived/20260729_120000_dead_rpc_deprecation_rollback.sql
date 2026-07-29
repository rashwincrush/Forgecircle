-- Rollback for 20260729_120000_dead_rpc_deprecation
-- Restores the 12 dead RPCs to app_core_enabled (or to the deprecated feature) and removes the deprecated feature row.

BEGIN;

DELETE FROM public.package_features
WHERE feature_key = 'deprecated_dead_endpoints';

DELETE FROM public.feature_catalog
WHERE feature_key = 'deprecated_dead_endpoints';

DELETE FROM public.feature_flags
WHERE key = 'deprecated_dead_endpoints';

COMMIT;
