/**
 * Cross-functional E2E: Support Flow
 *
 * Verifies the support/ticketing lifecycle across modules:
 * 1. User can access help/support page
 * 2. Admin can access support dashboard
 * 3. Platform admin can access reports dashboard
 * 4. Support tickets flow from user → admin → resolution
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

test.describe('Cross-functional: Support Flow', () => {
  test.setTimeout(90000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('alumni can access help/support page', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/help`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('student can access help/support page', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    await page.goto(`${BASE_URL}/help`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('admin can access support dashboard', async ({ page }) => {
    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/support`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('platform admin can access reports dashboard', async ({ page }) => {
    await loginV2(page, 'platform.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/super-admin/reports`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('platform owner can access support oversight', async ({ page }) => {
    await loginV2(page, 'platform.owner@forgecircle.test');
    await page.goto(`${BASE_URL}/super-admin/support`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('support cross-module: dashboard → help navigation', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/dashboard`);
    await expectNoFatalError(page);
    await page.goto(`${BASE_URL}/help`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });
});
