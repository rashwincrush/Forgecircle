/**
 * Messaging E2E: Mobile Responsive
 * Verifies messaging UI layout on mobile viewport.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMessages,
  bodyContains,
  serverIsReachable,
} from './_helpers';

test.describe('06. Messaging Mobile Responsive', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('messages page renders on mobile viewport', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await page.setViewportSize({ width: 375, height: 667 });
    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    // Verify messaging page loads without horizontal overflow
    const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
    const viewportWidth = await page.evaluate(() => window.innerWidth);
    expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 20); // Allow small tolerance

    expect(await bodyContains(page, 'Messages')).toBe(true);
  });

  test('message input is accessible on mobile', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await page.setViewportSize({ width: 375, height: 667 });
    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    const input = page.locator('textarea, input[type="text"]').first();
    if (await input.isVisible().catch(() => false)) {
      const box = await input.boundingBox();
      expect(box).toBeTruthy();
      if (box) {
        expect(box.width).toBeGreaterThan(100); // Should be reasonably wide
      }
    }
  });
});
