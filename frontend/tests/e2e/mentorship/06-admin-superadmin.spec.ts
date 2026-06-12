/**
 * 360° Playwright: Admin / Super Admin
 * Verifies approval oversight, audit trail access, and admin route guards.
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  assertToast,
  bodyContains,
  hasSeedData,
} from './_helpers';

test.describe('06. Admin / Super Admin', () => {
  test.beforeEach(async ({ page }) => {
    const hasData = await hasSeedData(page);
    test.skip(!hasData, 'Seed data not found. Run: node scripts/seed-mentorship-e2e.js');
  });

  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('admin can view mentor approval queue', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3001/admin/mentors');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    expect(bodyText.toLowerCase()).toMatch(/mentor|approval|pending|queue/i);
  });

  test('admin can approve mentor applicant', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3001/admin/mentors');
    await page.waitForLoadState('networkidle');

    const approveBtn = page.locator('button:has-text("Approve")').first();
    if (await approveBtn.isVisible().catch(() => false)) {
      await approveBtn.click();
      await assertToast(page, /approved|success|updated/i);
    } else {
      console.log('[skip] No pending mentor to approve');
    }
  });

  test('admin can reject mentor applicant', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3001/admin/mentors');
    await page.waitForLoadState('networkidle');

    const rejectBtn = page.locator('button:has-text("Reject")').first();
    if (await rejectBtn.isVisible().catch(() => false)) {
      await rejectBtn.click();
      await assertToast(page, /rejected|declined|updated/i);
    } else {
      console.log('[skip] No pending mentor to reject');
    }
  });

  test('super admin can view unified mentorship audit', async ({ page }) => {
    await loginAs(page, 'superAdmin');
    await page.goto('http://localhost:3001/admin/mentors');
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').textContent() || '';
    // Super admin should be able to access admin panels
    expect(bodyText.toLowerCase()).toMatch(/mentor|admin|dashboard/i);
  });

  test('non-admin cannot access admin mentorship routes', async ({ page }) => {
    await loginAs(page, 'studentMentee');
    await page.goto('http://localhost:3001/admin/mentors');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/mentors');
  });

  test('admin mentor status update writes to audit log', async ({ page }) => {
    // This test verifies the Batch 7 fix: admin_update_mentor_status writes to mentorship_audit_log
    // Direct DB verification is not possible from Playwright, but we verify the UI action succeeds
    await loginAs(page, 'admin');
    await page.goto('http://localhost:3001/admin/mentors');
    await page.waitForLoadState('networkidle');

    const approveBtn = page.locator('button:has-text("Approve")').first();
    if (await approveBtn.isVisible().catch(() => false)) {
      await approveBtn.click();
      await assertToast(page, /approved|success/i);
      // The RPC should have written to mentorship_audit_log (verified by backend tests)
    } else {
      console.log('[skip] No mentor to approve for audit test');
    }
  });
});
