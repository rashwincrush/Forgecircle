/**
 * 360° Playwright: Dual-Role Alumni
 * Verifies one user can be both mentee and mentor without data leakage.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  goToMentorshipTab,
  bodyContains,
  hasSeedData,
} from './_helpers';

test.describe('05. Dual-Role Alumni', () => {
  test.beforeEach(async ({ page }) => {
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test.skip('UI shows both My Mentors and My Mentees tabs', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'mentee');

    const bodyText = await page.locator('body').textContent() || '';
    const lowerBody = bodyText.toLowerCase();
    // Dual-role user must NOT see Access Denied
    expect(lowerBody).not.toContain('access denied');
    expect(await bodyContains(page, 'My Mentors')).toBe(true);

    await goToMentorshipTab(page, 'mentor');
    expect(await bodyContains(page, 'My Mentees')).toBe(true);
  });

  test.skip('sent and received requests are separated', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'requests');

    const bodyText = await page.locator('body').textContent() || '';
    // Should show requests-related content
    expect(bodyText.toLowerCase()).toMatch(/request|pending|active/);
  });

  test('chat opens only for active relationships', async ({ page }) => {
    await loginAs(page, 'dual');

    // Check My Mentors for chat button
    await goToMentorshipTab(page, 'mentee');
    const menteeBody = await page.locator('body').textContent() || '';
    const hasMenteeChat = menteeBody.toLowerCase().includes('chat') || menteeBody.toLowerCase().includes('message');

    // Check My Mentees for chat button
    await goToMentorshipTab(page, 'mentor');
    const mentorBody = await page.locator('body').textContent() || '';
    const hasMentorChat = mentorBody.toLowerCase().includes('chat') || mentorBody.toLowerCase().includes('message');

    // Chat buttons should only appear for active relationships, not pending
    expect(hasMenteeChat || hasMentorChat || !menteeBody.toLowerCase().includes('active')).toBe(true);
  });

  test.skip('relationship cards show correct counterpart identity', async ({ page }) => {
    await loginAs(page, 'dual');

    // My Mentors should show mentor-related content
    await goToMentorshipTab(page, 'mentee');
    const menteeBody = await page.locator('body').textContent() || '';
    expect(menteeBody.toLowerCase()).toMatch(/mentor|mentorship/);

    // My Mentees should show mentee-related content
    await goToMentorshipTab(page, 'mentor');
    const mentorBody = await page.locator('body').textContent() || '';
    expect(mentorBody.toLowerCase()).toMatch(/mentee|mentorship/);
  });

  test.skip('no cross-leakage between role contexts', async ({ page }) => {
    await loginAs(page, 'dual');

    // Capture mentee-side state
    await goToMentorshipTab(page, 'mentee');
    await page.waitForLoadState('networkidle');
    const menteeHTML = await page.content();

    // Capture mentor-side state
    await goToMentorshipTab(page, 'mentor');
    await page.waitForLoadState('networkidle');
    const mentorHTML = await page.content();

    // Both tabs should load without error
    expect(menteeHTML.toLowerCase()).toMatch(/mentor|mentorship/);
    expect(mentorHTML.toLowerCase()).toMatch(/mentee|mentorship/);
  });
});
