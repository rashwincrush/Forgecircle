import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError, SEED_IDS } from './_v2-pilot-helpers';

test.describe('CIRCLE-27 Profile module smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  const routes = [
    { path: '/profile', label: 'Profile' },
    { path: '/profile/security', label: 'Profile security' },
    { path: '/profile/resume', label: 'Profile resume' },
    { path: '/complete-profile', label: 'Complete profile' },
    { path: `/directory/${SEED_IDS.groupA.replace('3a', '006')}`, label: 'Directory profile' },
  ];

  for (const { path, label } of routes) {
    test(`alumni can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'acme.alumni@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
