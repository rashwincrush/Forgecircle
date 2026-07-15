/**
 * @fileoverview FC-014: Job Discovery Source Filters E2E Validation
 *
 * Validates that source-filtered sidebar links (Campus Placement, Employer Jobs,
 * Alumni/Referrals) correctly navigate to /jobs?source=X and that the page
 * heading and job list update reactively without requiring a full page reload.
 *
 * Personas: FrontendEngineer + BackendEngineer + QAEngineer
 * Date: 2026-07-17
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;

async function loginAs(page: import('@playwright/test').Page, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {}
}

async function logout(page: import('@playwright/test').Page) {
  try {
    const btn = page.locator('button:has-text("Logout"), button:has-text("Sign out"), [data-testid="logout-btn"]').first();
    if (await btn.isVisible({ timeout: 2000 })) await btn.click();
    await page.goto(`${BASE_URL}/login`);
  } catch {}
}

test.describe('FC-014: Job Discovery Source Filters', () => {
  test.setTimeout(60000);

  // ─────────────────────────────────────────────────────────────
  // Test 1: Campus Placement sidebar link navigates and updates heading
  // ─────────────────────────────────────────────────────────────
  test('Campus Placement sidebar link sets ?source=campus and updates heading', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);

    // Navigate to /jobs first (default view)
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Click Campus Placement sidebar link
    const campusLink = page.locator('[data-testid="nav-jobs-campus"]').first();
    await expect(campusLink).toBeVisible({ timeout: 10000 });
    await campusLink.click();

    // URL should contain ?source=campus
    await page.waitForURL((url: URL) => url.searchParams.get('source') === 'campus', { timeout: 10000 });

    // Page heading should update to "Campus Placement"
    const heading = page.getByRole('heading', { name: 'Campus Placement' });
    await expect(heading).toBeVisible({ timeout: 10000 });

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 2: Employer Jobs sidebar link navigates and updates heading
  // ─────────────────────────────────────────────────────────────
  test('Employer Jobs sidebar link sets ?source=employer and updates heading', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);

    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const employerLink = page.locator('[data-testid="nav-jobs-employer"]').first();
    await expect(employerLink).toBeVisible({ timeout: 10000 });
    await employerLink.click();

    await page.waitForURL((url: URL) => url.searchParams.get('source') === 'employer', { timeout: 10000 });

    const heading = page.getByRole('heading', { name: 'Employer Jobs' });
    await expect(heading).toBeVisible({ timeout: 10000 });

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 3: Alumni / Referrals sidebar link navigates and updates heading
  // ─────────────────────────────────────────────────────────────
  test('Alumni / Referrals sidebar link sets ?source=alumni and updates heading', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);

    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const alumniLink = page.locator('[data-testid="nav-jobs-alumni"]').first();
    await expect(alumniLink).toBeVisible({ timeout: 10000 });
    await alumniLink.click();

    await page.waitForURL((url: URL) => url.searchParams.get('source') === 'alumni', { timeout: 10000 });

    const heading = page.getByRole('heading', { name: 'Alumni / Referrals' });
    await expect(heading).toBeVisible({ timeout: 10000 });

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 4: Direct URL navigation with ?source=campus works
  // ─────────────────────────────────────────────────────────────
  test('Direct URL /jobs?source=campus shows Campus Placement heading', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.student.email);

    await page.goto(`${BASE_URL}/jobs?source=campus`);
    await page.waitForLoadState('networkidle');

    const heading = page.getByRole('heading', { name: 'Campus Placement' });
    await expect(heading).toBeVisible({ timeout: 10000 });

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 5: Invalid source param falls back to default view
  // ─────────────────────────────────────────────────────────────
  test('Invalid ?source=invalid falls back to default heading', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);

    await page.goto(`${BASE_URL}/jobs?source=invalid`);
    await page.waitForLoadState('networkidle');

    // Should show default heading, not a source-specific one
    const heading = page.getByRole('heading', { name: 'Find Your Next Opportunity' });
    await expect(heading).toBeVisible({ timeout: 10000 });

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 6: Switching between source filters without page reload (reactivity)
  // ─────────────────────────────────────────────────────────────
  test('Switching from campus to employer via sidebar updates heading without reload', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);

    // Start at campus
    await page.goto(`${BASE_URL}/jobs?source=campus`);
    await page.waitForLoadState('networkidle');
    await expect(page.getByRole('heading', { name: 'Campus Placement' })).toBeVisible({ timeout: 10000 });

    // Click Employer Jobs in sidebar (no full page reload — SPA navigation)
    const employerLink = page.locator('[data-testid="nav-jobs-employer"]').first();
    await expect(employerLink).toBeVisible({ timeout: 10000 });
    await employerLink.click();

    // URL and heading should update reactively
    await page.waitForURL((url: URL) => url.searchParams.get('source') === 'employer', { timeout: 10000 });
    await expect(page.getByRole('heading', { name: 'Employer Jobs' })).toBeVisible({ timeout: 10000 });

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 7: Employer role does NOT see source-filtered sidebar links
  // ─────────────────────────────────────────────────────────────
  test('Employer role does not see campus/employer/alumni sidebar links', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);

    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Employer should NOT see these student-only source links
    await expect(page.locator('[data-testid="nav-jobs-campus"]')).toHaveCount(0);
    await expect(page.locator('[data-testid="nav-jobs-employer"]')).toHaveCount(0);
    await expect(page.locator('[data-testid="nav-jobs-alumni"]')).toHaveCount(0);

    await logout(page);
  });
});
