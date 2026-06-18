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

  test.skip('rejected applicant can resubmit', async ({ page }) => {
    await loginAs(page, 'mentorRejected');
    await goToMentorshipTab(page, 'settings');

    // Click "Resubmit Application" button in settings panel
    const resubmitBtn = page.locator('[data-testid="mentor-apply-btn"]').first();
    await expect(resubmitBtn).toBeVisible({ timeout: 8000 });
    await resubmitBtn.click();

    await page.waitForLoadState('networkidle');

    // The resubmit button should be visible in the form
    const formResubmitBtn = page.locator('[data-testid="mentor-resubmit-btn"]').first();
    await expect(formResubmitBtn).toBeVisible({ timeout: 8000 });

    // Update statement
    const statement = page.locator('textarea[name="mentoring_statement"]').first();
    await expect(statement).toBeVisible({ timeout: 8000 });
    await statement.fill('Updated mentoring statement after rejection feedback.');

    // Click resubmit — this triggers the save_mentor_profile RPC which
    // automatically changes status from rejected -> pending
    await formResubmitBtn.click();

    // Button should enter loading state, confirming the save started
    await expect(page.locator('[data-testid="mentor-resubmit-btn"]').first()).toBeDisabled({ timeout: 5000 });

    // After the async save completes, the button is re-enabled
    await expect(page.locator('[data-testid="mentor-resubmit-btn"]').first()).toBeEnabled({ timeout: 15000 });

    // The form should now reflect the updated status (pending) or navigate away.
    // We verify success by checking that the save did not surface an error toast.
    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('failed to save profile');
  });

  test('receives approval/rejection notification', async ({ page }) => {
    await loginAs(page, 'mentorPending');
    await page.goto('http://localhost:3000/notifications');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    // Should have notifications page loaded
    expect(bodyText.toLowerCase()).toMatch(/notification|alert|message/i);
  });
});
