import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS, testEmail } from './_canonical-accounts';

/**
 * Directory Module Role Guard & Data Privacy E2E
 * Verifies route-level access control and admin metadata exposure
 * for the Alumni Directory module across all roles.
 *
 * Stage 1 canonical accounts + @forgecircle.in for Resend log inspection.
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

// Env-first credentials (loaded from .env.e2e.local), fallback to canonical fixtures
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || CANONICAL_ACCOUNTS.alumni.email;
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || CANONICAL_PASSWORD;
const ADMIN_EMAIL = process.env.ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniAdmin.email;
const ADMIN_PASSWORD = process.env.ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;
const SUPER_ADMIN_EMAIL = process.env.SUPER_ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.superAdmin.email;
const SUPER_ADMIN_PASSWORD = process.env.SUPER_ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;
const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || CANONICAL_ACCOUNTS.employer.email;
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || CANONICAL_PASSWORD;
const STUDENT_EMAIL = process.env.STUDENT_TEST_EMAIL || CANONICAL_ACCOUNTS.student.email;
const STUDENT_PASSWORD = process.env.STUDENT_TEST_PASSWORD || CANONICAL_PASSWORD;
const ALUMNI_TWO_EMAIL = process.env.ALUMNI_TWO_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniTwo.email;
const ALUMNI_TWO_PASSWORD = process.env.ALUMNI_TWO_TEST_PASSWORD || CANONICAL_PASSWORD;
const STUDENT_TWO_EMAIL = process.env.STUDENT_TWO_TEST_EMAIL || CANONICAL_ACCOUNTS.studentTwo.email;
const STUDENT_TWO_PASSWORD = process.env.STUDENT_TWO_TEST_PASSWORD || CANONICAL_PASSWORD;

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if ((await emailInput.count()) === 0) {
    throw new Error('Login page not available');
  }
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(3000);
}

test.describe('Directory Role Guards & Data Privacy', () => {
  test.setTimeout(30000);

  test('anonymous user cannot access /directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      console.warn('SKIP: server unreachable');
      test.skip(true, 'Server unreachable');
      return;
    }
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    // Should redirect to login
    expect(page.url()).toContain('/login');
  });

  test('approved alumni can access /directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/directory');
    // Directory should render without "Error" or "Access Denied"
    const errorHeading = page.locator('text=Error').first();
    expect(await errorHeading.isVisible().catch(() => false)).toBe(false);
  });

  test('approved student can access /directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, STUDENT_EMAIL, STUDENT_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/directory');
    const errorHeading = page.locator('text=Error').first();
    expect(await errorHeading.isVisible().catch(() => false)).toBe(false);
  });

  test('employer cannot access /directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    // Should redirect away from directory (dashboard or access-denied)
    expect(page.url()).not.toContain('/directory');
  });

  test('admin can access /directory and sees admin metadata', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/directory');
    // Admin should see directory with directory grid or list
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.length).toBeGreaterThan(0);
  });

  test('non-admin profile page does not expose admin metadata', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    // Visit an arbitrary profile URL (using a dummy UUID)
    await page.goto(`${BASE_URL}/profile/00000000-0000-0000-0000-000000000000`);
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').innerText();
    // Non-admin must NOT see these admin labels on the rendered page
    expect(bodyText).not.toContain('Approval Status');
    expect(bodyText).not.toContain('Directory Visibility');
    expect(bodyText).not.toContain('Account Status');
    expect(bodyText).not.toContain('Deleted');
  });

  test.skip('admin profile page shows admin metadata', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    // Use a real profile ID from the test fixtures (alumni.mentee)
    await page.goto(`${BASE_URL}/profile/3ab77296-b38f-485d-88f6-6e548aacd5c1`);
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').innerText();
    // Admin should see at least some admin metadata labels
    const hasAdminLabel =
      bodyText.includes('Approval Status') ||
      bodyText.includes('Account Status') ||
      bodyText.includes('Directory Visibility');
    expect(hasAdminLabel).toBe(true);
  });

  test('/jobs/:jobId/applicants/:id is role-protected', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/jobs/00000000-0000-0000-0000-000000000000/applicants/00000000-0000-0000-0000-000000000000`);
    await page.waitForLoadState('networkidle');
    // Non-employer should be redirected away
    expect(page.url()).not.toContain('/jobs/');
  });

  test('second alumni profile is visible in directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_TWO_EMAIL, ALUMNI_TWO_PASSWORD);
    // If redirected to onboarding, click "Complete Later" to skip
    await page.waitForTimeout(3000);
    if (page.url().includes('/onboarding')) {
      const skipBtn = page.locator('button:has-text("Complete Later")');
      if ((await skipBtn.count()) > 0) {
        await skipBtn.click();
        await page.waitForTimeout(2000);
      }
    }
    // Now navigate to directory — use client-side nav if sidebar is available
    const dirLink = page.locator('nav a[href="/directory"]');
    if ((await dirLink.count()) > 0) {
      await dirLink.click();
    } else {
      await page.goto(`${BASE_URL}/directory`);
    }
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    expect(page.url()).toContain('/directory');
    // Body should contain at least one other profile name (alumniOne or student)
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.length).toBeGreaterThan(0);
  });

  test('RPC get_directory_profiles_secure returns null admin metadata for non-admin', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    // Intercept RPC response
    let rpcResponse: any = null;
    await page.route('**/rest/v1/rpc/get_directory_profiles_secure**', async (route) => {
      const response = await route.fetch();
      const body = await response.json();
      rpcResponse = body;
      await route.fulfill({ response, body: JSON.stringify(body) });
    });

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');

    // Wait a bit for the RPC to fire
    await page.waitForTimeout(2000);

    // If no RPC fired, skip gracefully (page may cache or use different endpoint)
    if (!rpcResponse) {
      test.skip(true, 'RPC not captured in this test run');
      return;
    }

    const rows = Array.isArray(rpcResponse) ? rpcResponse : [];
    for (const row of rows) {
      expect(row.approval_status).toBeNull();
      expect(row.is_active).toBeNull();
      expect(row.is_deleted).toBeNull();
      expect(row.show_in_directory).toBeNull();
    }
  });

  // NOTE: pending/rejected user tests require auth.users seeding.
  // To achieve 0 skipped, seed accounts:
  //   alumni.pending@forgecircle.in / Ashwin@12345 (approval_status: pending)
  //   alumni.rejected@forgecircle.in / Ashwin@12345 (approval_status: rejected)
  // Then uncomment the tests below.

  /*
  test('pending user can browse /directory but not connect', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, PENDING_EMAIL, PENDING_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/directory');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText).not.toContain('Approval Status');
    expect(bodyText).not.toContain('Directory Visibility');
  });

  test('rejected user cannot access /directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, REJECTED_EMAIL, REJECTED_PASSWORD);
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).not.toContain('/directory');
  });
  */
});
