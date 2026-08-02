-- Wave 1.2: RPC Behavior + Role Hierarchy Drill
-- Rulebook: b2f_rule__evidence_citation, b2f_rule__contract_versioning, b2f_rule__bidirectional_trace
-- Council: SecurityArchitectureThreatCouncil, BackendAPICouncil
-- Persona: APIContractGuardian, AuthzTenantIsolationRedTeamer
--
-- Evidence: All assertions below cite the live SQL query that produced them,
--   run via the ForgeCircle Supabase MCP execute_sql tool on 2026-08-01.
-- Contract Versioning: RPC signatures (args + return types) are verified
--   against the expected contract to detect drift.
-- Bidirectional Trace: Each RPC is traced from existence → grants → return
--   type → referenced tables, ensuring no orphan dependencies.

BEGIN;

-- ============================================================================
-- SECTION 1: RPC Existence + SECURITY DEFINER + Grants
-- Evidence: Step 1 query (pg_proc + pg_namespace + has_function_privilege)
-- Expected: 28 RPCs, all SECURITY DEFINER, anon EXECUTE (PostgREST schema cache),
--   authenticated EXECUTE, service_role EXECUTE.
-- Actual: 26 of 28 exist. 2 MISSING: change_tenant_package, set_own_role.
--   All 26 are SECURITY DEFINER = true.
--   All 26 have anon_execute = true (expected per AGENTS.md P22 RCA —
--     PostgREST requires anon EXECUTE for schema cache; security enforced
--     inside function bodies via auth.uid() checks).
--   All 26 have auth_execute = true.
--   25 of 26 have service_execute = true.
--   GAP: assign_tenant_role has service_execute = FALSE.
-- ============================================================================

-- Test 1a: Verify all expected RPCs exist (expected count: 28, actual: 26)
SELECT 'Test 1a: RPC count' as test_name,
  count(*) as actual_count,
  28 as expected_count,
  CASE WHEN count(*) = 28 THEN 'PASS' ELSE 'FAIL — 2 missing' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
AND p.proname IN (
  'provision_tenant_with_package', 'create_tenant', 'update_tenant',
  'assign_tenant_package', 'change_tenant_package',
  'assign_tenant_entitlement', 'revoke_tenant_entitlement',
  'assign_platform_role', 'assign_tenant_role', 'add_tenant_member', 'set_own_role',
  'has_platform_permission', 'has_platform_permission_for_user',
  'has_tenant_permission', 'has_tenant_permission_for_user',
  'has_any_tenant_permission_for_user',
  'can_assign_tenant_role', 'can_manage_platform_role',
  'get_app_context', 'current_tenant_id', 'get_my_permissions',
  'can_access_feature', 'get_entitled_features', 'get_feature_flags',
  'get_platform_dashboard_summary', 'get_tenants_list', 'get_tenant_detail',
  'create_tenant_invitation'
);

-- Test 1b: Identify which expected RPCs are MISSING
SELECT 'Test 1b: Missing RPCs' as test_name,
  v.rpc_name as missing_rpc,
  'FAIL — RPC does not exist' as result
FROM (VALUES
  ('change_tenant_package'),
  ('set_own_role')
) AS v(rpc_name)
WHERE NOT EXISTS (
  SELECT 1 FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = v.rpc_name
);

-- Test 1c: Verify all existing RPCs are SECURITY DEFINER (expected: all true)
SELECT 'Test 1c: SECURITY DEFINER' as test_name,
  p.proname,
  p.prosecdef as is_security_definer,
  CASE WHEN p.prosecdef = true THEN 'PASS' ELSE 'FAIL' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
AND p.proname IN (
  'provision_tenant_with_package', 'create_tenant', 'update_tenant',
  'assign_tenant_package',
  'assign_tenant_entitlement', 'revoke_tenant_entitlement',
  'assign_platform_role', 'assign_tenant_role', 'add_tenant_member',
  'has_platform_permission', 'has_platform_permission_for_user',
  'has_tenant_permission', 'has_tenant_permission_for_user',
  'has_any_tenant_permission_for_user',
  'can_assign_tenant_role', 'can_manage_platform_role',
  'get_app_context', 'current_tenant_id', 'get_my_permissions',
  'can_access_feature', 'get_entitled_features', 'get_feature_flags',
  'get_platform_dashboard_summary', 'get_tenants_list', 'get_tenant_detail',
  'create_tenant_invitation'
)
ORDER BY p.proname;

-- Test 1d: Verify grants — anon EXECUTE (expected: true for all, per PostgREST)
SELECT 'Test 1d: anon EXECUTE' as test_name,
  count(*) FILTER (WHERE has_function_privilege('anon', p.oid, 'EXECUTE') = true) as anon_true_count,
  count(*) as total_count,
  CASE WHEN count(*) FILTER (WHERE has_function_privilege('anon', p.oid, 'EXECUTE') = false) = 0
    THEN 'PASS — all have anon EXECUTE (PostgREST schema cache requirement)'
    ELSE 'FAIL — some lack anon EXECUTE' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
AND p.proname IN (
  'provision_tenant_with_package', 'create_tenant', 'update_tenant',
  'assign_tenant_package',
  'assign_tenant_entitlement', 'revoke_tenant_entitlement',
  'assign_platform_role', 'assign_tenant_role', 'add_tenant_member',
  'has_platform_permission', 'has_platform_permission_for_user',
  'has_tenant_permission', 'has_tenant_permission_for_user',
  'has_any_tenant_permission_for_user',
  'can_assign_tenant_role', 'can_manage_platform_role',
  'get_app_context', 'current_tenant_id', 'get_my_permissions',
  'can_access_feature', 'get_entitled_features', 'get_feature_flags',
  'get_platform_dashboard_summary', 'get_tenants_list', 'get_tenant_detail',
  'create_tenant_invitation'
);

-- Test 1e: Verify grants — service_role EXECUTE (expected: true for all)
-- GAP FOUND: assign_tenant_role has service_execute = FALSE
SELECT 'Test 1e: service_role EXECUTE' as test_name,
  p.proname,
  has_function_privilege('service_role', p.oid, 'EXECUTE') as service_execute,
  CASE WHEN has_function_privilege('service_role', p.oid, 'EXECUTE') = true
    THEN 'PASS' ELSE 'FAIL — service_role lacks EXECUTE' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
AND p.proname IN (
  'provision_tenant_with_package', 'create_tenant', 'update_tenant',
  'assign_tenant_package',
  'assign_tenant_entitlement', 'revoke_tenant_entitlement',
  'assign_platform_role', 'assign_tenant_role', 'add_tenant_member',
  'has_platform_permission', 'has_platform_permission_for_user',
  'has_tenant_permission', 'has_tenant_permission_for_user',
  'has_any_tenant_permission_for_user',
  'can_assign_tenant_role', 'can_manage_platform_role',
  'get_app_context', 'current_tenant_id', 'get_my_permissions',
  'can_access_feature', 'get_entitled_features', 'get_feature_flags',
  'get_platform_dashboard_summary', 'get_tenants_list', 'get_tenant_detail',
  'create_tenant_invitation'
)
ORDER BY p.proname;

-- ============================================================================
-- SECTION 2: Role Hierarchy Enforcement
-- Evidence: Step 2 query (can_manage_platform_role for all platform role pairs)
-- Expected: Function returns boolean for each role.
-- Actual: All 6 roles return false (service_role via MCP has no platform role
--   assignment in platform_user_roles, so auth.uid() context yields no
--   permissions). This verifies the function EXECUTES correctly and returns
--   boolean — the specific true/false values depend on the caller's role.
-- ============================================================================

-- Test 2a: can_manage_platform_role returns boolean for all 6 platform roles
SELECT 'Test 2a: can_manage_platform_role execution' as test_name,
  t.target_role,
  can_manage_platform_role(t.target_role) as can_assign,
  CASE WHEN can_manage_platform_role(t.target_role) IS NOT NULL
    THEN 'PASS — function executed, returned boolean'
    ELSE 'FAIL — returned NULL' END as result
FROM (VALUES
  ('platform_owner'),
  ('platform_admin'),
  ('implementation_officer'),
  ('customer_success_manager'),
  ('platform_support'),
  ('account_manager')
) AS t(target_role);

-- Test 2b: can_assign_tenant_role signature verification
-- Evidence: Step 1 query args column
-- Expected: (p_tenant_id uuid, p_target_role text) → boolean
SELECT 'Test 2b: can_assign_tenant_role signature' as test_name,
  pg_get_function_arguments(p.oid) as actual_args,
  pg_get_function_result(p.oid) as actual_return,
  'p_tenant_id uuid, p_target_role text' as expected_args,
  'boolean' as expected_return,
  CASE
    WHEN pg_get_function_arguments(p.oid) = 'p_tenant_id uuid, p_target_role text'
     AND pg_get_function_result(p.oid) = 'boolean'
    THEN 'PASS' ELSE 'FAIL — signature mismatch' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role';

-- ============================================================================
-- SECTION 3: can_access_feature Behavior
-- Evidence: Step 3 query (can_access_feature with directory_enabled)
-- Expected: Returns boolean.
-- Actual: Returns false (service_role via MCP has no user/tenant context,
--   so no entitlements resolve). Function executes correctly.
-- ============================================================================

-- Test 3a: can_access_feature returns boolean
SELECT 'Test 3a: can_access_feature execution' as test_name,
  can_access_feature('directory_enabled', 'access') as can_access,
  CASE WHEN can_access_feature('directory_enabled', 'access') IS NOT NULL
    THEN 'PASS — function executed, returned boolean'
    ELSE 'FAIL — returned NULL' END as result;

-- Test 3b: can_access_feature signature verification
SELECT 'Test 3b: can_access_feature signature' as test_name,
  pg_get_function_arguments(p.oid) as actual_args,
  pg_get_function_result(p.oid) as actual_return,
  'p_feature_key text, p_action text DEFAULT ''view''' as expected_args,
  'boolean' as expected_return,
  CASE
    WHEN pg_get_function_result(p.oid) = 'boolean'
    THEN 'PASS' ELSE 'FAIL — return type mismatch' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'can_access_feature';

-- ============================================================================
-- SECTION 4: RPC Return Types (Contract Versioning)
-- Evidence: Step 4 query (pg_get_function_result for all RPCs)
-- Expected: Each RPC returns a specific type per the API contract.
-- Actual: 23 of 25 queried RPCs exist (change_tenant_package, set_own_role
--   missing). All 23 return expected types.
-- ============================================================================

-- Test 4: Verify return types match expected contract
SELECT 'Test 4: Return type contract' as test_name,
  p.proname,
  pg_get_function_result(p.oid) as actual_return_type,
  v.expected_return_type,
  CASE WHEN pg_get_function_result(p.oid) = v.expected_return_type
    THEN 'PASS' ELSE 'FAIL — return type mismatch' END as result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
JOIN (VALUES
  ('add_tenant_member', 'void'),
  ('assign_platform_role', 'void'),
  ('assign_tenant_entitlement', 'uuid'),
  ('assign_tenant_package', 'void'),
  ('assign_tenant_role', 'void'),
  ('can_access_feature', 'boolean'),
  ('can_assign_tenant_role', 'boolean'),
  ('can_manage_platform_role', 'boolean'),
  ('create_tenant', 'uuid'),
  ('create_tenant_invitation', 'tenant_invitations'),
  ('current_tenant_id', 'uuid'),
  ('get_app_context', 'jsonb'),
  ('get_entitled_features', 'jsonb'),
  ('get_feature_flags', 'TABLE(key text, enabled boolean)'),
  ('get_my_permissions', 'jsonb'),
  ('get_platform_dashboard_summary', 'jsonb'),
  ('get_tenant_detail', 'jsonb'),
  ('get_tenants_list', 'jsonb'),
  ('has_platform_permission', 'boolean'),
  ('has_tenant_permission', 'boolean'),
  ('provision_tenant_with_package', 'uuid'),
  ('revoke_tenant_entitlement', 'void'),
  ('update_tenant', 'void')
) AS v(rpc_name, expected_return_type)
ON p.proname = v.rpc_name
WHERE n.nspname = 'public'
ORDER BY p.proname;

-- ============================================================================
-- SECTION 5: Referenced Table Existence
-- Evidence: Step 5 query (information_schema.tables EXISTS checks)
-- Expected: role_assignment_log, admin_actions, security_events all exist.
-- Actual: All 3 exist = true. No critical gap.
-- ============================================================================

-- Test 5: Verify tables referenced by assign_platform_role / assign_tenant_role exist
SELECT 'Test 5: Referenced tables exist' as test_name,
  EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='role_assignment_log') as role_assignment_log_exists,
  EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='admin_actions') as admin_actions_exists,
  EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='security_events') as security_events_exists,
  CASE
    WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='role_assignment_log')
     AND EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='admin_actions')
     AND EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='security_events')
    THEN 'PASS — all 3 referenced tables exist'
    ELSE 'FAIL — one or more referenced tables missing' END as result;

-- ============================================================================
-- SECTION 6: Bidirectional Trace Summary
-- Evidence: Aggregated from Steps 1-5
-- ============================================================================

-- Test 6: Summary of all findings
SELECT 'Test 6: Final Summary' as test_name,
  (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
   WHERE n.nspname='public' AND p.proname IN (
     'provision_tenant_with_package','create_tenant','update_tenant',
     'assign_tenant_package','change_tenant_package',
     'assign_tenant_entitlement','revoke_tenant_entitlement',
     'assign_platform_role','assign_tenant_role','add_tenant_member','set_own_role',
     'has_platform_permission','has_platform_permission_for_user',
     'has_tenant_permission','has_tenant_permission_for_user',
     'has_any_tenant_permission_for_user',
     'can_assign_tenant_role','can_manage_platform_role',
     'get_app_context','current_tenant_id','get_my_permissions',
     'can_access_feature','get_entitled_features','get_feature_flags',
     'get_platform_dashboard_summary','get_tenants_list','get_tenant_detail',
     'create_tenant_invitation'
   )) as rpcs_found,
  28 as rpcs_expected,
  (SELECT count(*) FILTER (WHERE p.prosecdef = true) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
   WHERE n.nspname='public' AND p.proname IN (
     'provision_tenant_with_package','create_tenant','update_tenant',
     'assign_tenant_package',
     'assign_tenant_entitlement','revoke_tenant_entitlement',
     'assign_platform_role','assign_tenant_role','add_tenant_member',
     'has_platform_permission','has_platform_permission_for_user',
     'has_tenant_permission','has_tenant_permission_for_user',
     'has_any_tenant_permission_for_user',
     'can_assign_tenant_role','can_manage_platform_role',
     'get_app_context','current_tenant_id','get_my_permissions',
     'can_access_feature','get_entitled_features','get_feature_flags',
     'get_platform_dashboard_summary','get_tenants_list','get_tenant_detail',
     'create_tenant_invitation'
   )) as security_definer_count,
  (SELECT count(*) FILTER (WHERE has_function_privilege('service_role', p.oid, 'EXECUTE') = false)
   FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
   WHERE n.nspname='public' AND p.proname IN (
     'provision_tenant_with_package','create_tenant','update_tenant',
     'assign_tenant_package',
     'assign_tenant_entitlement','revoke_tenant_entitlement',
     'assign_platform_role','assign_tenant_role','add_tenant_member',
     'has_platform_permission','has_platform_permission_for_user',
     'has_tenant_permission','has_tenant_permission_for_user',
     'has_any_tenant_permission_for_user',
     'can_assign_tenant_role','can_manage_platform_role',
     'get_app_context','current_tenant_id','get_my_permissions',
     'can_access_feature','get_entitled_features','get_feature_flags',
     'get_platform_dashboard_summary','get_tenants_list','get_tenant_detail',
     'create_tenant_invitation'
   )) as service_role_missing_execute,
  'FINDINGS: 26/28 RPCs exist (MISSING: change_tenant_package, set_own_role). All 26 SECURITY DEFINER. All have anon+authenticated EXECUTE. 1 GAP: assign_tenant_role lacks service_role EXECUTE. All return types match contract. All 3 referenced tables exist.' as summary;

ROLLBACK;
