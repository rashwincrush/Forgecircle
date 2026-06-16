import { Page, expect, Locator } from '@playwright/test';
import { getTestUsers, TestUser } from './users';
import { ROUTES } from './routes';

/**
 * Retry-safe navigation helper to handle network errors
 */
async function gotoWithRetry(page: Page, url: string, options = {}) {
  const maxRetries = 2;
  const retryDelay = 2000;
  
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      await page.goto(url, { waitUntil: 'domcontentloaded', ...options });
      return; // Success
    } catch (error) {
      if (attempt === maxRetries) {
        // Final attempt failed - capture diagnostics
        const currentUrl = page.url();
        const pageTitle = await page.title().catch(() => 'unknown');
        console.error(`Navigation failed after ${maxRetries} attempts:`, {
          url,
          currentUrl,
          pageTitle,
          error: error.message
        });
        throw error;
      }
      
      console.warn(`Navigation attempt ${attempt} failed, retrying in ${retryDelay}ms...`, {
        url,
        error: error.message
      });
      
      await page.waitForTimeout(retryDelay);
    }
  }
}

/**
 * Returns a locator for the main navigation (desktop or mobile)
 * On mobile, the nav may be hidden in a hamburger menu, so we don't require :visible
 */
export function visibleMainNav(page: Page): Locator {
  // First try to find visible nav (desktop)
  const desktopNav = page.locator('[data-testid="desktop-main-nav"]:visible');
  // Fall back to mobile nav (may be hidden in drawer)
  const mobileNav = page.locator('[data-testid="mobile-main-nav"]');
  // Return whichever is available, preferring visible one
  return desktopNav.or(mobileNav).first();
}

export async function loginAs(page: Page, user: TestUser) {
  // Force complete logout if already logged in
  try {
    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle', { timeout: 5000 }).catch(() => {});
    
    // Try to logout via UI if logged in
    const desktopLogout = page.locator('[data-testid="desktop-logout-button"]');
    const mobileLogout = page.locator('[data-testid="mobile-logout-button"]');
    const logoutBtn = desktopLogout.or(mobileLogout).first();
    
    if (await logoutBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
      await logoutBtn.click();
      await page.waitForURL((url) => url.pathname === '/' || url.pathname.includes('/login'), {
        timeout: 10_000,
      });
    }
  } catch (e) {
    // If logout fails, continue with cleanup
  }

  // Clear any existing session data - comprehensive cleanup
  await page.context().clearCookies();
  await page.evaluate(() => {
    try {
      // Clear all storage
      window.localStorage.clear();
      window.sessionStorage.clear();
      
      // Clear app-specific auth globals
      if (window.ALUMNI_AUTH) {
        window.ALUMNI_AUTH.initialized = false;
        window.ALUMNI_AUTH.profileFetched = null;
        window.ALUMNI_AUTH.currentUserId = null;
        window.ALUMNI_AUTH.authInProgress = false;
        window.ALUMNI_AUTH.lastAuthEvent = null;
        window.ALUMNI_AUTH.lastSessionId = null;
        window.ALUMNI_AUTH.pendingFetch = null;
      }
      
      // Clear Supabase auth state
      if (window.supabase) {
        window.supabase.auth.signOut();
      }
      
      // Clear any legacy localStorage keys
      ['currentUser', 'displayName', 'profileCache', 'alumni_logged_out_sessions'].forEach((key) => {
        try {
          window.localStorage.removeItem(key);
        } catch (_) {}
      });
      
      // Clear Supabase-specific keys
      Object.keys(window.localStorage).forEach((key) => {
        if (key.startsWith('sb-')) {
          try {
            window.localStorage.removeItem(key);
          } catch (_) {}
        }
      });
    } catch (_) {}
  });

  // Navigate to login - ensure clean state via full navigation
  // Use networkidle so React has time to hydrate before we interact
  await page.goto('/login', { waitUntil: 'networkidle' });

  // If we're still on dashboard, the app is redirecting - force logout via Supabase
  const currentUrl = page.url();
  if (currentUrl.includes('/dashboard')) {
    await page.evaluate(() => {
      try {
        if (window.supabase) {
          window.supabase.auth.signOut();
        }
      } catch (e) {}
    });
    await page.goto('/login', { waitUntil: 'networkidle' });
  }

  // Use simple selectors like auth.setup.ts
  const emailInput = page.locator('#email');
  const passwordInput = page.locator('#password');
  const submitButton = page.locator('[data-testid="login-submit-button"]');

  // Wait for form to be visible (using isVisible with catch like auth.setup.ts)
  if (!await emailInput.isVisible({ timeout: 10_000 }).catch(() => false)) {
    throw new Error(`Login page did not load for ${user.email}. Current URL: ${page.url()}`);
  }

  await emailInput.fill(user.email);
  await passwordInput.fill(user.password);
  await submitButton.click();

  // Wait for login response (longer for Firefox/slower browsers)
  await page.waitForTimeout(5000);

  // Check for login error immediately
  const errorLocator = page.locator('[data-testid="login-error-message"]');
  if (await errorLocator.isVisible({ timeout: 2000 }).catch(() => false)) {
    const errorText = await errorLocator.textContent();
    throw new Error(`[E2E] Login failed for ${user.email}: ${errorText}`);
  }

  // Check if still on login page
  const loginUrl = page.url();
  if (loginUrl.includes('/login')) {
    const pageTitle = await page.title();
    const bodyText = await page.locator('body').innerText().catch(() => 'could not read body');
    throw new Error(
      `Login did not redirect for ${user.email}.\nURL: ${loginUrl}\nTitle: ${pageTitle}\nBody snippet: ${bodyText.slice(0, 500)}`
    );
  }

  // Assert we're no longer on login page
  await expect(page).not.toHaveURL(/\/login/, { timeout: 30_000 });
}

export async function loginAsStudent(page: Page) {
  const users = getTestUsers();
  await loginAs(page, users.student);
}

export async function loginAsAlumni(page: Page) {
  const users = getTestUsers();
  await loginAs(page, users.alumni);
}

export async function loginAsEmployer(page: Page) {
  const users = getTestUsers();
  await loginAs(page, users.employer);
}

export async function loginAsAdmin(page: Page) {
  const users = getTestUsers();
  await loginAs(page, users.admin);
}

export async function logout(page: Page) {
  // Try desktop logout button first, then mobile
  const desktopLogout = page.locator('[data-testid="desktop-logout-button"]');
  const mobileLogout = page.locator('[data-testid="mobile-logout-button"]');
  
  const logoutBtn = desktopLogout.or(mobileLogout).first();
  
  if (await logoutBtn.isVisible().catch(() => false)) {
    await logoutBtn.click();
  }
  await page.waitForURL((url) => url.pathname === '/' || url.pathname.includes('/login'), {
    timeout: 15_000,
  });
}

export async function expectLoggedIn(page: Page) {
  await expect(page).not.toHaveURL(/\/login/);
  const nav = visibleMainNav(page);
  await expect(nav).toBeVisible({ timeout: 15_000 });
}

export async function expectLoggedOut(page: Page) {
  await expect(page).toHaveURL(/\/(login|$)/);
}

export async function goToDashboard(page: Page) {
  await page.goto(ROUTES.dashboard);
  await page.waitForLoadState('networkidle');
}

export async function ensureCleanSession(page: Page) {
  await page.context().clearCookies();
  await page.evaluate(() => {
    try {
      window.localStorage.clear();
      window.sessionStorage.clear();
    } catch (_) {}
  });
}
