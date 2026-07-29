-- Migration: Ensure every cataloged module feature has a feature_flag and is
-- entitled to every active package, so can_access_feature() does not fail at runtime.
-- Date: 2026-07-29

BEGIN;

INSERT INTO public.feature_flags (key, enabled)
SELECT feature_key, true
FROM public.feature_catalog
WHERE feature_key NOT IN (SELECT key FROM public.feature_flags)
  AND readiness_status = 'ready'
ON CONFLICT (key) DO UPDATE SET enabled = true;

INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, f.feature_key, true, false
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.is_active = true
  AND f.readiness_status = 'ready'
  AND f.module NOT IN ('deprecated', 'legacy', 'core', 'i18n')
  AND NOT EXISTS (
    SELECT 1 FROM public.package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = f.feature_key
  )
ON CONFLICT DO NOTHING;

COMMIT;
