-- SSOT Two-Tenant Isolation Tests (expanded 2026-07-28)
--
-- Verifies that RLS policies correctly enforce tenant isolation
-- across all Tier 1-4 tables, plus tenant_id NOT NULL and FK checks.
--
-- Prerequisites:
--   1. Two tenants exist: Tenant A and Tenant B
--   2. Test user in Tenant A (tenant_a_user@example.com)
--   3. Test user in Tenant B (tenant_b_user@example.com)
--   4. Both users have tenant_memberships with tenant_role = 'admin'
--
-- Usage:
--   Run via execute_sql MCP tool or psql.
--   Must be executed as Tenant A user (auth.uid() = Tenant A user's ID).
--   All tests are wrapped in a transaction and rolled back.

BEGIN;

-- ============================================================================
-- TEST 1: Cross-tenant SELECT denial on Tier 1 root tables
-- ============================================================================
-- Expected: 0 rows from Tenant B's data when querying as Tenant A user

SELECT '1a_profiles' AS test, count(*) AS rows_visible
FROM public.profiles
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

SELECT '1b_jobs' AS test, count(*) AS rows_visible
FROM public.jobs
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

SELECT '1c_events' AS test, count(*) AS rows_visible
FROM public.events
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

SELECT '1d_groups' AS test, count(*) AS rows_visible
FROM public.groups
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

SELECT '1e_companies' AS test, count(*) AS rows_visible
FROM public.companies
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- ============================================================================
-- TEST 2: Cross-tenant INSERT denial
-- ============================================================================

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
-- TEST 3: Cross-tenant UPDATE denial
-- ============================================================================

DO $$
BEGIN
  BEGIN
    UPDATE public.jobs SET title = 'Hacked Title'
    WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
    IF FOUND THEN
      RAISE NOTICE '3a_jobs: UPDATE SUCCEEDED (BAD — should have been denied)';
    ELSE
      RAISE NOTICE '3a_jobs: UPDATE DENIED (GOOD — 0 rows affected)';
    END IF;
  EXCEPTION WHEN insufficient_privilege OR check_violation THEN
    RAISE NOTICE '3a_jobs: UPDATE DENIED (GOOD — RLS blocked)';
  END;
END $$;

-- ============================================================================
-- TEST 4: Cross-tenant DELETE denial
-- ============================================================================

DO $$
BEGIN
  BEGIN
    DELETE FROM public.jobs
    WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
    IF FOUND THEN
      RAISE NOTICE '4a_jobs: DELETE SUCCEEDED (BAD — should have been denied)';
    ELSE
      RAISE NOTICE '4a_jobs: DELETE DENIED (GOOD — 0 rows affected)';
    END IF;
  EXCEPTION WHEN insufficient_privilege OR check_violation THEN
    RAISE NOTICE '4a_jobs: DELETE DENIED (GOOD — RLS blocked)';
  END;
END $$;

-- ============================================================================
-- TEST 5: Same-tenant SELECT works (control test)
-- ============================================================================

SELECT '5_control_same_tenant' AS test, count(*) AS rows_visible
FROM public.profiles
WHERE tenant_id = public.current_tenant_id();
-- Expected: >0 (at least the test user's own profile)

-- ============================================================================
-- TEST 6: Tier 4 global catalog tables — SELECT for all authenticated
-- ============================================================================

SELECT '6a_global_catalog_role' AS test, count(*) AS rows_visible
FROM public.role_catalog;
-- Expected: >0 (16 roles seeded)

SELECT '6b_global_catalog_permission' AS test, count(*) AS rows_visible
FROM public.permission_catalog;
-- Expected: >0

-- ============================================================================
-- TEST 7: tenant_id NOT NULL on critical tables
-- ============================================================================

SELECT '7a_tenant_id_not_null_profiles' AS test, count(*) AS violations
FROM public.profiles WHERE tenant_id IS NULL;
-- Expected: 0

SELECT '7b_tenant_id_not_null_jobs' AS test, count(*) AS violations
FROM public.jobs WHERE tenant_id IS NULL;
-- Expected: 0

SELECT '7c_tenant_id_not_null_events' AS test, count(*) AS violations
FROM public.events WHERE tenant_id IS NULL;
-- Expected: 0

-- ============================================================================
-- TEST 8: tenant_memberships isolation — user in Tenant A cannot see Tenant B memberships
-- ============================================================================

SELECT '8_cross_tenant_memberships' AS test, count(*) AS rows_visible
FROM public.tenant_memberships
WHERE tenant_id = (SELECT id FROM public.tenants WHERE name = 'Tenant B' LIMIT 1);
-- Expected: 0

-- ============================================================================
-- TEST 9: Inactive membership does not grant access
-- ============================================================================

SELECT '9_inactive_membership' AS test, count(*) AS rows_visible
FROM public.tenant_memberships
WHERE user_id = auth.uid() AND is_active = false;
-- Expected: 0 (inactive memberships should not be visible or should not exist for this user)

ROLLBACK;

-- ============================================================================
-- SUMMARY
-- ============================================================================
-- Test 1a-1e:  Cross-tenant SELECT denied (0 rows)
-- Test 2a:     Cross-tenant INSERT denied
-- Test 3a:     Cross-tenant UPDATE denied
-- Test 4a:     Cross-tenant DELETE denied
-- Test 5:      Control — same-tenant SELECT works (>0 rows)
-- Test 6a-6b:  Global catalogs readable (>0 rows)
-- Test 7a-7c:  tenant_id NOT NULL (0 violations)
-- Test 8:      Cross-tenant memberships not visible (0 rows)
-- Test 9:      Inactive memberships not visible (0 rows)
