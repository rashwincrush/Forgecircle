import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';

test.describe('CIRCLE-30 Admin Console backend smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  const adminRoutes = [
    { path: '/admin/worklist', label: 'Admin worklist' },
    { path: '/admin/analytics', label: 'Admin analytics' },
    { path: '/admin/users', label: 'Admin users' },
    { path: '/admin/activity-logs', label: 'Admin activity logs' },
    { path: '/admin/settings', label: 'Admin settings' },
    { path: '/admin/invites', label: 'Admin invites' },
    { path: '/admin/reports', label: 'Admin reports' },
    { path: '/admin/mentor-approvals', label: 'Admin mentor approvals' },
    { path: '/founder-cockpit', label: 'Founder cockpit' },
    { path: '/billing', label: 'Billing' },
  ];

  for (const { path, label } of adminRoutes) {
    test(`super admin can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'platform.admin@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
