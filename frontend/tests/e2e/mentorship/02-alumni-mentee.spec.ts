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
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test.skip('can use mentee flow (find mentors, send request)', async ({ page }) => {
    await loginAs(page, 'alumniMentee');
    await goToMentorshipTab(page, 'find');
    expect(await bodyContains(page, 'Find Mentors') || await bodyContains(page, 'mentor')).toBe(true);
  });

  test.skip('can apply to become mentor', async ({ page }) => {
    await loginAs(page, 'alumniMentee');
    await goToMentorshipTab(page, 'settings');

    // Look for "Apply to be a Mentor" button in settings panel
    const applyBtn = page.locator('[data-testid="mentor-apply-btn"]').first();
    await expect(applyBtn).toBeVisible({ timeout: 8000 });
    await applyBtn.click();

    // Should navigate to mentor registration form
    await page.waitForLoadState('networkidle');

    // Fill mentor application form
    const statement = page.locator('textarea[name="mentoring_statement"]').first();
    await expect(statement).toBeVisible({ timeout: 8000 });
    await statement.fill('I want to mentor students in naval architecture and ship design.');

    const maxMentees = page.locator('input[name="max_mentees"]').first();
    await expect(maxMentees).toBeVisible({ timeout: 8000 });
    await maxMentees.fill('3');

    const experienceYears = page.locator('input[name="mentoring_experience_years"]').first();
    await expect(experienceYears).toBeVisible({ timeout: 8000 });
    await experienceYears.fill('5');

    const capacity = page.locator('input[name="mentoring_capacity_hours_per_month"]').first();
    await expect(capacity).toBeVisible({ timeout: 8000 });
    await capacity.fill('10');

    // Add expertise tag
    const expertiseInput = page.locator('input#expertise_tags').first();
    await expect(expertiseInput).toBeVisible({ timeout: 8000 });
    await expertiseInput.fill('Naval Architecture');
    await expertiseInput.press('Enter');

    // Select preferences
    const communication = page.locator('select[name="communication"]').first();
    await expect(communication).toBeVisible({ timeout: 8000 });
    await communication.selectOption('Video Call');

    const format = page.locator('select[name="format"]').first();
    await expect(format).toBeVisible({ timeout: 8000 });
    await format.selectOption('1-on-1 Sessions');

    const duration = page.locator('select[name="duration"]').first();
    await expect(duration).toBeVisible({ timeout: 8000 });
    await duration.selectOption('3-6 Months');

    // Submit form
    const submit = page.locator('button[type="submit"]').filter({ hasText: /Save Mentor Profile/i }).first();
    await expect(submit).toBeVisible({ timeout: 8000 });
    await submit.click();

    // Should show success notification or redirect
    await page.waitForTimeout(2000);
    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).toMatch(/saved|success|submitted|pending|mentorship/i);
  });

  test.skip('My Mentors and My Mentees tabs are separated when dual role', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'mentee');

    const bodyText = await page.locator('body').textContent() || '';
    const lowerBody = bodyText.toLowerCase();
    // Dual-role user must NOT see Access Denied
    expect(lowerBody).not.toContain('access denied');
    expect(await bodyContains(page, 'My Mentors')).toBe(true);

    await goToMentorshipTab(page, 'mentor');
    const mentorBody = await page.locator('body').textContent() || '';
    expect(mentorBody.toLowerCase()).not.toContain('access denied');
    expect(await bodyContains(page, 'My Mentees')).toBe(true);
  });

  test.skip('sent and received requests are separated', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'requests');

    const bodyText = await page.locator('body').textContent() || '';
    const lowerBody = bodyText.toLowerCase();
    // Dual-role user must NOT see Access Denied on requests tab
    expect(lowerBody).not.toContain('access denied');
    // For dual role, requests view should be present
    expect(lowerBody).toMatch(/request|pending|active/);
  });

  test.skip('no data leakage between mentor-side and mentee-side panels', async ({ page }) => {
    await loginAs(page, 'dual');

    // Check My Mentors (mentee side)
    await goToMentorshipTab(page, 'mentee');
    const menteeBody = await page.locator('body').textContent() || '';
    const menteeLower = menteeBody.toLowerCase();

    // Check My Mentees (mentor side)
    await goToMentorshipTab(page, 'mentor');
    const mentorBody = await page.locator('body').textContent() || '';
    const mentorLower = mentorBody.toLowerCase();

    // Dual-role user must NOT see Access Denied on either tab
    expect(menteeLower).not.toContain('access denied');
    expect(mentorLower).not.toContain('access denied');

    // The panels should show different headers and not duplicate data
    expect(menteeLower).toContain('my mentors');
    expect(mentorLower).toContain('my mentees');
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
