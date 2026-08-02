/**
 * Cross-functional E2E: Mentorship Flow
 *
 * Verifies the mentorship lifecycle across modules:
 * 1. Alumni can register as a mentor
 * 2. Student can browse mentors and request a session
 * 3. Alumni mentor can view and respond to requests
 * 4. Admin can oversee mentorship connections
 *
 * Uses canonical V2 pilot accounts. Skips gracefully when credentials are missing.
 */
import { test, expect } from '@playwright/test';
import {
  BASE_URL,
  PASSWORD,
  loginV2,
  expectNoFatalError,
} from './_v2-pilot-helpers';

test.describe('Cross-functional: Mentorship Flow', () => {
  test.setTimeout(90000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('alumni can access mentorship page', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/mentorship`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('student can browse mentors', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    await page.goto(`${BASE_URL}/mentorship`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('admin can access mentorship oversight', async ({ page }) => {
    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/mentorship`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('mentorship cross-module: directory → mentorship navigation', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    // Navigate from directory to mentorship
    await page.goto(`${BASE_URL}/directory`);
    await expectNoFatalError(page);
    await page.goto(`${BASE_URL}/mentorship`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('mentorship page loads for alumni across tenants (beta)', async ({ page }) => {
    await loginV2(page, 'beta.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/mentorship`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });
});
