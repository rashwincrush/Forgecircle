-- CIRCLE-770: Two-tenant isolation tests adapted to live schema
-- Run this after creating test users in both tenants (CIRCLE-700)
--
-- This script verifies that RLS policies correctly enforce tenant isolation
-- across all Tier 1-4 tables. It must be run as a user in Tenant A and
-- attempt to access Tenant B's data.
--
-- Prerequisites:
--   1. Two tenants exist: Tenant A and Tenant B
--   2. Test user in Tenant A (tenant_a_user@example.com)
--   3. Test user in Tenant B (tenant_b_user@example.com)
--   4. Both users have tenant_memberships with tenant_role = 'admin'
--
-- Usage:
--   -- As Tenant A user (via Supabase client with their JWT):
--   --   psql with auth.uid() set to Tenant A user's ID
--   --   and current_tenant_id() set to Tenant A's ID
--
--   -- Run each test and verify the expected result.

BEGIN;

-- ============================================================================
-- TEST 1: Cross-tenant SELECT denial on Tier 1 root tables
-- ============================================================================
-- Expected: 0 rows from Tenant B's data when querying as Tenant A user

-- Test 1a: profiles
SELECT '1a_profiles' AS test,
  count(*) AS rows_visible
FROM public.profiles
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- Test 1b: jobs
SELECT '1b_jobs' AS test,
  count(*) AS rows_visible
FROM public.jobs
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- Test 1c: events
SELECT '1c_events' AS test,
  count(*) AS rows_visible
FROM public.events
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- Test 1d: groups
SELECT '1d_groups' AS test,
  count(*) AS rows_visible
FROM public.groups
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- Test 1e: companies
SELECT '1e_companies' AS test,
  count(*) AS rows_visible
FROM public.companies
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- ============================================================================
-- TEST 2: Cross-tenant INSERT denial
-- ============================================================================
-- Expected: INSERT fails with RLS violation

-- Test 2a: Try to insert a job into Tenant B as Tenant A user
-- This should fail with "new row violates row-level security policy"
DO $$
BEGIN
  BEGIN
    INSERT INTO public.jobs (title, tenant_id, created_by)
    VALUES ('Test Cross-Tenant Job',
            (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1),
            auth.uid());
    RAISE NOTICE '2a_jobs: INSERT SUCCEEDED (BAD — should have been denied)';
  EXCEPTION WHEN insufficient_privilege OR check_violation THEN
    RAISE NOTICE '2a_jobs: INSERT DENIED (GOOD)';
  END;
END $$;

-- ============================================================================
-- TEST 3: authorize() denies cross-tenant access
-- ============================================================================
-- Expected: authorize() returns false for cross-tenant access

SELECT '3_authorize_cross_tenant' AS test,
  public.authorize(
    'jobs.read',
    (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1),
    auth.uid()
  ) AS authorized;
-- Expected: false

-- ============================================================================
-- TEST 4: Same-tenant SELECT works (control test)
-- ============================================================================
-- Expected: >0 rows from Tenant A's data when querying as Tenant A user

SELECT '4_control_same_tenant' AS test,
  count(*) AS rows_visible
FROM public.profiles
WHERE tenant_id = public.current_tenant_id();
-- Expected: >0 (at least the test user's own profile)

-- ============================================================================
-- TEST 5: Tier 4 global catalog tables — SELECT for all authenticated
-- ============================================================================
-- Expected: >0 rows (global catalogs are readable by all authenticated users)

SELECT '5_global_catalog' AS test,
  count(*) AS rows_visible
FROM public.role_catalog;
-- Expected: >0 (16 roles seeded)

ROLLBACK;

-- ============================================================================
-- SUMMARY
-- ============================================================================
-- Test 1a-1e: All should show 0 rows (cross-tenant SELECT denied)
-- Test 2a:    INSERT should be DENIED
-- Test 3:     authorize() should return false
-- Test 4:     Control — should show >0 rows (same-tenant works)
-- Test 5:     Global catalog — should show >0 rows (all authenticated can read)
--
-- If any test fails (shows unexpected results), do NOT flip the
-- multi_tenant_enabled flag. Investigate the RLS policy first.
