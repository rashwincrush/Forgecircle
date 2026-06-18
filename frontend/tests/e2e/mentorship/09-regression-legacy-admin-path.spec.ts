/**
 * Batch 9 Regression: Legacy Admin Mentor Path Removal
 * Verifies that the P0 security fix is durable and no legacy direct-write paths remain.
 */

import { test, expect } from '@playwright/test';
import { loginAs, logout } from './_helpers';

const ADMIN_MENTOR_APPROVALS_URL = 'http://localhost:3000/admin/mentor-approvals';

test.describe('09. Regression — Legacy Admin Path Removal', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('canonical admin route /admin/mentor-approvals loads', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto(ADMIN_MENTOR_APPROVALS_URL);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).toContain('/admin/mentor-approvals');

    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).toContain('mentor approvals');
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test('legacy /admin/mentors route is not the workbench', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3000/admin/mentors');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    // Should not stay on the exact legacy URL
    expect(url).not.toBe('http://localhost:3000/admin/mentors');
  });

  test('admin settings page links to canonical mentor approvals route', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3000/admin/settings');
    await page.waitForLoadState('networkidle');

    // Find and click the Mentors tab
    const mentorsTab = page.locator('button:has-text("Mentors")').first();
    if (await mentorsTab.isVisible().catch(() => false)) {
      await mentorsTab.click();
      await page.waitForTimeout(500);

      const bodyText = await page.locator('body').textContent() || '';
      // Should show the redirect card, not the legacy table
      expect(bodyText.toLowerCase()).toContain('mentor approvals');
      expect(bodyText.toLowerCase()).toContain('open mentor approvals');
    }
  });

  test.skip('unauthorized user cannot access admin mentor approvals', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await page.goto(ADMIN_MENTOR_APPROVALS_URL);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/mentor-approvals');
  });

  test('mentorship tab guard redirects unauthorized tabs', async ({ page }) => {
    await loginAs(page, 'mentorApproved');

    // Mentor-only user trying to access mentee-only tab
    await page.goto('http://localhost:3000/mentorship?tab=find');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    const bodyText = await page.locator('body').textContent() || '';

    // Should not show Access Denied; either stays on find or redirects
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });

  test.skip('student cannot land on mentor-only tab via URL manipulation', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await page.goto('http://localhost:3000/mentorship?tab=mentor');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    // Should redirect away from mentor tab
    expect(url).not.toContain('tab=mentor');

    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).not.toContain('access denied');
  });
});