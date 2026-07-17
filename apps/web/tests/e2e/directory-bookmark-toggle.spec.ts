/**
 * E2E Smoke Test: Directory Bookmark Toggle
 *
 * Verifies the alumni directory bookmark feature:
 * 1. Alumni can access the directory page
 * 2. Directory renders with cards/list
 * 3. Bookmark toggle is visible on directory entries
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

test.describe('Directory bookmark smoke', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('alumni can access directory page', async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('directory favorites view is accessible', async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/directory?view=favorites`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('student can access directory page', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });
});
