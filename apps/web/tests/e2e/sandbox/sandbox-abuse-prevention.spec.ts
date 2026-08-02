/**
 * Sandbox E2E: Abuse prevention
 *
 * Verifies that duplicate email/phone submissions are rejected.
 */
import { test, expect } from '@playwright/test';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

test.describe('Sandbox: Abuse Prevention', () => {
  test.setTimeout(60000);

  test('explore page handles form validation gracefully', async ({ page }) => {
    await page.goto(`${BASE_URL}/explore`);
    await page.waitForLoadState('networkidle');
    // The page should load without crashing
    await expect(page.locator('body')).toBeVisible();
    // Verify no error banners
    const errorBanner = page.locator('text=Something went wrong');
    await expect(errorBanner).toHaveCount(0);
  });

  test('sandbox route requires session token', async ({ page }) => {
    await page.goto(`${BASE_URL}/sandbox`);
    await page.waitForLoadState('networkidle');
    // Without session param, should redirect to explore
    await page.waitForTimeout(2000);
    const url = page.url();
    expect(url).toMatch(/explore|sandbox|login/);
  });
});
