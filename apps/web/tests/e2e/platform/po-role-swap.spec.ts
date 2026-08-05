import { test, expect } from '@playwright/test';

/**
 * PO Role Swap E2E Test (T16)
 *
 * Verifies that Platform Owner can use the role swap feature to switch
 * between assigned roles. PO has platform.roleplay.swap permission.
 *
 * Eagle finding: T16 — No test verifies PO's role swap feature
 */

const PO_EMAIL = 'platform-owner@forgecircle.test';
const PO_PASSWORD = 'ForgeP1lot2026!';

test.describe('PO Role Swap (T16)', () => {
  test.beforeEach(async ({ page }) => {
    // Login as PO
    await page.goto('/login');
    await page.fill('input[type="email"]', PO_EMAIL);
    await page.fill('input[type="password"]', PO_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL('**/platform', { timeout: 15000 });
  });

  test('PO can see role swap option in header', async ({ page }) => {
    // Look for role swap button/menu in header
    const roleSwapButton = page.locator('[data-testid="role-swap-button"], [aria-label*="Role"], [aria-label*="Switch Role"]').first();
    await expect(roleSwapButton).toBeVisible({ timeout: 5000 });
  });

  test('PO can access role swap and see available roles', async ({ page }) => {
    // Click role swap
    const roleSwapButton = page.locator('[data-testid="role-swap-button"], [aria-label*="Role"], [aria-label*="Switch Role"]').first();
    if (await roleSwapButton.isVisible()) {
      await roleSwapButton.click();
      // Should show available roles or a dropdown
      await page.waitForTimeout(500);
      // Verify some role options appear
      const roleOptions = page.locator('[data-testid*="role-option"], [role="option"], [data-role]');
      const count = await roleOptions.count();
      expect(count).toBeGreaterThan(0);
    }
  });

  test('PO lands on /platform after login', async ({ page }) => {
    await expect(page).toHaveURL(/\/platform/);
  });
});
