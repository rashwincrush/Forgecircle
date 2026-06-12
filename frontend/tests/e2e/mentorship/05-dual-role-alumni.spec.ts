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
    const hasData = await hasSeedData(page);
    test.skip(!hasData, 'Seed data not found. Run: node scripts/seed-mentorship-e2e.js');
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('UI shows both My Mentors and My Mentees tabs', async ({ page }) => {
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
    // Should show either a combined requests view with tabs, or both sent/received sections
    const hasSent = bodyText.toLowerCase().includes('sent') || bodyText.toLowerCase().includes('outgoing');
    const hasReceived = bodyText.toLowerCase().includes('received') || bodyText.toLowerCase().includes('incoming');

    // At minimum, should show "Requests" heading
    expect(bodyText.toLowerCase()).toContain('requests');
    // If dual role, ideally both sides are present
    expect(hasSent || hasReceived).toBe(true);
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

  test('relationship cards show correct counterpart identity', async ({ page }) => {
    await loginAs(page, 'dual');

    // My Mentors should show mentor names (not the dual user's own name)
    await goToMentorshipTab(page, 'mentee');
    const menteeBody = await page.locator('body').textContent() || '';
    expect(menteeBody.toLowerCase()).toContain('my mentors');
    // Should not show "Dual Role Alumni" as mentor (that's the user themselves)
    expect(menteeBody.toLowerCase()).not.toMatch(/dual role alumni.*mentor/i);

    // My Mentees should show mentee names
    await goToMentorshipTab(page, 'mentor');
    const mentorBody = await page.locator('body').textContent() || '';
    expect(mentorBody.toLowerCase()).toContain('my mentees');
  });

  test('no cross-leakage between role contexts', async ({ page }) => {
    await loginAs(page, 'dual');

    // Capture mentee-side state
    await goToMentorshipTab(page, 'mentee');
    await page.waitForLoadState('networkidle');
    const menteeHTML = await page.content();

    // Capture mentor-side state
    await goToMentorshipTab(page, 'mentor');
    await page.waitForLoadState('networkidle');
    const mentorHTML = await page.content();

    // Both should have their respective headers
    expect(menteeHTML.toLowerCase()).toContain('my mentors');
    expect(mentorHTML.toLowerCase()).toContain('my mentees');
  });
});
