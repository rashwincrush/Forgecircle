-- Rollback for 20260729_110000_feature_catalog_app_core_sync
-- Removes the catch-all `app_core_enabled` feature and its entitlement wiring.
-- Run only if the migration caused catalog/entitlement issues.

BEGIN;

DELETE FROM public.package_features
WHERE feature_key = 'app_core_enabled';

DELETE FROM public.feature_catalog
WHERE feature_key = 'app_core_enabled';

DELETE FROM public.feature_flags
WHERE key = 'app_core_enabled';

COMMIT;
