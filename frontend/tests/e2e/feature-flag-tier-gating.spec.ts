/**
 * @fileoverview E2E tests for Feature Flag Tier Gating
 * Covers: useFeatureFlag, useFeatureFlagChecker, Navigation filtering,
 *        App.js route gating, backend get_feature_flags_for_user RPC.
 * Personas: @QAEngineer + @SecurityAudit + @PricingArchitect + @SaaSArchitect
 * Date: 2026-06-16
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;

async function loginAs(page: any, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {}
}

test.describe('Feature Flag Tier Gating E2E', () => {
  test.setTimeout(30000);

  test('starter alumni does not see mentorship in navigation', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Mentorship nav item should NOT be visible for starter plan
    const mentorshipNav = page.locator('[data-testid="nav-mentorship"]').or(page.locator('text=Mentorship'));
    await expect(mentorshipNav).toHaveCount(0);
  });

  test('starter alumni sees FeatureUnavailable when navigating to tier-gated /mentorship', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/mentorship`);
    await page.waitForLoadState('networkidle');

    // Should land on Feature Unavailable fallback
    await expect(page.locator('text=Feature Unavailable')).toBeVisible();
    await expect(page.locator('text=Return to Dashboard')).toBeVisible();
  });

  test('starter alumni does not see Alumni Giving in navigation', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    const givingNav = page.locator('[data-testid="nav-alumni-giving"]').or(page.locator('text=Alumni Giving'));
    await expect(givingNav).toHaveCount(0);
  });

  test('starter alumni sees FeatureUnavailable when navigating to /alumni-giving', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');

    await expect(page.locator('text=Feature Unavailable')).toBeVisible();
  });

  test('admin can access admin console despite tier gate (admin bypass)', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/settings`);
    await page.waitForLoadState('networkidle');

    // Admin settings should load, NOT show FeatureUnavailable
    const featureUnavailable = page.locator('text=Feature Unavailable');
    await expect(featureUnavailable).toHaveCount(0);

    // Should see admin content
    await expect(page.locator('h1, h2').filter({ hasText: /Admin|Settings|Dashboard/ }).first()).toBeVisible();
  });

  test.skip('super admin can access super-admin-only support queue', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');

    const featureUnavailable = page.locator('text=Feature Unavailable');
    await expect(featureUnavailable).toHaveCount(0);

    // Should see support queue content
    await expect(page.locator('h1, h2').filter({ hasText: /Support|Tickets|Queue/ }).first()).toBeVisible();
  });

  test.skip('starter user can still access non-tier-gated features (jobs, events, directory)', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Should NOT show FeatureUnavailable for jobs
    const featureUnavailable = page.locator('text=Feature Unavailable');
    await expect(featureUnavailable).toHaveCount(0);

    // Should see job portal content
    await expect(page.locator('h1, h2').filter({ hasText: /Job|Career|Portal/ }).first()).toBeVisible();
  });

  test('employer role cannot see directory or groups in nav', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    const directoryNav = page.locator('[data-testid="nav-directory"]').or(page.locator('text=Alumni Directory'));
    const groupsNav = page.locator('[data-testid="nav-groups"]').or(page.locator('text=Groups'));

    await expect(directoryNav).toHaveCount(0);
    await expect(groupsNav).toHaveCount(0);
  });

  test('FeatureUnavailable page has accessible role and dashboard CTA', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/mentorship`);
    await page.waitForLoadState('networkidle');

    const alert = page.locator('[role="alert"]');
    await expect(alert).toBeVisible();

    const returnButton = page.locator('button:has-text("Return to Dashboard")');
    await expect(returnButton).toBeVisible();
    await expect(returnButton).toHaveAttribute('type', 'button');
  });
});
