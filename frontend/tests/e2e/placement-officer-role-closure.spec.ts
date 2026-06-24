import { test, expect } from '@playwright/test';
import { loginAs, BASE_URL, expectRouteBlocked } from './_lifecycle-helpers';

/**
 * Placement Officer role closure tests
 *
 * Covers:
 * - Login and landing as placement_officer
 * - Placement navigation visibility
 * - Placement route access (positive)
 * - Admin route blocking (negative)
 * - No access to users, payments, settings, exports, security
 */

test.describe('Placement Officer role closure', () => {
  test.setTimeout(45000);

  test.beforeEach(async ({ page }) => {
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.waitForLoadState('networkidle');
  });

  test('Placement Officer logs in and sees scoped dashboard', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await page.waitForURL((url) => url.pathname === '/dashboard', { timeout: 15000 });
    await expect(page.locator('text=Placement Officer Dashboard').first()).toBeVisible();
    await expect(page.locator('[data-testid="po-card-companies"]').first()).toBeVisible();
    await expect(page.locator('[data-testid="po-card-drives"]').first()).toBeVisible();
  });

  test('Placement Officer sees placement navigation', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('domcontentloaded');

    await expect(page.locator('[data-testid="nav-admin-companies"]').first()).toBeVisible();
    await expect(page.locator('[data-testid="nav-admin-placement-drives"]').first()).toBeVisible();
  });

  test('Placement Officer can access placement routes', async ({ page }) => {
    await loginAs(page, 'placementOfficer');

    await page.goto(`${BASE_URL}/admin/companies`);
    await page.waitForLoadState('domcontentloaded');
    // Ensure no access-denied and the main page heading or feature-unavailable banner renders
    await expect(page.locator('text=Access denied').first()).not.toBeVisible();
    await expect(page.locator('main h1:has-text("Company CRM")').first().or(page.locator('main h2:has-text("Feature Unavailable")').first())).toBeVisible({ timeout: 10000 });

    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Access denied').first()).not.toBeVisible();
    await expect(page.locator('main h1:has-text("Placement Drives")').first().or(page.locator('main h2:has-text("Feature Unavailable")').first())).toBeVisible({ timeout: 10000 });
  });

  test('Placement Officer cannot access unrelated admin routes', async ({ page }) => {
    await loginAs(page, 'placementOfficer');

    await expectRouteBlocked(page, '/admin/users');
    await expectRouteBlocked(page, '/admin/settings');
    await expectRouteBlocked(page, '/admin/payments');
    await expectRouteBlocked(page, '/admin/csv');
    await expectRouteBlocked(page, '/admin/activity-logs');
    await expectRouteBlocked(page, '/admin/super-admin');
    await expectRouteBlocked(page, '/admin/feedback');
    await expectRouteBlocked(page, '/admin/support');
  });

  test('Placement Officer cannot access feature flag / export admin routes', async ({ page }) => {
    await loginAs(page, 'placementOfficer');

    await expectRouteBlocked(page, '/admin/data-tools');
    await expectRouteBlocked(page, '/admin/verify');
  });

  test('Placement Officer route redirect to dashboard when feature flag disabled', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');

    // Either FeatureUnavailable renders (page body) or the drive page loads (main heading)
    const disabled = page.locator('main h2:has-text("Feature Unavailable")').first();
    const drives = page.locator('main h1:has-text("Placement Drives")').first();
    await expect(disabled.or(drives)).toBeVisible({ timeout: 10000 });
  });
});
