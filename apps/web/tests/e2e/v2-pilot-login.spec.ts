/**
 * V2 Pilot E2E: login + role-appropriate dashboard smoke
 *
 * Covers V2_PILOT_E2E_RUNBOOK.md rows 3.1–3.7 and 3.8.
 * Logs in each canonical V2 pilot account and asserts the app lands on a
 * role-appropriate dashboard path. Captures a screenshot per role for evidence.
 */
import { test, expect } from '@playwright/test';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';

const V2_LOGIN_CASES = [
  { actor: 'platform.owner@forgecircle.test', role: 'super_admin', expectedPath: '/super-admin-dashboard', label: 'Platform owner' },
  { actor: 'acme.owner@forgecircle.test',   role: 'admin',       expectedPath: '/admin-dashboard',       label: 'Tenant-a owner' },
  { actor: 'acme.admin@forgecircle.test',   role: 'admin',       expectedPath: '/admin-dashboard',       label: 'Tenant-a admin' },
  { actor: 'acme.placement@forgecircle.test', role: 'placement_officer', expectedPath: '/placement-dashboard', label: 'Tenant-a placement' },
  { actor: 'acme.alumni@forgecircle.test',  role: 'alumni',      expectedPath: '/alumni-dashboard',      label: 'Tenant-a alumni' },
  { actor: 'acme.student@forgecircle.test', role: 'student',     expectedPath: '/student-dashboard',     label: 'Tenant-a student' },
];

test.describe('V2 pilot login smoke', () => {
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  for (const { actor, expectedPath, label } of V2_LOGIN_CASES) {
    test(`${label} (${actor}) lands on ${expectedPath}`, async ({ page }) => {
      await page.goto(`${BASE_URL}/login?test-mode=1`);
      await page.waitForLoadState('networkidle');

      await page.locator('input[type="email"]').first().fill(actor);
      await page.locator('input[type="password"]').first().fill(PASSWORD);
      await page.locator('button[type="submit"]').first().click();

      await page.waitForURL(
        (url: URL) => !url.pathname.includes('/login'),
        { timeout: 20000 }
      );

      await expect(page).toHaveURL(expectedPath, { timeout: 20000 });

      const screenshotPath = `test-results/v2-pilot-login-${actor.split('@')[0]}.png`;
      await page.screenshot({ path: screenshotPath, fullPage: true });
    });
  }
});
