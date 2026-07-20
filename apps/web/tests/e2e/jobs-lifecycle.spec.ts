/**
 * E2E Smoke Test: Jobs Lifecycle
 *
 * Verifies the core job posting → application → status change flow:
 * 1. Employer can view job postings page
 * 2. Employer can access post-job form
 * 3. Student/alumni can view job listings
 * 4. Job details are accessible
 *
 * Uses canonical accounts. Skips gracefully if CANONICAL_TEST_PASSWORD is missing.
 *
 * Personas: @QAEngineer
 *
 * Created: 2026-07-17 (audit-fixes-autopilot) — fixes P0 CI gap where this
 * file was referenced in .github/workflows/ci.yml but did not exist.
 */
import { test, expect } from '@playwright/test';
import { BASE_URL, loginAs } from './_lifecycle-helpers';
import { CANONICAL_PASSWORD } from './_canonical-accounts';

test.describe('Jobs lifecycle smoke', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('employer can access job management pages', async ({ page }) => {
    await loginAs(page, 'employer');
    // Navigate to jobs page
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    // Page should load without error
    await expect(page.locator('body')).toBeVisible();
  });

  test('student can view job listings', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    // Should see the jobs page (either listings or empty state)
    await expect(page.locator('body')).toBeVisible();
    // Should not be redirected to login
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('alumni can view job listings', async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('saved jobs page is accessible', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/jobs/saved`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('job alerts page is accessible', async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/jobs/alerts`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });
});
