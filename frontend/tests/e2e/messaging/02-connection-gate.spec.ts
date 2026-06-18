/**
 * Messaging E2E: Connection Gating & Access Control
 * Verifies that only connected/approved users can message.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMessages,
  bodyContains,
  serverIsReachable,
} from './_helpers';

test.describe('02. Messaging Connection Gating', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('non-connected user sees connection banner in chat', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniOne');
    // Navigate to messages with a peer query param to force a chat view
    await goToMessages(page, 'peer=00000000-0000-0000-0000-000000000000');

    // Should show connection-related restriction (either banner or access-denied)
    const body = await page.locator('body').textContent() || '';
    const hasRestriction =
      body.toLowerCase().includes('connect') ||
      body.toLowerCase().includes('access denied') ||
      body.toLowerCase().includes('must be connected');
    expect(hasRestriction).toBe(true);
  });

  test.skip('pending user is redirected from /messages', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniPending');
    await goToMessages(page);

    const url = page.url();
    const onAccessDenied = url.includes('access-denied');
    const onDashboard = url.includes('dashboard');
    const hasRestriction = await bodyContains(page, 'access denied') || await bodyContains(page, 'pending');

    expect(onAccessDenied || onDashboard || hasRestriction).toBe(true);
  });

  test.skip('rejected user cannot access /messages', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'alumniRejected');
    await goToMessages(page);

    const url = page.url();
    expect(url.includes('rejection') || url.includes('access-denied')).toBe(true);
  });

  test('employer cannot access /messages (redirected)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await loginAs(page, 'employer');
    await goToMessages(page);

    // Employer should be redirected away from messages
    const url = page.url();
    const notOnMessages = !url.includes('/messages');
    expect(notOnMessages).toBe(true);
  });
});
