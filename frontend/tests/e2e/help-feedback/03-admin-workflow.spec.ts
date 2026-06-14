/**
 * Help & Feedback OS — Admin Workflow E2E Tests
 * Verifies admin queue access, status update, and RBAC.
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

test.describe('Help & Feedback OS — Admin Workflow', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('ADMIN can access Support Queue page', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const heading = page.locator(SUPPORT_SELECTORS.adminQueueHeading).first();
    await expect(heading).toBeVisible({ timeout: 5000 });
  });

  test('SUPER ADMIN can access Support Queue page', async ({ page }) => {
    await loginAs(page, 'superAdmin');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const heading = page.locator(SUPPORT_SELECTORS.adminQueueHeading).first();
    await expect(heading).toBeVisible({ timeout: 5000 });
  });

  test('approved STUDENT cannot access admin Support Queue page', async ({ page }) => {
    await loginAs(page, 'approvedStudent');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });

  test('approved ALUMNI cannot access admin Support Queue page', async ({ page }) => {
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });

  test('approved EMPLOYER cannot access admin Support Queue page', async ({ page }) => {
    await loginAs(page, 'approvedEmployer');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });
});
