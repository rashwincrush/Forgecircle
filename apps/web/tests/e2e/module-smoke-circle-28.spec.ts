import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';

test.describe('CIRCLE-28 Support module smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('student can load /support/new', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    await page.goto('http://localhost:3000/support/new');
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('super admin can load /admin/support', async ({ page }) => {
    await loginV2(page, 'platform.admin@forgecircle.test');
    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });
});
