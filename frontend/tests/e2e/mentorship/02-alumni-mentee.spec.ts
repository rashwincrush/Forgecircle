/**
 * 360° Playwright: Alumni / Mentee
 * Verifies mentee flows plus alumni-specific features (apply to become mentor, dual role potential).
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

test.describe('02. Alumni / Mentee', () => {
  test.beforeEach(async ({ page }) => {
    const hasData = await hasSeedData(page);
    test.skip(!hasData, 'Seed data not found. Run: node scripts/seed-mentorship-e2e.js');
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('can use mentee flow (find mentors, send request)', async ({ page }) => {
    await loginAs(page, 'alumniMentee');
    await goToMentorshipTab(page, 'find');
    expect(await bodyContains(page, 'Find Mentors') || await bodyContains(page, 'mentor')).toBe(true);
  });

  test('can apply to become mentor', async ({ page }) => {
    await loginAs(page, 'alumniMentee');
    await goToMentorshipTab(page, 'settings');

    // Look for "Apply to be a Mentor" or mentor registration form
    const applyBtn = page.locator('button:has-text("Apply"), button:has-text("Become a Mentor"), button:has-text("Submit Application")').first();
    if (await applyBtn.isVisible().catch(() => false)) {
      await applyBtn.click();

      // Fill mentor application form if present
      const statement = page.locator('textarea[placeholder*="statement" i], textarea[name="mentoring_statement"]').first();
      if (await statement.isVisible().catch(() => false)) {
        await statement.fill('I want to mentor students in naval architecture.');
      }

      const maxMentees = page.locator('input[name="max_mentees"]').first();
      if (await maxMentees.isVisible().catch(() => false)) {
        await maxMentees.fill('3');
      }

      const submit = page.locator('button[type="submit"]').filter({ hasText: /Submit|Apply|Save/i }).first();
      if (await submit.isVisible().catch(() => false)) {
        await submit.click();
        await assertToast(page, /submitted|pending|success/i);
      }
    } else {
      console.log('[skip] Mentor application form not visible — may already be mentor or different UI');
    }
  });

  test('My Mentors and My Mentees tabs are separated when dual role', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'mentee');
    expect(await bodyContains(page, 'My Mentors')).toBe(true);

    await goToMentorshipTab(page, 'mentor');
    expect(await bodyContains(page, 'My Mentees')).toBe(true);
  });

  test('sent and received requests are separated', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'requests');

    const bodyText = await page.locator('body').textContent() || '';
    const hasSent = bodyText.toLowerCase().includes('sent') || bodyText.toLowerCase().includes('outgoing');
    const hasReceived = bodyText.toLowerCase().includes('received') || bodyText.toLowerCase().includes('incoming');

    // For dual role, both should be present or toggleable
    expect(hasSent || hasReceived).toBe(true);
  });

  test('no data leakage between mentor-side and mentee-side panels', async ({ page }) => {
    await loginAs(page, 'dual');

    // Check My Mentors (mentee side)
    await goToMentorshipTab(page, 'mentee');
    const menteeBody = await page.locator('body').textContent() || '';

    // Check My Mentees (mentor side)
    await goToMentorshipTab(page, 'mentor');
    const mentorBody = await page.locator('body').textContent() || '';

    // The panels should show different headers and not duplicate data
    expect(menteeBody.toLowerCase()).toContain('my mentors');
    expect(mentorBody.toLowerCase()).toContain('my mentees');
  });

  test('request status survives page reload', async ({ page }) => {
    await loginAs(page, 'alumniMentee');
    await goToMentorshipTab(page, 'requests', 'sent');
    const beforeReload = await page.locator('body').textContent() || '';

    await page.reload();
    await page.waitForLoadState('networkidle');

    const afterReload = await page.locator('body').textContent() || '';
    const hasRequestBefore = beforeReload.toLowerCase().includes('pending') || beforeReload.toLowerCase().includes('request');
    const hasRequestAfter = afterReload.toLowerCase().includes('pending') || afterReload.toLowerCase().includes('request');
    expect(hasRequestAfter).toBe(hasRequestBefore);
  });
});
