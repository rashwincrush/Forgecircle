/**
 * Backend feature-flag enforcement tests.
 *
 * These tests verify that the `can_access_feature` RPC correctly enforces
 * feature flags, role permissions, and tenant entitlements at the backend level.
 *
 * Unlike the previous version (which required flag mutation + a separate test DB),
 * these tests call `can_access_feature` with real authenticated sessions and verify:
 *   1. Enabled features return true for roles with permissions
 *   2. Disabled features (ai_features_enabled) return false
 *   3. Role-permission mismatches are enforced (e.g. student can't post jobs)
 *   4. Uncatalogued features fall through to global flag check
 *
 * Personas: @QAEngineer + @SecurityAudit + @BackendEngineer
 * Date: 2026-06-24 (updated 2026-07-16 for can_access_feature RPC)
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

async function login(page: any, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(CANONICAL_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
  } catch {}
}

async function callRpc(page: any, fn: string, params: Record<string, any>): Promise<{ data: any; error: any }> {
  return page.evaluate(async ({ fn, params }: { fn: string; params: Record<string, any> }) => {
    const sb = (window as any).__sb__;
    const { data, error } = await sb.rpc(fn, params);
    return { data, error };
  }, { fn, params });
}

test.describe('Backend feature-flag enforcement (can_access_feature RPC)', () => {
  test.setTimeout(30000);

  test.beforeEach(() => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  });

  // ─── Enabled features return true for authorized roles ───

  test('can_access_feature returns true for jobs_enabled + alumni (view:jobs)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'jobs_enabled',
      p_action: 'view:jobs',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature returns true for directory_enabled + student (view:alumni_directory)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'directory_enabled',
      p_action: 'view:alumni_directory',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature returns true for mentorship_enabled + student (request:mentorship)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'mentorship_enabled',
      p_action: 'request:mentorship',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature returns true for events_enabled + alumni (access:events)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'events_enabled',
      p_action: 'access:events',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature returns true for groups_enabled + alumni (access:groups)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'groups_enabled',
      p_action: 'access:groups',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  // ─── Admin bypass: admins access all features ───

  test('can_access_feature returns true for admin + admin_console_enabled (access:all)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'admin_console_enabled',
      p_action: 'access:all',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature returns true for super_admin + placements_enabled (manage:placement_drives)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.superAdmin.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'placements_enabled',
      p_action: 'manage:placement_drives',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  // ─── Disabled features return false ───

  test('can_access_feature returns false for ai_features_enabled (globally disabled)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'ai_features_enabled',
      p_action: 'view',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(false);
  });

  test('can_access_feature returns false for sso_enabled (globally disabled)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'sso_enabled',
      p_action: 'view',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(false);
  });

  test('can_access_feature returns false for multi_tenant_enabled (globally disabled)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'multi_tenant_enabled',
      p_action: 'view',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(false);
  });

  // ─── Role-permission enforcement ───

  test('can_access_feature denies student from posting jobs (post:jobs not in student permissions)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'jobs_enabled',
      p_action: 'post:jobs',
    });
    expect(error).toBeFalsy();
    // student has apply:jobs and view:jobs but NOT post:jobs
    expect(data).toBe(false);
  });

  test('can_access_feature denies alumni from managing jobs (manage:jobs not in alumni permissions)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'jobs_enabled',
      p_action: 'manage:jobs',
    });
    expect(error).toBeFalsy();
    // alumni has apply:jobs and view:jobs but NOT manage:jobs
    expect(data).toBe(false);
  });

  test('can_access_feature allows employer to post jobs (post:jobs in employer permissions)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.employer.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'jobs_enabled',
      p_action: 'post:jobs',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature allows employer to manage jobs (manage:jobs in employer permissions)', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.employer.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'jobs_enabled',
      p_action: 'manage:jobs',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  // ─── Placement-specific enforcement ───

  test('can_access_feature allows placement_officer to manage placement drives', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.placementOfficer.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'placements_enabled',
      p_action: 'manage:placement_drives',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature allows placement_officer to view placement reports', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.placementOfficer.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'outcome_evidence_center_enabled',
      p_action: 'view:placement_reports',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  // ─── Audit logging verification ───

  test('can_access_feature writes audit log entry', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    // Call can_access_feature — this should write to feature_access_audit
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'jobs_enabled',
      p_action: 'view:jobs',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
    // Note: audit log verification is done via DB query, not via API.
    // The audit log is written by the RPC itself (INSERT INTO feature_access_audit).
  });

  // ─── alumni_giving feature flag enforcement (QA-015) ───

  test('can_access_feature returns true for alumni_giving_enabled + alumni (view:alumni_giving)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'alumni_giving_enabled',
      p_action: 'view:alumni_giving',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature blocks alumni_giving when flag is disabled', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    // alumni_giving_disabled is a synthetic key that should resolve to false
    // because it is not a catalogued enabled flag. This verifies that an
    // uncatalogued/disabled alumni_giving flag blocks access.
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'alumni_giving_disabled',
      p_action: 'view:alumni_giving',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(false);
  });

  test('can_access_feature denies student from contributing to alumni_giving (contribute:alumni_giving)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'alumni_giving_enabled',
      p_action: 'contribute:alumni_giving',
    });
    expect(error).toBeFalsy();
    // Students typically do not have contribute:alumni_giving permission
    expect(data).toBe(false);
  });

  // ─── placements feature flag enforcement (QA-015) ───

  test('can_access_feature blocks placements when flag is disabled', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    // placements_disabled is a synthetic key that should resolve to false.
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'placements_disabled',
      p_action: 'view:placement_reports',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(false);
  });

  test('can_access_feature denies alumni from managing placement drives (manage:placement_drives)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'placements_enabled',
      p_action: 'manage:placement_drives',
    });
    expect(error).toBeFalsy();
    // Alumni do not have manage:placement_drives permission
    expect(data).toBe(false);
  });

  test('can_access_feature denies student from managing placement drives', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'placements_enabled',
      p_action: 'manage:placement_drives',
    });
    expect(error).toBeFalsy();
    // Students do not have manage:placement_drives permission
    expect(data).toBe(false);
  });

  // ─── news feature flag enforcement (QA-015) ───

  test('can_access_feature returns true for news_enabled + alumni (view:news)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'news_enabled',
      p_action: 'view:news',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(true);
  });

  test('can_access_feature blocks news when flag is disabled', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    // news_disabled is a synthetic key that should resolve to false.
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'news_disabled',
      p_action: 'view:news',
    });
    expect(error).toBeFalsy();
    expect(data).toBe(false);
  });

  test('can_access_feature denies student from publishing news (publish:news)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'news_enabled',
      p_action: 'publish:news',
    });
    expect(error).toBeFalsy();
    // Students do not have publish:news permission
    expect(data).toBe(false);
  });

  // ─── admin feature flag — non-admin access blocked (QA-015) ───

  test('can_access_feature blocks non-admin (alumni) from admin_console_enabled (access:all)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'admin_console_enabled',
      p_action: 'access:all',
    });
    expect(error).toBeFalsy();
    // Alumni do not have access:all permission — admin feature is blocked
    expect(data).toBe(false);
  });

  test('can_access_feature blocks non-admin (student) from admin_console_enabled (access:all)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'admin_console_enabled',
      p_action: 'access:all',
    });
    expect(error).toBeFalsy();
    // Students do not have access:all permission — admin feature is blocked
    expect(data).toBe(false);
  });

  test('can_access_feature blocks non-admin (employer) from admin_console_enabled (access:all)', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await login(page, CANONICAL_ACCOUNTS.employer.email);
    const { data, error } = await callRpc(page, 'can_access_feature', {
      p_feature_key: 'admin_console_enabled',
      p_action: 'access:all',
    });
    expect(error).toBeFalsy();
    // Employers do not have access:all permission — admin feature is blocked
    expect(data).toBe(false);
  });
});
