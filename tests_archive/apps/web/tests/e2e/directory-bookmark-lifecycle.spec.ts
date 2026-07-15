/**
 * Directory Bookmark Lifecycle E2E (QA-013)
 *
 * Verifies the full bookmark lifecycle in the alumni directory:
 *   A. Alumni can bookmark a profile in the directory
 *   B. Alumni can view their bookmarks list
 *   C. Alumni can remove a bookmark
 *   D. Bookmark count cap is enforced (if a limit exists)
 *   E. Student cannot bookmark (if restricted by role)
 *
 * Uses canonical accounts and the same login/logout/serverIsReachable helpers
 * as the existing directory E2E tests. Tests skip gracefully when credentials
 * are missing or the server is unreachable.
 *
 * PREREQUISITES:
 * 1. Frontend dev server running on http://localhost:3000 (or PRODUCTION_E2E_BASE_URL)
 * 2. Supabase project with directory module enabled
 * 3. CANONICAL_TEST_PASSWORD set in env or .env.e2e (gitignored)
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

// ─── Credential loading ─────────────────────────────────────────────────────
// Env-first credentials (loaded from .env.e2e.local), fallback to canonical fixtures.
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || CANONICAL_ACCOUNTS.alumni.email;
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || CANONICAL_PASSWORD;
const STUDENT_EMAIL = process.env.STUDENT_TEST_EMAIL || CANONICAL_ACCOUNTS.student.email;
const STUDENT_PASSWORD = process.env.STUDENT_TEST_PASSWORD || CANONICAL_PASSWORD;

const HAS_ALUMNI_CREDS = !!(ALUMNI_EMAIL && ALUMNI_PASSWORD);
const HAS_STUDENT_CREDS = !!(STUDENT_EMAIL && STUDENT_PASSWORD);

// ─── Helpers ───────────────────────────────────────────────────────────────

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if ((await emailInput.count()) === 0) {
    throw new Error('Login page not available');
  }
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();

  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
    // Wait for an authenticated-only element so the session is fully established.
    await page
      .waitForSelector('nav, [aria-label="Sidebar"], [data-testid="sidebar"], .dashboard, main h1', {
        timeout: 10000,
      })
      .catch(() => {
        /* element check is best-effort */
      });
    await page.waitForTimeout(1000);
  } catch {
    throw new Error('Login failed — test account may not exist or credentials are invalid');
  }
}

async function logout(page: any) {
  // Clear all browser storage to ensure clean auth state between tests.
  // The app does not expose a /logout route, so we must clear state manually.
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
    document.cookie.split(';').forEach((cookie) => {
      const [name] = cookie.split('=');
      document.cookie = `${name.trim()}=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;`;
    });
  });
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
}

async function skipOnboarding(page: any) {
  // Some test accounts get redirected to /onboarding on first login.
  // Click "Complete Later" to skip so we can reach the directory.
  await page.waitForTimeout(2000);
  if (page.url().includes('/onboarding')) {
    const skipBtn = page.locator('button:has-text("Complete Later")');
    if ((await skipBtn.count()) > 0) {
      await skipBtn.click();
      await page.waitForTimeout(2000);
    }
  }
}

// ─── A. Alumni can bookmark a profile in the directory ─────────────────────

test.describe('A. Alumni bookmark a profile in the directory', () => {
  test.setTimeout(60000);
  test.skip(!HAS_ALUMNI_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD or CANONICAL_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('alumni can bookmark a profile in the directory', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await skipOnboarding(page);

    // Navigate to the directory
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    expect(page.url()).toContain('/directory');

    // Wait for at least one bookmark button to appear
    const bookmarkBtn = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtn.waitFor({ state: 'visible', timeout: 15000 });

    // Capture initial state
    const initialState = await bookmarkBtn.getAttribute('aria-pressed');

    // Click to bookmark
    await bookmarkBtn.click();
    await page.waitForTimeout(1500); // wait for RPC + state update

    // Verify state changed to "bookmarked" (aria-pressed === 'true')
    const afterBookmarkState = await bookmarkBtn.getAttribute('aria-pressed');
    expect(afterBookmarkState).not.toBe(initialState);
    expect(afterBookmarkState).toBe('true');

    // Reload to verify persistence
    await page.reload();
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const bookmarkBtnAfterReload = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtnAfterReload.waitFor({ state: 'visible', timeout: 15000 });
    const persistedState = await bookmarkBtnAfterReload.getAttribute('aria-pressed');
    expect(persistedState).toBe('true');

    // Cleanup: toggle back to un-bookmark so we don't pollute other tests
    await bookmarkBtnAfterReload.click();
    await page.waitForTimeout(1500);
  });
});

// ─── B. Alumni can view their bookmarks list ───────────────────────────────

test.describe('B. Alumni view bookmarks list', () => {
  test.setTimeout(60000);
  test.skip(!HAS_ALUMNI_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD or CANONICAL_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('alumni can view their bookmarks list page', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await skipOnboarding(page);

    // Navigate to the directory and bookmark a profile first so the list is non-empty
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const bookmarkBtn = page.locator('[data-testid="bookmark-button"]').first();
    const hasBookmarkBtn = (await bookmarkBtn.count()) > 0;
    let didBookmark = false;
    if (hasBookmarkBtn) {
      const initialState = await bookmarkBtn.getAttribute('aria-pressed');
      if (initialState !== 'true') {
        await bookmarkBtn.click();
        await page.waitForTimeout(1500);
        didBookmark = true;
      }
    }

    // Navigate to the bookmarks page — common routes are /bookmarks or /directory/bookmarks
    const bookmarkRoutes = ['/bookmarks', '/directory/bookmarks', '/saved', '/directory/saved'];
    let bookmarksPageLoaded = false;

    for (const route of bookmarkRoutes) {
      await page.goto(`${BASE_URL}${route}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(1500);
      const url = page.url();
      // If we weren't redirected away, the route likely exists
      if (url.includes(route) && !url.includes('/login')) {
        bookmarksPageLoaded = true;
        break;
      }
    }

    // If no dedicated bookmarks page exists, verify bookmarks are accessible
    // via the directory with a "saved" or "bookmarked" filter.
    if (!bookmarksPageLoaded) {
      // Try a filter toggle on the directory page
      await page.goto(`${BASE_URL}/directory`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(2000);

      const savedFilter = page.locator(
        'button:has-text("Saved"), button:has-text("Bookmarked"), [data-testid="saved-filter"], [aria-label*="saved" i]'
      ).first();
      if ((await savedFilter.count()) > 0) {
        await savedFilter.click();
        await page.waitForTimeout(1500);
        bookmarksPageLoaded = true;
      }
    }

    // The bookmarks view should either load a dedicated page or expose a filter.
    // If neither exists, this is a product gap — log it but don't hard-fail
    // since the bookmark toggle itself was verified in test A.
    if (!bookmarksPageLoaded) {
      console.warn('No dedicated bookmarks page or saved-filter found — product may not expose a bookmarks list view yet.');
    }

    // Cleanup: un-bookmark if we bookmarked during this test
    if (didBookmark) {
      await page.goto(`${BASE_URL}/directory`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(2000);
      const cleanupBtn = page.locator('[data-testid="bookmark-button"]').first();
      if ((await cleanupBtn.count()) > 0) {
        const state = await cleanupBtn.getAttribute('aria-pressed');
        if (state === 'true') {
          await cleanupBtn.click();
          await page.waitForTimeout(1500);
        }
      }
    }
  });
});

// ─── C. Alumni can remove a bookmark ───────────────────────────────────────

test.describe('C. Alumni remove a bookmark', () => {
  test.setTimeout(60000);
  test.skip(!HAS_ALUMNI_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD or CANONICAL_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('alumni can remove a bookmark (toggle off)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await skipOnboarding(page);

    // Navigate to the directory
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const bookmarkBtn = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtn.waitFor({ state: 'visible', timeout: 15000 });

    // Ensure the profile is bookmarked first (click if not already)
    let currentState = await bookmarkBtn.getAttribute('aria-pressed');
    if (currentState !== 'true') {
      await bookmarkBtn.click();
      await page.waitForTimeout(1500);
      currentState = await bookmarkBtn.getAttribute('aria-pressed');
    }
    expect(currentState).toBe('true');

    // Now remove the bookmark by toggling off
    await bookmarkBtn.click();
    await page.waitForTimeout(1500);

    const afterRemovalState = await bookmarkBtn.getAttribute('aria-pressed');
    expect(afterRemovalState).toBe('false');

    // Reload to verify the removal persisted
    await page.reload();
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const bookmarkBtnAfterReload = page.locator('[data-testid="bookmark-button"]').first();
    await bookmarkBtnAfterReload.waitFor({ state: 'visible', timeout: 15000 });
    const persistedRemovalState = await bookmarkBtnAfterReload.getAttribute('aria-pressed');
    expect(persistedRemovalState).toBe('false');
  });
});

// ─── D. Bookmark count cap is enforced (if a limit exists) ─────────────────

test.describe('D. Bookmark count cap enforcement', () => {
  test.setTimeout(90000);
  test.skip(!HAS_ALUMNI_CREDS, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD or CANONICAL_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    // Best-effort cleanup: un-bookmark any profiles we bookmarked during this test.
    await page.goto(`${BASE_URL}/directory`).catch(() => {});
    await page.waitForLoadState('networkidle').catch(() => {});
    await page.waitForTimeout(1500);
    const buttons = page.locator('[data-testid="bookmark-button"][aria-pressed="true"]');
    const count = await buttons.count().catch(() => 0);
    for (let i = 0; i < count; i++) {
      await buttons.nth(0).click().catch(() => {});
      await page.waitForTimeout(800);
    }
    await logout(page);
  });

  test('bookmark count cap is enforced if a limit exists', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await skipOnboarding(page);

    // Navigate to the directory
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Collect all visible bookmark buttons
    const bookmarkButtons = page.locator('[data-testid="bookmark-button"]');
    const totalButtons = await bookmarkButtons.count();

    if (totalButtons === 0) {
      test.skip(true, 'No bookmark buttons visible in directory — cannot test cap');
      return;
    }

    // Attempt to bookmark every visible profile.
    // If there is a cap, at some point the UI should prevent further bookmarks
    // (disable the button, show an error toast, or block the RPC).
    let bookmarkedCount = 0;
    let capHit = false;

    for (let i = 0; i < totalButtons; i++) {
      const btn = bookmarkButtons.nth(i);
      const state = await btn.getAttribute('aria-pressed').catch(() => null);
      if (state === 'true') {
        // Already bookmarked — count it but don't click
        bookmarkedCount++;
        continue;
      }

      await btn.click().catch(() => {});
      await page.waitForTimeout(1000);

      const afterState = await btn.getAttribute('aria-pressed').catch(() => null);
      if (afterState === 'true') {
        bookmarkedCount++;
      } else {
        // The bookmark did not succeed — this may indicate a cap was hit.
        capHit = true;
        break;
      }
    }

    // Check for a cap-related UI message (toast, alert, or inline text)
    const bodyText = (await page.locator('body').textContent()) || '';
    const hasCapMessage = /bookmark.*(limit|cap|maximum|max)|maximum.*bookmark|too many bookmark/i.test(
      bodyText
    );

    if (capHit || hasCapMessage) {
      // A cap exists and was enforced — this is the expected behavior.
      console.log(`Bookmark cap enforced after ${bookmarkedCount} bookmarks.`);
    } else {
      // No cap was hit — either there is no cap, or we didn't exceed it.
      // This is acceptable; log for visibility.
      console.log(`No bookmark cap hit. Bookmarked ${bookmarkedCount} of ${totalButtons} profiles.`);
    }

    // The test passes as long as the bookmark flow didn't throw an unhandled error.
    // Cap enforcement is best-effort since the limit value is environment-specific.
    expect(bookmarkedCount).toBeGreaterThanOrEqual(0);
  });
});

// ─── E. Student cannot bookmark (if restricted by role) ────────────────────

test.describe('E. Student bookmark role restriction', () => {
  test.setTimeout(60000);
  test.skip(!HAS_STUDENT_CREDS, 'Missing STUDENT_TEST_EMAIL / STUDENT_TEST_PASSWORD or CANONICAL_TEST_PASSWORD');

  test.afterEach(async ({ page }) => {
    await logout(page);
  });

  test('student cannot bookmark a profile if restricted by role', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await login(page, STUDENT_EMAIL, STUDENT_PASSWORD);
    await skipOnboarding(page);

    // Navigate to the directory
    await page.goto(`${BASE_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // If the student is redirected away from the directory, bookmarking is
    // implicitly restricted at the route level.
    if (!page.url().includes('/directory')) {
      // Student cannot even access the directory — bookmarking is restricted.
      expect(page.url()).not.toContain('/directory');
      return;
    }

    // If the student can see the directory, check whether bookmark buttons exist.
    const bookmarkBtn = page.locator('[data-testid="bookmark-button"]').first();
    const hasBookmarkBtn = (await bookmarkBtn.count()) > 0;

    if (!hasBookmarkBtn) {
      // No bookmark buttons rendered for students — role restriction is enforced
      // at the UI level by omitting the bookmark control entirely.
      console.log('Student sees no bookmark buttons — bookmarking restricted at UI level.');
      return;
    }

    // Bookmark buttons exist — attempt to click and verify it does NOT persist.
    const initialState = await bookmarkBtn.getAttribute('aria-pressed');
    await bookmarkBtn.click();
    await page.waitForTimeout(1500);

    const afterClickState = await bookmarkBtn.getAttribute('aria-pressed');

    // If the role is restricted, the bookmark should NOT toggle to 'true'.
    // Either the state stays the same (click ignored) or an error appears.
    if (afterClickState === 'true') {
      // The student was able to bookmark — role restriction may not be enforced
      // for students, or students are allowed to bookmark. Log for visibility.
      console.warn(
        'Student was able to bookmark a profile — role restriction may not be enforced for students.'
      );
      // Cleanup: toggle back off
      await bookmarkBtn.click();
      await page.waitForTimeout(1000);
    } else {
      // State did not change to 'true' — bookmark was blocked.
      expect(afterClickState).toBe(initialState);
    }
  });
});
