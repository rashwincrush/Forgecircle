/**
 * Help & Feedback OS — Bugs & Issues Workflow E2E Tests
 * Verifies super_admin bugs tracker access, admin blocking, and RBAC.
 *
 * Run: npx playwright test tests/e2e/help-feedback/03-admin-workflow.spec.ts --headed
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  bodyContains,
  SUPPORT_SELECTORS,
} from './_helpers';

test.describe('Help & Feedback OS — Bugs & Issues Workflow', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('ADMIN is blocked from Bugs & Issues tracker', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });

  test('SUPER ADMIN can access Bugs & Issues tracker', async ({ page }) => {
    await loginAs(page, 'superAdmin');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const heading = page.locator(SUPPORT_SELECTORS.adminQueueHeading).first();
    await expect(heading).toBeVisible({ timeout: 5000 });
  });

  test.skip('approved STUDENT cannot access Bugs & Issues tracker', async ({ page }) => {
    await loginAs(page, 'approvedStudent');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });

  test.skip('approved ALUMNI cannot access Bugs & Issues tracker', async ({ page }) => {
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });

  test.skip('approved EMPLOYER cannot access Bugs & Issues tracker', async ({ page }) => {
    await loginAs(page, 'approvedEmployer');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });
});
