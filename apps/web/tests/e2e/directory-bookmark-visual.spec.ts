import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Directory Bookmark Visual Test
 * Takes screenshots before and after toggling a bookmark
 * to verify the visual state change (filled vs outline icon).
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if ((await emailInput.count()) === 0) {
    throw new Error('Login page not available');
  }
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(3000);
  // Wait for navigation away from login
  await page.waitForURL((url) => !url.toString().includes('/login'), { timeout: 15000 }).catch(() => {});
}

test.describe('Directory Bookmark Visual', () => {
  test.setTimeout(60000);

  test('bookmark visual state changes before and after toggle', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await login(page, CANONICAL_ACCOUNTS.alumni.email, CANONICAL_PASSWORD);

    await page.waitForTimeout(2000);
    if (page.url().includes('/onboarding')) {
      const skipBtn = page.locator('button:has-text("Complete Later")');
      if ((await skipBtn.count()) > 0) {
        await skipBtn.click();
        await page.waitForTimeout(2000);
      }
    }

    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(3000);
    expect(page.url()).toContain('/directory');

    // Wait for bookmark buttons to render
    const bookmarkBtn = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtn.waitFor({ state: 'visible', timeout: 15000 });

    // Screenshot BEFORE toggle (capture the first card area)
    const beforeState = await bookmarkBtn.getAttribute('aria-pressed');
    console.log('Before toggle - aria-pressed:', beforeState);

    // Take a screenshot of the bookmark button area
    await bookmarkBtn.scrollIntoViewIfNeeded();
    await page.waitForTimeout(500);
    await bookmarkBtn.screenshot({ path: 'test-results/bookmark-before-toggle.png' });

    // Click to toggle
    await bookmarkBtn.click();
    await page.waitForTimeout(2000);

    // Screenshot AFTER toggle
    const afterState = await bookmarkBtn.getAttribute('aria-pressed');
    console.log('After toggle - aria-pressed:', afterState);
    expect(afterState).not.toBe(beforeState);

    await bookmarkBtn.scrollIntoViewIfNeeded();
    await page.waitForTimeout(500);
    await bookmarkBtn.screenshot({ path: 'test-results/bookmark-after-toggle.png' });

    // Also take a full directory screenshot for context
    await page.screenshot({ path: 'test-results/bookmark-directory-full.png', fullPage: false });

    // Clean up - toggle back
    await bookmarkBtn.click();
    await page.waitForTimeout(1500);
    const restoredState = await bookmarkBtn.getAttribute('aria-pressed');
    expect(restoredState).toBe(beforeState);

    console.log('Screenshots saved: bookmark-before-toggle.png, bookmark-after-toggle.png, bookmark-directory-full.png');
  });
});
