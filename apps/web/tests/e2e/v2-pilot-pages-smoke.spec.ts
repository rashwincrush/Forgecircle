import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD } from './_v2-pilot-helpers';

test.describe('V2 pilot page smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  for (const pagePath of ['/groups', '/events', '/jobs', '/directory', '/admin/users']) {
    test(`acme alumni can load ${pagePath}`, async ({ page }) => {
      await loginV2(page, 'acme.alumni@forgecircle.test');
      await page.goto(`http://localhost:3000${pagePath}`);
      await page.waitForLoadState('domcontentloaded');
      await expect(page.locator('text=Something went wrong')).toHaveCount(0);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
