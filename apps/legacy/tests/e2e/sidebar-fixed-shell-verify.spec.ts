import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;

async function loginAs(page: any, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {}
}

const OUT_DIR = '/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/docs/audits/screenshots/sidebar-fixed-shell';

test.describe('Fixed Shell Sidebar — Bottom items always visible', () => {
  test.setTimeout(30000);

  const pages = [
    { path: '/dashboard', name: 'dashboard' },
    { path: '/directory', name: 'directory' },
    { path: '/events', name: 'events' },
    { path: '/alumni-giving', name: 'alumni-giving' },
    { path: '/jobs', name: 'jobs' },
    { path: '/mentorship', name: 'mentorship' },
    { path: '/groups', name: 'groups' },
    { path: '/news', name: 'news' },
    { path: '/messages', name: 'messages' },
  ];

  for (const p of pages) {
    test(`bottom section visible on ${p.name}`, async ({ page }) => {
      await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
      await page.goto(`${BASE_URL}${p.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(500);

      // Bottom section items must always be visible
      await expect(page.locator('aside a[data-testid="nav-profile"]')).toBeVisible();
      await expect(page.locator('aside button[data-testid="desktop-logout-button"]')).toBeVisible();

      // Screenshot for visual record
      await page.screenshot({ path: `${OUT_DIR}/${p.name}-bottom-visible.png`, fullPage: true });
    });
  }

  test('admin bottom section visible on all admin pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);

    const adminPages = [
      { path: '/admin/settings', name: 'admin-settings' },
      { path: '/admin/users', name: 'admin-users' },
      { path: '/admin/analytics', name: 'admin-analytics' },
      { path: '/admin/messaging', name: 'admin-messaging' },
    ];

    for (const p of adminPages) {
      await page.goto(`${BASE_URL}${p.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(300);

      // Bottom utility items visible
      await expect(page.locator('aside a[data-testid="nav-profile"]')).toBeVisible();
      await expect(page.locator('aside button[data-testid="desktop-logout-button"]')).toBeVisible();

      // Admin items are now in PRIMARY nav (not bottom)
      await expect(page.locator('aside a[data-testid="nav-admin-settings"]')).toBeVisible();

      await page.screenshot({ path: `${OUT_DIR}/${p.name}-bottom-visible.png`, fullPage: true });
    }
  });
});
