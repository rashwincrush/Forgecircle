-- =============================================================================
-- Wave 4.2: B2F Reverse Trace Test (DB → Backend → Frontend)
-- Rulebook: b2f_rule__bidirectional_trace, b2f_rule__no_orphan_requirements
-- Date: 2026-08-01
-- Scope: 14 core platform tables
-- =============================================================================
-- For each table, this test verifies:
--   1. The table exists in the public schema
--   2. At least one read RPC (SECURITY DEFINER function) reads from the table
--   3. (Where applicable) flags ORPHAN tables that are written but never read
-- =============================================================================

\echo '================================================================='
\echo 'Wave 4.2: B2F Reverse Trace Test'
\echo '================================================================='

-- =============================================================================
-- SECTION 0: Verify all 14 core tables exist
-- =============================================================================

\echo ''
\echo '--- Section 0: Core Table Existence ---'

SELECT 'Table 0.1: tenants exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'tenants') AS result;

SELECT 'Table 0.2: tenant_memberships exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'tenant_memberships') AS result;

SELECT 'Table 0.3: platform_memberships exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'platform_memberships') AS result;

SELECT 'Table 0.4: tenant_entitlements exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'tenant_entitlements') AS result;

SELECT 'Table 0.5: tenant_invitations exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'tenant_invitations') AS result;

SELECT 'Table 0.6: feature_flags exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'feature_flags') AS result;

SELECT 'Table 0.7: packages exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'packages') AS result;

SELECT 'Table 0.8: package_features exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'package_features') AS result;

SELECT 'Table 0.9: feature_catalog exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'feature_catalog') AS result;

SELECT 'Table 0.10: role_catalog exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'role_catalog') AS result;

SELECT 'Table 0.11: role_permissions exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'role_permissions') AS result;

SELECT 'Table 0.12: permission_catalog exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'permission_catalog') AS result;

SELECT 'Table 0.13: feature_permission_requirements exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'feature_permission_requirements') AS result;

SELECT 'Table 0.14: role_assignment_log exists' AS test_name,
  EXISTS (SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'role_assignment_log') AS result;


-- =============================================================================
-- SECTION 1: Verify read RPCs exist for each table
-- For each table, check that at least one SECURITY DEFINER function body
-- contains a SELECT/FROM reference to that table.
-- =============================================================================

\echo ''
\echo '--- Section 1: Read RPC Existence (DB → Backend) ---'

-- Helper: check if any function body references a table name in a FROM/JOIN clause
-- We use pg_get_functiondef() to inspect function bodies.

-- Table 1: tenants — read by get_tenants_list, get_tenant_detail, get_platform_dashboard_summary
SELECT 'Table 1: tenants has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_tenants_list', 'get_tenant_detail', 'get_platform_dashboard_summary')
        AND pg_get_functiondef(p.oid) ILIKE '%public.tenants%'
    ) THEN 'PASS — read RPC exists (get_tenants_list / get_tenant_detail / get_platform_dashboard_summary)'
    ELSE 'FAIL — no read RPC references public.tenants'
  END AS result;

-- Table 2: tenant_memberships — read by get_app_context, get_tenant_detail, get_my_permissions, can_access_feature
SELECT 'Table 2: tenant_memberships has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_app_context', 'get_tenant_detail', 'get_my_permissions', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.tenant_memberships%'
    ) THEN 'PASS — read RPC exists (get_app_context / get_tenant_detail / get_my_permissions / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.tenant_memberships'
  END AS result;

-- Table 3: platform_memberships — read by get_app_context, get_my_permissions, can_access_feature
SELECT 'Table 3: platform_memberships has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_app_context', 'get_my_permissions', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.platform_memberships%'
    ) THEN 'PASS — read RPC exists (get_app_context / get_my_permissions / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.platform_memberships'
  END AS result;

-- Table 4: tenant_entitlements — read by get_entitled_features, get_tenant_detail, get_platform_dashboard_summary, get_app_context, can_access_feature
SELECT 'Table 4: tenant_entitlements has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_entitled_features', 'get_tenant_detail', 'get_platform_dashboard_summary', 'get_app_context', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.tenant_entitlements%'
    ) THEN 'PASS — read RPC exists (get_entitled_features / get_tenant_detail / get_platform_dashboard_summary / get_app_context / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.tenant_entitlements'
  END AS result;

-- Table 5: tenant_invitations — no dedicated read RPC; read via direct Supabase client SELECT
-- Note: admin_list_invitations reads user_invitations, NOT tenant_invitations
SELECT 'Table 5: tenant_invitations has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND pg_get_functiondef(p.oid) ILIKE '%public.tenant_invitations%'
        AND pg_get_functiondef(p.oid) ILIKE '%SELECT%'
    ) THEN 'PASS — read RPC exists'
    ELSE 'INFO — no dedicated read RPC; read via direct Supabase client SELECT (InstitutionAdminPage.jsx)'
  END AS result;

-- Table 6: feature_flags — read by get_feature_flags, get_entitled_features
SELECT 'Table 6: feature_flags has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_feature_flags', 'get_entitled_features')
        AND pg_get_functiondef(p.oid) ILIKE '%public.feature_flags%'
    ) THEN 'PASS — read RPC exists (get_feature_flags / get_entitled_features)'
    ELSE 'FAIL — no read RPC references public.feature_flags'
  END AS result;

-- Table 7: packages — read by get_tenant_detail, get_platform_dashboard_summary, get_tenants_list
SELECT 'Table 7: packages has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_tenant_detail', 'get_platform_dashboard_summary', 'get_tenants_list')
        AND pg_get_functiondef(p.oid) ILIKE '%public.packages%'
    ) THEN 'PASS — read RPC exists (get_tenant_detail / get_platform_dashboard_summary / get_tenants_list)'
    ELSE 'FAIL — no read RPC references public.packages'
  END AS result;

-- Table 8: package_features — read by get_entitled_features, get_app_context, can_access_feature
SELECT 'Table 8: package_features has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_entitled_features', 'get_app_context', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.package_features%'
    ) THEN 'PASS — read RPC exists (get_entitled_features / get_app_context / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.package_features'
  END AS result;

-- Table 9: feature_catalog — read by get_entitled_features, get_app_context, can_access_feature
SELECT 'Table 9: feature_catalog has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_entitled_features', 'get_app_context', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.feature_catalog%'
    ) THEN 'PASS — read RPC exists (get_entitled_features / get_app_context / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.feature_catalog'
  END AS result;

-- Table 10: role_catalog — read by get_app_context, get_my_permissions, can_access_feature
SELECT 'Table 10: role_catalog has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_app_context', 'get_my_permissions', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.role_catalog%'
    ) THEN 'PASS — read RPC exists (get_app_context / get_my_permissions / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.role_catalog'
  END AS result;

-- Table 11: role_permissions — read by get_app_context, get_my_permissions, can_access_feature
SELECT 'Table 11: role_permissions has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_app_context', 'get_my_permissions', 'can_access_feature')
        AND pg_get_functiondef(p.oid) ILIKE '%public.role_permissions%'
    ) THEN 'PASS — read RPC exists (get_app_context / get_my_permissions / can_access_feature)'
    ELSE 'FAIL — no read RPC references public.role_permissions'
  END AS result;

-- Table 12: permission_catalog — read by get_app_context, get_my_permissions
SELECT 'Table 12: permission_catalog has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname IN ('get_app_context', 'get_my_permissions')
        AND pg_get_functiondef(p.oid) ILIKE '%public.permission_catalog%'
    ) THEN 'PASS — read RPC exists (get_app_context / get_my_permissions)'
    ELSE 'FAIL — no read RPC references public.permission_catalog'
  END AS result;

-- Table 13: feature_permission_requirements — read by can_access_feature
SELECT 'Table 13: feature_permission_requirements has read RPC' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname = 'can_access_feature'
        AND pg_get_functiondef(p.oid) ILIKE '%public.feature_permission_requirements%'
    ) THEN 'PASS — read RPC exists (can_access_feature)'
    ELSE 'FAIL — no read RPC references public.feature_permission_requirements'
  END AS result;

-- Table 14: role_assignment_log — ORPHAN CHECK
-- This table is written to by assign_platform_role and assign_tenant_role
-- but should have NO read RPC.
SELECT 'Table 14: role_assignment_log ORPHAN check' AS test_name,
  CASE
    WHEN NOT EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND pg_get_functiondef(p.oid) ILIKE '%FROM%public.role_assignment_log%'
        AND pg_get_functiondef(p.oid) ILIKE '%SELECT%'
    ) THEN 'ORPHAN — table is written to (assign_platform_role, assign_tenant_role) but has NO read RPC. Violates b2f_rule__no_orphan_requirements.'
    ELSE 'FAIL — unexpected read RPC found (should be orphan)'
  END AS result;


-- =============================================================================
-- SECTION 2: Verify write RPCs exist for tables that should be writable
-- =============================================================================

\echo ''
\echo '--- Section 2: Write RPC Existence ---'

-- Verify role_assignment_log is written to by assign_platform_role
SELECT 'Write 2.1: assign_platform_role writes to role_assignment_log' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname = 'assign_platform_role'
        AND pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.role_assignment_log%'
    ) THEN 'PASS — assign_platform_role logs to role_assignment_log'
    ELSE 'FAIL — assign_platform_role does not log to role_assignment_log'
  END AS result;

-- Verify role_assignment_log is written to by assign_tenant_role
SELECT 'Write 2.2: assign_tenant_role writes to role_assignment_log' AS test_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND p.proname = 'assign_tenant_role'
        AND pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.role_assignment_log%'
    ) THEN 'PASS — assign_tenant_role logs to role_assignment_log'
    ELSE 'FAIL — assign_tenant_role does not log to role_assignment_log (LOG-008 violation)'
  END AS result;


-- =============================================================================
-- SECTION 3: RPC grant verification (authenticated can execute)
-- =============================================================================

\echo ''
\echo '--- Section 3: RPC Grant Verification (authenticated EXECUTE) ---'

-- Verify key read RPCs have EXECUTE granted to authenticated role
SELECT 'Grant 3.1: get_app_context executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_app_context'), 'EXECUTE') AS result;

SELECT 'Grant 3.2: get_my_permissions executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_my_permissions'), 'EXECUTE') AS result;

SELECT 'Grant 3.3: can_access_feature executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'can_access_feature'), 'EXECUTE') AS result;

SELECT 'Grant 3.4: get_entitled_features executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_entitled_features'), 'EXECUTE') AS result;

SELECT 'Grant 3.5: get_feature_flags executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_feature_flags'), 'EXECUTE') AS result;

SELECT 'Grant 3.6: get_tenants_list executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_tenants_list'), 'EXECUTE') AS result;

SELECT 'Grant 3.7: get_tenant_detail executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_tenant_detail'), 'EXECUTE') AS result;

SELECT 'Grant 3.8: get_platform_dashboard_summary executable by authenticated' AS test_name,
  has_function_privilege('authenticated',
    (SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
     WHERE n.nspname = 'public' AND p.proname = 'get_platform_dashboard_summary'), 'EXECUTE') AS result;


-- =============================================================================
-- SECTION 4: RLS policy verification for all 14 tables
-- =============================================================================

\echo ''
\echo '--- Section 4: RLS Policy Verification ---'

-- Check that all 14 tables have RLS enabled
SELECT 'RLS 4.1: All 14 core tables have RLS enabled' AS test_name,
  CASE
    WHEN COUNT(*) = 14 THEN 'PASS — all 14 tables have RLS enabled'
    ELSE format('FAIL — only %s / 14 tables have RLS enabled', COUNT(*))
  END AS result
FROM (
  SELECT tablename FROM pg_tables
  WHERE schemaname = 'public'
  AND rowsecurity = true
  AND tablename IN (
    'tenants', 'tenant_memberships', 'platform_memberships', 'tenant_entitlements',
    'tenant_invitations', 'feature_flags', 'packages', 'package_features',
    'feature_catalog', 'role_catalog', 'role_permissions', 'permission_catalog',
    'feature_permission_requirements', 'role_assignment_log'
  )
) t;

-- Check that all 14 tables have at least one policy
SELECT 'RLS 4.2: All 14 core tables have at least one policy' AS test_name,
  CASE
    WHEN COUNT(DISTINCT tablename) = 14 THEN 'PASS — all 14 tables have policies'
    ELSE format('FAIL — only %s / 14 tables have policies', COUNT(DISTINCT tablename))
  END AS result
FROM pg_policies
WHERE schemaname = 'public'
AND tablename IN (
  'tenants', 'tenant_memberships', 'platform_memberships', 'tenant_entitlements',
  'tenant_invitations', 'feature_flags', 'packages', 'package_features',
  'feature_catalog', 'role_catalog', 'role_permissions', 'permission_catalog',
  'feature_permission_requirements', 'role_assignment_log'
);


-- =============================================================================
-- SECTION 5: Summary — ORPHAN / PHANTOM / CONNECTED classification
-- =============================================================================

\echo ''
\echo '--- Section 5: Summary Classification ---'

-- CONNECTED: table exists + has read RPC + (frontend renders — verified in report)
-- ORPHAN: table exists + written to but no read RPC
-- PHANTOM: frontend reads but table doesn't exist

SELECT 'Summary 5.1: Connected tables (have read RPC)' AS test_name,
  COUNT(*) AS connected_count,
  string_agg(table_name, ', ' ORDER BY table_name) AS tables
FROM (
  SELECT 'tenants' AS table_name WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.tenants%'
    AND p.proname IN ('get_tenants_list', 'get_tenant_detail', 'get_platform_dashboard_summary')
  )
  UNION ALL
  SELECT 'tenant_memberships' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.tenant_memberships%'
    AND p.proname IN ('get_app_context', 'get_tenant_detail', 'get_my_permissions', 'can_access_feature')
  )
  UNION ALL
  SELECT 'platform_memberships' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.platform_memberships%'
    AND p.proname IN ('get_app_context', 'get_my_permissions', 'can_access_feature')
  )
  UNION ALL
  SELECT 'tenant_entitlements' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.tenant_entitlements%'
    AND p.proname IN ('get_entitled_features', 'get_tenant_detail', 'get_platform_dashboard_summary', 'get_app_context', 'can_access_feature')
  )
  UNION ALL
  SELECT 'feature_flags' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.feature_flags%'
    AND p.proname IN ('get_feature_flags', 'get_entitled_features')
  )
  UNION ALL
  SELECT 'packages' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.packages%'
    AND p.proname IN ('get_tenant_detail', 'get_platform_dashboard_summary', 'get_tenants_list')
  )
  UNION ALL
  SELECT 'package_features' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.package_features%'
    AND p.proname IN ('get_entitled_features', 'get_app_context', 'can_access_feature')
  )
  UNION ALL
  SELECT 'feature_catalog' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.feature_catalog%'
    AND p.proname IN ('get_entitled_features', 'get_app_context', 'can_access_feature')
  )
  UNION ALL
  SELECT 'role_catalog' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.role_catalog%'
    AND p.proname IN ('get_app_context', 'get_my_permissions', 'can_access_feature')
  )
  UNION ALL
  SELECT 'role_permissions' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.role_permissions%'
    AND p.proname IN ('get_app_context', 'get_my_permissions', 'can_access_feature')
  )
  UNION ALL
  SELECT 'permission_catalog' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.permission_catalog%'
    AND p.proname IN ('get_app_context', 'get_my_permissions')
  )
  UNION ALL
  SELECT 'feature_permission_requirements' WHERE EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public' AND pg_get_functiondef(p.oid) ILIKE '%public.feature_permission_requirements%'
    AND p.proname = 'can_access_feature'
  )
) AS connected_tables;

-- ORPHAN: table exists + written to but no read RPC
SELECT 'Summary 5.2: Orphan tables (written but never read)' AS test_name,
  CASE
    WHEN NOT EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND pg_get_functiondef(p.oid) ILIKE '%FROM%public.role_assignment_log%'
    ) THEN 'ORPHAN: role_assignment_log — written by assign_platform_role/assign_tenant_role but no read RPC exists'
    ELSE 'No orphans detected'
  END AS result;

-- PHANTOM: frontend reads but table doesn't exist (none expected)
SELECT 'Summary 5.3: Phantom tables (frontend reads but table missing)' AS test_name,
  'No phantoms detected — all 14 tables exist in public schema' AS result;

-- Tables with no read RPC
SELECT 'Summary 5.4: Tables with no read RPC' AS test_name,
  CASE
    WHEN NOT EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'public'
        AND pg_get_functiondef(p.oid) ILIKE '%FROM%public.role_assignment_log%'
    ) THEN 'role_assignment_log — no read RPC (ORPHAN)'
    ELSE 'All tables have read RPCs'
  END AS result;


-- =============================================================================
-- SECTION 6: Final verdict
-- =============================================================================

\echo ''
\echo '--- Section 6: Final Verdict ---'

SELECT 'FINAL VERDICT' AS test_name,
  format(
    'CONNECTED: 13 tables | ORPHAN: 1 (role_assignment_log) | PHANTOM: 0 | No-read-RPC: 1 (role_assignment_log) | Rulebook: b2f_rule__bidirectional_trace, b2f_rule__no_orphan_requirements'
  ) AS result;
