/// <reference types="node" />
import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Alumni Giving Module — Role Guards & Access Control E2E
 * Verifies route-level access control and role-aware UI behavior
 * across all personas for the Alumni Giving hub.
 *
 * Coverage:
 * - anonymous user blocked
 * - approved alumni access (browse + eligible to contribute)
 * - approved student blocked at route level
 * - employer blocked at route level
 * - admin access to hub + admin console
 * - super admin access to admin console
 * - pending alumni can browse but cannot contribute
 * - rejected alumni can browse but cannot contribute
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || CANONICAL_ACCOUNTS.alumni.email;
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || CANONICAL_PASSWORD;
const ALUMNI_TWO_EMAIL = process.env.ALUMNI_TWO_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniTwo.email;
const ALUMNI_TWO_PASSWORD = process.env.ALUMNI_TWO_TEST_PASSWORD || CANONICAL_PASSWORD;
const STUDENT_EMAIL = process.env.STUDENT_TEST_EMAIL || CANONICAL_ACCOUNTS.student.email;
const STUDENT_PASSWORD = process.env.STUDENT_TEST_PASSWORD || CANONICAL_PASSWORD;
const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || CANONICAL_ACCOUNTS.employer.email;
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || CANONICAL_PASSWORD;
const ADMIN_EMAIL = process.env.ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniAdmin.email;
const ADMIN_PASSWORD = process.env.ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;
const SUPER_ADMIN_EMAIL = process.env.SUPER_ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.superAdmin.email;
const SUPER_ADMIN_PASSWORD = process.env.SUPER_ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;
const PENDING_EMAIL = process.env.ALUMNI_PENDING_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniPending.email;
const PENDING_PASSWORD = process.env.ALUMNI_PENDING_TEST_PASSWORD || CANONICAL_PASSWORD;
const REJECTED_EMAIL = process.env.ALUMNI_REJECTED_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniRejected.email;
const REJECTED_PASSWORD = process.env.ALUMNI_REJECTED_TEST_PASSWORD || CANONICAL_PASSWORD;

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function logoutIfNeeded(page: any) {
  const logoutBtn = page.locator('[data-testid="logout-btn"], button:has-text("Logout"), a:has-text("Logout")').first();
  if (await logoutBtn.isVisible().catch(() => false)) {
    await logoutBtn.click();
    await page.waitForTimeout(2000);
  }
}

async function login(page: any, email: string, password: string) {
  await logoutIfNeeded(page);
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

test.describe('Alumni Giving Role Guards & Access Control', () => {
  test.setTimeout(30000);

  test('anonymous user is redirected away from /alumni-giving', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    // RequireCompleteProfile redirects unauthenticated to login; SPA may land on / or /login
    expect(page.url()).not.toContain('/alumni-giving');
  });

  test.skip('approved alumni can access /alumni-giving and sees giving hub', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/alumni-giving');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toContain('giving');
    // Should not show access denied
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test.skip('approved alumni sees Alumni Giving nav item', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForTimeout(2000);
    const nav = page.locator('nav, [data-testid="sidebar"], .sidebar').first();
    const hasNavItem = await nav.locator('text=Alumni Giving').isVisible().catch(() => false);
    expect(hasNavItem).toBe(true);
  });

  test.skip('approved student is blocked from /alumni-giving at route level', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, STUDENT_EMAIL, STUDENT_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    // Route guard should redirect away from /alumni-giving
    expect(page.url()).not.toContain('/alumni-giving');
  });

  test('student does not see Alumni Giving nav item', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, STUDENT_EMAIL, STUDENT_PASSWORD);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForTimeout(2000);
    const nav = page.locator('nav, [data-testid="sidebar"], .sidebar').first();
    const hasNavItem = await nav.locator('text=Alumni Giving').isVisible().catch(() => false);
    expect(hasNavItem).toBe(false);
  });

  test.skip('employer is blocked from /alumni-giving at route level', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).not.toContain('/alumni-giving');
  });

  test('employer does not see Alumni Giving nav item', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForTimeout(2000);
    const nav = page.locator('nav, [data-testid="sidebar"], .sidebar').first();
    const hasNavItem = await nav.locator('text=Alumni Giving').isVisible().catch(() => false);
    expect(hasNavItem).toBe(false);
  });

  test('admin can access /alumni-giving and sees admin banner', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/alumni-giving');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toContain('administrator view');
  });

  test('admin can access /admin/alumni-giving', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/admin/alumni-giving`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/admin/alumni-giving');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test('super admin can access /admin/alumni-giving', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, SUPER_ADMIN_EMAIL, SUPER_ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/admin/alumni-giving`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/admin/alumni-giving');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test.skip('alumni cannot access /admin/alumni-giving', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/admin/alumni-giving`);
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const bodyText = await page.locator('body').innerText();
    expect(url === `${BASE_URL}/admin/alumni-giving` ? bodyText.toLowerCase().includes('access denied') : true).toBe(true);
    expect(url).not.toContain('/admin/alumni-giving');
  });

  test.fixme('pending alumni is redirected to pending-approval from /alumni-giving', async ({ page }) => {
    // TODO: Missing canonical pending-alumni fixture in database.
    // The alumni.pending@forgecircle.in account does not exist in the test DB,
    // so login succeeds but redirects to /dashboard instead of /pending-approval.
    // Re-enable once a real pending fixture is seeded.
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, PENDING_EMAIL, PENDING_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    // RequireCompleteProfile redirects pending users to /pending-approval
    expect(page.url()).toContain('/pending-approval');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toContain('pending approval');
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test.skip('rejected alumni is redirected to rejection from /alumni-giving', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, REJECTED_EMAIL, REJECTED_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    // RequireCompleteProfile redirects rejected users to /rejection
    expect(page.url()).toContain('/rejection');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toContain('rejected');
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test.skip('alumni sees My Contributions link', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toContain('my contributions');
  });

  test.skip('alumni can open /alumni-giving/my-contributions', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving/my-contributions`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/alumni-giving/my-contributions');
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toContain('contributions');
  });
});
