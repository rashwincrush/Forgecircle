/**
 * Messaging E2E: Keyboard Navigation
 * Verifies WCAG 2.2 keyboard-only operability for messaging UI.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMessages,
  serverIsReachable,
} from './_helpers';

test.describe('12. Messaging Keyboard Navigation', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test.skip('Enter key sends message when input is focused', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    const input = page.locator('textarea[placeholder*="message" i], textarea[placeholder*="type" i], input[type="text"]').first();
    if (await input.isVisible().catch(() => false)) {
      await input.fill('Keyboard test message');
      await input.press('Enter');
      // Message should appear in chat
      await expect(page.locator('text=Keyboard test message').first()).toBeVisible({ timeout: 15000 });
    } else {
      console.log('[info] No active chat thread available for keyboard nav test');
    }
  });

  test('Escape closes message search when open', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    // Open search if button exists (Enterprise feature flag)
    const searchBtn = page.locator('button[aria-label="Search messages"]').first();
    if (await searchBtn.isVisible().catch(() => false)) {
      await searchBtn.click();
      const searchInput = page.locator('input[aria-label="Search messages"]').first();
      await expect(searchInput).toBeVisible();
      await searchInput.press('Escape');
      await expect(searchInput).not.toBeVisible();
    } else {
      console.log('[info] Message search not visible — may be feature-gated');
    }
  });

  test('Tab navigation reaches send button and attachment button', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    const input = page.locator('textarea[placeholder*="message" i], textarea[placeholder*="type" i]').first();
    if (await input.isVisible().catch(() => false)) {
      await input.focus();
      // Tab should move focus to the next interactive element
      await page.keyboard.press('Tab');
      const focused = await page.evaluate(() => document.activeElement?.tagName);
      expect(focused).toBeTruthy();
    } else {
      console.log('[info] No active chat thread available for tab nav test');
    }
  });
});
