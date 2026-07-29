-- Rollback for 20260729_140000_module_feature_entitlements
-- Removes package_features rows that were auto-added for module features.

BEGIN;

DELETE FROM public.package_features
WHERE feature_key IN (
  SELECT feature_key
  FROM public.feature_catalog
  WHERE readiness_status = 'ready'
    AND module NOT IN ('deprecated', 'legacy', 'core', 'i18n')
    AND feature_key IN (
      'companies_enabled','outcome_evidence_center_enabled','placements_enabled',
      'privacy_center_enabled','profiles_enabled','support_assistant_enabled'
    )
);

DELETE FROM public.feature_flags
WHERE key = 'companies_enabled'
  AND key NOT IN (
    SELECT feature_key FROM public.package_features WHERE feature_key = 'companies_enabled'
  );

COMMIT;
