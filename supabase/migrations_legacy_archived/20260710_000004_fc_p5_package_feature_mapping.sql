-- ============================================================================
-- Phase 5: Package Feature Mapping
-- Maps features from feature_catalog to packages (Growth, Enterprise, Plus, Employer Pro)
-- Starter already has 3 features mapped from Phase 2.
--
-- Mapping:
--   Starter (tier 0, base):     directory, jobs, mentorship (already mapped)
--   Growth (tier 1, base):      directory, jobs, mentorship, messaging, notifications
--   Enterprise (tier 2, base):  directory, jobs, mentorship, messaging, notifications
--   Plus (tier 10, addon):      messaging, notifications (add-on to Starter)
--   Employer Pro (tier 11, addon): jobs (employer-specific job posting)
--
-- Idempotent: ON CONFLICT DO NOTHING
-- ============================================================================

-- Growth package: all 5 features
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, fc.feature_key, true, false
FROM public.packages p
CROSS JOIN public.feature_catalog fc
WHERE p.package_key = 'growth'
  AND fc.feature_key IN ('directory_enabled', 'jobs_enabled', 'mentorship_enabled', 'messaging_enabled', 'notifications_enabled')
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- Enterprise package: all 5 features
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, fc.feature_key, true, false
FROM public.packages p
CROSS JOIN public.feature_catalog fc
WHERE p.package_key = 'enterprise'
  AND fc.feature_key IN ('directory_enabled', 'jobs_enabled', 'mentorship_enabled', 'messaging_enabled', 'notifications_enabled')
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- Plus package (add-on): messaging + notifications
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, fc.feature_key, true, true
FROM public.packages p
CROSS JOIN public.feature_catalog fc
WHERE p.package_key = 'plus'
  AND fc.feature_key IN ('messaging_enabled', 'notifications_enabled')
ON CONFLICT (package_id, feature_key) DO NOTHING;

-- Employer Pro package (add-on): jobs_enabled
INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, fc.feature_key, true, true
FROM public.packages p
CROSS JOIN public.feature_catalog fc
WHERE p.package_key = 'employer_pro'
  AND fc.feature_key IN ('jobs_enabled')
ON CONFLICT (package_id, feature_key) DO NOTHING;
