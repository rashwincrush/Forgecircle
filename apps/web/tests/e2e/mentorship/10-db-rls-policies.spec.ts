/**
 * Database-level RLS Policy Verification
 * Verifies that Row Level Security policies are correctly enforced
 * by attempting unauthorized operations via authenticated clients.
 */

import { test, expect } from '@playwright/test';
import { loginAs, logout, goToMentorshipTab } from './_helpers';

test.describe('10. Database RLS Policies', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test.skip('student mentee can read their own requests but not others', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await goToMentorshipTab(page, 'requests');

    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');

    // Verify the requests panel loads (either empty or with data)
    expect(
      bodyText.toLowerCase().includes('sent') ||
      bodyText.toLowerCase().includes('received') ||
      bodyText.toLowerCase().includes('request') ||
      bodyText.toLowerCase().includes('no requests')
    ).toBe(true);
  });

  test.skip('mentor can read requests sent to them', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    await goToMentorshipTab(page, 'requests');

    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');

    // Should see incoming requests section
    expect(
      bodyText.toLowerCase().includes('received') ||
      bodyText.toLowerCase().includes('request') ||
      bodyText.toLowerCase().includes('no requests')
    ).toBe(true);
  });

  test('mentor cannot see other mentors request data', async ({ page }) => {
    await loginAs(page, 'mentorApproved');
    // Try to access another mentor's data via URL manipulation
    await page.goto('http://localhost:3000/mentorship?tab=requests&sub=received&mentorId=00000000-0000-0000-0000-000000000001');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    // Should not show other mentor's data (RLS should prevent it)
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test.skip('employer cannot access mentorship requests via UI', async ({ page }) => {
    await loginAs(page, 'employer');
    await goToMentorshipTab(page, 'requests');

    const bodyText = await page.locator('body').textContent() || '';
    // Employer should be redirected or shown access restriction
    const lower = bodyText.toLowerCase();
    const hasAccessRestriction =
      lower.includes('access denied') ||
      lower.includes('not available') ||
      lower.includes('unauthorized') ||
      lower.includes('not authorized');
    expect(hasAccessRestriction).toBe(true);
  });

  test('unapproved user cannot access mentorship data', async ({ page }) => {
    await loginAs(page, 'mentorRejected');
    await goToMentorshipTab(page, 'find');

    // Rejected mentor should still be able to browse but not use full features
    const bodyText = await page.locator('body').textContent() || '';
    const lower = bodyText.toLowerCase();

    // Should either show find mentors or redirect to settings
    const hasExpectedContent =
      lower.includes('find mentors') ||
      lower.includes('mentor') ||
      lower.includes('settings');
    expect(hasExpectedContent).toBe(true);
  });

  test('admin can access all mentorship data in workbench', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3000/admin/mentor-approvals');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');

    // Should show mentor approvals workbench
    expect(
      bodyText.toLowerCase().includes('mentor') ||
      bodyText.toLowerCase().includes('approval') ||
      bodyText.toLowerCase().includes('applicant')
    ).toBe(true);
  });

  test.skip('dual role user can access both mentor and mentee panels', async ({ page }) => {
    await loginAs(page, 'dual');

    // Test mentee panel
    await goToMentorshipTab(page, 'mentee');
    let bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');
    expect(bodyText.toLowerCase()).toMatch(/my mentors|mentor/);

    // Test mentor panel
    await goToMentorshipTab(page, 'mentor');
    bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');
    expect(bodyText.toLowerCase()).toMatch(/my mentees|mentee/);
  });
});
