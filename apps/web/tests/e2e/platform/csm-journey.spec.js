/**
 * Customer Success Manager (CSM) Journey — E2E scaffold
 *
 * Role: customer_success_manager
 * Home: /customer-success
 *
 * Covers:
 *   1. Login (dev bypass) → /customer-success dashboard loads
 *   2. Dashboard KPI cards render (active / at-risk / healthy institutions)
 *   3. /customer-success/health (Institution Health) renders
 *   4. /customer-success/engagement (Engagement Metrics) renders
 *   5. /customer-success/qbrs (QBR Sessions) renders
 *
 * Auth: Uses the dev auth bypass (FC_DEV_BYPASS_AUTH=1 + FC_DEV_BYPASS_ROLE).
 * This role has no canonical seed account, mirroring the pattern in
 * platform-tenant/role-journeys.spec.ts (DEV_BYPASS_ROLES).
 *
 * NOTE: The canonical QBR route is /customer-success/qbrs (plural), as defined
 * in AdminRoutes.jsx:208. KPI StatCards always render (value 0 when no data),
 * so assertions on card labels are data-independent and robust.
 */

const { test, expect } = require('@playwright/test');

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

/**
 * Login via the dev auth bypass. Sets localStorage before navigating.
 * [VERIFIED] Dev bypass mechanism: AuthContext.js reads FC_DEV_BYPASS_AUTH
 * and FC_DEV_BYPASS_ROLE from localStorage to seed a mock session.
 * PREVIEW_MOCK_PERMISSIONS (authUtils.js) includes customer_success_manager.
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

const ROLE = 'customer_success_manager';

test.describe('Role Journey: customer_success_manager', () => {
  test('1. Login → /customer-success dashboard loads', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 20000 });
    await page.waitForTimeout(3000);
    const finalPath = page.url().replace(BASE_URL, '');
    expect(
      finalPath === '/customer-success' || finalPath.startsWith('/customer-success') || finalPath === '/dashboard',
      `Expected /customer-success but got ${finalPath}`
    ).toBe(true);
  });

  test('2. Dashboard renders institution health KPI cards', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await visitRoute(page, '/customer-success');
    // Header
    await expect(page.getByRole('heading', { name: 'Customer Success Dashboard' })).toBeVisible({ timeout: 20000 });
    // KPI cards (labels always render; value 0 when no data)
    await expect(page.getByText('Active Institutions', { exact: false })).toBeVisible();
    await expect(page.getByText('At-Risk Institutions', { exact: false })).toBeVisible();
    await expect(page.getByText('Healthy Institutions', { exact: false })).toBeVisible();
  });

  test('3. /customer-success/health (Institution Health) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/customer-success/health');
    await expect(page.getByRole('heading', { name: 'Institution Health' })).toBeVisible({ timeout: 20000 });
  });

  test('4. /customer-success/engagement (Engagement Metrics) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/customer-success/engagement');
    await expect(page.getByRole('heading', { name: 'Engagement Metrics' })).toBeVisible({ timeout: 20000 });
    // Summary metric card always renders
    await expect(page.getByText('Total Active Users (All Institutions)', { exact: false })).toBeVisible();
  });

  test('5. /customer-success/qbrs (QBR Sessions) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/customer-success/qbrs');
    await expect(page.getByRole('heading', { name: 'QBR Sessions' })).toBeVisible({ timeout: 20000 });
  });
});
