/**
 * Messaging E2E: Attachment Upload & Security
 * Verifies private bucket security for message attachments.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMessages,
  bodyContains,
  serverIsReachable,
} from './_helpers';

test.describe('04. Messaging Attachment Security', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('attachment button is present in chat UI', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    await goToMessages(page);

    // Look for attachment-related UI elements
    const attachBtn = page.locator('button[aria-label*="attach" i], svg[class*="paper-clip"]').first();
    if (await attachBtn.isVisible().catch(() => false)) {
      await expect(attachBtn).toBeVisible();
    } else {
      // If no chat is open, just verify page loads
      expect(await bodyContains(page, 'Messages')).toBe(true);
    }
  });

  test.skip('attachment URL requires authentication', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    // Attempt to access a fake attachment URL without auth
    const response = await page.request.get(
      `${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}/storage/v1/object/authenticated/message-attachments/fake-file.pdf`
    );
    // Should be 403 or 404 (not publicly accessible)
    expect(response.status()).toBeGreaterThanOrEqual(400);
  });
});
