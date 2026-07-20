import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD } from './_v2-pilot-helpers';

test.describe('V2 pilot router health check', () => {
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('acme alumni dashboard renders without error', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Something went wrong')).toHaveCount(0);
    await expect(page.locator('body')).toBeVisible();
  });

  test('acme admin admin-dashboard renders without error', async ({ page }) => {
    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Something went wrong')).toHaveCount(0);
    await expect(page.locator('body')).toBeVisible();
  });
});
