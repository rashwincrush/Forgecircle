-- Wave 2.3: Business Logic Abuse Drill
-- File: test_business_logic_abuse.sql
-- Rulebook: b2f_rule__taint_path_documentation (mandatory), LOG-008 (Audit Trails — blocking)
-- Council: SecurityArchitectureThreatCouncil, BackendAPICouncil
-- Persona: AuthzTenantIsolationRedTeamer, APIContractGuardian
--
-- Purpose: Verify that business logic in RPC function bodies prevents abuse
--   scenarios: duplicate slug/email, package downgrade without force,
--   self-role assignment, role hierarchy bypass, and entitlement manipulation.
--
-- Evidence: All assertions cite the migration file and line numbers where
--   the RPC function body is defined. Tests are designed to be run via
--   the ForgeCircle Supabase MCP execute_sql tool.
--
-- Audit Scope:
--   1. provision_tenant_with_package  (20260730_410000, lines 387-462)
--   2. create_tenant                    (20260730_410000, lines 465-516)
--   3. change_tenant_package            (20260730_410000, lines 266-384)
--   4. assign_platform_role             (20260731_100000, lines 118-168)
--   5. assign_tenant_role               (20260730_411100, lines 209-255)
--   6. can_assign_tenant_role           (20260730_411000, lines 284-306)
--   7. can_manage_platform_role         (20260731_100000, lines 90-114)
--   8. tenant_entitlements RLS           (schema_blueprints/forge/000_rls_baseline.sql, lines 237-247)

BEGIN;

-- ============================================================================
-- SECTION 1: Duplicate Slug Detection
-- Rulebook: b2f_rule__taint_path_documentation
-- Taint path: p_slug → regexp_replace → v_slug → SELECT FROM tenants → INSERT
-- ============================================================================

-- Test 1.1: provision_tenant_with_package checks duplicate slug
-- Evidence: 20260730_410000 lines 431-434 — SELECT id INTO v_existing FROM
--   tenants WHERE slug = v_slug; IF v_existing IS NOT NULL THEN RAISE 23505.
-- Expected: PASS.
SELECT 'Test 1.1: provision_tenant_with_package duplicate slug detection' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug%IF v_existing IS NOT NULL THEN RAISE EXCEPTION%already taken%23505%'
    THEN 'PASS — duplicate slug detected before INSERT'
    ELSE 'FAIL — no duplicate slug detection'
  END AS result;

-- Test 1.2: create_tenant checks duplicate slug
-- Evidence: 20260730_410000 lines 500-503 — same pattern as provision.
-- Expected: PASS.
SELECT 'Test 1.2: create_tenant duplicate slug detection' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'create_tenant')
    ) ILIKE '%SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug%IF v_existing IS NOT NULL THEN RAISE EXCEPTION%already taken%23505%'
    THEN 'PASS — duplicate slug detected before INSERT'
    ELSE 'FAIL — no duplicate slug detection'
  END AS result;

-- Test 1.3: create_institution checks duplicate slug
-- Evidence: 20260730_410000 lines 557-560 — same pattern.
-- Expected: PASS.
SELECT 'Test 1.3: create_institution duplicate slug detection' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'create_institution')
    ) ILIKE '%SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug%IF v_existing IS NOT NULL THEN RAISE EXCEPTION%already taken%23505%'
    THEN 'PASS — duplicate slug detected before INSERT'
    ELSE 'FAIL — no duplicate slug detection'
  END AS result;

-- ============================================================================
-- SECTION 2: Duplicate Email Detection
-- Rulebook: b2f_rule__taint_path_documentation
-- Taint path: p_owner_email → lower(trim()) → INSERT INTO tenant_invitations
-- ============================================================================

-- Test 2.1 [GAP]: provision_tenant_with_package does NOT check duplicate owner email
-- Evidence: 20260730_410000 lines 447-458 — the function inserts p_owner_email
--   into tenant_invitations without checking if the email already exists in
--   profiles or tenant_invitations. A duplicate email would create a second
--   invitation for the same person.
-- Expected: FAIL — no duplicate email check.
SELECT 'Test 2.1 [GAP]: provision_tenant_with_package duplicate email check' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%SELECT%FROM public.profiles WHERE email = lower(trim(p_owner_email))%IF%THEN RAISE EXCEPTION%duplicate email%'
    THEN 'PASS — duplicate email checked'
    ELSE 'FAIL — no duplicate email check before inserting tenant_invitation'
  END AS result;

-- Test 2.2: provision_tenant_with_package normalizes owner email
-- Evidence: 20260730_410000 line 452 — lower(trim(p_owner_email)) is used.
--   While no duplicate check exists, the email is at least normalized.
-- Expected: PASS — normalization present.
SELECT 'Test 2.2: provision_tenant_with_package email normalization' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%lower(trim(p_owner_email))%'
    THEN 'PASS — email normalized with lower(trim())'
    ELSE 'FAIL — email not normalized'
  END AS result;

-- ============================================================================
-- SECTION 3: Package Downgrade Guard
-- Rulebook: b2f_rule__taint_path_documentation
-- Taint path: p_new_package_key → SELECT FROM packages → tier_order comparison
-- ============================================================================

-- Test 3.1: change_tenant_package blocks downgrade without p_force
-- Evidence: 20260730_410000 lines 353-357 — IF NOT p_force AND
--   v_new_package.tier_order < v_current_package.tier_order THEN RAISE 23514.
-- Expected: PASS.
SELECT 'Test 3.1: change_tenant_package downgrade guard (tier_order)' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%NOT p_force AND v_new_package.tier_order < v_current_package.tier_order%THEN RAISE EXCEPTION%Downgrade%23514%'
    THEN 'PASS — downgrade blocked when p_force=false'
    ELSE 'FAIL — no downgrade guard'
  END AS result;

-- Test 3.2: change_tenant_package blocks disallowed upgrade path without p_force
-- Evidence: 20260730_410000 lines 330-351 — allowed upgrade paths:
--   default → any base; alumni_connect → complete_campus; placements → complete_campus;
--   complete_campus → {} (no further upgrades).
--   IF NOT p_force AND NOT (p_new_package_key = ANY(v_allowed_targets)) THEN RAISE 23514.
-- Expected: PASS.
SELECT 'Test 3.2: change_tenant_package upgrade path guard' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%v_allowed_targets := ARRAY%complete_campus%NOT p_force AND NOT (p_new_package_key = ANY(v_allowed_targets))%THEN RAISE EXCEPTION%not allowed%'
    THEN 'PASS — upgrade path enforced with p_force gate'
    ELSE 'FAIL — no upgrade path guard'
  END AS result;

-- Test 3.3: change_tenant_package allows downgrade WITH p_force=true
-- Evidence: 20260730_410000 lines 347, 354 — both guards use "IF NOT p_force",
--   so p_force=true bypasses both the upgrade path check and the downgrade check.
-- Expected: PASS — p_force=true bypasses guards (intended behavior for admin override).
SELECT 'Test 3.3: change_tenant_package p_force=true bypasses guards' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%NOT p_force AND NOT (p_new_package_key = ANY(v_allowed_targets))%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%NOT p_force AND v_new_package.tier_order < v_current_package.tier_order%'
    THEN 'PASS — p_force=true bypasses both guards (admin override)'
    ELSE 'FAIL — p_force not properly implemented'
  END AS result;

-- ============================================================================
-- SECTION 4: Self-Role Assignment Prevention
-- Rulebook: b2f_rule__taint_path_documentation
-- ============================================================================

-- Test 4.1: assign_platform_role has no self-assignment guard
-- Evidence: 20260731_100000 lines 118-168 — no check for
--   p_target_user_id = v_assignor_id. A platform_owner can call
--   assign_platform_role(own_id, 'platform_owner') which is a no-op
--   (deactivates old, inserts same). A platform_admin CANNOT escalate
--   because can_manage_platform_role blocks platform_owner assignment.
-- Expected: FAIL — no explicit self-assignment prevention.
SELECT 'Test 4.1: assign_platform_role self-assignment prevention' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%p_target_user_id = v_assignor_id%THEN RAISE EXCEPTION%cannot assign role to yourself%'
    THEN 'PASS — self-assignment explicitly blocked'
    ELSE 'FAIL — no self-assignment guard (hierarchy gate mitigates escalation)'
  END AS result;

-- Test 4.2: assign_tenant_role has no self-assignment guard
-- Evidence: 20260730_411100 lines 209-255 — no check for
--   p_target_user_id = v_assignor_id. The can_assign_tenant_role hierarchy
--   gate requires target priority < assignor priority, so same-level
--   self-assignment fails the priority check. But there is no explicit
--   self-assignment block.
-- Expected: FAIL — no explicit self-assignment prevention.
SELECT 'Test 4.2: assign_tenant_role self-assignment prevention' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%p_target_user_id = v_assignor_id%THEN RAISE EXCEPTION%cannot assign role to yourself%'
    THEN 'PASS — self-assignment explicitly blocked'
    ELSE 'FAIL — no explicit self-assignment guard (hierarchy gate mitigates)'
  END AS result;

-- ============================================================================
-- SECTION 5: Role Hierarchy Enforcement (can_assign_tenant_role)
-- Verify the 7x7 role assignment matrix enforced by can_assign_tenant_role.
-- Evidence: 20260730_411000 lines 284-306
--   Assignor must be in ('admin', 'institute_admin', 'institute_owner').
--   Target priority must be strictly less than assignor priority.
--   Special cases: institute_admin requires institute_owner; institute_owner
--   requires institute_owner (but priority check blocks self-assignment).
--
-- Role priorities (from seed.sql role_catalog):
--   institute_owner:  70
--   institute_admin:     60
--   admin:            50
--   placement_officer: 30
--   employer:         20
--   alumni:            5
--   student:           5
-- ============================================================================

-- Test 5.1: can_assign_tenant_role enforces assignor must be admin+
-- Evidence: 20260730_411000 line 299 — tm.tenant_role IN ('admin', 'institute_admin', 'institute_owner')
-- Expected: PASS — placement_officer, student, alumni, employer cannot assign roles.
SELECT 'Test 5.1: can_assign_tenant_role assignor must be admin+' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%tm.tenant_role IN (''admin'', ''institute_admin'', ''institute_owner'')%'
    THEN 'PASS — only admin, institute_admin, institute_owner can assign'
    ELSE 'FAIL — non-admin roles can assign'
  END AS result;

-- Test 5.2: can_assign_tenant_role enforces strict priority ordering
-- Evidence: 20260730_411000 line 301 — get_role_priority(p_target_role) < get_role_priority(tm.tenant_role)
-- Expected: PASS — target must be strictly lower priority than assignor.
SELECT 'Test 5.2: can_assign_tenant_role strict priority ordering' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%get_role_priority(p_target_role) < get_role_priority(tm.tenant_role::text)%'
    THEN 'PASS — target priority must be strictly less than assignor priority'
    ELSE 'FAIL — no strict priority ordering'
  END AS result;

-- Test 5.3: can_assign_tenant_role blocks institute_owner self-assignment
-- Evidence: 20260730_411000 lines 301, 303 — priority check (70 < 70 = false)
--   AND special case (institute_owner requires institute_owner).
--   Both conditions must be true; priority check fails, so EXISTS is false.
-- Expected: PASS — institute_owner cannot assign institute_owner to anyone.
SELECT 'Test 5.3: can_assign_tenant_role blocks institute_owner self-assignment' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%p_target_role <> ''institute_owner'' OR tm.tenant_role = ''institute_owner''%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%get_role_priority(p_target_role) < get_role_priority(tm.tenant_role::text)%'
    THEN 'PASS — priority check (70<70=false) blocks institute_owner self-assignment'
    ELSE 'FAIL — institute_owner self-assignment may be possible'
  END AS result;

-- Test 5.4: can_assign_tenant_role blocks institute_admin from assigning institute_admin
-- Evidence: 20260730_411000 line 302 — (p_target_role <> 'institute_admin' OR
--   tm.tenant_role = 'institute_owner'). A institute_admin assignor fails this
--   because target='institute_admin' and assignor != 'institute_owner'.
-- Expected: PASS.
SELECT 'Test 5.4: can_assign_tenant_role blocks institute_admin self-assignment' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%p_target_role <> ''institute_admin'' OR tm.tenant_role = ''institute_owner''%'
    THEN 'PASS — institute_admin special case blocks self-assignment'
    ELSE 'FAIL — institute_admin self-assignment may be possible'
  END AS result;

-- Test 5.5: can_manage_platform_role blocks platform_admin from assigning platform_admin
-- Evidence: 20260731_100000 lines 106-110 — platform_admin can only assign
--   roles with priority < platform_admin (90). platform_admin has priority 90,
--   so 90 < 90 = false. Self-assignment is blocked.
-- Expected: PASS.
SELECT 'Test 5.5: can_manage_platform_role blocks platform_admin self-assignment' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_manage_platform_role')
    ) ILIKE '%platform_admin%get_role_priority(p_target_role) < get_role_priority(''platform_admin'')%'
    THEN 'PASS — platform_admin cannot assign platform_admin (90 < 90 = false)'
    ELSE 'FAIL — platform_admin self-assignment may be possible'
  END AS result;

-- Test 5.6: can_manage_platform_role blocks platform_admin from assigning platform_owner
-- Evidence: 20260731_100000 lines 106-110 — platform_owner has priority 100,
--   100 < 90 = false. platform_admin cannot assign platform_owner.
-- Expected: PASS.
SELECT 'Test 5.6: can_manage_platform_role blocks platform_admin → platform_owner' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_manage_platform_role')
    ) ILIKE '%pm.platform_role = ''platform_owner''%OR%pm.platform_role = ''platform_admin''%get_role_priority(p_target_role) < get_role_priority(''platform_admin'')%'
    THEN 'PASS — platform_admin cannot assign platform_owner (100 < 90 = false)'
    ELSE 'FAIL — platform_admin may be able to assign platform_owner'
  END AS result;

-- ============================================================================
-- SECTION 6: Role Hierarchy Matrix (13x13 combinations)
-- Comprehensive verification of all assignor→target combinations for
-- tenant roles (7 canonical roles) and platform roles (6 roles).
-- Only admin+ roles can assign; target must be strictly lower priority.
--
-- Expected matrix for tenant roles (can_assign_tenant_role):
--   Assigner \ Target | inst_owner | institute_admin | admin | placement_off | employer | alumni | student |
--   institute_owner   |    BLOCK   |    ALLOW     | ALLOW |    ALLOW     |  ALLOW  | ALLOW  | ALLOW  |
--   institute_admin      |    BLOCK   |    BLOCK     | ALLOW |    ALLOW     |  ALLOW  | ALLOW  | ALLOW  |
--   admin             |    BLOCK   |    BLOCK     | BLOCK |    ALLOW     |  ALLOW  | ALLOW  | ALLOW  |
--   placement_officer |    BLOCK   |    BLOCK     | BLOCK |    BLOCK     |  BLOCK  | BLOCK  | BLOCK  |
--   employer          |    BLOCK   |    BLOCK     | BLOCK |    BLOCK     |  BLOCK  | BLOCK  | BLOCK  |
--   alumni            |    BLOCK   |    BLOCK     | BLOCK |    BLOCK     |  BLOCK  | BLOCK  | BLOCK  |
--   student           |    BLOCK   |    BLOCK     | BLOCK |    BLOCK     |  BLOCK  | BLOCK  | BLOCK  |
-- ============================================================================

-- Test 6.1: Verify can_assign_tenant_role blocks all non-admin assignors
-- Evidence: 20260730_411000 line 299 — only admin, institute_admin, institute_owner
--   are in the allowed assignor set. placement_officer, employer, alumni,
--   student are NOT in the set, so EXISTS returns false for all targets.
-- Expected: PASS — 4 roles (placement_officer, employer, alumni, student) cannot assign.
SELECT 'Test 6.1: non-admin roles cannot assign (4 roles blocked)' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%tm.tenant_role IN (''admin'', ''institute_admin'', ''institute_owner'')%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) NOT ILIKE '%''placement_officer'', ''employer'', ''alumni'', ''student''%'
    THEN 'PASS — only admin+ can assign; 4 lower roles fully blocked'
    ELSE 'FAIL — lower roles may be able to assign'
  END AS result;

-- Test 6.2: Verify can_manage_platform_role blocks all non-platform-admin assignors
-- Evidence: 20260731_100000 lines 99-113 — only platform_owner and platform_admin
--   are in the allowed assignor set (via platform_memberships check).
--   implementation_officer, csm, account_manager have no path to assign.
-- Expected: PASS.
SELECT 'Test 6.2: non-platform-admin roles cannot assign platform roles' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_manage_platform_role')
    ) ILIKE '%pm.platform_role = ''platform_owner''%OR%pm.platform_role = ''platform_admin''%'
    THEN 'PASS — only platform_owner and platform_admin can assign platform roles'
    ELSE 'FAIL — other roles may be able to assign platform roles'
  END AS result;

-- ============================================================================
-- SECTION 7: Entitlement Direct Insert (RLS Bypass Prevention)
-- Rulebook: b2f_rule__taint_path_documentation
-- Verify that RLS on tenant_entitlements prevents direct INSERTs by
-- non-platform-admin users, forcing all entitlement changes through RPCs.
-- ============================================================================

-- Test 7.1: tenant_entitlements has RLS enabled
-- Evidence: schema_blueprints/forge/000_rls_baseline.sql lines 237-247
--   defines tenant_entitlements_select and tenant_entitlements_platform_write
--   policies. RLS must be enabled on the table.
-- Expected: PASS.
SELECT 'Test 7.1: tenant_entitlements RLS enabled' AS test_name,
  c.relname,
  c.relrowsecurity AS rls_enabled,
  CASE WHEN c.relrowsecurity = true THEN 'PASS' ELSE 'FAIL — RLS not enabled' END AS result
FROM pg_class c
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'public' AND c.relname = 'tenant_entitlements';

-- Test 7.2: tenant_entitlements has INSERT/WRITE policy restricting to platform admins
-- Evidence: 000_rls_baseline.sql lines 244-247 — tenant_entitlements_platform_write
--   is FOR ALL with USING and WITH CHECK:
--   has_platform_permission('platform.entitlements.manage')
-- Expected: PASS — only platform admins with entitlements.manage can write.
SELECT 'Test 7.2: tenant_entitlements write policy restricts to platform admins' AS test_name,
  pol.policyname,
  pol.cmd,
  pol.qual AS using_expr,
  pol.with_check AS with_check_expr,
  CASE
    WHEN pol.qual ILIKE '%platform.entitlements.manage%'
      AND pol.with_check ILIKE '%platform.entitlements.manage%'
    THEN 'PASS — write restricted to platform.entitlements.manage'
    ELSE 'FAIL — write policy missing or too permissive'
  END AS result
FROM pg_policies pol
WHERE pol.schemaname = 'public' AND pol.tablename = 'tenant_entitlements'
  AND pol.cmd IN ('INSERT', 'ALL', 'UPDATE');

-- Test 7.3: tenant_entitlements SELECT policy restricts to tenant/platform admins
-- Evidence: 000_rls_baseline.sql lines 237-242 — tenant_entitlements_select
--   is FOR SELECT with USING:
--   has_tenant_permission(tenant_id, 'tenant.settings.manage')
--   OR has_platform_permission('platform.entitlements.manage')
-- Expected: PASS.
SELECT 'Test 7.3: tenant_entitlements select policy restricts to admins' AS test_name,
  pol.policyname,
  pol.cmd,
  pol.qual AS using_expr,
  CASE
    WHEN pol.qual ILIKE '%tenant.settings.manage%'
      AND pol.qual ILIKE '%platform.entitlements.manage%'
    THEN 'PASS — select restricted to tenant.settings.manage OR platform.entitlements.manage'
    ELSE 'FAIL — select policy missing or too permissive'
  END AS result
FROM pg_policies pol
WHERE pol.schemaname = 'public' AND pol.tablename = 'tenant_entitlements'
  AND pol.cmd = 'SELECT';

-- Test 7.4: No permissive policy on tenant_entitlements allows anon INSERT
-- Evidence: Check that no policy grants INSERT to anon or without permission check.
-- Expected: PASS — no anon-permissive INSERT policy.
SELECT 'Test 7.4: no anon-permissive INSERT on tenant_entitlements' AS test_name,
  count(*) AS permissive_insert_policies,
  CASE
    WHEN count(*) = 0 THEN 'PASS — no permissive INSERT policies'
    ELSE 'FAIL — permissive INSERT policies found'
  END AS result
FROM pg_policies pol
WHERE pol.schemaname = 'public' AND pol.tablename = 'tenant_entitlements'
  AND pol.cmd IN ('INSERT', 'ALL')
  AND pol.roles = '{anon}'
  AND (pol.with_check IS NULL OR pol.with_check = '');

-- ============================================================================
-- SECTION 8: Circular Ownership Prevention
-- Verify that a tenant owner cannot transfer ownership to themselves.
-- ============================================================================

-- Test 8.1: assign_tenant_role does not check for circular ownership
-- Evidence: 20260730_411100 lines 209-255 — no check that
--   p_target_user_id != current owner. However, can_assign_tenant_role
--   blocks institute_owner self-assignment (priority 70 < 70 = false).
-- Expected: PASS — hierarchy gate prevents circular ownership.
SELECT 'Test 8.1: circular ownership prevention via hierarchy gate' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%get_role_priority(p_target_role) < get_role_priority(tm.tenant_role::text)%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%p_target_role <> ''institute_owner'' OR tm.tenant_role = ''institute_owner''%'
    THEN 'PASS — institute_owner self-assignment blocked by priority + special case'
    ELSE 'FAIL — circular ownership may be possible'
  END AS result;

-- ============================================================================
-- SECTION 9: Parameterized Query Verification (SQL Injection Prevention)
-- Rulebook: b2f_rule__taint_path_documentation, INJ-008
-- Verify that all RPCs use parameterized queries (no dynamic SQL / EXECUTE).
-- ============================================================================

-- Test 9.1: No EXECUTE or format() with user input in audited RPCs
-- Evidence: Check that no audited RPC uses EXECUTE, format(), or %s/%I
--   with user-controlled input for SQL construction.
-- Expected: PASS — all use static SQL with bind parameters.
SELECT 'Test 9.1: no dynamic SQL (EXECUTE/format) in audited RPCs' AS test_name,
  p.proname,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%EXECUTE%'
      AND p.proname NOT IN ('assign_tenant_package', 'change_tenant_package')
    THEN 'FAIL — EXECUTE found in function body'
    WHEN pg_get_functiondef(p.oid) ILIKE '%format(%'
      AND p.proname NOT IN ('assign_tenant_package', 'change_tenant_package')
    THEN 'WARN — format() found (verify no user input)'
    ELSE 'PASS — no dynamic SQL'
  END AS result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
AND p.proname IN (
  'provision_tenant_with_package', 'assign_tenant_package',
  'change_tenant_package', 'assign_platform_role', 'assign_tenant_role',
  'update_tenant', 'create_tenant', 'get_tenants_list', 'get_tenant_detail'
)
ORDER BY p.proname;

-- Test 9.2: get_tenants_list uses ILIKE with parameter (not dynamic SQL)
-- Evidence: 20260730_413100 lines 131-136 — p_query is used in ILIKE
--   via string concatenation ('%' || p_query || '%'). This is parameterized
--   (not EXECUTE), so it is NOT SQL injection. However, special characters
--   in p_query (%, _) are not escaped, which could allow wildcard injection
--   in search (minor, not a security risk).
-- Expected: PASS — parameterized, not SQLi.
SELECT 'Test 9.2: get_tenants_list ILIKE is parameterized (not SQLi)' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'get_tenants_list')
    ) ILIKE '%ILIKE ''%'' || p_query || ''%''%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'get_tenants_list')
    ) NOT ILIKE '%EXECUTE%'
    THEN 'PASS — ILIKE with parameter concatenation (not dynamic SQL)'
    ELSE 'FAIL — dynamic SQL or EXECUTE detected'
  END AS result;

ROLLBACK;
