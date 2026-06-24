import { test, expect } from '@playwright/test';
import { loginAs, BASE_URL } from './_lifecycle-helpers';

/**
 * Placement feature flag E2E
 * Verifies the placements_enabled feature flag state and route visibility.
 */

const featureUnavailableText = 'This feature is currently disabled';

test.describe('Placement feature flag', () => {
  test.setTimeout(45000);

  test('placements_enabled is true and admin placement routes are visible', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');

    await expect(page.locator(`text=${featureUnavailableText}`).first()).not.toBeVisible();
    await expect(page.locator('text=Placement Drives').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator('text=Create Drive').first()).toBeVisible({ timeout: 10000 });
  });
});
