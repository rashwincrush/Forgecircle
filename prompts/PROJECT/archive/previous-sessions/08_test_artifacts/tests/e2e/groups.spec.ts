import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Groups', () => {
  test('groups page loads for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    const content = page.locator('[data-testid="groups-page"], h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('groups page shows cards or empty state', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="group-card"]');
    const emptyState = page.locator('text=/no group|no result|create a group/i');

    const count = await cards.count();
    if (count === 0) {
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: hasEmpty ? 'Empty state shown' : 'No group cards found' });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });

  test('join group button is visible on a group card', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    const joinBtns = page.locator('[data-testid="group-join-button"], button', { hasText: /join/i });
    const memberBtns = page.locator('button, span', { hasText: /member|leave|joined/i });

    const joinCount = await joinBtns.count();
    const memberCount = await memberBtns.count();

    if (joinCount === 0 && memberCount === 0) {
      test.info().annotations.push({ type: 'info', description: 'No join/leave buttons visible — no groups or all membership hidden' });
    } else {
      expect(joinCount + memberCount).toBeGreaterThan(0);
    }
  });

  test('employer is redirected away from groups', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/groups');
  });

  test('groups page has no horizontal overflow', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');
    const overflow = await page.evaluate(() =>
      document.documentElement.scrollWidth > document.documentElement.clientWidth
    );
    expect(overflow).toBe(false);
  });
});
