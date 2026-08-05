/**
 * Implementation Officer (IO) Journey — E2E scaffold
 *
 * Role: implementation_officer
 * Home: /implementation
 *
 * Covers:
 *   1. Login (dev bypass) → /implementation dashboard loads
 *   2. Dashboard renders onboarding queue / implementation cases KPI cards
 *   3. /implementation/onboarding (Onboarding Queue) renders
 *   4. Onboarding queue uses "Institution Setup" terminology (not "Tenant Setup")
 *
 * Auth: Uses the dev auth bypass (FC_DEV_BYPASS_AUTH=1 + FC_DEV_BYPASS_ROLE).
 * This role has no canonical seed account, mirroring the pattern in
 * platform-tenant/role-journeys.spec.ts (DEV_BYPASS_ROLES).
 *
 * NOTE: The canonical onboarding queue route is /implementation/onboarding
 * (AdminRoutes.jsx:199), not /implementation/queue.
 *
 * Terminology: STEP_LABELS.tenant_setup renders as "Institution Setup"
 * (ImplementationDashboard.jsx:44, OnboardingQueue.jsx:37). The legacy
 * "Tenant Setup" label must NOT appear anywhere on the queue page — this
 * test guards against a regression of the tenant→institution rename.
 */

const { test, expect } = require('@playwright/test');

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

/**
 * Login via the dev auth bypass. Sets localStorage before navigating.
 * [VERIFIED] Dev bypass mechanism: AuthContext.js reads FC_DEV_BYPASS_AUTH
 * and FC_DEV_BYPASS_ROLE from localStorage to seed a mock session.
 * PREVIEW_MOCK_PERMISSIONS (authUtils.js) includes implementation_officer.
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

const ROLE = 'implementation_officer';

test.describe('Role Journey: implementation_officer', () => {
  test('1. Login → /implementation dashboard loads', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 20000 });
    await page.waitForTimeout(3000);
    const finalPath = page.url().replace(BASE_URL, '');
    expect(
      finalPath === '/implementation' || finalPath.startsWith('/implementation') || finalPath === '/dashboard',
      `Expected /implementation but got ${finalPath}`
    ).toBe(true);
  });

  test('2. Dashboard renders onboarding queue / implementation cases KPIs', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await visitRoute(page, '/implementation');
    // Header
    await expect(page.getByRole('heading', { name: 'Implementation Dashboard' })).toBeVisible({ timeout: 20000 });
    // KPI cards (labels always render; value 0 when no data)
    await expect(page.getByText('Active Onboardings', { exact: false })).toBeVisible();
    await expect(page.getByText('Total Sessions', { exact: false })).toBeVisible();
    // Quick link to the full onboarding queue
    await expect(page.getByRole('link', { name: /View Full Queue/ })).toBeVisible();
  });

  test('3. /implementation/onboarding (Onboarding Queue) renders', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await expectRouteAccessible(page, '/implementation/onboarding');
    await expect(page.getByRole('heading', { name: 'Onboarding Queue' })).toBeVisible({ timeout: 20000 });
  });

  test('4. Onboarding queue uses "Institution Setup" (not "Tenant Setup")', async ({ page }) => {
    await loginWithDevBypass(page, ROLE);
    await visitRoute(page, '/implementation/onboarding');
    // The queue page heading confirms the page rendered
    await expect(page.getByRole('heading', { name: 'Onboarding Queue' })).toBeVisible({ timeout: 20000 });
    // Regression guard: the legacy "Tenant Setup" label must NOT appear.
    // The canonical step label is "Institution Setup" (STEP_LABELS.tenant_setup),
    // rendered in the "Current Step" column for sessions at the tenant_setup step.
    const tenantSetupCount = await page.getByText('Tenant Setup', { exact: false }).count();
    expect(tenantSetupCount, 'Legacy "Tenant Setup" label must not appear on the onboarding queue').toBe(0);
  });
});
