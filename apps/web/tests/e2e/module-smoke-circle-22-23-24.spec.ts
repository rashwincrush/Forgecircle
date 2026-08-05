import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';

test.describe('CIRCLE-22/23/24 module smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  const publicRoutes = [
    { path: '/news', label: 'News feed' },
    { path: '/notifications', label: 'Notifications' },
    { path: '/settings/notifications', label: 'Notification settings' },
  ];

  const adminRoutes = [
    { path: '/admin/news', label: 'Admin news' },
    { path: '/admin/notifications', label: 'Admin notifications' },
    { path: '/placement-staff/outcomes', label: 'Outcome evidence' },
  ];

  for (const { path, label } of publicRoutes) {
    test(`alumni can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'acme.alumni@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }

  for (const { path, label } of adminRoutes) {
    test(`admin can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'acme.admin@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
