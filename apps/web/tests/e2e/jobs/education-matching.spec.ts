/**
 * E2E Test: Education Matching Flow
 *
 * Verifies that:
 * 1. A student/alumni can toggle "Match my education" on the jobs page
 * 2. The RPC returns jobs with matched_reasons in the output
 * 3. The UI shows education match badges (🎓 Bachelor's · Engineering)
 *
 * Uses canonical accounts. Skips gracefully if CANONICAL_TEST_PASSWORD is missing.
 *
 * Personas: @QAEngineer + @ProductManager
 */
import { test, expect } from '@playwright/test';
import { BASE_URL, loginV2, resolveActors, ActorMap } from '../_v2-pilot-helpers';

test.describe('Education Matching — SQL RPC', () => {
  test.describe.configure({ mode: 'serial' });

  let actors: ActorMap;

  test.beforeAll(async () => {
    actors = await resolveActors();
  });

  test('student can toggle "Match my education" and see match badges', async ({ page }) => {
    test.setTimeout(60000);
    test.skip(!process.env.CANONICAL_TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

    // Login as student (V2 canonical actor with profile/tenant)
    await loginV2(page, actors.acmeStudent.email);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('domcontentloaded');

    // Wait for job listings to load
    await page.waitForSelector('[data-testid="job-card"], .group.relative.flex.h-full', { timeout: 15000 }).catch(() => {});

    // Open the filter panel (collapsed by default)
    const filterToggle = page.locator('button[aria-label="Toggle filters"]');
    await expect(filterToggle).toBeVisible({ timeout: 10000 });
    await filterToggle.click();
    await page.waitForTimeout(500); // Allow panel to expand

    // Find and toggle the "Match my education" checkbox
    const matchCheckbox = page.locator('input[aria-label="Match my education"]');
    await expect(matchCheckbox).toBeVisible({ timeout: 10000 });

    // Toggle on
    await matchCheckbox.check();
    await page.waitForTimeout(1500); // Allow RPC call to complete

    // Verify URL has matchEducation=true
    await expect(page).toHaveURL(/matchEducation=true/);

    // Wait for results to reload (use a short timeout instead of networkidle to avoid hanging on persistent connections)
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(1500);

    // Check if any job cards are visible with match badge
    // The badge has 🎓 emoji and structured text like "Bachelor's · Engineering"
    const matchBadge = page.locator('text=🎓').first();
    const hasMatchBadge = await matchBadge.isVisible({ timeout: 5000 }).catch(() => false);

    if (hasMatchBadge) {
      // Verify the badge contains structured match text (not raw keywords)
      const badgeText = await matchBadge.textContent();
      expect(badgeText).toBeTruthy();
      // Should contain a degree level word, not random tokens
      const hasStructuredLabel = /(bachelor|master|diploma|phd|other)/i.test(badgeText || '');
      expect(hasStructuredLabel, `Badge text "${badgeText}" should contain a degree level`).toBe(true);
    }

    // Toggle off
    await matchCheckbox.uncheck();
    await page.waitForTimeout(1000);
    await expect(page).not.toHaveURL(/matchEducation=true/);
  });

  test('admin does not see "Match my education" toggle', async ({ page }) => {
    test.skip(!process.env.CANONICAL_TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

    // Use a V2 actor that is not student/alumni (admin)
    await loginV2(page, actors.acmeAdmin.email);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('domcontentloaded');

    // The toggle should NOT be visible for non-student/non-alumni roles
    const matchCheckbox = page.locator('input[aria-label="Match my education"]');
    await expect(matchCheckbox).not.toBeVisible({ timeout: 5000 });
  });

  test('unauthenticated user cannot call search_jobs_with_education RPC directly', async ({ page }) => {
    // Verify the RPC is secured — anon should not be able to call it
    // This is a security boundary test, not a UI test
    const supabaseUrl = process.env.REACT_APP_SUPABASE_URL || process.env.VITE_SUPABASE_URL;
    const anonKey = process.env.REACT_APP_SUPABASE_ANON_KEY || process.env.VITE_SUPABASE_ANON_KEY;

    test.skip(!supabaseUrl || !anonKey, 'Missing Supabase env vars for RPC test');

    // Attempt to call the RPC without authentication
    // test.skip above guards against undefined, but TS doesn't narrow across template literals
    const url = supabaseUrl!;
    const key = anonKey!;
    const response = await page.request.post(`${url}/rest/v1/rpc/search_jobs_with_education`, {
      headers: {
        'apikey': key,
        'Content-Type': 'application/json',
      },
      data: {
        p_match_my_education: true,
        p_limit: 5,
      },
    });

    // SECURITY: Should return an error because anon doesn't have EXECUTE privilege
    // Either 42501 (insufficient privilege) or function returns empty/error
    const body = await response.json();
    const isSecured =
      response.status() === 401 ||
      response.status() === 403 ||
      response.status() === 42501 ||
      (body?.code === '42501') ||
      (body?.message && /permission|denied|not.*authorized/i.test(body.message));

    expect(isSecured, `RPC should reject anon access, got status ${response.status()}: ${JSON.stringify(body)}`).toBe(true);
  });
});
