-- Migration: v5 Product Feature Matrix by Package
-- Objective: Add the 16 canonical product features from the Confluence matrix and
-- clean package_features by removing legacy package mappings and base-package
-- rows that belong to add-ons or deprecated features.

BEGIN;

-- 1. Seed the 16 canonical product features into feature_catalog
INSERT INTO feature_catalog (
  feature_key,
  module,
  display_name,
  description,
  routes,
  flag_key,
  backend_bindings,
  readiness_status,
  source_manifest_path
)
VALUES
  ('alumni_directory',     'product', 'Alumni directory',          'Searchable alumni directory and profile discovery',           '[]'::jsonb, 'alumni_directory',     '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('groups_chapters',      'product', 'Groups / Chapters',         'Alumni groups, batch chapters, and location chapters',      '[]'::jsonb, 'groups_chapters',      '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('events',               'product', 'Events',                    'Event creation, RSVP, and calendars',                       '[]'::jsonb, 'events',               '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('news',                 'product', 'News',                      'News feed and announcements',                               '[]'::jsonb, 'news',                 '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('messaging',            'product', 'Messaging',                 'Direct and group messaging between members',              '[]'::jsonb, 'messaging',            '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('mentorship',           'product', 'Mentorship',                'Alumni-alumni and alumni-student mentorship matching',     '[]'::jsonb, 'mentorship',           '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('job_portal_referral',  'product', 'Job portal (referral mode)', 'Alumni post job referrals from their companies',          '[]'::jsonb, 'job_portal_referral',  '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('job_portal_ats',       'product', 'Job portal (ATS mode)',      'Employers post jobs and students apply through placement', '[]'::jsonb, 'job_portal_ats',       '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('placement_drives',     'product', 'Placement drives',           'Campus placement drive creation and management',          '[]'::jsonb, 'placement_drives',     '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('company_crm',          'product', 'Company CRM',                'Track employer companies and engagement',                 '[]'::jsonb, 'company_crm',          '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('applicant_tracking',   'product', 'Applicant tracking',         'Track candidates through hiring stages',                  '[]'::jsonb, 'applicant_tracking',   '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('placement_reports',    'product', 'Placement reports',          'Placement performance and outcome reports',               '[]'::jsonb, 'placement_reports',    '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('batch_eligibility',    'product', 'Batch eligibility',          'Batch and student eligibility for drives',                '[]'::jsonb, 'batch_eligibility',    '{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('cross_module_analytics','product','Cross-module analytics',     'Analytics spanning alumni and placement data',            '[]'::jsonb, 'cross_module_analytics','{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('alumni_student_mentorship','product','Alumni → student mentorship','Alumni mentor students across the platform',             '[]'::jsonb, 'alumni_student_mentorship','{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json'),
  ('alumni_job_posting_for_students','product','Alumni job posting for students','Alumni post jobs specifically for students',      '[]'::jsonb, 'alumni_job_posting_for_students','{"rpcs":[],"tables":[],"rls_verified":false}'::jsonb, 'ready', 'src/features/product/manifest.json')
ON CONFLICT (feature_key) DO UPDATE SET
  module          = EXCLUDED.module,
  display_name    = EXCLUDED.display_name,
  description     = EXCLUDED.description,
  flag_key        = EXCLUDED.flag_key,
  readiness_status= EXCLUDED.readiness_status;

-- 2. Ensure feature flags are enabled for all 16 product features
INSERT INTO feature_flags (key, enabled)
SELECT feature_key, true FROM feature_catalog WHERE module = 'product'
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- 3. Clean package_features: remove mappings for legacy/inactive packages
DELETE FROM package_features
WHERE package_id IN (SELECT id FROM packages WHERE is_active = false OR package_type = 'legacy');

-- 4. Clean base-package rows that belong to add-ons or are deprecated
DELETE FROM package_features
WHERE package_id IN (SELECT id FROM packages WHERE package_type = 'base' AND is_active = true)
  AND (
    feature_key LIKE 'lang_%'
    OR feature_key IN ('alumni_giving_enabled', 'accreditation_enabled',
                       'deprecated_dead_endpoints', 'legacy_uncalled_surface')
  );

-- 5. Seed v5 product feature matrix for active base packages
--    Alumni Connect (starter)
WITH pkg AS (SELECT id FROM packages WHERE package_key = 'starter' AND package_type = 'base' AND is_active = true LIMIT 1)
INSERT INTO package_features (package_id, feature_key, is_included, is_addon)
SELECT pkg.id, f.feature_key,
  CASE
    WHEN f.feature_key IN ('alumni_directory','groups_chapters','events','news','messaging','mentorship','job_portal_referral') THEN true
    ELSE false
  END,
  false
FROM pkg, (SELECT unnest(ARRAY[
  'alumni_directory','groups_chapters','events','news','messaging','mentorship',
  'job_portal_referral','job_portal_ats','placement_drives','company_crm',
  'applicant_tracking','placement_reports','batch_eligibility','cross_module_analytics',
  'alumni_student_mentorship','alumni_job_posting_for_students'
]) AS feature_key) f
ON CONFLICT ON CONSTRAINT package_features_package_id_feature_key_key DO UPDATE SET
  is_included = EXCLUDED.is_included,
  is_addon    = EXCLUDED.is_addon;

--    Placements (growth)
WITH pkg AS (SELECT id FROM packages WHERE package_key = 'growth' AND package_type = 'base' AND is_active = true LIMIT 1)
INSERT INTO package_features (package_id, feature_key, is_included, is_addon)
SELECT pkg.id, f.feature_key,
  CASE
    WHEN f.feature_key IN ('groups_chapters','events','news','messaging','mentorship','job_portal_ats',
                           'placement_drives','company_crm','applicant_tracking','placement_reports','batch_eligibility') THEN true
    ELSE false
  END,
  false
FROM pkg, (SELECT unnest(ARRAY[
  'alumni_directory','groups_chapters','events','news','messaging','mentorship',
  'job_portal_referral','job_portal_ats','placement_drives','company_crm',
  'applicant_tracking','placement_reports','batch_eligibility','cross_module_analytics',
  'alumni_student_mentorship','alumni_job_posting_for_students'
]) AS feature_key) f
ON CONFLICT ON CONSTRAINT package_features_package_id_feature_key_key DO UPDATE SET
  is_included = EXCLUDED.is_included,
  is_addon    = EXCLUDED.is_addon;

--    Complete Campus (enterprise) — all 16 product features
WITH pkg AS (SELECT id FROM packages WHERE package_key = 'enterprise' AND package_type = 'base' AND is_active = true LIMIT 1)
INSERT INTO package_features (package_id, feature_key, is_included, is_addon)
SELECT pkg.id, f.feature_key, true, false
FROM pkg, (SELECT unnest(ARRAY[
  'alumni_directory','groups_chapters','events','news','messaging','mentorship',
  'job_portal_referral','job_portal_ats','placement_drives','company_crm',
  'applicant_tracking','placement_reports','batch_eligibility','cross_module_analytics',
  'alumni_student_mentorship','alumni_job_posting_for_students'
]) AS feature_key) f
ON CONFLICT ON CONSTRAINT package_features_package_id_feature_key_key DO UPDATE SET
  is_included = EXCLUDED.is_included,
  is_addon    = EXCLUDED.is_addon;

COMMIT;
