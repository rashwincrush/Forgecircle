//**
 * Jobs Module Responsive Design Audit
 * Verifies key job pages render correctly across mobile, tablet, and desktop breakpoints.
 *
 * Run:
 *   npx playwright test tests/e2e/jobs-responsive.spec.ts
 */

import { test, expect } from '@playwright/test';

const BASE_URL = 'http://localhost:3000';
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || '';
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || '';
const HAS_CREDS = !!(ALUMNI_EMAIL && ALUMNI_PASSWORD);

const VIEWPORTS = [
  { name: 'mobile', width: 375, height: 667 },
  { name: 'tablet', width: 768, height: 1024 },
  { name: 'desktop', width: 1280, height: 800 },
];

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

test.describe('Job Portal Responsive Design', () => {
  test.setTimeout(30000);
  test.skip(!HAS_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  for (const viewport of VIEWPORTS) {
    test(`/jobs renders on ${viewport.name} (${viewport.width}x${viewport.height})`, async ({ page }) => {
      await page.setViewportSize({ width: viewport.width, height: viewport.height });
      await login(page);
      await page.goto(`${BASE_URL}/jobs`);
      await page.waitForLoadState('networkidle');

      // Ensure the page has a visible heading or main content
      const heading = page.locator('h1, h2').first();
      await expect(heading).toBeVisible({ timeout: 5000 });

      // Ensure no horizontal overflow
      const bodyWidth = await page.evaluate(() => document.body.scrollWidth);
      const viewportWidth = await page.evaluate(() => window.innerWidth);
      expect(bodyWidth).toBeLessThanOrEqual(viewportWidth + 1); // allow 1px tolerance
    });

    test(`/jobs/alerts renders on ${viewport.name}`, async ({ page }) => {
      await page.setViewportSize({ width: viewport.width, height: viewport.height });
      await login(page);
      await page.goto(`${BASE_URL}/jobs/alerts`);
      await page.waitForLoadState('networkidle');

      const heading = page.locator('h1').first();
      await expect(heading).toBeVisible({ timeout: 5000 });
    });
  }
});
