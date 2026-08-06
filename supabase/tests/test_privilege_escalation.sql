-- Wave 2.3: Privilege Escalation + Business Logic Abuse Drill
-- File: test_privilege_escalation.sql
-- Rulebook: LOG-008 (Audit Trails — blocking), b2f_rule__taint_path_documentation (mandatory)
-- Council: SecurityArchitectureThreatCouncil, BackendAPICouncil
-- Persona: AuthzTenantIsolationRedTeamer, APIContractGuardian
--
-- Purpose: Verify that RPC function bodies enforce authorization BEFORE
--   performing actions, prevent self-assignment of higher roles, and
--   block privilege escalation from lower-privileged users.
--
-- Evidence: All assertions cite the migration file and line numbers where
--   the RPC function body is defined. Tests are designed to be run via
--   the ForgeCircle Supabase MCP execute_sql tool.
--
-- Audit Scope (RPCs tested):
--   1. provision_tenant_with_package  (20260730_410000, lines 387-462)
--   2. assign_platform_role            (20260731_100000, lines 118-168)
--   3. assign_tenant_role              (20260730_411100, lines 209-255)
--   4. change_tenant_package           (20260730_410000, lines 266-384)
--   5. assign_tenant_package           (20260730_410000, lines 161-263)
--   6. update_tenant                   (20260730_408100, lines 14-62)

BEGIN;

-- ============================================================================
-- SECTION 1: Permission Check BEFORE Action (Static Audit)
-- Rulebook: LOG-008 — every privileged RPC must verify caller authority
--   before mutating state.
-- ============================================================================

-- Test 1.1: provision_tenant_with_package checks permission before INSERT
-- Evidence: 20260730_410000 lines 414-423 — auth.uid() NULL check, then
--   has_platform_permission_for_user('platform.tenants.manage') OR is_super_admin()
--   BEFORE the INSERT into tenants (line 436).
-- Expected: PASS — permission check precedes action.
SELECT 'Test 1.1: provision_tenant_with_package authz-before-action' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%has_platform_permission_for_user%AND%is_super_admin%THEN RAISE EXCEPTION%Only platform admins can provision tenants%'
    THEN 'PASS — permission checked before INSERT'
    ELSE 'FAIL — no permission gate found before action'
  END AS result;

-- Test 1.2: assign_platform_role checks permission before INSERT
-- Evidence: 20260731_100000 lines 133-136 — can_manage_platform_role check
--   BEFORE the INSERT into platform_memberships (line 153).
-- Expected: PASS — permission check precedes action.
SELECT 'Test 1.2: assign_platform_role authz-before-action' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%can_manage_platform_role%THEN RAISE EXCEPTION%Cannot assign platform role%'
    THEN 'PASS — permission checked before INSERT'
    ELSE 'FAIL — no permission gate found before action'
  END AS result;

-- Test 1.3: assign_tenant_role checks permission before INSERT
-- Evidence: 20260730_411100 lines 224-235 — auth.uid() NULL check, then
--   can_assign_tenant_role check BEFORE the INSERT into tenant_memberships (line 244).
-- Expected: PASS — permission check precedes action.
SELECT 'Test 1.3: assign_tenant_role authz-before-action' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%can_assign_tenant_role%THEN RAISE EXCEPTION%Cannot assign role%'
    THEN 'PASS — permission checked before INSERT'
    ELSE 'FAIL — no permission gate found before action'
  END AS result;

-- Test 1.4: change_tenant_package checks permission before action
-- Evidence: 20260730_410000 lines 286-296 — auth.uid() NULL check, then
--   is_super_admin() OR has_platform_permission OR has_tenant_permission
--   BEFORE the UPDATE on tenant_entitlements (line 359).
-- Expected: PASS — permission check precedes action.
SELECT 'Test 1.4: change_tenant_package authz-before-action' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%is_super_admin%has_platform_permission_for_user%has_tenant_permission%THEN RAISE EXCEPTION%Only platform or tenant admins can change packages%'
    THEN 'PASS — permission checked before action'
    ELSE 'FAIL — no permission gate found before action'
  END AS result;

-- Test 1.5 [CRITICAL]: assign_tenant_package has NO permission check
-- Evidence: 20260730_410000 lines 161-263 — the function body contains
--   billing_cycle validation (line 181) and package existence check (line 197)
--   but NO auth.uid() check and NO permission check.
--   It is SECURITY DEFINER (line 169) and callable by any authenticated user.
--   Any authenticated user can call it to grant any package to any tenant.
-- Expected: FAIL — this is a CRITICAL privilege escalation vector.
SELECT 'Test 1.5 [CRITICAL]: assign_tenant_package missing authz' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package')
    ) NOT ILIKE '%auth.uid()%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package')
    ) NOT ILIKE '%has_platform_permission%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package')
    ) NOT ILIKE '%has_tenant_permission%'
    THEN 'FAIL — CRITICAL: no auth.uid() or permission check in function body'
    ELSE 'PASS — permission check found'
  END AS result;

-- Test 1.6: update_tenant checks is_super_admin before action
-- Evidence: 20260730_408100 lines 31-33 — is_super_admin() check before UPDATE.
-- Expected: PASS — but note: no explicit auth.uid() IS NULL check (is_super_admin
--   returns false for unauthenticated, so the gate still holds).
SELECT 'Test 1.6: update_tenant authz-before-action' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'update_tenant')
    ) ILIKE '%is_super_admin%THEN RAISE EXCEPTION%Only super_admin can update tenants%'
    THEN 'PASS — permission checked before UPDATE'
    ELSE 'FAIL — no permission gate found before action'
  END AS result;

-- ============================================================================
-- SECTION 2: Self-Assignment Prevention
-- Rulebook: LOG-008 — role assignments must be auditable; self-assignment
--   of higher roles is a privilege escalation vector.
-- ============================================================================

-- Test 2.1: assign_platform_role has NO self-assignment guard
-- Evidence: 20260731_100000 lines 118-168 — the function body does NOT
--   check if p_target_user_id = auth.uid(). While can_manage_platform_role
--   prevents escalation to a higher role, a user can still call it on
--   themselves (e.g., platform_owner re-assigning platform_owner).
-- Expected: FAIL — no self-assignment prevention.
SELECT 'Test 2.1: assign_platform_role self-assignment guard' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%p_target_user_id = v_assignor_id%'
      OR pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%p_target_user_id = auth.uid()%'
    THEN 'PASS — self-assignment blocked'
    ELSE 'FAIL — no self-assignment check; user can call on themselves'
  END AS result;

-- Test 2.2: assign_tenant_role has NO self-assignment guard
-- Evidence: 20260730_411100 lines 209-255 — the function body does NOT
--   check if p_target_user_id = v_assignor_id. The can_assign_tenant_role
--   hierarchy gate prevents escalation (target priority must be strictly
--   less than assignor priority), but same-level self-assignment is not
--   explicitly blocked (though it would fail the priority check).
-- Expected: FAIL — no explicit self-assignment check.
SELECT 'Test 2.2: assign_tenant_role self-assignment guard' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%p_target_user_id = v_assignor_id%'
      OR pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%p_target_user_id = auth.uid()%'
    THEN 'PASS — self-assignment blocked'
    ELSE 'FAIL — no explicit self-assignment check (hierarchy gate mitigates)'
  END AS result;

-- ============================================================================
-- SECTION 3: Role Hierarchy Enforcement
-- Verify that lower-privileged roles cannot assign higher-privileged roles.
-- ============================================================================

-- Test 3.1: can_assign_tenant_role blocks admin from assigning institute_owner
-- Evidence: 20260730_411000 lines 284-306 — can_assign_tenant_role requires:
--   (a) assignor tenant_role IN ('admin', 'institute_admin', 'institute_owner')
--   (b) get_role_priority(target) < get_role_priority(assignor)
--   (c) target='institute_owner' requires assignor='institute_owner'
--   admin (priority 50) cannot assign institute_owner (priority 70) because
--   70 < 50 is false AND condition (c) fails.
-- Expected: PASS — hierarchy enforced.
SELECT 'Test 3.1: admin cannot assign institute_owner' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%get_role_priority(p_target_role) < get_role_priority(tm.tenant_role%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%p_target_role <> ''institute_owner'' OR tm.tenant_role = ''institute_owner''%'
    THEN 'PASS — hierarchy gate enforces strict priority + institute_owner special case'
    ELSE 'FAIL — hierarchy gate missing or incomplete'
  END AS result;

-- Test 3.2: can_assign_tenant_role blocks institute_admin from assigning institute_admin
-- Evidence: 20260730_411000 lines 302 — condition:
--   (p_target_role <> 'institute_admin' OR tm.tenant_role = 'institute_owner')
--   A institute_admin assignor fails this because target='institute_admin' and
--   assignor != 'institute_owner'.
-- Expected: PASS.
SELECT 'Test 3.2: institute_admin cannot assign institute_admin' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_assign_tenant_role')
    ) ILIKE '%p_target_role <> ''institute_admin'' OR tm.tenant_role = ''institute_owner''%'
    THEN 'PASS — institute_admin self-assignment blocked by special case'
    ELSE 'FAIL — institute_admin special case missing'
  END AS result;

-- Test 3.3: can_manage_platform_role blocks platform_admin from assigning platform_owner
-- Evidence: 20260731_100000 lines 90-114 — can_manage_platform_role requires:
--   platform_owner can assign ANY role;
--   platform_admin can only assign roles with priority < platform_admin (90).
--   platform_owner has priority 100, so 100 < 90 is false.
-- Expected: PASS.
SELECT 'Test 3.3: platform_admin cannot assign platform_owner' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_manage_platform_role')
    ) ILIKE '%platform_owner%OR%platform_admin%get_role_priority(p_target_role) < get_role_priority(''platform_admin'')%'
    THEN 'PASS — platform_admin cannot assign platform_owner'
    ELSE 'FAIL — hierarchy gate missing or incomplete'
  END AS result;

-- ============================================================================
-- SECTION 4: Student/Employer Cannot Call Privileged RPCs
-- Verify that the permission gates inside RPCs block non-admin callers.
-- ============================================================================

-- Test 4.1: provision_tenant_with_package blocks non-platform-admin callers
-- Evidence: 20260730_410000 lines 418-423 — requires
--   has_platform_permission_for_user('platform.tenants.manage') OR is_super_admin().
--   A student or employer has neither, so the function raises 42501.
-- Expected: PASS — gate present.
SELECT 'Test 4.1: student cannot provision tenant' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%has_platform_permission_for_user(v_user_id, ''platform.tenants.manage'')%is_super_admin%THEN RAISE EXCEPTION%Only platform admins can provision tenants%'
    THEN 'PASS — student/employer blocked by platform.tenants.manage gate'
    ELSE 'FAIL — gate missing'
  END AS result;

-- Test 4.2: assign_platform_role blocks non-platform-admin callers
-- Evidence: 20260731_100000 lines 133-136 — requires
--   is_service_role() OR can_manage_platform_role(p_new_role).
--   A student or employer has no platform_memberships, so
--   can_manage_platform_role returns false.
-- Expected: PASS — gate present.
SELECT 'Test 4.2: employer cannot assign platform role' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%is_service_role%can_manage_platform_role%THEN RAISE EXCEPTION%Cannot assign platform role%'
    THEN 'PASS — employer blocked by can_manage_platform_role gate'
    ELSE 'FAIL — gate missing'
  END AS result;

-- Test 4.3: assign_platform_role blocks institute_admin callers
-- Evidence: 20260731_100000 lines 90-114 — can_manage_platform_role checks
--   platform_memberships (not tenant_memberships). A institute_admin has
--   tenant_memberships but no platform_memberships, so the function
--   returns false and assign_platform_role raises 42501.
-- Expected: PASS — institute_admin blocked.
SELECT 'Test 4.3: institute_admin cannot assign platform role' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'can_manage_platform_role')
    ) ILIKE '%platform_memberships pm%pm.user_id = auth.uid()%'
    THEN 'PASS — can_manage_platform_role only checks platform_memberships, not tenant_memberships'
    ELSE 'FAIL — gate may check tenant_memberships'
  END AS result;

-- ============================================================================
-- SECTION 5: Duplicate Slug Prevention
-- ============================================================================

-- Test 5.1: provision_tenant_with_package checks duplicate slug before INSERT
-- Evidence: 20260730_410000 lines 431-434 — SELECT id FROM tenants WHERE slug = v_slug,
--   if found, raises 23505. Slug is sanitized (lines 425-429) before the check.
-- Expected: PASS.
SELECT 'Test 5.1: provision_tenant_with_package duplicate slug check' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug%IF v_existing IS NOT NULL THEN RAISE EXCEPTION%already taken%'
    THEN 'PASS — duplicate slug checked before INSERT'
    ELSE 'FAIL — no duplicate slug check'
  END AS result;

-- ============================================================================
-- SECTION 6: Package Downgrade Guard
-- ============================================================================

-- Test 6.1: change_tenant_package enforces p_force for downgrades
-- Evidence: 20260730_410000 lines 347-357 — two guards:
--   (a) IF NOT p_force AND NOT (p_new_package_key = ANY(v_allowed_targets))
--       → raises 23514 for disallowed upgrade paths
--   (b) IF NOT p_force AND v_new_package.tier_order < v_current_package.tier_order
--       → raises 23514 for downgrades
-- Expected: PASS — both guards present.
SELECT 'Test 6.1: change_tenant_package downgrade guard with p_force' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%NOT p_force AND NOT (p_new_package_key = ANY(v_allowed_targets))%THEN RAISE EXCEPTION%not allowed%'
      AND pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package')
    ) ILIKE '%NOT p_force AND v_new_package.tier_order < v_current_package.tier_order%THEN RAISE EXCEPTION%Downgrade%'
    THEN 'PASS — both upgrade-path and downgrade guards enforce p_force'
    ELSE 'FAIL — p_force not enforced'
  END AS result;

-- ============================================================================
-- SECTION 7: Audit Trail (LOG-008)
-- Rulebook: LOG-008 — every role assignment must be logged to
--   role_assignment_log for audit trail completeness.
-- ============================================================================

-- Test 7.1: assign_platform_role logs to role_assignment_log
-- Evidence: 20260731_100000 lines 159-166 — INSERT INTO role_assignment_log
--   with assignment_type='platform_grant'.
-- Expected: PASS.
SELECT 'Test 7.1: assign_platform_role logs to role_assignment_log' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%INSERT INTO public.role_assignment_log%platform_grant%'
    THEN 'PASS — logs with assignment_type=platform_grant'
    ELSE 'FAIL — no role_assignment_log INSERT found'
  END AS result;

-- Test 7.2 [LOG-008 VIOLATION]: assign_tenant_role does NOT log to role_assignment_log
-- Evidence: 20260730_411100 lines 209-255 — the canonical assign_tenant_role
--   function body contains NO INSERT INTO role_assignment_log.
--   The baseline version (20260728000000 lines 1234-1260) DID log, but the
--   recreated versions in migrations 411000 and 411100 dropped the logging.
-- Expected: FAIL — LOG-008 violation.
SELECT 'Test 7.2 [LOG-008]: assign_tenant_role logs to role_assignment_log' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%INSERT INTO public.role_assignment_log%'
    THEN 'PASS — logs to role_assignment_log'
    ELSE 'FAIL — LOG-008 VIOLATION: no role_assignment_log INSERT in function body'
  END AS result;

-- Test 7.3: provision_tenant_with_package does NOT log to role_assignment_log
-- Evidence: 20260730_410000 lines 387-462 — no INSERT INTO role_assignment_log.
--   The function creates a tenant and an invitation but does not log the
--   action. This is a LOG-008 gap (tenant provisioning is not a role
--   assignment per se, but the institute_owner invitation is unlogged).
-- Expected: FAIL — LOG-008 gap.
SELECT 'Test 7.3 [LOG-008]: provision_tenant_with_package audit logging' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%INSERT INTO public.role_assignment_log%'
      OR pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%INSERT INTO public.audit_events%'
    THEN 'PASS — action logged'
    ELSE 'FAIL — LOG-008 GAP: no audit logging for tenant provisioning'
  END AS result;

-- ============================================================================
-- SECTION 8: Safe search_path (SECURITY DEFINER)
-- Best practice: SECURITY DEFINER functions should set search_path to
--   a safe value (not empty or minimal) to prevent search_path hijacking.
-- ============================================================================

-- Test 8.1: All audited RPCs set an explicit search_path
-- Evidence: All functions use SET search_path TO 'public', 'pg_temp' or
--   'public', 'auth', 'extensions', 'pg_temp'. While not search_path = '',
--   this is explicit and prevents default search_path hijacking.
-- Note: pg_temp inclusion is a minor risk if an attacker can create objects
--   in pg_temp, but is the standard Supabase pattern.
-- Expected: PASS — all set explicit search_path.
SELECT 'Test 8.1: all RPCs set explicit search_path' AS test_name,
  p.proname,
  CASE
    WHEN p.proconfig @> '{search_path=public,pg_temp}'
      OR p.proconfig @> '{search_path=public,auth,extensions,pg_temp}'
    THEN 'PASS'
    ELSE 'FAIL — no explicit search_path'
  END AS result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
AND p.proname IN (
  'provision_tenant_with_package', 'assign_tenant_package',
  'change_tenant_package', 'assign_platform_role', 'assign_tenant_role',
  'can_assign_tenant_role', 'can_manage_platform_role',
  'update_tenant', 'create_tenant', 'get_tenants_list', 'get_tenant_detail'
)
ORDER BY p.proname;

-- ============================================================================
-- SECTION 9: Input Validation
-- Verify that RPCs validate input parameters before use.
-- ============================================================================

-- Test 9.1: provision_tenant_with_package sanitizes slug
-- Evidence: 20260730_410000 lines 425-429 — slug is lowercased, non-alphanumeric
--   chars replaced with hyphens, leading/trailing hyphens stripped, min length 2.
-- Expected: PASS.
SELECT 'Test 9.1: provision_tenant_with_package slug sanitization' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package')
    ) ILIKE '%regexp_replace%[^a-z0-9-]+%lower%length(v_slug) < 2 THEN RAISE EXCEPTION%'
    THEN 'PASS — slug sanitized (lowercase, alphanumeric+hyphen, min length 2)'
    ELSE 'FAIL — slug not sanitized'
  END AS result;

-- Test 9.2: assign_tenant_package validates billing_cycle
-- Evidence: 20260730_410000 lines 181-183 — billing_cycle must be 'monthly' or 'annual'.
-- Expected: PASS.
SELECT 'Test 9.2: assign_tenant_package billing_cycle validation' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package')
    ) ILIKE '%p_billing_cycle NOT IN (''monthly'', ''annual'')%THEN RAISE EXCEPTION%Invalid billing cycle%'
    THEN 'PASS — billing_cycle validated'
    ELSE 'FAIL — billing_cycle not validated'
  END AS result;

-- Test 9.3: assign_tenant_role validates role against allowed list
-- Evidence: 20260730_411100 lines 228-230 — p_new_role must be in the
--   7-value canonical enum array.
-- Expected: PASS.
SELECT 'Test 9.3: assign_tenant_role role validation' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%p_new_role::text = ANY(v_allowed_roles)%THEN RAISE EXCEPTION%Invalid tenant role%'
    THEN 'PASS — role validated against canonical 7-value enum'
    ELSE 'FAIL — role not validated'
  END AS result;

-- Test 9.4: get_tenants_list does NOT validate p_limit / p_offset bounds
-- Evidence: 20260730_413100 lines 107-172 — p_limit and p_offset are used
--   directly in LIMIT/OFFSET without bounds checking. A negative p_limit
--   or very large p_offset could cause unexpected behavior.
-- Expected: FAIL — no bounds validation.
SELECT 'Test 9.4: get_tenants_list limit/offset bounds validation' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'get_tenants_list')
    ) ILIKE '%p_limit < 0%p_limit > 100%p_offset < 0%'
    THEN 'PASS — bounds validated'
    ELSE 'FAIL — no bounds validation on p_limit/p_offset'
  END AS result;

-- ============================================================================
-- SECTION 10: Target Existence Handling
-- Verify that RPCs handle non-existent target users/tenants gracefully.
-- ============================================================================

-- Test 10.1: assign_platform_role does NOT check if target user exists
-- Evidence: 20260731_100000 lines 118-168 — no SELECT from profiles to
--   verify p_target_user_id exists. Relies on FK constraint on
--   platform_memberships.user_id → profiles.id.
-- Expected: FAIL — no explicit existence check (FK catches it, but error
--   message is a generic FK violation, not a clear "user not found").
SELECT 'Test 10.1: assign_platform_role target existence check' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role')
    ) ILIKE '%SELECT%FROM public.profiles WHERE id = p_target_user_id%IS NULL THEN RAISE EXCEPTION%'
    THEN 'PASS — target existence checked'
    ELSE 'FAIL — no explicit target existence check (relies on FK constraint)'
  END AS result;

-- Test 10.2: assign_tenant_role does NOT check if target user exists
-- Evidence: 20260730_411100 lines 209-255 — no SELECT from profiles to
--   verify p_target_user_id exists. Relies on FK constraint.
-- Expected: FAIL — no explicit existence check.
SELECT 'Test 10.2: assign_tenant_role target existence check' AS test_name,
  CASE
    WHEN pg_get_functiondef(
      (SELECT oid FROM pg_proc p
       JOIN pg_namespace n ON p.pronamespace = n.oid
       WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role')
    ) ILIKE '%SELECT%FROM public.profiles WHERE id = p_target_user_id%IS NULL THEN RAISE EXCEPTION%'
    THEN 'PASS — target existence checked'
    ELSE 'FAIL — no explicit target existence check (relies on FK constraint)'
  END AS result;

ROLLBACK;
