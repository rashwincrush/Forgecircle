import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Directory Bookmark Toggle E2E
 * Verifies the bookmark button appears, toggles state, and persists.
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
}

test.describe('Directory Bookmark Toggle', () => {
  test.setTimeout(45000);

  test('bookmark button toggles and persists on directory card', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    await login(page, CANONICAL_ACCOUNTS.alumni.email, CANONICAL_PASSWORD);

    // Skip onboarding if redirected
    await page.waitForTimeout(2000);
    if (page.url().includes('/onboarding')) {
      const skipBtn = page.locator('button:has-text("Complete Later")');
      if ((await skipBtn.count()) > 0) {
        await skipBtn.click();
        await page.waitForTimeout(2000);
      }
    }

    // Navigate to directory
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    expect(page.url()).toContain('/directory');

    // Wait for at least one bookmark button to appear
    const bookmarkBtn = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtn.waitFor({ state: 'visible', timeout: 15000 });

    // Capture initial aria-pressed state
    const initialState = await bookmarkBtn.getAttribute('aria-pressed');
    console.log('Initial bookmark state:', initialState);

    // Click the bookmark button
    await bookmarkBtn.click();
    await page.waitForTimeout(1500); // wait for RPC + state update

    // Verify state changed
    const afterToggleState = await bookmarkBtn.getAttribute('aria-pressed');
    console.log('After toggle bookmark state:', afterToggleState);
    expect(afterToggleState).not.toBe(initialState);

    // Reload to verify persistence
    await page.reload();
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const bookmarkBtnAfterReload = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtnAfterReload.waitFor({ state: 'visible', timeout: 15000 });
    const afterReloadState = await bookmarkBtnAfterReload.getAttribute('aria-pressed');
    console.log('After reload bookmark state:', afterReloadState);
    expect(afterReloadState).toBe(afterToggleState);

    // Toggle back to clean up
    await bookmarkBtnAfterReload.click();
    await page.waitForTimeout(1500);
    const finalState = await bookmarkBtnAfterReload.getAttribute('aria-pressed');
    console.log('Final bookmark state (toggled back):', finalState);
    expect(finalState).toBe(initialState);
  });

  test('bookmark button on profile detail page toggles', async ({ page }) => {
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

    // Navigate to directory and click a profile to view detail
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Click the first profile card/link to go to profile detail
    const profileLink = page.locator('a[href*="/profile/"]').first();
    if ((await profileLink.count()) > 0) {
      await profileLink.click();
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(2000);

      // Look for the profile-level bookmark button
      const profileBookmarkBtn = page.locator('[data-testid="profile-bookmark-button"]').first();
      if ((await profileBookmarkBtn.count()) > 0) {
        const initialState = await profileBookmarkBtn.getAttribute('aria-pressed');
        console.log('Profile bookmark initial state:', initialState);

        await profileBookmarkBtn.click();
        await page.waitForTimeout(1500);

        const afterState = await profileBookmarkBtn.getAttribute('aria-pressed');
        console.log('Profile bookmark after toggle:', afterState);
        expect(afterState).not.toBe(initialState);

        // Toggle back
        await profileBookmarkBtn.click();
        await page.waitForTimeout(1500);
        const finalState = await profileBookmarkBtn.getAttribute('aria-pressed');
        expect(finalState).toBe(initialState);
      }
    }
  });
});
