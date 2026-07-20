import { test, expect } from '@playwright/test';
import { loginV2, PASSWORD, expectNoFatalError } from './_v2-pilot-helpers';

test.describe('CIRCLE-29 Admin Console frontend smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  const routes = [
    { path: '/admin/worklist', label: 'Admin worklist' },
    { path: '/admin/analytics', label: 'Admin analytics' },
    { path: '/admin/users', label: 'Admin users' },
    { path: '/admin/csv', label: 'Admin CSV import/export' },
    { path: '/admin/email-templates', label: 'Admin email templates' },
    { path: '/founder-cockpit', label: 'Founder cockpit' },
  ];

  for (const { path, label } of routes) {
    test(`super admin can load ${label} (${path})`, async ({ page }) => {
      await loginV2(page, 'platform.admin@forgecircle.test');
      await page.goto(`http://localhost:3000${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
    });
  }
});
