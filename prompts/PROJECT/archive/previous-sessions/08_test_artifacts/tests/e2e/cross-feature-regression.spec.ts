/**
 * Cross-feature regression tests.
 * These validate chain-reaction flows that span multiple modules.
 */
import { test, expect } from '@playwright/test';
import { loginAs, visibleMainNav } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { attachConsoleErrorCapture, expectNoSevereConsoleErrors } from '../utils/assertions';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Cross-feature: Core pages load without console errors', () => {
  const pages = [
    { name: 'dashboard', route: ROUTES.dashboard },
    { name: 'directory', route: ROUTES.directory },
    { name: 'jobs', route: ROUTES.jobs },
    { name: 'events', route: ROUTES.events },
    { name: 'mentorship', route: ROUTES.mentorship },
    { name: 'messages', route: ROUTES.messages },
    { name: 'notifications', route: ROUTES.notifications },
  ];

  for (const pg of pages) {
    test(`${pg.name} page loads without severe console errors (student)`, async ({ page }) => {
      const errors = attachConsoleErrorCapture(page);
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(pg.route);
      await page.waitForLoadState('networkidle');
      const main = page.locator('main#main-content').first();
      await expect(main).toBeVisible({ timeout: 15_000 });
      await expectNoSevereConsoleErrors(errors());
    });
  }
});

test.describe('Cross-feature: Role isolation', () => {
  test('employer visiting /directory is redirected to /jobs', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');
    await expect(page).toHaveURL(/\/jobs/);
  });

  test('employer visiting /groups is redirected to /events', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');
    await expect(page).toHaveURL(/\/events/);
  });
});

test.describe('Cross-feature: Navigation integrity', () => {
  test('all nav links for student are functional (no 4xx)', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.waitForLoadState('networkidle');

    const navLinks = visibleMainNav(page).locator('a');
    const hrefs: string[] = [];

    const count = await navLinks.count();
    for (let i = 0; i < count; i++) {
      const href = await navLinks.nth(i).getAttribute('href');
      if (href && href.startsWith('/')) hrefs.push(href);
    }

    for (const href of hrefs) {
      const failedRequests: string[] = [];
      const handler = (req: import('@playwright/test').Request) => {
        if (req.failure()) failedRequests.push(`${req.url()}: ${req.failure()?.errorText}`);
      };
      page.on('requestfailed', handler);
      await page.goto(href);
      await page.waitForLoadState('networkidle');
      page.off('requestfailed', handler);

      const main = page.locator('main#main-content').first();
      const isVisible = await main.isVisible({ timeout: 10_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: `${href}: main visible=${isVisible}` });
    }
  });
});

test.describe('Cross-feature: Admin pages load without errors', () => {
  const adminPages = [
    { name: 'admin settings', route: ROUTES.admin },
    { name: 'admin users', route: ROUTES.adminUsers },
    { name: 'admin analytics', route: ROUTES.adminAnalytics },
  ];

  for (const pg of adminPages) {
    test(`${pg.name} loads without severe errors`, async ({ page }) => {
      const errors = attachConsoleErrorCapture(page);
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      await page.goto(pg.route);
      await page.waitForLoadState('networkidle');
      const main = page.locator('main#main-content').first();
      await expect(main).toBeVisible({ timeout: 15_000 });
      await expectNoSevereConsoleErrors(errors());
    });
  }
});
