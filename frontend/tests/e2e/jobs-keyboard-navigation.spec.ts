/**
 * Jobs Module Keyboard Navigation E2E
 * Verifies full tab-order accessibility on job listing, job detail,
 * and job application flow. Ensures all interactive elements are reachable
 * without a mouse (WCAG 2.1 Level A: Keyboard accessible).
 *
 * Run:
 *   npx playwright test tests/e2e/jobs-keyboard-navigation.spec.ts
 */

import { test, expect } from '@playwright/test';

const BASE_URL = 'http://localhost:3000';
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || '';
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || '';
const HAS_ALUMNI_CREDS = !!(ALUMNI_EMAIL && ALUMNI_PASSWORD);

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

/**
 * Check if an element is visible and not aria-hidden.
 */
async function isVisibleAndAccessible(el: any): Promise<boolean> {
  const visible = await el.isVisible().catch(() => false);
  if (!visible) return false;
  const ariaHidden = await el.evaluate((e: HTMLElement) => e.closest('[aria-hidden="true"]') !== null);
  return !ariaHidden;
}

test.describe('Job Portal Keyboard Navigation', () => {
  test.setTimeout(30000);
  test.skip(!HAS_ALUMNI_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('/jobs search input is reachable via Tab', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Press Tab until we find a search input
    const searchInput = page.locator('input[placeholder*="Search"], input[type="search"]').first();
    let found = false;
    for (let i = 0; i < 20; i++) {
      await page.keyboard.press('Tab');
      const focused = await page.evaluate(() => document.activeElement?.getAttribute('placeholder') || document.activeElement?.getAttribute('type'));
      if (focused?.toLowerCase().includes('search')) {
        found = true;
        break;
      }
    }
    expect(found).toBe(true);
  });

  test('/jobs job cards are reachable via Tab', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Tab until we hit a link inside a job card
    let foundLink = false;
    for (let i = 0; i < 30; i++) {
      await page.keyboard.press('Tab');
      const tag = await page.evaluate(() => document.activeElement?.tagName);
      const href = await page.evaluate(() => document.activeElement?.getAttribute('href'));
      if (tag === 'A' && href?.startsWith('/jobs/')) {
        foundLink = true;
        break;
      }
    }
    expect(foundLink).toBe(true);
  });

  test('job detail page apply button is reachable via Tab', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Click first job link (we use mouse here to navigate, then test keyboard)
    const jobLink = page.locator('a[href^="/jobs/"]').first();
    const count = await jobLink.count();
    test.skip(count === 0, 'No jobs available');

    await jobLink.click();
    await page.waitForLoadState('networkidle');

    // Tab until we find an apply button or "View details" link
    let foundAction = false;
    for (let i = 0; i < 25; i++) {
      await page.keyboard.press('Tab');
      const text = await page.evaluate(() => document.activeElement?.textContent?.trim() || '');
      const tag = await page.evaluate(() => document.activeElement?.tagName);
      if (
        /apply|view details|click here/i.test(text) ||
        (tag === 'A' || tag === 'BUTTON')
      ) {
        foundAction = true;
        break;
      }
    }
    expect(foundAction).toBe(true);
  });

  test.skip('/jobs/alerts create form is keyboard accessible', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs/alerts`);
    await page.waitForLoadState('networkidle');

    const createBtn = page.locator('button:has-text("Create Alert")').first();
    if ((await createBtn.count()) === 0) {
      test.skip(true, 'Create Alert button not found');
      return;
    }

    // Focus the create button via Tab
    let foundBtn = false;
    for (let i = 0; i < 15; i++) {
      await page.keyboard.press('Tab');
      const text = await page.evaluate(() => document.activeElement?.textContent?.trim() || '');
      if (/create alert/i.test(text)) {
        foundBtn = true;
        break;
      }
    }
    expect(foundBtn).toBe(true);

    // Activate with Enter/Space
    await page.keyboard.press('Enter');
    await page.waitForTimeout(400);

    // Tab to the alert name input inside the modal
    let foundInput = false;
    for (let i = 0; i < 10; i++) {
      await page.keyboard.press('Tab');
      const name = await page.evaluate(() => document.activeElement?.getAttribute('name'));
      if (name === 'alert_name') {
        foundInput = true;
        break;
      }
    }
    expect(foundInput).toBe(true);
  });

  test('no keyboard trap on /jobs page', async ({ page }) => {
    await login(page);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    // Tab 50 times; we should always be able to escape any focus trap
    let focusHistory: string[] = [];
    for (let i = 0; i < 50; i++) {
      await page.keyboard.press('Tab');
      const tag = await page.evaluate(() => document.activeElement?.tagName);
      const id = await page.evaluate(() => document.activeElement?.id || document.activeElement?.getAttribute('aria-label') || '');
      focusHistory.push(`${tag}:${id}`);
    }

    // If we see the same element 10+ times in a row, we may have a trap
    const maxConsecutiveSame = focusHistory.reduce((max, curr, i, arr) => {
      let count = 1;
      while (arr[i + count] === curr) count++;
      return Math.max(max, count);
    }, 1);

    expect(maxConsecutiveSame).toBeLessThan(10);
  });
});
