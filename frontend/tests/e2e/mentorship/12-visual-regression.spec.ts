// frontend/tests/e2e/mentorship/12-visual-regression.spec.ts
// Visual regression tests for critical mentorship screens.
// Run with: npx playwright test tests/e2e/mentorship/12-visual-regression.spec.ts --update-snapshots

import { test, expect } from '@playwright/test';
import { loginAs, logout, goToMentorshipTab } from './_helpers';

test.describe('mentorship visual regression', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.skip('mentorship hub — default tab (student mentee)', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await goToMentorshipTab(page, 'find');
    await expect(page.locator('body')).toContainText('Find Mentors');
    await expect(page).toHaveScreenshot('mentorship-hub-default.png', {
      fullPage: false,
      maxDiffPixels: 100,
    });
  });

  test.skip('mentorship hub — requests tab (student mentee)', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await goToMentorshipTab(page, 'requests');
    await expect(page.locator('body')).toContainText('Requests');
    await expect(page).toHaveScreenshot('mentorship-requests-tab.png', {
      fullPage: false,
      maxDiffPixels: 100,
    });
  });

  test.skip('mentorship hub — settings tab (dual role)', async ({ page }) => {
    await loginAs(page, 'dual');
    await goToMentorshipTab(page, 'settings');
    await expect(page.locator('body')).toContainText('Settings');
    await expect(page).toHaveScreenshot('mentorship-settings-tab.png', {
      fullPage: false,
      maxDiffPixels: 100,
    });
  });

  test.skip('admin mentor approvals', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('/admin/mentor-approvals');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('h1:has-text("Mentor Approvals")')).toBeVisible();
    await expect(page).toHaveScreenshot('admin-mentor-approvals.png', {
      fullPage: false,
      maxDiffPixels: 100,
    });
  });
});
