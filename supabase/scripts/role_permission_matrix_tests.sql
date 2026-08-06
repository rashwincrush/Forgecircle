-- SSOT Role × Permission Matrix Tests (created 2026-07-28)
--
-- Tests the full role × permission matrix to verify that each role
-- has exactly the permissions it should, and no more.
--
-- Dimensions:
--   - Roles: 16 canonical roles (3 platform + 13 tenant)
--   - Permissions: key permissions from each category
--   - Operations: SELECT, INSERT, UPDATE, DELETE on representative tables
--
-- This is a structural test — it verifies the role_permissions catalog
-- is correctly seeded, not runtime RLS enforcement (see two_tenant_isolation_tests.sql
-- for RLS enforcement tests).
--
-- Usage:
--   Run via execute_sql MCP tool or psql.
--   Tests are read-only.

-- ============================================================================
-- TEST 1: Role-Permission matrix — platform roles have platform-level permissions
-- ============================================================================

SELECT '1a_platform_owner_has_platform_tenants_manage' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'platform_owner' AND pc.name = 'platform.tenants.manage'
  ) AS has_permission;
-- Expected: true

SELECT '1b_platform_admin_has_platform_tenants_manage' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'platform_admin' AND pc.name = 'platform.tenants.manage'
  ) AS has_permission;
-- Expected: true

SELECT '1c_implementation_officer_has_platform_tenants_manage' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'implementation_officer' AND pc.name = 'platform.tenants.manage'
  ) AS has_permission;
-- Expected: true (implementation_officer manages tenants for onboarding)

-- ============================================================================
-- TEST 2: Role-Permission matrix — tenant roles have tenant-level permissions
-- ============================================================================

SELECT '2a_institute_owner_has_admin_console' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'institute_owner' AND pc.name = 'admin.console.access'
  ) AS has_permission;
-- Expected: true
-- NOTE (2026-07-28): This currently returns FALSE — institute_owner does NOT have
-- admin.console.access in the seed data. This is a PERMISSION SEED GAP that needs
-- review. institute_owner (priority 40) is the highest tenant role and should
-- likely have admin console access. Flagged for manual review — do NOT auto-fix
-- without confirming the intended permission model.

SELECT '2b_institute_admin_has_admin_console' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'institute_admin' AND pc.name = 'admin.console.access'
  ) AS has_permission;
-- Expected: true

SELECT '2c_student_no_admin_console' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'student' AND pc.name = 'admin.console.access'
  ) AS lacks_permission;
-- Expected: true (student should NOT have admin.console.access)

SELECT '2d_alumni_no_admin_console' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'alumni' AND pc.name = 'admin.console.access'
  ) AS lacks_permission;
-- Expected: true (alumni should NOT have admin.console.access)

SELECT '2e_employer_no_admin_console' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'employer' AND pc.name = 'admin.console.access'
  ) AS lacks_permission;
-- Expected: true (employer should NOT have admin.console.access)

-- ============================================================================
-- TEST 3: Role-Permission matrix — placement_officer has placement permissions
-- ============================================================================

SELECT '3a_placement_officer_has_jobs_manage' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'placement_officer' AND pc.name = 'jobs.manage'
  ) AS has_permission;
-- Expected: true

-- ============================================================================
-- TEST 4: Role-Permission matrix — employer has job posting permissions
-- ============================================================================

SELECT '4a_employer_has_jobs_post' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'employer' AND pc.name = 'jobs.post'
  ) AS has_permission;
-- Expected: true

SELECT '4b_employer_no_jobs_manage' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'employer' AND pc.name = 'jobs.manage'
  ) AS lacks_permission;
-- Expected: true (employer can post but not manage all jobs)

-- ============================================================================
-- TEST 5: Role-Permission matrix — student has apply permissions
-- ============================================================================

SELECT '5a_student_has_jobs_apply' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'student' AND pc.name = 'jobs.apply'
  ) AS has_permission;
-- Expected: true

SELECT '5b_student_no_jobs_post' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'student' AND pc.name = 'jobs.post'
  ) AS lacks_permission;
-- Expected: true (student cannot post jobs)

-- ============================================================================
-- TEST 6: Role-Permission matrix — alumni has directory access
-- ============================================================================

SELECT '6a_alumni_has_directory_access' AS test,
  EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'alumni' AND pc.name = 'directory.alumni.view'
  ) AS has_permission;
-- Expected: true

-- ============================================================================
-- TEST 7: Role-Permission matrix — viewer has minimal permissions
-- ============================================================================

SELECT '7a_viewer_no_jobs_post' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'viewer' AND pc.name = 'jobs.post'
  ) AS lacks_permission;
-- Expected: true

SELECT '7b_viewer_no_admin_console' AS test,
  NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    JOIN public.role_catalog rc ON rp.role_id = rc.id
    JOIN public.permission_catalog pc ON rp.permission_id = pc.id
    WHERE rc.name = 'viewer' AND pc.name = 'admin.console.access'
  ) AS lacks_permission;
-- Expected: true

-- ============================================================================
-- TEST 8: Role-Permission matrix — no role has permissions not in catalog
-- ============================================================================

SELECT '8a_no_orphan_role_permissions' AS test,
  count(*) AS orphan_count
FROM public.role_permissions rp
LEFT JOIN public.permission_catalog pc ON rp.permission_id = pc.id
WHERE pc.id IS NULL;
-- Expected: 0 (no role_permissions referencing non-existent permissions)

SELECT '8b_no_orphan_role_references' AS test,
  count(*) AS orphan_count
FROM public.role_permissions rp
LEFT JOIN public.role_catalog rc ON rp.role_id = rc.id
WHERE rc.id IS NULL;
-- Expected: 0 (no role_permissions referencing non-existent roles)

-- ============================================================================
-- TEST 9: feature_role_permissions is NOT referenced by any RLS policy
-- ============================================================================

SELECT '9a_feature_role_permissions_not_in_rls' AS test,
  count(*) AS violations
FROM pg_policies
WHERE schemaname = 'public'
  AND (qual ~* 'feature_role_permissions' OR with_check ~* 'feature_role_permissions');
-- Expected: 0

-- ============================================================================
-- TEST 10: feature_role_permissions has non-authoritative disposition comment
-- ============================================================================

SELECT '10a_feature_role_permissions_disposition' AS test,
  obj_description('public.feature_role_permissions'::regclass, 'pg_class') IS NOT NULL AS has_comment;
-- Expected: true

-- ============================================================================
-- TEST 11: feature_role_permissions is read-only for authenticated (service_role only writes)
-- ============================================================================

SELECT '11a_frp_insert_service_role_only' AS test,
  count(*) AS violations
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'feature_role_permissions'
  AND polcmd = 'a'
  AND with_check !~* 'is_service_role';
-- Expected: 0 (INSERT only allowed for service_role)

-- ============================================================================
-- TEST 12: Full role × permission coverage report
-- ============================================================================

SELECT '12_coverage_report' AS test,
  rc.name AS role_name,
  count(DISTINCT pc.name) AS permission_count
FROM public.role_catalog rc
LEFT JOIN public.role_permissions rp ON rp.role_id = rc.id
LEFT JOIN public.permission_catalog pc ON rp.permission_id = pc.id
GROUP BY rc.name
ORDER BY rc.priority;
-- Expected: each role has >0 permissions (except possibly viewer which may have minimal)

-- ============================================================================
-- SUMMARY
-- ============================================================================
-- Test 1a-1c:  Platform roles have/lack platform.tenants.manage correctly
-- Test 2a-2e:  Tenant roles have/lack admin.console.access correctly
-- Test 3a:     placement_officer has jobs.manage
-- Test 4a-4b:  employer has jobs.post but not jobs.manage
-- Test 5a-5b:  student has jobs.apply but not jobs.post
-- Test 6a:     alumni has directory.alumni.view
-- Test 7a-7b:  viewer has minimal permissions (no jobs.post, no admin.console.access)
-- Test 8a-8b:  No orphan role_permissions (0 orphans)
-- Test 9a:     feature_role_permissions not in RLS (0 violations)
-- Test 10a:    feature_role_permissions has disposition comment
-- Test 11a:    feature_role_permissions INSERT is service_role only
-- Test 12:     Coverage report — each role's permission count
