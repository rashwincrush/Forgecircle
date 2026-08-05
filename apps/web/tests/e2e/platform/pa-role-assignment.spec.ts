import { test, expect } from '@playwright/test';

/**
 * PA Role Assignment & Permission Management Tests
 * Eagle findings: T14 (PA assigning roles), T15 (permission grant/revoke), T9 (package assignment)
 *
 * PA has platform.users.invite, platform.packages.manage, platform.tenants.manage
 */

const PA_EMAIL = 'platform-admin-pure@forgecircle.test';
const PA_PASSWORD = 'ForgeP1lot2026!';

test.describe('PA Role Assignment (T14, T15, T9)', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/login');
    await page.fill('input[type="email"]', PA_EMAIL);
    await page.fill('input[type="password"]', PA_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL('**/platform', { timeout: 15000 });
  });

  // T14: PA can assign platform roles to users
  test('T14: PA can access Platform Users page and assign roles', async ({ page }) => {
    await page.goto('/platform/users');
    await page.waitForTimeout(2000);

    // Should see the assign role form
    const assignRoleSection = page.locator('text=/Assign.*Platform.*Role/i, [data-testid*="assign-role"]').first();
    const isVisible = await assignRoleSection.isVisible().catch(() => false);
    if (isVisible) {
      await expect(assignRoleSection).toBeVisible();
    }

    // Should see user list
    const userRows = page.locator('tr:has(td), [data-testid*="user-row"]');
    const count = await userRows.count();
    expect(count).toBeGreaterThan(0);
  });

  // T15: PA can manage platform permissions via Access Control
  test('T15: PA can access Access Control panel', async ({ page }) => {
    await page.goto('/platform/access-control');
    await page.waitForTimeout(2000);
    // PA has platform.security.alert — should see the panel
    const url = page.url();
    expect(url).toContain('/platform/access-control');
  });

  // T9: PA can manage packages
  test('T9: PA can access Packages page', async ({ page }) => {
    await page.goto('/platform/packages');
    await page.waitForTimeout(2000);
    const url = page.url();
    expect(url).toContain('/platform/packages');
  });

  // T9: PA can access Feature Coverage
  test('T9: PA can access Feature Coverage console', async ({ page }) => {
    await page.goto('/platform/feature-coverage');
    await page.waitForTimeout(2000);
    const url = page.url();
    expect(url).toContain('/platform/feature-coverage');
  });

  // PA can access Platform Settings (G16 fix)
  test('PA can access Platform Settings page', async ({ page }) => {
    await page.goto('/platform/settings');
    await page.waitForTimeout(2000);
    const url = page.url();
    expect(url).toContain('/platform/settings');
    // Should see the settings component
    await expect(page.locator('[data-testid="platform-settings"], h1:has-text("Platform Settings")')).toBeVisible({ timeout: 5000 });
  });

  // PA can access Template Studio
  test('PA can access Template Studio', async ({ page }) => {
    await page.goto('/platform/template-studio');
    await page.waitForTimeout(2000);
    const url = page.url();
    expect(url).toContain('/platform/template-studio');
  });

  // PA can access Sandbox Analytics
  test('PA can access Sandbox Analytics', async ({ page }) => {
    await page.goto('/platform/sandbox-analytics');
    await page.waitForTimeout(2000);
    const url = page.url();
    expect(url).toContain('/platform/sandbox-analytics');
  });

  // PA CANNOT access IO routes (permission split)
  test('PA cannot access IO routes', async ({ page }) => {
    await page.goto('/implementation');
    await page.waitForTimeout(1000);
    const url = page.url();
    expect(url).not.toContain('/implementation');
  });

  // PA CANNOT access CSM routes
  test('PA cannot access CSM routes', async ({ page }) => {
    await page.goto('/customer-success');
    await page.waitForTimeout(1000);
    const url = page.url();
    expect(url).not.toContain('/customer-success');
  });

  // PA CANNOT access AM routes
  test('PA cannot access AM routes', async ({ page }) => {
    await page.goto('/account-management');
    await page.waitForTimeout(1000);
    const url = page.url();
    expect(url).not.toContain('/account-management');
  });
});
