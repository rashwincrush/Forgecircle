import { test, expect } from '@playwright/test';
import { loginAs, BASE_URL, expectRouteBlocked } from './_lifecycle-helpers';

/**
 * Human-like UI black-box navigation for placement screens.
 *
 * Rules:
 * - Only browser automation (click, type, navigate).
 * - No direct DB or MCP assertions.
 * - Verifies visible UI state, route changes, and blocked pages.
 */

test.describe('Placement officer UI navigation (black-box)', () => {
  test.setTimeout(60000);

  test.beforeEach(async ({ page }) => {
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.waitForLoadState('networkidle');
  });

  test('placement officer navigates Companies and Placement Drives pages', async ({ page }) => {
    await loginAs(page, 'placementOfficer');

    // Companies page
    await page.goto(`${BASE_URL}/admin/companies`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Access denied').first()).not.toBeVisible();
    await expect(page.locator('main h1:has-text("Company CRM")').first().or(page.locator('main h2:has-text("Feature Unavailable")').first())).toBeVisible({ timeout: 10000 });

    // Placement Drives page
    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Access denied').first()).not.toBeVisible();
    await expect(page.locator('main h1:has-text("Placement Drives")').first().or(page.locator('main h2:has-text("Feature Unavailable")').first())).toBeVisible({ timeout: 10000 });
  });

  test('placement officer cannot access user management, billing, or super-admin routes', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await expectRouteBlocked(page, '/admin/users');
    await expectRouteBlocked(page, '/admin/payments');
    await expectRouteBlocked(page, '/admin/super-admin');
    await expectRouteBlocked(page, '/admin/settings');
  });
});

test.describe('Student UI navigation (black-box)', () => {
  test.setTimeout(60000);

  test.beforeEach(async ({ page }) => {
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.waitForLoadState('networkidle');
  });

  test('student can access student-facing placement path and cannot access admin routes', async ({ page }) => {
    await loginAs(page, 'student');

    // Student dashboard loads (actual heading is "Welcome back, Student User!")
    await page.waitForURL((url) => url.pathname === '/dashboard', { timeout: 15000 });
    await expect(page.locator('h1:has-text("Welcome back")').first()).toBeVisible();

    // Student job portal link visible
    await expect(page.locator('nav a:has-text("Job Portal")').first()).toBeVisible();
    await expect(page.locator('a:has-text("My Applications")').first()).toBeVisible();

    // Cannot access placement admin routes
    await expectRouteBlocked(page, '/admin/companies');
    await expectRouteBlocked(page, '/admin/placement-drives');
  });
});
