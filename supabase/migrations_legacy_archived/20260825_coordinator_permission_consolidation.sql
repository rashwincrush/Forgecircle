-- ===================================================================
-- COORDINATOR PERMISSION CONSOLIDATION MIGRATION
-- Date: 2026-08-25
-- Status: APPLIED via Supabase MCP apply_migration
-- ===================================================================
-- Implements: Alumni Coordinator + Placement Coordinator permission model
-- Based on package-adaptive role design
-- ===================================================================

BEGIN;

-- DB-1: Fix alumni_connect package — add missing core alumni features
UPDATE package_features SET is_included = true
WHERE package_id = (SELECT id FROM packages WHERE package_key = 'alumni_connect')
  AND feature_key = 'alumni_job_posting_for_students'
  AND is_included = false;

UPDATE package_features SET is_included = true
WHERE package_id = (SELECT id FROM packages WHERE package_key = 'alumni_connect')
  AND feature_key = 'alumni_student_mentorship'
  AND is_included = false;

-- DB-2: Add 4 employer powers to admin role (Placement Coordinator = Employer powers)
INSERT INTO feature_role_permissions (feature_key, role, permission_key) VALUES
  ('jobs_enabled', 'admin', 'manage:jobs'),
  ('jobs_enabled', 'admin', 'view:job_applications'),
  ('job_applications_enabled', 'admin', 'view'),
  ('employer_jobs_enabled', 'admin', 'view')
ON CONFLICT (feature_key, role, permission_key) DO NOTHING;

-- DB-3: Add job_portal_referral to placements package
-- (Placement Coordinator can post referral jobs from alumni)
UPDATE package_features SET is_included = true
WHERE package_id = (SELECT id FROM packages WHERE package_key = 'placements')
  AND feature_key = 'job_portal_referral'
  AND is_included = false;

-- If the row doesn't exist yet, insert it
INSERT INTO package_features (package_id, feature_key, is_included)
SELECT id, 'job_portal_referral', true
FROM packages
WHERE package_key = 'placements'
  AND NOT EXISTS (
    SELECT 1 FROM package_features pf
    WHERE pf.package_id = packages.id
      AND pf.feature_key = 'job_portal_referral'
  );

-- DB-4: Remove mentorship COMPLETELY from placements package
-- (Placement Coordinator does not see or manage mentorship at all)
UPDATE package_features SET is_included = false
WHERE package_id = (SELECT id FROM packages WHERE package_key = 'placements')
  AND feature_key = 'mentorship';

UPDATE package_features SET is_included = false
WHERE package_id = (SELECT id FROM packages WHERE package_key = 'placements')
  AND feature_key = 'mentorship_enabled';

COMMIT;
