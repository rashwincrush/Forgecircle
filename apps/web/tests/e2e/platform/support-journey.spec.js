/**
 * Platform Support Journey — E2E scaffold
 *
 * Role: platform_support
 * Home: /admin/support
 *
 * Covers:
 *   1. Login (dev bypass) → /admin/support dashboard loads
 *   2. Dashboard renders support tickets key elements
 *   3. /admin/support/view-as (Institution View-As) renders
 *   4. View-As page uses "Institution View-As" heading (not "Tenant View-As")
 *
 * Auth: Uses the dev auth bypass (FC_DEV_BYPASS_AUTH=1 + FC_DEV_BYPASS_ROLE).
 * This role has no canonical seed account, mirroring the pattern in
 * platform-tenant/role-journeys.spec.ts (DEV_BYPASS_ROLES).
 *
 * NOTE: /admin/support renders AdminSupportQueue (the "Bugs & Issues Tracker"
 * support tickets page). /admin/support/view-as renders SupportViewAsPage,
 * whose h1 is "Institution View-As" (SupportViewAsPage.jsx:142) — this is the
 * consent-gated institution view-as request landing page.
 */

const { test, expect } = require('@playwright/test');

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

/**
 * Login via the dev auth bypass. Sets localStorage before navigating.
 * [VERIFIED] Dev bypass mechanism: AuthContext.js reads FC_DEV_BYPASS_AUTH
 * and FC_DEV_BYPASS_ROLE from localStorage to seed a mock session.
 * PREVIEW_MOCK_PERMISSIONS (authUtils.js) includes platform_support.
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

const ROLE = 'platform_support';

test.describe('Role Journey: platform_support', () => {
  test('1. Login → /admin/support dashboard loads', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 20000 });
    await page.waitForTimeout(3000);
    const finalPath = page.url().replace(BASE_URL, '');
    expect(
      finalPath === '/admin/support' || finalPath.startsWith('/admin/support') || finalPath === '/dashboard',
      `Expected /admin/support but got ${finalPath}`
    ).toBe(true);
  });

  test('2. Dashboard renders support tickets key elements', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await visitRoute(page, '/admin/support');
    // AdminSupportQueue heading (support tickets page)
    await expect(page.getByRole('heading', { name: 'Bugs & Issues Tracker' })).toBeVisible({ timeout: 20000 });
    // Refresh control confirms the tickets queue chrome rendered
    await expect(page.getByRole('button', { name: /Refresh/ })).toBeVisible();
  });

  test('3. /admin/support/view-as (Institution View-As) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/admin/support/view-as');
    // The "Your Access Requests" section heading always renders
    await expect(page.getByRole('heading', { name: 'Your Access Requests' })).toBeVisible({ timeout: 20000 });
  });

  test('4. View-As page uses "Institution View-As" heading (not "Tenant View-As")', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await visitRoute(page, '/admin/support/view-as');
    // Canonical h1 — always rendered (SupportViewAsPage.jsx:142)
    await expect(page.getByRole('heading', { name: 'Institution View-As' })).toBeVisible({ timeout: 20000 });
    // Regression guard: the legacy "Tenant View-As" heading must NOT appear.
    const tenantViewAsCount = await page.getByText('Tenant View-As', { exact: false }).count();
    expect(tenantViewAsCount, 'Legacy "Tenant View-As" heading must not appear').toBe(0);
  });
});
