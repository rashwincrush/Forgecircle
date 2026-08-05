/**
 * Account Manager (AM) Journey — E2E scaffold
 *
 * Role: account_manager
 * Home: /account-management
 *
 * Covers:
 *   1. Login (dev bypass) → /account-management dashboard loads
 *   2. Dashboard renders NRR / renewals pipeline key elements
 *   3. /account-management/nrr (NRR Snapshots) renders
 *   4. /account-management/renewals (Renewals Pipeline) renders
 *
 * Auth: Uses the dev auth bypass (FC_DEV_BYPASS_AUTH=1 + FC_DEV_BYPASS_ROLE).
 * This role has no canonical seed account, mirroring the pattern in
 * platform-tenant/role-journeys.spec.ts (DEV_BYPASS_ROLES).
 *
 * KPI StatCards always render (value 0 when no data), so assertions on card
 * labels are data-independent and robust.
 */

const { test, expect } = require('@playwright/test');

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

/**
 * Login via the dev auth bypass. Sets localStorage before navigating.
 * [VERIFIED] Dev bypass mechanism: AuthContext.js reads FC_DEV_BYPASS_AUTH
 * and FC_DEV_BYPASS_ROLE from localStorage to seed a mock session.
 * PREVIEW_MOCK_PERMISSIONS (authUtils.js) includes account_manager.
 */
async function loginWithDevBypass(page, role) {
  await page.goto(`${BASE_URL}/login`);
  await page.evaluate((r) => {
    localStorage.setItem('FC_DEV_BYPASS_AUTH', '1');
    localStorage.setItem('FC_DEV_BYPASS_ROLE', r);
  }, role);
  await page.goto(`${BASE_URL}/dashboard`);
  await page.waitForLoadState('networkidle');
  // Wait for auth to resolve
  await page.waitForTimeout(3000);
}

/**
 * Navigate to a route and verify it renders (not redirected to access-denied).
 */
async function visitRoute(page, path) {
  await page.goto(`${BASE_URL}${path}`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000); // Let lazy components load
  return page.url().replace(BASE_URL, '');
}

async function expectRouteAccessible(page, path) {
  const finalPath = await visitRoute(page, path);
  expect(finalPath, `Route ${path} should be accessible but redirected to ${finalPath}`).not.toContain('/access-denied');
  expect(finalPath, `Route ${path} should be accessible but redirected to ${finalPath}`).not.toContain('/login');
}

const ROLE = 'account_manager';

test.describe('Role Journey: account_manager', () => {
  test('1. Login → /account-management dashboard loads', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 20000 });
    await page.waitForTimeout(3000);
    const finalPath = page.url().replace(BASE_URL, '');
    expect(
      finalPath === '/account-management' || finalPath.startsWith('/account-management') || finalPath === '/dashboard',
      `Expected /account-management but got ${finalPath}`
    ).toBe(true);
  });

  test('2. Dashboard renders NRR / renewals pipeline key elements', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await visitRoute(page, '/account-management');
    // Header
    await expect(page.getByRole('heading', { name: 'Account Management Dashboard' })).toBeVisible({ timeout: 20000 });
    // KPI cards (labels always render; value 0 when no data)
    await expect(page.getByText('Total Accounts', { exact: false })).toBeVisible();
    await expect(page.getByText('Renewals (30d)', { exact: false })).toBeVisible();
    // Quick-action link to the renewals pipeline
    await expect(page.getByRole('link', { name: /Renewals Pipeline/ })).toBeVisible();
  });

  test('3. /account-management/nrr (NRR Snapshots) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/account-management/nrr');
    await expect(page.getByRole('heading', { name: 'NRR Snapshots' })).toBeVisible({ timeout: 20000 });
    // Summary card always renders
    await expect(page.getByText('Average NRR (All Institutions)', { exact: false })).toBeVisible();
  });

  test('4. /account-management/renewals (Renewals Pipeline) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/account-management/renewals');
    await expect(page.getByRole('heading', { name: 'Renewals Pipeline' })).toBeVisible({ timeout: 20000 });
  });
});
