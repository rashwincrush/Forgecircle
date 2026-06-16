import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { attachConsoleErrorCapture, expectNoSevereConsoleErrors } from '../utils/assertions';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Admin', () => {
  test('admin dashboard loads without severe errors', async ({ page }) => {
    const errors = attachConsoleErrorCapture(page);
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await expectNoSevereConsoleErrors(errors());
    const main = page.locator('main#main-content');
    await expect(main).toBeVisible({ timeout: 15_000 });
  });

  test('admin settings page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.admin);
    await page.waitForLoadState('networkidle');
    const content = page.locator('[data-testid="admin-page"], h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('admin users page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');
    const content = page.locator('[data-testid="admin-users-page"], h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('admin users page shows table or empty state', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const table = page.locator('table, [data-testid="admin-pending-users-table"]');
    const emptyState = page.locator('text=/no user|no pending|empty/i');

    const hasTable = (await table.count()) > 0;
    const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);

    expect(hasTable || hasEmpty, 'Admin users page should show table or empty state').toBe(true);
  });

  test('admin analytics page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminAnalytics);
    await page.waitForLoadState('networkidle');
    const content = page.locator('[data-testid="admin-analytics-page"], h1, h2, [class*="chart"], [class*="stat"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('admin events moderation page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminEventsMod);
    await page.waitForLoadState('networkidle');
    const content = page.locator('h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('admin groups page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminGroups);
    await page.waitForLoadState('networkidle');
    const content = page.locator('h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('non-admin student cannot access admin settings', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.admin);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    const accessDenied = page.locator('text=/access denied|not authorized|forbidden/i');
    const isBlockedByUrl = !url.includes('/admin/settings');
    const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
    expect(isBlockedByUrl || hasAccessDenied, 'Student should not see admin settings').toBe(true);
  });

  test('non-admin employer cannot access admin users page', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    const accessDenied = page.locator('text=/access denied|not authorized|forbidden/i');
    const isBlocked = !url.includes('/admin/users') || (await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false));
    expect(isBlocked, 'Employer should not access admin/users').toBe(true);
  });
});
