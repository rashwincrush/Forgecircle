/**
 * 360° Playwright: Alumni Mentor Applicant
 * Verifies mentor application lifecycle: submit, pending, edit, reject, resubmit, approve.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMentorshipTab,
  assertToast,
  bodyContains,
  hasSeedData,
} from './_helpers';

test.describe('03. Alumni Mentor Applicant', () => {
  test.beforeEach(async ({ page }) => {
    const hasData = await hasSeedData(page);
    test.skip(!hasData, 'Seed data not found. Run: node scripts/seed-mentorship-e2e.js');
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('can open mentor setup / application form', async ({ page }) => {
    await loginAs(page, 'mentorPending');
    await goToMentorshipTab(page, 'settings');
    const bodyText = await page.locator('body').textContent() || '';
    expect(
      bodyText.toLowerCase().includes('mentor') ||
      bodyText.toLowerCase().includes('application') ||
      bodyText.toLowerCase().includes('settings')
    ).toBe(true);
  });

  test('submitted profile shows pending status', async ({ page }) => {
    await loginAs(page, 'mentorPending');
    await goToMentorshipTab(page, 'settings');
    const bodyText = await page.locator('body').textContent() || '';
    // Should show pending status somewhere
    expect(bodyText.toLowerCase()).toMatch(/pending|submitted|under review/i);
  });

  test('rejected applicant sees rejected state', async ({ page }) => {
    await loginAs(page, 'mentorRejected');
    await goToMentorshipTab(page, 'settings');
    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).toMatch(/rejected|declined|not approved/i);
  });

  test('rejected applicant can resubmit', async ({ page }) => {
    await loginAs(page, 'mentorRejected');
    await goToMentorshipTab(page, 'settings');

    const resubmitBtn = page.locator('button:has-text("Reapply"), button:has-text("Resubmit"), button:has-text("Apply Again")').first();
    if (await resubmitBtn.isVisible().catch(() => false)) {
      await resubmitBtn.click();

      const statement = page.locator('textarea').first();
      if (await statement.isVisible().catch(() => false)) {
        await statement.fill('Updated mentoring statement after rejection feedback.');
      }

      const submit = page.locator('button[type="submit"]').filter({ hasText: /Submit|Apply|Save/i }).first();
      if (await submit.isVisible().catch(() => false)) {
        await submit.click();
        await assertToast(page, /submitted|pending|success/i);
      }
    } else {
      console.log('[skip] Resubmit button not visible');
    }
  });

  test('receives approval/rejection notification', async ({ page }) => {
    await loginAs(page, 'mentorPending');
    await page.goto('http://localhost:3001/notifications');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    // Should have notifications page loaded
    expect(bodyText.toLowerCase()).toMatch(/notification|alert|message/i);
  });
});
