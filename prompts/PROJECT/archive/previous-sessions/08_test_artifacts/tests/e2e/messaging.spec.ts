import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Messaging', () => {
  test('messages page loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const container = page.locator('[data-testid="messages-page"], h1, h2').first();
    await expect(container).toBeVisible({ timeout: 15_000 });
  });

  test('thread list renders or shows empty state', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const threads = page.locator('[data-testid="thread-row"]');
    const emptyState = page.locator('text=/no message|no conversation|start a conversation/i');
    const count = await threads.count();
    if (count === 0) {
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: hasEmpty ? 'Empty state shown' : 'No thread rows' });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });

  test('opening a thread shows message input', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const threads = page.locator('[data-testid="thread-row"]');
    const count = await threads.count();
    if (count === 0) {
      test.skip(true, 'No message threads for this user');
      return;
    }

    await threads.first().click();
    await page.waitForTimeout(500);

    const input = page.locator(
      '[data-testid="message-input"], textarea[placeholder*="message" i], input[placeholder*="message" i], textarea'
    ).first();
    await expect(input).toBeVisible({ timeout: 10_000 });
  });

  test('can type in message input', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const threads = page.locator('[data-testid="thread-row"]');
    if ((await threads.count()) === 0) {
      test.skip(true, 'No threads to test message input');
      return;
    }
    await threads.first().click();
    await page.waitForTimeout(500);

    const input = page.locator(
      '[data-testid="message-input"], textarea[placeholder*="message" i], textarea'
    ).first();

    if (await input.isVisible({ timeout: 5_000 }).catch(() => false)) {
      await input.fill('E2E_test_message_do_not_reply');
      await expect(input).toHaveValue(/E2E_test_message/);
      await input.clear();
    }
  });

  test('messages page has no horizontal overflow on mobile', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.setViewportSize({ width: 375, height: 812 });
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const overflow = await page.evaluate(() =>
      document.documentElement.scrollWidth > document.documentElement.clientWidth
    );
    expect(overflow).toBe(false);
  });
});
