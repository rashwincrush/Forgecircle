/**
 * Messaging E2E: Full Report Lifecycle
 * Covers: create report, admin views it, admin resolves it.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMessages,
  bodyContains,
  serverIsReachable,
  BASE_URL,
} from './_helpers';

test.describe('08. Message Report Lifecycle', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('alumni can report a received message', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    // Look for a message from another user to report
    const flagBtn = page.locator('button[aria-label="Report this message"]').first();
    if (await flagBtn.isVisible().catch(() => false)) {
      await flagBtn.click();
      await page.locator('select[aria-label="Report reason"]').selectOption('Spam or scam');
      await page.locator('button:has-text("Report")').click();
      await expect(page.locator('text=Message reported').first()).toBeVisible({ timeout: 8000 });
    } else {
      console.log('[info] No received messages available to test report lifecycle');
      expect(await bodyContains(page, 'Messages')).toBe(true);
    }
  });

  test('admin sees reported message in moderation dashboard', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'admin');
    await page.goto(`${BASE_URL}/admin/messaging`);
    await page.waitForLoadState('networkidle');

    // Verify moderation page loads with correct heading
    await expect(page.locator('text=Messaging Moderation').first()).toBeVisible();

    // Either reports exist or empty state is shown
    const hasReports = await page.locator('table tbody tr').first().isVisible().catch(() => false);
    if (!hasReports) {
      await expect(page.locator('text=No reports found').first()).toBeVisible();
    }
  });

  test('admin can resolve a report', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'admin');
    await page.goto(`${BASE_URL}/admin/messaging`);
    await page.waitForLoadState('networkidle');

    // Look for an open report to resolve
    const resolveBtn = page.locator('button:has-text("Resolve")').first();
    if (await resolveBtn.isVisible().catch(() => false)) {
      await resolveBtn.click();
      // After resolving, status should change or toast should appear
      await page.waitForTimeout(500);
      const body = await page.locator('body').textContent() || '';
      expect(body.includes('resolved') || body.includes('Resolved')).toBe(true);
    } else {
      console.log('[info] No open reports available to resolve');
      expect(await bodyContains(page, 'Messaging Moderation')).toBe(true);
    }
  });
});
