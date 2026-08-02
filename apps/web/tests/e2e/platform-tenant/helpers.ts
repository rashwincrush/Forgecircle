/**
 * Shared helpers for Platform→Tenant E2E Flow Drill (Wave 3.1)
 *
 * Rulebook enforcement:
 * - b2f_rule__bidirectional_trace: Every flow traceable end-to-end
 * - validation_safety_rulebook → scenario_test_required
 * - b2f_rule__no_orphan_requirements: No frontend call without backend
 *
 * Provides login, navigation, and assertion helpers for the 9 platform-tenant flows.
 */

import { Page, expect } from '@playwright/test';

/**
 * Canonical test accounts (from .env.e2e.local / seed-local-canonical-accounts.js)
 * These are seeded by global-setup.ts before any E2E test runs.
 */
const E2E_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'ForgeCircle2026!';

export const TEST_ACCOUNTS = {
  platform_owner: {
    email: process.env.V2_PLATFORM_OWNER_EMAIL || 'platform.owner@forgecircle.test',
    password: E2E_PASSWORD,
  },
  platform_admin: {
    email: process.env.V2_PLATFORM_ADMIN_EMAIL || 'platform.admin@forgecircle.test',
    password: E2E_PASSWORD,
  },
  institute_owner: {
    email: process.env.V2_TENANT_A_OWNER_EMAIL || 'acme.institute_owner@forgecircle.test',
    password: E2E_PASSWORD,
  },
  student: {
    email: process.env.V2_TENANT_A_STUDENT_EMAIL || 'acme.student@forgecircle.test',
    password: E2E_PASSWORD,
  },
  employer: {
    email: 'forgeash83@gmail.com',
    password: E2E_PASSWORD,
  },
};

/**
 * Known tenant IDs from seed data.
 * The all-zeros UUID is the "Alumni Network" tenant used in existing demo tests.
 */
export const KNOWN_TENANT_ID = '00000000-0000-0000-0000-000000000001';

/**
 * Login via the standard /login page flow.
 * Mirrors the DemoCapture.login() pattern from tests/e2e/demo/po-helpers.ts.
 *
 * @param page - Playwright Page instance
 * @param email - Login email
 * @param password - Login password
 * @param expectedUrlPattern - URL pattern to wait for after login (default: any dashboard)
 */
export async function login(
  page: Page,
  email: string,
  password: string,
  expectedUrlPattern: string = '**/dashboard**',
): Promise<void> {
  await page.goto('/login', { waitUntil: 'domcontentloaded' });
  await page.setViewportSize({ width: 1440, height: 900 });

  const emailInput = page.locator('input#email, input[name="email"], input[type="email"]').first();
  await emailInput.waitFor({ state: 'visible', timeout: 10000 });
  await emailInput.click();
  await emailInput.fill(email);

  const passwordInput = page.locator('input#password, input[name="password"], input[type="password"]').first();
  await passwordInput.click();
  await passwordInput.fill(password);

  const submitButton = page.locator('button[type="submit"]').first();
  await submitButton.click();

  // Wait for post-login redirect (dashboard, super-admin-dashboard, or access-denied)
  await page.waitForURL(expectedUrlPattern, { timeout: 30000 }).catch(() => {
    // Fallback: just wait for navigation to settle
  });

  // Let all post-login RPCs settle (get_app_context, profile fetch, etc.)
  await page.waitForTimeout(3000);
}

/**
 * Login and expect to land on a specific path or access-denied.
 * Useful for permission enforcement tests where a redirect is expected.
 */
export async function loginAndExpectRedirect(
  page: Page,
  email: string,
  password: string,
  expectedPath: string,
): Promise<string> {
  await page.goto('/login', { waitUntil: 'networkidle' });
  await page.waitForTimeout(2000);

  const emailInput = page.locator('input#email, input[name="email"], input[type="email"]').first();
  await emailInput.click();
  await emailInput.fill(email);

  const passwordInput = page.locator('input#password, input[name="password"], input[type="password"]').first();
  await passwordInput.click();
  await passwordInput.fill(password);

  const submitButton = page.locator('button[type="submit"]').first();
  await submitButton.click();

  await page.waitForTimeout(5000);
  return page.url();
}

/**
 * Navigate to a path and wait for the page to settle.
 */
export async function navigateTo(page: Page, path: string): Promise<void> {
  await page.goto(path, { waitUntil: 'networkidle' });
  await page.waitForTimeout(3000);
}

/**
 * Dismiss any toast notifications that might overlay UI elements.
 */
export async function dismissToasts(page: Page): Promise<void> {
  // react-hot-toast renders toasts in a container; click any dismiss buttons
  const toasts = page.locator('[role="status"] button, .toast button');
  const count = await toasts.count();
  for (let i = 0; i < count; i++) {
    await toasts.nth(i).click().catch(() => {});
  }
}

/**
 * Wait for a specific text to appear on the page.
 */
export async function waitForText(
  page: Page,
  text: string,
  timeout = 10000,
): Promise<void> {
  await page.waitForSelector(`text="${text}"`, { timeout });
}

/**
 * Assert that the page contains specific text content.
 */
export async function expectPageContains(
  page: Page,
  text: string,
): Promise<void> {
  const bodyText = await page.locator('body').innerText({ timeout: 5000 }).catch(() => '');
  expect(bodyText).toContain(text);
}

/**
 * Assert that the page does NOT contain specific text content.
 */
export async function expectPageNotContains(
  page: Page,
  text: string,
): Promise<void> {
  const bodyText = await page.locator('body').innerText({ timeout: 5000 }).catch(() => '');
  expect(bodyText).not.toContain(text);
}
