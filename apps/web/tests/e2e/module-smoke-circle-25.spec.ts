import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';

test.describe('CIRCLE-25 Placement module smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  const studentRoutes = [
    { path: '/placement/drives', label: 'Placement drives' },
    { path: '/placement/profile', label: 'Placement profile' },
    { path: '/placement/status', label: 'Placement status' },
  ];

  const placementStaffRoutes = [
    { path: '/placement-dashboard', label: 'Placement dashboard' },
    { path: '/admin/placement-drives', label: 'Admin placement drives' },
    { path: '/admin/placement-referrals', label: 'Admin placement referrals' },
    { path: '/admin/placement-audit-trail', label: 'Admin placement audit trail' },
  ];

  for (const { path, label } of studentRoutes) {
    test(`student can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'acme.student@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }

  for (const { path, label } of placementStaffRoutes) {
    test(`placement officer can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'acme.placement@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
