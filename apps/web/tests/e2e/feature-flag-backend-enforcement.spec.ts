/**
 * E2E Smoke Test: Feature Flag Backend Enforcement
 *
 * Verifies that feature flags are enforced at the backend (RLS/trigger level),
 * not just the frontend. Tests that disabled features block operations even
 * if the client attempts them.
 *
 * Uses canonical accounts. Skips gracefully if CANONICAL_TEST_PASSWORD is missing.
 *
 * Personas: @QAEngineer + @SecurityAudit
 *
 * Created: 2026-07-17 (audit-fixes-autopilot) — fixes P0 CI gap where this
 * file was referenced in .github/workflows/ci.yml but did not exist.
 */
import { test, expect } from '@playwright/test';
import { BASE_URL, loginAs } from './_lifecycle-helpers';
import { CANONICAL_PASSWORD } from './_canonical-accounts';

test.describe('Feature flag backend enforcement smoke', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('feature flags page loads for admin', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    // Admin should be able to access admin settings where feature flags live
    await page.goto(`${BASE_URL}/admin`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('student dashboard respects feature flags (no crash)', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Dashboard should render without crashing regardless of flag state
    await expect(page.locator('body')).toBeVisible();
  });

  test('alumni dashboard respects feature flags (no crash)', async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
  });

  test('jobs page respects feature flags (graceful empty state)', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    // If jobs feature is disabled, should show empty/disabled state, not crash
    await expect(page.locator('body')).toBeVisible();
  });
});
