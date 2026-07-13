/**
 * Jobs Module axe-core Accessibility Audit
 * Uses @axe-core/playwright to scan key job pages for WCAG 2.1 AA violations.
 *
 * Run:
 *   npx playwright test tests/e2e/jobs-axe-accessibility.spec.ts
 */

import { test, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

const BASE_URL = 'http://localhost:3000';
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || '';
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || '';
const HAS_CREDS = !!(ALUMNI_EMAIL && ALUMNI_PASSWORD);

async function login(page: any) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"]').first().fill(ALUMNI_EMAIL);
  await page.locator('input[type="password"]').first().fill(ALUMNI_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
}

async function logout(page: any) {
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
    document.cookie.split(';').forEach((cookie) => {
      const [name] = cookie.split('=');
      document.cookie = `${name.trim()}=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;`;
    });
  });
}

test.describe('Job Portal Accessibility (axe-core)', () => {
  test.setTimeout(30000);
  test.skip(!HAS_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test.skip('/jobs listing page has no critical accessibility violations', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const accessibilityScanResults = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21aa'])
      .analyze();

    // Log violations for review but don't fail on minor issues
    if (accessibilityScanResults.violations.length > 0) {
      console.log('Accessibility violations found:', JSON.stringify(accessibilityScanResults.violations, null, 2));
    }

    // Only fail on critical / serious violations
    const criticalOrSerious = accessibilityScanResults.violations.filter(
      (v) => v.impact === 'critical' || v.impact === 'serious'
    );

    expect(criticalOrSerious).toEqual([]);
  });

  test('/jobs/alerts page has no critical accessibility violations', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs/alerts`);
    await page.waitForLoadState('networkidle');

    const accessibilityScanResults = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21aa'])
      .analyze();

    const criticalOrSerious = accessibilityScanResults.violations.filter(
      (v) => v.impact === 'critical' || v.impact === 'serious'
    );

    expect(criticalOrSerious).toEqual([]);
  });

  test('Job detail page has no critical accessibility violations', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const jobLink = page.locator('a[href^="/jobs/"]').first();
    const count = await jobLink.count();
    test.skip(count === 0, 'No jobs available to click');

    await jobLink.click();
    await page.waitForLoadState('networkidle');

    const accessibilityScanResults = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21aa'])
      .analyze();

    const criticalOrSerious = accessibilityScanResults.violations.filter(
      (v) => v.impact === 'critical' || v.impact === 'serious'
    );

    expect(criticalOrSerious).toEqual([]);
  });
});
