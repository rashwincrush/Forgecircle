/**
 * Help & Feedback OS — Role Visibility E2E Tests
 * Verifies SupportWidget / Bugs & Issues visibility for different roles when flag is ON.
 *
 * PREREQUISITES:
 * 1. Frontend dev server running on http://localhost:3000
 * 2. Remote Supabase project with support_assistant_enabled = true
 * 3. Seed test accounts exist (see _helpers.ts)
 *
 * Run: npx playwright test tests/e2e/help-feedback/01-role-visibility.spec.ts --headed
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  bodyContains,
  openSupportWidget,
  SUPPORT_SELECTORS,
} from './_helpers';

test.describe('Help & Feedback OS — Role Visibility', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  // ── Approved users should see SupportWidget ───────────────────────────────

  test('approved STUDENT sees SupportWidget launcher', async ({ page }) => {
    await loginAs(page, 'approvedStudent');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).toBeVisible({ timeout: 5000 });
  });

  test('approved ALUMNI sees SupportWidget launcher', async ({ page }) => {
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).toBeVisible({ timeout: 5000 });
  });

  test('approved EMPLOYER sees SupportWidget launcher', async ({ page }) => {
    await loginAs(page, 'approvedEmployer');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).toBeVisible({ timeout: 5000 });
  });

  // ── Super Admin should see Bugs & Issues nav ────────────────────────────

  test('SUPER ADMIN sees Bugs & Issues nav link', async ({ page }) => {
    await loginAs(page, 'superAdmin');
    await page.waitForLoadState('networkidle');

    const navLink = page.locator(SUPPORT_SELECTORS.supportQueueNav).first();
    await expect(navLink).toBeVisible({ timeout: 5000 });
  });

  // ── Admin and normal approved users should NOT see Bugs & Issues nav ──────

  test('ADMIN does NOT see Bugs & Issues nav link', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.waitForLoadState('networkidle');

    const navLink = page.locator(SUPPORT_SELECTORS.supportQueueNav).first();
    await expect(navLink).not.toBeVisible({ timeout: 3000 });
  });

  test('approved STUDENT does NOT see Bugs & Issues nav link', async ({ page }) => {
    await loginAs(page, 'approvedStudent');
    await page.waitForLoadState('networkidle');

    const navLink = page.locator(SUPPORT_SELECTORS.supportQueueNav).first();
    await expect(navLink).not.toBeVisible({ timeout: 3000 });
  });

  test('approved ALUMNI does NOT see Bugs & Issues nav link', async ({ page }) => {
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    const navLink = page.locator(SUPPORT_SELECTORS.supportQueueNav).first();
    await expect(navLink).not.toBeVisible({ timeout: 3000 });
  });

  test('approved EMPLOYER does NOT see Bugs & Issues nav link', async ({ page }) => {
    await loginAs(page, 'approvedEmployer');
    await page.waitForLoadState('networkidle');

    const navLink = page.locator(SUPPORT_SELECTORS.supportQueueNav).first();
    await expect(navLink).not.toBeVisible({ timeout: 3000 });
  });

  // ── Unapproved / rejected users should NOT see SupportWidget ─────────────

  test.skip('PENDING user does NOT see SupportWidget', async ({ page }) => {
    await loginAs(page, 'pendingAlumni');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).not.toBeVisible({ timeout: 3000 });
  });

  test.skip('REJECTED user does NOT see SupportWidget', async ({ page }) => {
    await loginAs(page, 'rejectedAlumni');
    await page.waitForLoadState('networkidle');

    const launcher = page.locator(SUPPORT_SELECTORS.supportLauncher);
    await expect(launcher).not.toBeVisible({ timeout: 3000 });
  });
});
