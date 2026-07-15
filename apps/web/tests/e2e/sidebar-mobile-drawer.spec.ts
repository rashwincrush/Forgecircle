import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * FC-007 P4 fix: Mobile drawer open/close behavior E2E tests.
 * Covers: hamburger toggle, overlay click-to-close, escape key close,
 * route change auto-close, focus management, sidebar slide-in animation.
 */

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
  } catch { /* ignore navigation timeout */ }
}

test.describe('Sidebar Mobile Drawer Behavior (FC-007)', () => {
  test.setTimeout(30000);

  test.beforeEach(async ({ page }) => {
    // Set mobile viewport for all tests in this suite
    await page.setViewportSize({ width: 375, height: 812 });
  });

  test('hamburger button opens mobile drawer', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Sidebar should not have mobile-open class initially
    const aside = page.locator('aside.v3-sidebar');
    await expect(aside).not.toHaveClass(/mobile-open/);

    // Click hamburger toggle in header
    const hamburger = page.locator('button[aria-label="Open navigation menu"]').first();
    await expect(hamburger).toBeVisible();
    await hamburger.click();
    await page.waitForTimeout(300);

    // Sidebar should now have mobile-open class
    await expect(aside).toHaveClass(/mobile-open/);

    // Overlay should be visible
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).toBeVisible();
  });

  test('hamburger button toggles to X icon when drawer is open', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Initially shows "Open navigation menu" (hamburger)
    const openBtn = page.locator('button[aria-label="Open navigation menu"]').first();
    await expect(openBtn).toBeVisible();

    await openBtn.click();
    await page.waitForTimeout(300);

    // Now should show "Close navigation menu" (X icon)
    const closeBtn = page.locator('button[aria-label="Close navigation menu"]').first();
    await expect(closeBtn).toBeVisible();
  });

  test('clicking overlay closes mobile drawer', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Open drawer
    await page.locator('button[aria-label="Open navigation menu"]').first().click();
    await page.waitForTimeout(300);
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).toBeVisible();

    // Click overlay to close — click the right portion (visible area to the right of the 280px sidebar)
    await page.locator('[data-testid="sidebar-mobile-overlay"]').click({ position: { x: 320, y: 400 } });
    await page.waitForTimeout(300);

    // Drawer should be closed
    const aside = page.locator('aside.v3-sidebar');
    await expect(aside).not.toHaveClass(/mobile-open/);
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).not.toBeVisible();
  });

  test('pressing Escape closes mobile drawer', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Open drawer
    await page.locator('button[aria-label="Open navigation menu"]').first().click();
    await page.waitForTimeout(300);
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).toBeVisible();

    // Press Escape
    await page.keyboard.press('Escape');
    await page.waitForTimeout(300);

    // Drawer should be closed
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).not.toBeVisible();
  });

  test('navigating to a new route auto-closes mobile drawer', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Open drawer
    await page.locator('button[aria-label="Open navigation menu"]').first().click();
    await page.waitForTimeout(300);
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).toBeVisible();

    // Click a nav item inside the drawer
    await page.locator('aside a[data-testid="nav-home"]').click();
    await page.waitForTimeout(500);

    // Drawer should auto-close on route change
    await expect(page.locator('[data-testid="sidebar-mobile-overlay"]')).not.toBeVisible();
  });

  test('hamburger button has correct aria-expanded state', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    const hamburger = page.locator('button[aria-controls="mobile-nav"]').first();
    await expect(hamburger).toHaveAttribute('aria-expanded', 'false');

    await hamburger.click();
    await page.waitForTimeout(300);

    await expect(hamburger).toHaveAttribute('aria-expanded', 'true');
  });

  test('overlay has aria-hidden="true"', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    await page.locator('button[aria-label="Open navigation menu"]').first().click();
    await page.waitForTimeout(300);

    const overlay = page.locator('[data-testid="sidebar-mobile-overlay"]');
    await expect(overlay).toHaveAttribute('aria-hidden', 'true');
  });

  test('nav items are visible and clickable inside mobile drawer', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    await page.locator('button[aria-label="Open navigation menu"]').first().click();
    await page.waitForTimeout(300);

    // Nav items should be visible inside the drawer
    await expect(page.locator('aside a[data-testid="nav-home"]')).toBeVisible();
  });

  test('skip-to-content link is visible on focus on mobile', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Tab to the skip link (should be the first focusable element)
    await page.keyboard.press('Tab');
    await page.waitForTimeout(100);

    // The skip link should be focused and visible
    const skipLink = page.locator('.v3-skip-link');
    await expect(skipLink).toBeFocused();
    await expect(skipLink).toBeVisible();
  });
});
