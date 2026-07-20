import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';

test.describe('CIRCLE-26 Privacy Center module smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  for (const pagePath of ['/privacy-center', '/privacy-policy']) {
    test(`alumni can load ${pagePath}`, async ({ page }) => {
      await loginV2(page, 'acme.alumni@forgecircle.test');
      await page.goto(`http://localhost:3000${pagePath}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
