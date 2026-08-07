/**
 * Shared lifecycle test helpers for Phase C1-C4 role/module workflow closure.
 *
 * Rules:
 * - Uses canonical accounts only (no hardcoded passwords).
 * - Skips gracefully if CANONICAL_TEST_PASSWORD is missing.
 * - Does not mutate DB; only navigates and asserts route-level behavior.
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from './_canonical-accounts';

export const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

export type CanonicalAccountKey = keyof typeof CANONICAL_ACCOUNTS;

export async function loginAs(page: any, accountKey: CanonicalAccountKey): Promise<void> {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  const { email } = CANONICAL_ACCOUNTS[accountKey];
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('domcontentloaded');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(CANONICAL_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('/login'), { timeout: 20000 });
  // Wait for the dashboard to finish resolving auth/profile so the session is
  // fully established before the test navigates to another page. Without this,
  // in-flight profile/feature-flag requests get aborted and the next page can
  // remain stuck in a loading state.
  await expect(page.locator('text=Initializing...').first()).not.toBeVisible({ timeout: 10000 });
}

export async function logout(page: any): Promise<void> {
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
    document.cookie.split(';').forEach((cookie) => {
      const [name] = cookie.split('=');
      document.cookie = `${name.trim()}=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;`;
    });
  });
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('domcontentloaded');
}

export async function expectRouteAllowed(page: any, route: string): Promise<void> {
  await page.goto(`${BASE_URL}${route}`);
  await page.waitForLoadState('domcontentloaded');
  // Wait for the route guard to resolve and leave us on the requested route.
  try {
    await page.waitForURL((url: URL) => url.pathname.includes(route), { timeout: 10000 });
  } catch {
    const url = page.url();
    expect(false, `Expected to reach ${route}, but final URL is ${url}`).toBe(true);
  }
}

export async function expectRouteBlocked(page: any, route: string): Promise<void> {
  await page.goto(`${BASE_URL}${route}`);
  await page.waitForLoadState('domcontentloaded');
  // Wait for the route guard to resolve (redirect or blocked UI). This is more
  // robust than waiting for networkidle because some routes have background
  // polling that never settles, and the guard itself can show a loading state.
  try {
    await page.waitForFunction(
      (r) => {
        const url = window.location.href;
        if (!url.includes(r)) return true;
        const bodyText = document.body?.innerText || '';
        return /access denied|unauthorized|not allowed|restricted|feature unavailable|not available/i.test(bodyText);
      },
      route,
      { timeout: 10000 }
    );
  } catch {
    const url = page.url();
    expect(false, `Expected route ${route} to be blocked, but final URL is ${url}`).toBe(true);
  }
}

export async function expectSectionVisible(page: any, textPattern: RegExp): Promise<void> {
  const body = await page.locator('body').textContent() || '';
  expect(body).toMatch(textPattern);
}
