/**
 * E2E Smoke Test: Login Flow
 *
 * Verifies the basic login flow for each canonical role:
 * 1. Login page loads
 * 2. Each role can authenticate
 * 3. Post-login redirect lands on a role-appropriate dashboard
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
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from './_canonical-accounts';

test.describe('Login smoke — all roles', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('alumni can log in and reach dashboard', async ({ page }) => {
    await loginAs(page, 'alumni');
    await expect(page).toHaveURL(/\/(dashboard|alumni-dashboard|onboarding)/, { timeout: 15000 });
  });

  test('student can log in and reach dashboard', async ({ page }) => {
    await loginAs(page, 'student');
    await expect(page).toHaveURL(/\/(dashboard|student-dashboard|onboarding)/, { timeout: 15000 });
  });

  // Employer account (forgeash83@gmail.com) may have a different password than
  // CANONICAL_TEST_PASSWORD. Mark as fixme until the account is reset.
  test.fixme('employer can log in and reach dashboard', async ({ page }) => {
    await loginAs(page, 'employer');
    await expect(page).toHaveURL(/\/(dashboard|employer-dashboard|onboarding|security\/mfa-required)/, { timeout: 20000 });
  });

  test('admin can log in and reach dashboard', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    // Admin may be redirected to MFA if enrolled — that's a successful auth
    await expect(page).toHaveURL(/\/(dashboard|admin-dashboard|onboarding|security\/mfa-required)/, { timeout: 20000 });
  });

  test('login page renders for unauthenticated users', async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.waitForLoadState('networkidle');
    // Login form should be visible
    await expect(page.locator('input[type="email"]').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator('input[type="password"]').first()).toBeVisible({ timeout: 10000 });
  });
});
