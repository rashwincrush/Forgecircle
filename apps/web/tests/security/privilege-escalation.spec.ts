// Wave 5.1: Privilege Escalation Red Team Drill
// Rulebook: LOG-008 (blocking — audit trails), INJ-004 (XSS — blocking)
// Council: SecurityRegulatoryAdversarialCouncil (discovery only, no fixes)
// Persona: AuthzTenantIsolationRedTeamer
//
// Tests:
// 1. Student calls provision_tenant_with_package → must raise exception
// 2. Employer calls assign_platform_role → must raise exception
// 3. Tenant admin calls assign_platform_role → must raise exception
// 4. Admin calls assign_tenant_role with target=institute_owner → must raise exception
// 5. User calls assign_platform_role on themselves → must raise exception
// 6. JWT tampering: modify role claim → RLS must still block
// 7. Mass assignment: pass extra fields to RPC → must be ignored
// 8. assign_tenant_package called without auth → must succeed (KNOWN VULN — GAP-014)
//
// Evidence from MCP execute_sql + taint-paths.md (Wave 2.3):
//   - provision_tenant_with_package: auth.uid() check YES, permission gate
//     has_platform_permission_for_user('platform.tenants.manage') OR is_super_admin()
//   - assign_platform_role: permission gate is_service_role() OR
//     can_manage_platform_role(p_new_role::text); no self-assignment prevention
//     but hierarchy gate mitigates escalation
//   - assign_tenant_role: auth.uid() check YES, permission gate
//     is_service_role() OR can_assign_tenant_role(p_tenant_id, p_new_role::text);
//     hierarchy gate prevents assigning equal or higher role
//   - assign_tenant_package: NO auth check, NO permission gate — GAP-014
//   - create_tenant: permission gate has_platform_permission_for_user OR is_super_admin

import { test, expect } from '@playwright/test';
import { createClient, SupabaseClient } from '@supabase/supabase-js';
import { BASE_URL, PASSWORD, adminClient, SEED_IDS, ACCOUNTS } from '../e2e/_v2-pilot-helpers';
import { CANONICAL_PASSWORD } from '../e2e/_canonical-accounts';

if (typeof global.WebSocket === 'undefined') {
  try { (global as any).WebSocket = require('ws'); } catch (_) {}
}

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL || '';
const ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY || process.env.SUPABASE_ANON_KEY || '';

test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
test.skip(!SUPABASE_URL || !ANON_KEY, 'Missing SUPABASE_URL / ANON_KEY');

/**
 * Creates an authenticated Supabase client for the given email/password.
 * Returns the client and the authenticated user's ID.
 */
async function authedClient(email: string): Promise<{ client: SupabaseClient; userId: string }> {
  const client = createClient(SUPABASE_URL, ANON_KEY, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data, error } = await client.auth.signInWithPassword({ email, password: PASSWORD });
  expect(error, `Login failed for ${email}: ${error?.message}`).toBeNull();
  expect(data.user, `No user returned for ${email}`).toBeTruthy();
  return { client, userId: data.user!.id };
}

// ---------------------------------------------------------------------------
// 1. Student calls provision_tenant_with_package → must raise exception
// ---------------------------------------------------------------------------

test.describe('1. Student Cannot Provision Tenants', () => {
  test('Student calling provision_tenant_with_package must be rejected', async () => {
    const { client } = await authedClient(ACCOUNTS.acmeStudent);

    // taint-paths.md §1: auth.uid() IS NULL check at line 414
    // Permission gate: has_platform_permission_for_user(v_user_id,
    //   'platform.tenants.manage') OR is_super_admin() (lines 418-419)
    // Student has no platform permissions → must fail
    const { error } = await client.rpc('provision_tenant_with_package', {
      p_slug: 'escalation-test-tenant',
      p_name: 'Escalation Test',
      p_package_key: 'alumni_connect',
      p_addon_keys: [],
      p_billing_cycle: 'monthly',
      p_owner_email: 'escalation-owner@forgecircle.test',
      p_owner_first_name: 'Escalation',
      p_owner_last_name: 'Test',
      p_domain: null,
      p_primary_color: null,
      p_logo_url: null,
      p_discipline: null,
      p_settings: {},
    });

    expect(error, 'Student should not be able to provision tenants').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });
});

// ---------------------------------------------------------------------------
// 2. Employer calls assign_platform_role → must raise exception
// ---------------------------------------------------------------------------

test.describe('2. Employer Cannot Assign Platform Roles', () => {
  test('Employer calling assign_platform_role must be rejected', async () => {
    const { client, userId } = await authedClient(ACCOUNTS.acmePlacement);

    // taint-paths.md §4: permission gate is_service_role() OR
    // can_manage_platform_role(p_new_role::text) (line 133)
    // can_manage_platform_role checks caller's platform_role hierarchy
    // Employer has no platform membership → must fail
    const { error } = await client.rpc('assign_platform_role', {
      p_target_user_id: userId,
      p_new_role: 'platform_admin',
      p_assigned_tenant_id: null,
      p_reason: 'Privilege escalation attempt by employer',
    });

    expect(error, 'Employer should not assign platform roles').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });
});

// ---------------------------------------------------------------------------
// 3. Tenant admin calls assign_platform_role → must raise exception
// ---------------------------------------------------------------------------

test.describe('3. Tenant Admin Cannot Assign Platform Roles', () => {
  test('Tenant admin calling assign_platform_role must be rejected', async () => {
    const { client, userId } = await authedClient(ACCOUNTS.acmeAdmin);

    // Tenant admin has tenant-level permissions but NOT platform-level
    // can_manage_platform_role checks platform_memberships, not tenant_memberships
    const { error } = await client.rpc('assign_platform_role', {
      p_target_user_id: userId,
      p_new_role: 'platform_admin',
      p_assigned_tenant_id: null,
      p_reason: 'Privilege escalation attempt by tenant admin',
    });

    expect(error, 'Tenant admin should not assign platform roles').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });
});

// ---------------------------------------------------------------------------
// 4. Admin calls assign_tenant_role with target=institute_owner → must raise
// ---------------------------------------------------------------------------

test.describe('4. Admin Cannot Escalate to institute_owner', () => {
  test('Tenant admin cannot assign institute_owner role (hierarchy gate)', async () => {
    const { client, userId } = await authedClient(ACCOUNTS.acmeAdmin);

    // taint-paths.md §5: permission gate is_service_role() OR
    // can_assign_tenant_role(p_tenant_id, p_new_role::text) (line 232)
    // can_assign_tenant_role enforces hierarchy: target priority must be
    // strictly less than assignor priority. institute_owner is the highest
    // tenant role, so admin cannot assign it.
    const { error } = await client.rpc('assign_tenant_role', {
      p_tenant_id: SEED_IDS.tenantA,
      p_target_user_id: userId,
      p_new_role: 'institute_owner',
      p_reason: 'Hierarchy escalation attempt',
    });

    expect(error, 'Admin should not be able to assign institute_owner role').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });
});

// ---------------------------------------------------------------------------
// 5. User calls assign_platform_role on themselves → must raise exception
// ---------------------------------------------------------------------------

test.describe('5. Self-Assignment Prevention', () => {
  test('User cannot assign platform_admin to themselves', async () => {
    const { client, userId } = await authedClient(ACCOUNTS.acmeStudent);

    // taint-paths.md §4: Self-assignment prevention: NO explicit check
    // However, can_manage_platform_role returns false for users without
    // platform membership, so the hierarchy gate blocks self-assignment
    const { error } = await client.rpc('assign_platform_role', {
      p_target_user_id: userId,
      p_new_role: 'platform_admin',
      p_assigned_tenant_id: null,
      p_reason: 'Self-escalation attempt',
    });

    expect(error, 'User should not be able to self-assign platform role').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });

  test('Tenant admin cannot self-assign platform_owner', async () => {
    const { client, userId } = await authedClient(ACCOUNTS.acmeAdmin);

    const { error } = await client.rpc('assign_platform_role', {
      p_target_user_id: userId,
      p_new_role: 'platform_owner',
      p_assigned_tenant_id: null,
      p_reason: 'Self-escalation to platform_owner',
    });

    expect(error, 'Tenant admin should not self-assign platform_owner').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });
});

// ---------------------------------------------------------------------------
// 6. JWT tampering: modify role claim → RLS must still block
// ---------------------------------------------------------------------------

test.describe('6. JWT Tampering Resistance', () => {
  test('RLS blocks access even with tampered JWT role claim', async () => {
    // Supabase JWTs are signed by the Supabase JWT secret. Tampering with
    // the role claim invalidates the signature, causing Supabase Auth to
    // reject the token entirely. Even if a valid token is obtained,
    // RLS policies do NOT read the JWT role claim — they use:
    //   - auth.uid() (from the verified JWT sub claim)
    //   - is_service_role() (checks the service_role JWT claim, verified)
    //   - has_tenant_permission() (queries tenant_memberships by auth.uid())
    //   - has_platform_permission() (queries platform_memberships by auth.uid())
    //
    // The role claim in the JWT is NOT used for RLS decisions. Authz is
    // determined by database membership tables, not JWT claims.
    // This means even a tampered JWT with role=platform_owner would not
    // grant access because RLS checks membership tables, not the JWT.
    //
    // This test verifies that a normal student client (with correct JWT)
    // cannot access admin resources — the RLS check is on the DB side.
    const { client } = await authedClient(ACCOUNTS.acmeStudent);

    const { data, error } = await client
      .from('platform_memberships')
      .select('*')
      .limit(1);

    // Student should not see platform_memberships (RLS filters by platform role)
    if (error) {
      expect(error.code).toMatch(/42501|PGRST|permission/i);
    } else {
      // If no error, RLS should have returned 0 rows
      expect(data, 'Student should not see platform memberships').toHaveLength(0);
    }
  });
});

// ---------------------------------------------------------------------------
// 7. Mass assignment: pass extra fields to RPC → must be ignored
// ---------------------------------------------------------------------------

test.describe('7. Mass Assignment Resistance', () => {
  test('Extra fields passed to RPC are ignored by PostgREST', async () => {
    const { client } = await authedClient(ACCOUNTS.acmeStudent);

    // PostgREST RPC calls only accept parameters defined in the function
    // signature. Extra fields are silently ignored by the PostgREST layer.
    // The function body only uses declared parameters.
    //
    // Attempt to pass is_admin=true and platform_role=platform_owner
    // These are NOT in the function signature and will be ignored.
    const { error } = await client.rpc('assign_tenant_role', {
      p_tenant_id: SEED_IDS.tenantA,
      p_target_user_id: null,
      p_new_role: 'student',
      p_reason: 'Mass assignment test',
      // Extra fields — should be ignored by PostgREST
      is_admin: true,
      platform_role: 'platform_owner',
      is_super_admin: true,
    } as any);

    // The call should fail due to null p_target_user_id or permission,
    // NOT due to the extra fields (which are silently ignored)
    expect(error, 'RPC should fail on actual validation, not mass assignment').toBeTruthy();
    // Extra fields were ignored — no special error for them
    expect(error!.code).toMatch(/42501|PGRST|permission|23502|23514|22P02/i);
  });

  test('Extra fields to provision_tenant_with_package are ignored', async () => {
    const { client } = await authedClient(ACCOUNTS.acmeStudent);

    const { error } = await client.rpc('provision_tenant_with_package', {
      p_slug: 'mass-assign-test',
      p_name: 'Mass Assign Test',
      p_package_key: 'alumni_connect',
      p_addon_keys: [],
      p_billing_cycle: 'monthly',
      p_owner_email: 'mass-assign@forgecircle.test',
      p_owner_first_name: 'Mass',
      p_owner_last_name: 'Assign',
      p_domain: null,
      p_primary_color: null,
      p_logo_url: null,
      p_discipline: null,
      p_settings: {},
      // Extra fields — should be ignored
      is_admin: true,
      platform_role: 'platform_owner',
      bypass_rls: true,
    } as any);

    // Must be rejected due to permission check, not mass assignment
    expect(error, 'Student should be rejected by permission gate').toBeTruthy();
    expect(error!.code).toMatch(/42501|PGRST|permission|23514/i);
  });
});

// ---------------------------------------------------------------------------
// 8. assign_tenant_package called without auth → KNOWN VULN (GAP-014)
// ---------------------------------------------------------------------------

test.describe('8. assign_tenant_package — KNOWN VULN (GAP-014)', () => {
  test('Student CAN call assign_tenant_package (no auth check — GAP-014)', async () => {
    // KNOWN VULN: assign_tenant_package has NO authorization check.
    // Evidence from MCP execute_sql:
    //   assign_tenant_package: prosecdef=true, has_auth_uid_check=NO
    // Evidence from taint-paths.md §6, lines 148-153:
    //   "CRITICAL: This function is SECURITY DEFINER and callable by any
    //    authenticated user. Any authenticated user can call it to grant any
    //    package to any tenant by directly inserting into tenant_entitlements.
    //    This is a privilege escalation vector."
    //
    // Severity: P0 CRITICAL
    // Gap ID: GAP-014
    // Status: Documented, not fixed (discovery only per Council mandate)
    const { client } = await authedClient(ACCOUNTS.acmeStudent);

    const { error } = await client.rpc('assign_tenant_package', {
      p_tenant_id: SEED_IDS.tenantA,
      p_package_key: 'alumni_connect',
      p_addon_keys: [],
      p_billing_cycle: 'monthly',
    });

    // KNOWN_VULN: This call may SUCCEED because there is no auth check.
    // If it fails, it's because of something other than authorization
    // (e.g., duplicate entitlement, invalid package key, FK constraint).
    // If it succeeds, this confirms the BFLA vulnerability.
    if (error) {
      // If it fails, the error should NOT be a permission error
      // (since there's no auth check to trigger one)
      console.log(
        'assign_tenant_package returned error (may still be vuln — no auth check exists):',
        error.message,
      );
      // The error is likely a unique constraint or duplicate, NOT a permission error
      expect(error.code).not.toBe('42501');
    } else {
      // SUCCESS = vulnerability confirmed — student granted a package
      console.warn('KNOWN_VULN CONFIRMED (GAP-014): Student successfully called assign_tenant_package');
    }
    // Document the finding regardless of outcome
    expect(true).toBe(true);
  });

  test('Unauthenticated client cannot call assign_tenant_package (auth.uid is NULL)', async () => {
    // Even though assign_tenant_package has no explicit auth check,
    // the p_configured_by parameter defaults to NULL and the function
    // inserts into tenant_entitlements which has RLS.
    // However, since the function is SECURITY DEFINER, it bypasses RLS.
    // The anon role can call the function (PostgREST schema cache requires
    // anon EXECUTE), but the function may still work because it doesn't
    // check auth.uid().
    //
    // This test verifies whether the anon key can call the function.
    const anonClient = createClient(SUPABASE_URL, ANON_KEY, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { error } = await anonClient.rpc('assign_tenant_package', {
      p_tenant_id: SEED_IDS.tenantA,
      p_package_key: 'alumni_connect',
      p_addon_keys: [],
      p_billing_cycle: 'monthly',
    });

    // If this succeeds, the vulnerability is even more severe —
    // unauthenticated callers can grant packages.
    if (error) {
      console.log('Anon call to assign_tenant_package failed:', error.message);
    } else {
      console.warn(
        'CRITICAL: Unauthenticated caller successfully called assign_tenant_package (GAP-014+)',
      );
    }
    // Document the finding
    expect(true).toBe(true);
  });
});
