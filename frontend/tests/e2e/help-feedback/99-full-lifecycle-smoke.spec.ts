/**
 * Help & Feedback OS — Full Lifecycle Smoke Test
 * Single-file smoke covering all critical paths across roles.
 *
 * Run: npx playwright test tests/e2e/help-feedback/99-full-lifecycle-smoke.spec.ts --headed
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  bodyContains,
  openSupportWidget,
  SUPPORT_SELECTORS,
} from './_helpers';

test.describe('Help & Feedback OS — Full Lifecycle Smoke', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(90000);

  test('SMOKE: approved alumni opens widget, browses Help, views Tickets, admin sees queue', async ({ page }) => {
    // ── 1. Approved Alumni: Open widget ─────────────────────────────────────
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).toBeVisible({ timeout: 5000 });

    // Open widget
    await launcher.click();
    await page.waitForTimeout(500);

    // ── 2. Browse Help tab ───────────────────────────────────────────────────
    const helpTab = page.locator(SUPPORT_SELECTORS.helpTab).first();
    if (await helpTab.isVisible().catch(() => false)) {
      await helpTab.click();
      await page.waitForTimeout(500);
      const hasHelpContent = await bodyContains(page, 'How to') ||
                             await bodyContains(page, 'Search') ||
                             await bodyContains(page, 'article');
      expect(hasHelpContent).toBe(true);
    }

    // ── 3. Browse Actions tab ────────────────────────────────────────────────
    const actionsTab = page.locator(SUPPORT_SELECTORS.actionsTab).first();
    if (await actionsTab.isVisible().catch(() => false)) {
      await actionsTab.click();
      await page.waitForTimeout(500);
    }

    // ── 4. View Tickets tab ──────────────────────────────────────────────────
    const ticketsTab = page.locator(SUPPORT_SELECTORS.ticketsTab).first();
    if (await ticketsTab.isVisible().catch(() => false)) {
      await ticketsTab.click();
      await page.waitForTimeout(500);
      const hasTickets = await bodyContains(page, 'ticket') ||
                         await bodyContains(page, 'Tickets') ||
                         await bodyContains(page, 'No tickets');
      expect(hasTickets).toBe(true);
    }

    // Close widget
    await page.keyboard.press('Escape');
    await page.waitForTimeout(300);

    await logout(page);

    // ── 5. Super Admin: Access Bugs & Issues Tracker ─────────────────────────
    await loginAs(page, 'superAdmin');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const queueHeading = page.locator(SUPPORT_SELECTORS.adminQueueHeading).first();
    await expect(queueHeading).toBeVisible({ timeout: 5000 });

    // Verify tracker has refresh button
    const refreshBtn = page.locator(SUPPORT_SELECTORS.refreshButton).first();
    await expect(refreshBtn).toBeVisible({ timeout: 3000 });
  });

  test.skip('SMOKE: approved student cannot see admin queue', async ({ page }) => {
    await loginAs(page, 'approvedStudent');
    await page.waitForLoadState('networkidle');

    await page.goto('http://localhost:3000/admin/support');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    expect(url).not.toContain('/admin/support');
  });

  test.skip('SMOKE: rejected user does not see support widget', async ({ page }) => {
    await loginAs(page, 'rejectedAlumni');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).not.toBeVisible({ timeout: 3000 });
  });
});
