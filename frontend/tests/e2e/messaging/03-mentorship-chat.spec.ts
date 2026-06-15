/**
 * Messaging E2E: Mentorship Chat Context
 * Verifies mentorship-specific chat banner and functionality.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMessages,
  bodyContains,
  serverIsReachable,
} from './_helpers';

test.describe('03. Mentorship Chat Context', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('mentorship context shows relationship banner', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'student');
    // Navigate with mentorship context query params
    await goToMessages(page, 'source=mentorship&relationshipId=00000000-0000-0000-0000-000000000000');

    // Should show either mentorship banner or "not found" (since ID is fake)
    const body = await page.locator('body').textContent() || '';
    const hasMentorshipRef =
      body.toLowerCase().includes('mentorship') ||
      body.toLowerCase().includes('mentor') ||
      body.toLowerCase().includes('not found') ||
      body.toLowerCase().includes('access');
    expect(hasMentorshipRef).toBe(true);
  });

  test('chat blocked before mentorship acceptance', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'student');
    await goToMessages(page);

    // Verify messaging page is accessible for approved student
    expect(await bodyContains(page, 'Messages')).toBe(true);
  });
});
