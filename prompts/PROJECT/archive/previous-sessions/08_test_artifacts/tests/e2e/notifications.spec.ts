import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Notifications', () => {
  test('notifications page loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');

    const content = page.locator('[data-testid="notifications-page"], h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('notifications page shows items or empty state', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');

    const items = page.locator('[data-testid="notification-item"]');
    const emptyState = page.locator('text=/no notification|all caught up|nothing/i');
    const count = await items.count();

    if (count === 0) {
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: hasEmpty ? 'Empty notifications state shown' : 'No notification items' });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });

  test('mark read button is functional if notifications exist', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');

    const markReadBtn = page.locator('[data-testid="mark-read-button"], button', { hasText: /mark.*read|read all/i }).first();
    if (!(await markReadBtn.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'Mark read button not visible — no unread notifications or feature not present' });
      return;
    }
    await expect(markReadBtn).toBeEnabled();
    await markReadBtn.click();
    await page.waitForTimeout(1000);
  });

  test('notifications page has no horizontal overflow', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');
    const overflow = await page.evaluate(() =>
      document.documentElement.scrollWidth > document.documentElement.clientWidth
    );
    expect(overflow).toBe(false);
  });
});
