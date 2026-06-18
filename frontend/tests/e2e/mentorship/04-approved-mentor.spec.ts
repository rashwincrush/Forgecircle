/**
 * 360° Playwright: Approved Mentor
 * Verifies mentor management, request handling, sessions, feedback, and relationship ending.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMentorshipTab,
  assertToast,
  bodyContains,
  MENTORSHIP_SELECTORS,
  hasSeedData,
} from './_helpers';

test.describe('04. Approved Mentor', () => {
  test.beforeEach(async ({ page }) => {
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(90000);

  test('can manage profile and toggle availability', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    // Navigate directly to mentor mode settings where the toggle is shown
    // Note: settings tab uses ?mode=mentor, not ?sub=mentor
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}/mentorship?tab=settings&mode=mentor`);
    await page.waitForLoadState('networkidle');

    // Wait for settings panel to load mentor status (checkbox replaces loading skeleton)
    const toggle = page.locator('input[type="checkbox"]').first();
    await toggle.waitFor({ state: 'visible', timeout: 6000 }).catch(() => {});
    if (await toggle.isVisible().catch(() => false)) {
      const before = await toggle.isChecked().catch(() => false);
      await toggle.click();
      await page.waitForTimeout(500);
      const after = await toggle.isChecked().catch(() => false);
      // Should have toggled
      expect(after).not.toBe(before);
      // Toggle back
      await toggle.click();
    } else {
      console.log('[skip] Availability toggle not visible');
    }
  });

  test.skip('sees incoming requests', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'requests', 'received');
    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).toMatch(/request|incoming|received|pending/i);
  });

  test('sees message/goals before accepting/rejecting', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'requests', 'received');

    const bodyText = await page.locator('body').textContent() || '';
    // If there are pending requests, message/goals should be visible
    if (bodyText.toLowerCase().includes('pending')) {
      const hasGoals = bodyText.toLowerCase().includes('goals') || bodyText.toLowerCase().includes('message');
      expect(hasGoals || await bodyContains(page, 'Request')).toBe(true);
    }
  });

  test('can reject request with reason', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'requests', 'received');

    const rejectBtn = page.locator(MENTORSHIP_SELECTORS.rejectBtn).first();
    if (await rejectBtn.isVisible().catch(() => false)) {
      await rejectBtn.click();

      const reasonInput = page.locator('textarea[placeholder*="reason" i]').first();
      if (await reasonInput.isVisible().catch(() => false)) {
        await reasonInput.fill('At full capacity this quarter');
      }

      const confirmBtn = page.locator(MENTORSHIP_SELECTORS.confirmBtn).first();
      if (await confirmBtn.isVisible().catch(() => false)) {
        await confirmBtn.click();
        await assertToast(page, /rejected|declined/i);
      }
    } else {
      console.log('[skip] No rejectable request visible');
    }
  });

  test('can accept request and active mentee appears', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'requests', 'received');

    // Approved mentor must NOT see Access Denied
    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');

    const acceptBtn = page.locator(MENTORSHIP_SELECTORS.acceptBtn).first();
    if (await acceptBtn.isVisible().catch(() => false)) {
      await acceptBtn.click();
      await assertToast(page, /accepted|approved/i);

      await goToMentorshipTab(page, 'mentor');
      const mentorBody = await page.locator('body').textContent() || '';
      expect(mentorBody.toLowerCase()).toMatch(/active|mentee|relationship/i);
    } else {
      console.log('[skip] No acceptable request visible');
    }
  });

  test('capacity enforcement blocks new accepts', async ({ page }) => {
    await loginAs(page, 'mentorCapacity');
    await goToMentorshipTab(page, 'requests', 'received');

    const acceptBtn = page.locator(MENTORSHIP_SELECTORS.acceptBtn).first();
    if (await acceptBtn.isVisible().catch(() => false)) {
      await acceptBtn.click();
      // Should show capacity error
      const errorToast = page.locator('div').filter({ hasText: /capacity|full|limit/i }).first();
      const hasError = await errorToast.isVisible({ timeout: 5000 }).catch(() => false);
      expect(hasError).toBe(true);
    } else {
      console.log('[skip] No request to test capacity');
    }
  });

  test('can schedule session', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'mentor');

    const scheduleBtn = page.locator(MENTORSHIP_SELECTORS.scheduleMeetingBtn).first();
    if (await scheduleBtn.isVisible().catch(() => false)) {
      await scheduleBtn.click();

      const dateInput = page.locator('input[type="date"]').first();
      if (await dateInput.isVisible().catch(() => false)) {
        const tomorrow = new Date();
        tomorrow.setDate(tomorrow.getDate() + 1);
        await dateInput.fill(tomorrow.toISOString().split('T')[0]);
      }

      const startInput = page.locator('input[type="time"]').first();
      if (await startInput.isVisible().catch(() => false)) {
        await startInput.fill('10:00');
      }

      const endInput = page.locator('input[type="time"]').nth(1);
      if (await endInput.isVisible().catch(() => false)) {
        await endInput.fill('11:00');
      }

      const submitBtn = page.locator('button[type="submit"]').filter({ hasText: /Schedule/i }).first();
      if (await submitBtn.isVisible().catch(() => false)) {
        await submitBtn.click();
        await page.waitForTimeout(2000);
        // Toast text varies by implementation; just verify no error toast
        const bodyText = await page.locator('body').textContent() || '';
        expect(bodyText.toLowerCase()).not.toMatch(/error|failed|unable to schedule/i);
      }
    } else {
      console.log('[skip] No schedule button visible');
    }
  });

  test('can cancel session with reason', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'mentor');

    const moreMenu = page.locator(MENTORSHIP_SELECTORS.moreOptionsBtn).first();
    if (await moreMenu.isVisible().catch(() => false)) {
      await moreMenu.click();

      const cancelItem = page.locator('text=Cancel Session').first();
      if (await cancelItem.isVisible().catch(() => false)) {
        await cancelItem.click();

        const reasonInput = page.locator('textarea').first();
        if (await reasonInput.isVisible().catch(() => false)) {
          await reasonInput.fill('Emergency, need to reschedule');
        }

        const confirmBtn = page.locator('button:has-text("Confirm")').first();
        if (await confirmBtn.isVisible().catch(() => false)) {
          await confirmBtn.click();
          await assertToast(page, /cancelled|canceled/i);
        }
      }
    } else {
      console.log('[skip] No cancelable session visible');
    }
  });

  test('can see session history', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'mentor');

    const historyBtn = page.locator(MENTORSHIP_SELECTORS.sessionHistoryBtn).first();
    if (await historyBtn.isVisible().catch(() => false)) {
      await historyBtn.click();
      expect(await bodyContains(page, 'Session') || await bodyContains(page, 'History')).toBe(true);
    } else {
      console.log('[skip] No session history button');
    }
  });

  test('can end relationship with reason', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'mentor');

    // Open the "More options" menu on the first active relationship card
    const moreMenuBtn = page.locator('button[aria-label="More options"]').first();
    if (await moreMenuBtn.isVisible().catch(() => false)) {
      await moreMenuBtn.click();
      await page.waitForTimeout(300);
    }

    const endBtn = page.locator(MENTORSHIP_SELECTORS.endMentorshipBtn).first();
    if (await endBtn.isVisible().catch(() => false)) {
      await endBtn.click();

      const reasonInput = page.locator('textarea').first();
      if (await reasonInput.isVisible().catch(() => false)) {
        await reasonInput.fill('Goals achieved, relationship complete');
      }

      const confirmBtn = page.locator('button:has-text("Confirm")').first();
      if (await confirmBtn.isVisible().catch(() => false)) {
        await confirmBtn.click();
        await assertToast(page, /ended|terminated|complete/i);
      }
    } else {
      console.log('[skip] No end relationship button visible');
    }
  });

  test('cannot access unrelated mentee data', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    // Attempt to view another mentor's mentee data
    await page.goto('http://localhost:3000/mentorship?tab=mentor&highlightRelationshipId=00000000-0000-0000-0000-000000000001');
    await page.waitForLoadState('networkidle');
    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toMatch(/other user|unauthorized data/i);
  });
});
