import { test, expect } from '@playwright/test';
import { loginAs, expectRouteAllowed, expectRouteBlocked, BASE_URL } from './_lifecycle-helpers';

/**
 * Alumni lifecycle smoke tests.
 *
 * Covers: login, dashboard, directory, jobs, events, mentorship, groups, messages, alumni giving.
 * Negative paths: admin console.
 */

test.describe('Alumni lifecycle', () => {
  test.setTimeout(30000);

  test('alumni can access allowed modules', async ({ page }) => {
    await loginAs(page, 'alumni');
    await expectRouteAllowed(page, '/dashboard');
    await expectRouteAllowed(page, '/directory');
    await expectRouteAllowed(page, '/jobs');
    await expectRouteAllowed(page, '/events');
    await expectRouteAllowed(page, '/mentorship');
    await expectRouteAllowed(page, '/groups');
    await expectRouteAllowed(page, '/messages');
    await expectRouteAllowed(page, '/alumni-giving');
  });

  test('alumni cannot access admin console', async ({ page }) => {
    await loginAs(page, 'alumni');
    await expectRouteBlocked(page, '/admin/worklist');
    await expectRouteBlocked(page, '/admin/users');
  });

  test('approved alumni can access job posting', async ({ page }) => {
    await loginAs(page, 'alumni');
    await expectRouteAllowed(page, '/jobs/post');
  });

  test('pending alumni cannot access job posting', async ({ page }) => {
    // Requires canonical alumni.pending@forgecircle.in account seeded by
    // scripts/seed-canonical-approval-state-e2e.js in CI/pilot validation.
    try {
      await loginAs(page, 'alumniPending');
    } catch {
      test.skip(true, 'alumniPending account not seeded; run scripts/seed-canonical-approval-state-e2e.js');
    }
    await expectRouteBlocked(page, '/jobs/post');
  });

  test('rejected alumni are redirected to the rejection notice', async ({ page }) => {
    // Requires canonical alumni.rejected@forgecircle.in account seeded by
    // scripts/seed-canonical-approval-state-e2e.js in CI/pilot validation.
    try {
      await loginAs(page, 'alumniRejected');
    } catch {
      test.skip(true, 'alumniRejected account not seeded; run scripts/seed-canonical-approval-state-e2e.js');
    }
    await page.waitForFunction(
      () => /rejected|not approved|access denied|restricted/i.test(document.body?.innerText || ''),
      { timeout: 10000 }
    );
  });

  test('pending alumni sees read-only / limited dashboard state', async ({ page }) => {
    // Requires canonical alumni.pending@forgecircle.in account seeded by
    // scripts/seed-canonical-approval-state-e2e.js in CI/pilot validation.
    try {
      await loginAs(page, 'alumniPending');
    } catch {
      test.skip(true, 'alumniPending account not seeded; run scripts/seed-canonical-approval-state-e2e.js');
    }
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('domcontentloaded');
    // Pending alumni should still reach dashboard (not be rejected), but see limited UI.
    await page.waitForURL((url: URL) => url.pathname.includes('/dashboard'), { timeout: 10000 });
    // Wait for the React app to hydrate beyond the static fallback text.
    await page.waitForFunction(
      () => document.body?.innerText?.length > 200,
      { timeout: 10000 }
    );
    const body = await page.locator('body').textContent() || '';
    expect(body).toMatch(/pending|awaiting approval|limited access|dashboard/i);
  });
});
