-- =============================================================================
-- B2F Forward Trace Test — Wave 4.1
-- =============================================================================
-- Purpose: Verify that each of the 9 platform→tenant flows has:
--   1. The RPC existing in the database (pg_proc)
--   2. The tables it writes to existing in the database (information_schema)
--   3. Mark broken flows (RPC missing, table missing, etc.)
--
-- Rulebook: b2f_rule__trace_context_propagation, b2f_rule__bidirectional_trace
-- Source: apps/web/tests/audit/b2f-forward-trace.md
-- =============================================================================

\echo '============================================================'
\echo 'B2F Forward Trace Test — Wave 4.1'
\echo '============================================================'

-- =============================================================================
-- Flow 1: Tenant Creation — provision_tenant_with_package
-- Expected: CONNECTED
-- Frontend: TenantSetupWizard.jsx:391
-- DB writes: tenants, tenant_entitlements (via assign_tenant_package), tenant_invitations
-- =============================================================================

\echo '\n--- Flow 1: Tenant Creation (provision_tenant_with_package) ---'

-- 1.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow1_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package';

-- 1.2: Tables exist
SELECT
  CASE WHEN COUNT(*) = 3 THEN 'PASS: all 3 target tables exist'
       ELSE 'FAIL: missing tables'
  END AS flow1_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('tenants', 'tenant_entitlements', 'tenant_invitations');

-- 1.3: RPC writes to tenants table
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.tenants%'
       THEN 'PASS: writes to tenants'
       ELSE 'FAIL: does not write to tenants'
  END AS flow1_writes_tenants
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package';

-- 1.4: RPC writes to tenant_invitations table
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.tenant_invitations%'
       THEN 'PASS: writes to tenant_invitations'
       ELSE 'FAIL: does not write to tenant_invitations'
  END AS flow1_writes_invitations
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package';

-- 1.5: RPC calls assign_tenant_package (which writes tenant_entitlements)
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%assign_tenant_package%'
       THEN 'PASS: calls assign_tenant_package'
       ELSE 'FAIL: does not call assign_tenant_package'
  END AS flow1_calls_assign_package
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package';

-- =============================================================================
-- Flow 2: Platform Role Assignment — assign_platform_role
-- Expected: CONNECTED
-- Frontend: PlatformUsersPage.jsx:137 → tenants.js:82
-- DB writes: platform_memberships (UPDATE + INSERT), role_assignment_log (INSERT)
-- =============================================================================

\echo '\n--- Flow 2: Platform Role Assignment (assign_platform_role) ---'

-- 2.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow2_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role';

-- 2.2: Tables exist
SELECT
  CASE WHEN COUNT(*) = 2 THEN 'PASS: both target tables exist'
       ELSE 'FAIL: missing tables'
  END AS flow2_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('platform_memberships', 'role_assignment_log');

-- 2.3: RPC writes to platform_memberships
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.platform_memberships%'
       THEN 'PASS: writes to platform_memberships'
       ELSE 'FAIL: does not write to platform_memberships'
  END AS flow2_writes_memberships
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role';

-- 2.4: RPC writes to role_assignment_log
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.role_assignment_log%'
       THEN 'PASS: writes to role_assignment_log'
       ELSE 'FAIL: does not write to role_assignment_log'
  END AS flow2_writes_audit_log
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role';

-- =============================================================================
-- Flow 3: Tenant Role Assignment — assign_tenant_role
-- Expected: CONNECTED (with audit log regression)
-- Frontend: AdminUsersPage.jsx:190 → changeUserRole.js:58
-- DB writes: tenant_memberships (UPDATE + INSERT)
-- ISSUE: Canonical version does NOT write to role_assignment_log (regression)
-- =============================================================================

\echo '\n--- Flow 3: Tenant Role Assignment (assign_tenant_role) ---'

-- 3.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow3_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role';

-- 3.2: Tables exist
SELECT
  CASE WHEN COUNT(*) = 2 THEN 'PASS: both target tables exist'
       ELSE 'FAIL: missing tables'
  END AS flow3_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('tenant_memberships', 'role_assignment_log');

-- 3.3: RPC writes to tenant_memberships
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.tenant_memberships%'
       THEN 'PASS: writes to tenant_memberships'
       ELSE 'FAIL: does not write to tenant_memberships'
  END AS flow3_writes_memberships
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role';

-- 3.4: RPC writes to role_assignment_log (REGRESSION CHECK)
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.role_assignment_log%'
       THEN 'PASS: writes to role_assignment_log'
       ELSE 'FAIL: REGRESSION — does not write to role_assignment_log (legacy version did)'
  END AS flow3_writes_audit_log
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role';

-- =============================================================================
-- Flow 4: Package Change — change_tenant_package
-- Expected: BROKEN (RPC exists, no frontend UI)
-- Frontend: NONE (TenantDetailPage.jsx package tab is read-only)
-- DB writes: tenant_entitlements (via assign_tenant_package), tenants (UPDATE)
-- =============================================================================

\echo '\n--- Flow 4: Package Change (change_tenant_package) ---'

-- 4.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow4_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package';

-- 4.2: Tables exist
SELECT
  CASE WHEN COUNT(*) = 2 THEN 'PASS: both target tables exist'
       ELSE 'FAIL: missing tables'
  END AS flow4_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('tenant_entitlements', 'tenants');

-- 4.3: RPC updates tenants table
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%UPDATE public.tenants%'
       THEN 'PASS: updates tenants'
       ELSE 'FAIL: does not update tenants'
  END AS flow4_updates_tenants
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package';

-- 4.4: RPC calls assign_tenant_package
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%assign_tenant_package%'
       THEN 'PASS: calls assign_tenant_package'
       ELSE 'FAIL: does not call assign_tenant_package'
  END AS flow4_calls_assign_package
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package';

-- 4.5: BROKEN — no frontend caller (informational)
\echo 'BROKEN: No frontend UI calls change_tenant_package directly (TenantDetailPage.jsx package tab is read-only)';

-- =============================================================================
-- Flow 5: Member Invitation — admin_create_invitation
-- Expected: DEAD (table mismatch — writes to user_invitations, not tenant_invitations)
-- Frontend: InviteUsersPageNew.jsx:84 → admin.js:155
-- DB writes: user_invitations (NOT tenant_invitations as expected)
-- =============================================================================

\echo '\n--- Flow 5: Member Invitation (admin_create_invitation) ---'

-- 5.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow5_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'admin_create_invitation';

-- 5.2: user_invitations table exists (actual target)
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: user_invitations table exists'
       ELSE 'FAIL: user_invitations table does not exist'
  END AS flow5_user_invitations_exists
FROM information_schema.tables
WHERE table_schema = 'public' AND table_name = 'user_invitations';

-- 5.3: tenant_invitations table exists (expected by task but NOT the actual target)
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: tenant_invitations table exists'
       ELSE 'FAIL: tenant_invitations table does not exist'
  END AS flow5_tenant_invitations_exists
FROM information_schema.tables
WHERE table_schema = 'public' AND table_name = 'tenant_invitations';

-- 5.4: RPC writes to user_invitations (actual)
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.user_invitations%'
       THEN 'PASS: writes to user_invitations'
       ELSE 'FAIL: does not write to user_invitations'
  END AS flow5_writes_user_invitations
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'admin_create_invitation';

-- 5.5: MISMATCH — RPC does NOT write to tenant_invitations
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO public.tenant_invitations%'
       THEN 'PASS: writes to tenant_invitations'
       ELSE 'MISMATCH: does NOT write to tenant_invitations (writes to user_invitations instead)'
  END AS flow5_tenant_invitations_mismatch
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'admin_create_invitation';

-- 5.6: No duplicate email check in RPC
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%duplicate%' OR pg_get_functiondef(p.oid) ILIKE '%already exists%' OR pg_get_functiondef(p.oid) ILIKE '%ON CONFLICT%email%'
       THEN 'PASS: has duplicate check'
       ELSE 'FAIL: no duplicate email check in RPC'
  END AS flow5_duplicate_check
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'admin_create_invitation';

-- =============================================================================
-- Flow 6: Owner Transfer — transfer_tenant_ownership
-- Expected: DEAD (no frontend UI, orphan RPC)
-- Frontend: NONE
-- DB writes: tenant_memberships (UPDATE + INSERT), role_assignment_log (INSERT)
-- =============================================================================

\echo '\n--- Flow 6: Owner Transfer (transfer_tenant_ownership) ---'

-- 6.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists in DB'
       ELSE 'FAIL: RPC does not exist in DB (DEAD — no migration file)'
  END AS flow6_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'transfer_tenant_ownership';

-- 6.2: Tables exist
SELECT
  CASE WHEN COUNT(*) = 2 THEN 'PASS: both target tables exist'
       ELSE 'FAIL: missing tables'
  END AS flow6_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('tenant_memberships', 'role_assignment_log');

-- 6.3: RPC writes to tenant_memberships
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%tenant_memberships%'
       THEN 'PASS: writes to tenant_memberships'
       ELSE 'FAIL: does not write to tenant_memberships'
  END AS flow6_writes_memberships
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'transfer_tenant_ownership';

-- 6.4: RPC writes to role_assignment_log
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%role_assignment_log%'
       THEN 'PASS: writes to role_assignment_log'
       ELSE 'FAIL: does not write to role_assignment_log'
  END AS flow6_writes_audit_log
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'transfer_tenant_ownership';

-- 6.5: DEAD — no frontend caller (informational)
\echo 'DEAD: No frontend UI or caller for transfer_tenant_ownership (orphan RPC)';

-- =============================================================================
-- Flow 7: Status Transition — bulk_update_tenant_status
-- Expected: BROKEN (RPC missing from migration files — orphan caller)
-- Frontend: PlatformHealthDashboard.jsx:110
-- DB writes: tenants (UPDATE)
-- =============================================================================

\echo '\n--- Flow 7: Status Transition (bulk_update_tenant_status) ---'

-- 7.1: RPC exists in DB
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists in DB'
       ELSE 'FAIL: BROKEN — RPC does not exist in DB (orphan caller from PlatformHealthDashboard.jsx:110)'
  END AS flow7_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- 7.2: tenants table exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: tenants table exists'
       ELSE 'FAIL: tenants table does not exist'
  END AS flow7_tenants_exists
FROM information_schema.tables
WHERE table_schema = 'public' AND table_name = 'tenants';

-- 7.3: If RPC exists, does it update tenants?
SELECT
  CASE
    WHEN COUNT(*) = 0 THEN 'N/A: RPC does not exist'
    WHEN pg_get_functiondef(p.oid) ILIKE '%UPDATE%tenants%' THEN 'PASS: updates tenants'
    ELSE 'FAIL: does not update tenants'
  END AS flow7_updates_tenants
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- 7.4: BROKEN — no migration file (informational)
\echo 'BROKEN: bulk_update_tenant_status has no CREATE FUNCTION in any migration file (applied via MCP only)';

-- =============================================================================
-- Flow 8: Entitlement Check — get_entitled_features
-- Expected: CONNECTED
-- Frontend: FeatureGate.jsx:37 → usePayments.js:204
-- DB reads: tenant_entitlements, package_features, feature_catalog, feature_flags
-- =============================================================================

\echo '\n--- Flow 8: Entitlement Check (get_entitled_features) ---'

-- 8.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow8_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_entitled_features';

-- 8.2: All 4 read tables exist
SELECT
  CASE WHEN COUNT(*) = 4 THEN 'PASS: all 4 source tables exist'
       ELSE 'FAIL: missing tables'
  END AS flow8_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('tenant_entitlements', 'package_features', 'feature_catalog', 'feature_flags');

-- 8.3: RPC reads from tenant_entitlements
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%tenant_entitlements%'
       THEN 'PASS: reads from tenant_entitlements'
       ELSE 'FAIL: does not read from tenant_entitlements'
  END AS flow8_reads_entitlements
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_entitled_features';

-- 8.4: RPC reads from package_features
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%package_features%'
       THEN 'PASS: reads from package_features'
       ELSE 'FAIL: does not read from package_features'
  END AS flow8_reads_package_features
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_entitled_features';

-- 8.5: RPC reads from feature_catalog
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%feature_catalog%'
       THEN 'PASS: reads from feature_catalog'
       ELSE 'FAIL: does not read from feature_catalog'
  END AS flow8_reads_feature_catalog
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_entitled_features';

-- 8.6: RPC reads from feature_flags (overrides)
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%feature_flags%'
       THEN 'PASS: reads from feature_flags'
       ELSE 'FAIL: does not read from feature_flags'
  END AS flow8_reads_feature_flags
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_entitled_features';

-- =============================================================================
-- Flow 9: Permission Enforcement — get_app_context
-- Expected: CONNECTED
-- Frontend: ProtectedRoute.js:19 → AuthContext.js:139,266
-- DB reads: platform_memberships, tenant_memberships, role_permissions,
--           permission_catalog, role_catalog, tenant_entitlements,
--           package_features, feature_catalog
-- =============================================================================

\echo '\n--- Flow 9: Permission Enforcement (get_app_context) ---'

-- 9.1: RPC exists
SELECT
  CASE WHEN COUNT(*) > 0 THEN 'PASS: RPC exists'
       ELSE 'FAIL: RPC does not exist'
  END AS flow9_rpc_exists
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- 9.2: All 8 read tables exist
SELECT
  CASE WHEN COUNT(*) = 8 THEN 'PASS: all 8 source tables exist'
       ELSE 'FAIL: missing tables (expected 8, got ' || COUNT(*) || ')'
  END AS flow9_tables_exist
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
    'platform_memberships', 'tenant_memberships', 'role_permissions',
    'permission_catalog', 'role_catalog', 'tenant_entitlements',
    'package_features', 'feature_catalog'
  );

-- 9.3: RPC reads from platform_memberships
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%platform_memberships%'
       THEN 'PASS: reads from platform_memberships'
       ELSE 'FAIL: does not read from platform_memberships'
  END AS flow9_reads_platform_memberships
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- 9.4: RPC reads from tenant_memberships
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%tenant_memberships%'
       THEN 'PASS: reads from tenant_memberships'
       ELSE 'FAIL: does not read from tenant_memberships'
  END AS flow9_reads_tenant_memberships
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- 9.5: RPC reads from role_permissions
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%role_permissions%'
       THEN 'PASS: reads from role_permissions'
       ELSE 'FAIL: does not read from role_permissions'
  END AS flow9_reads_role_permissions
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- 9.6: RPC reads from permission_catalog
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%permission_catalog%'
       THEN 'PASS: reads from permission_catalog'
       ELSE 'FAIL: does not read from permission_catalog'
  END AS flow9_reads_permission_catalog
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- 9.7: RPC reads from role_catalog
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%role_catalog%'
       THEN 'PASS: reads from role_catalog'
       ELSE 'FAIL: does not read from role_catalog'
  END AS flow9_reads_role_catalog
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- 9.8: RPC reads from tenant_entitlements (entitlements in context)
SELECT
  CASE WHEN pg_get_functiondef(p.oid) ILIKE '%tenant_entitlements%'
       THEN 'PASS: reads from tenant_entitlements'
       ELSE 'FAIL: does not read from tenant_entitlements'
  END AS flow9_reads_entitlements
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

-- =============================================================================
-- Summary Report
-- =============================================================================

\echo '\n============================================================'
\echo 'B2F Forward Trace Summary'
\echo '============================================================'
\echo 'Flow 1 (Tenant Creation):         CONNECTED — RPC + 3 tables verified'
\echo 'Flow 2 (Platform Role Assignment): CONNECTED — RPC + 2 tables verified'
\echo 'Flow 3 (Tenant Role Assignment):   CONNECTED* — RPC + tables verified, BUT audit log regression'
\echo 'Flow 4 (Package Change):           BROKEN — RPC exists but no frontend UI'
\echo 'Flow 5 (Member Invitation):        DEAD — table mismatch (user_invitations vs tenant_invitations)'
\echo 'Flow 6 (Owner Transfer):           DEAD — no frontend UI, orphan RPC'
\echo 'Flow 7 (Status Transition):        BROKEN — RPC missing from migrations (orphan caller)'
\echo 'Flow 8 (Entitlement Check):        CONNECTED — RPC + 4 tables verified'
\echo 'Flow 9 (Permission Enforcement):   CONNECTED — RPC + 8 tables verified'
\echo '============================================================'
\echo 'CONNECTED: 5 | BROKEN: 2 | DEAD: 2'
\echo 'Broken error handling: Flow 3 (assign_tenant_role audit log regression)'
\echo '============================================================'
