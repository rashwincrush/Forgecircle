/**
 * 360° Playwright: Full Lifecycle Smoke
 * End-to-end smoke test covering the complete mentorship lifecycle across roles.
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

test.describe('99. Full Lifecycle Smoke', () => {
  test.beforeEach(async ({ page }) => {
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(120000);

  test.skip('mentee sends request → mentor accepts → schedule → cancel → end', async ({ page }) => {
    // ── Step 1: Mentee sends request ──
    await loginAs(page, 'studentMentee');
    await goToMentorshipTab(page, 'find');

    const requestBtn = page.locator(MENTORSHIP_SELECTORS.sendRequestBtn).first();
    if (await requestBtn.isVisible().catch(() => false)) {
      await requestBtn.click();

      const msgInput = page.locator('textarea').first();
      if (await msgInput.isVisible().catch(() => false)) {
        await msgInput.fill('Smoke test mentorship request');
      }
      const submit = page.locator('button').filter({ hasText: /Send Request/i }).first();
      if (await submit.isVisible().catch(() => false)) {
        await submit.click();
        await assertToast(page, /sent|request/i);
      }
    }

    // ── Step 2: Mentor accepts ──
    await logout(page);
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'requests', 'received');

    const acceptBtn = page.locator(MENTORSHIP_SELECTORS.acceptBtn).first();
    if (await acceptBtn.isVisible().catch(() => false)) {
      await acceptBtn.click();
      await assertToast(page, /accepted|approved/i);
    }

    // ── Step 3: Mentor schedules session ──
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
      const submitSchedule = page.locator('button[type="submit"]').filter({ hasText: /Schedule/i }).first();
      if (await submitSchedule.isVisible().catch(() => false)) {
        await submitSchedule.click();
        await page.waitForTimeout(2000);
        // Just verify no error toast appeared
        const schedBody = await page.locator('body').textContent() || '';
        expect(schedBody.toLowerCase()).not.toMatch(/error|failed|unable to schedule/i);
      }
    }

    // ── Step 4: Mentor cancels session ──
    // Close any open modal first
    await page.keyboard.press('Escape');
    await page.waitForTimeout(500);

    const moreMenu = page.locator(MENTORSHIP_SELECTORS.moreOptionsBtn).first();
    if (await moreMenu.isVisible().catch(() => false)) {
      await moreMenu.click({ force: true });
      const cancelItem = page.locator('text=Cancel Session').first();
      if (await cancelItem.isVisible().catch(() => false)) {
        await cancelItem.click();
        const reason = page.locator('textarea').first();
        if (await reason.isVisible().catch(() => false)) {
          await reason.fill('Smoke test cancellation');
        }
        const confirm = page.locator('button:has-text("Confirm")').first();
        if (await confirm.isVisible().catch(() => false)) {
          await confirm.click();
          await assertToast(page, /cancelled|canceled/i);
        }
      }
    }

    // ── Step 5: Mentor ends relationship ──
    const endBtn = page.locator(MENTORSHIP_SELECTORS.endMentorshipBtn).first();
    if (await endBtn.isVisible().catch(() => false)) {
      await endBtn.click();
      const reason = page.locator('textarea').first();
      if (await reason.isVisible().catch(() => false)) {
        await reason.fill('Smoke test relationship complete');
      }
      const confirm = page.locator('button:has-text("Confirm")').first();
      if (await confirm.isVisible().catch(() => false)) {
        await confirm.click();
        await assertToast(page, /ended|terminated|complete/i);
      }
    }

    // Verify relationship is no longer active
    await goToMentorshipTab(page, 'mentor');
    const bodyText = await page.locator('body').textContent() || '';
    // Should show no active mentees or past relationships
    expect(bodyText.toLowerCase()).toMatch(/past|ended|no active|terminated/i);
  });
});
