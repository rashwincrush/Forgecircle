/**
 * @fileoverview E2E tests for Onboarding flow
 * Covers: /onboarding wizard, step navigation, skip, profile completion redirect
 * Personas: @QAEngineer + @FrontendEngineer + @UIUXAudit
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;

async function loginAs(page: any, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {}
}

test.describe('Onboarding Flow', () => {
  test.setTimeout(30000);

  test('onboarding wizard loads with welcome step for alumni', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/onboarding`);
    await page.waitForLoadState('networkidle');

    // Welcome step should be visible
    const body = await page.locator('body').textContent() || '';
    expect(body.includes('Welcome to ForgeCircle') || body.includes('Step')).toBe(true);
  });

  test('onboarding wizard shows progress bar', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/onboarding`);
    await page.waitForLoadState('networkidle');

    // Progress bar should be visible
    const progressText = await page.locator('body').textContent() || '';
    expect(progressText).toMatch(/Step\s+\d+\s+of\s+\d+/);
  });

  test('onboarding wizard has Complete Later button', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/onboarding`);
    await page.waitForLoadState('networkidle');

    const skipBtn = page.locator('button:has-text("Complete Later")');
    await expect(skipBtn).toBeVisible();
  });

  test('onboarding wizard has Back button disabled on step 1', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/onboarding`);
    await page.waitForLoadState('networkidle');

    const backBtn = page.locator('button:has-text("Back")');
    await expect(backBtn).toBeVisible();
    // Back button should be disabled on step 1
    const isDisabled = await backBtn.isDisabled().catch(() => false);
    expect(isDisabled).toBe(true);
  });

  test('Complete Later button navigates away from onboarding', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/onboarding`);
    await page.waitForLoadState('networkidle');

    const skipBtn = page.locator('button:has-text("Complete Later")');
    await skipBtn.click();

    // Should navigate away from /onboarding
    await page.waitForURL((url: URL) => !url.pathname.includes('/onboarding'), { timeout: 10000 });
  });

  test('pending approval user sees pending approval page', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniPending.email);

    // Should be redirected to approval-pending or see pending content
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent() || '';

    // Either on /approval-pending or the page shows pending content
    expect(
      url.includes('/approval-pending') ||
      body.includes('Pending Approval') ||
      body.includes('pending')
    ).toBe(true);
  });

  test('rejected user sees rejection page', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniRejected.email);

    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent() || '';

    // Either on /rejection or the page shows rejection content
    expect(
      url.includes('/rejection') ||
      body.includes('rejected') ||
      body.includes('rejected')
    ).toBe(true);
  });

  test('approved alumni can access dashboard without onboarding redirect', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Should not be redirected to /onboarding
    const url = page.url();
    expect(url).not.toMatch(/\/onboarding/);
  });

  test('employer can access dashboard without onboarding redirect', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await page.goto(`${BASE_URL}/employer-dashboard`);
    await page.waitForLoadState('networkidle');

    // Should not be redirected to /onboarding
    const url = page.url();
    expect(url).not.toMatch(/\/onboarding/);
  });

  test('student can access dashboard without onboarding redirect', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.student.email);
    await page.goto(`${BASE_URL}/student-dashboard`);
    await page.waitForLoadState('networkidle');

    // Should not be redirected to /onboarding
    const url = page.url();
    expect(url).not.toMatch(/\/onboarding/);
  });
});
