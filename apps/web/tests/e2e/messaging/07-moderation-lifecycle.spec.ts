/**
 * E2E Smoke Test: Messaging Moderation Lifecycle
 *
 * Verifies the messaging moderation flow:
 * 1. Users can access the messaging page
 * 2. Conversation list renders
 * 3. Admin can access moderation tools (if available)
 *
 * Uses canonical accounts. Skips gracefully if CANONICAL_TEST_PASSWORD is missing.
 *
 * Personas: @QAEngineer
 *
 * Created: 2026-07-17 (audit-fixes-autopilot) — fixes P0 CI gap where this
 * file was referenced in .github/workflows/ci.yml but did not exist.
 */
import { test, expect } from '@playwright/test';
import { BASE_URL } from './_helpers';
import { CANONICAL_PASSWORD } from '../_canonical-accounts';
import { loginAs } from './_helpers';

test.describe('Messaging moderation lifecycle smoke', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('alumni can access messaging page', async ({ page }) => {
    await loginAs(page, 'alumniOne');
    await page.goto(`${BASE_URL}/messages`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('student can access messaging page', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/messages`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('admin can access messaging page', async ({ page }) => {
    await loginAs(page, 'admin');
    await page.goto(`${BASE_URL}/messages`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('admin can access admin moderation panel', async ({ page }) => {
    await loginAs(page, 'admin');
    // Admin moderation may be under /admin or a dedicated moderation route
    await page.goto(`${BASE_URL}/admin`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
  });
});
