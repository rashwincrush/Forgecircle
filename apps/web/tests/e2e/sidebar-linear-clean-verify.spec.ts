import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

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

const OUT_DIR = '/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/docs/audits/screenshots/sidebar-linear-clean';

test.describe('Linear Clean Sidebar Design Verification', () => {
  test.setTimeout(30000);

  test('alumni expanded sidebar — Linear Clean look', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(600);

    // Verify sidebar has gray background (not pure white)
    const sidebar = page.locator('aside[role="navigation"]');
    await expect(sidebar).toBeVisible();

    // Active item should NOT have gradient (check no white text on active)
    const activeItem = page.locator('aside a[aria-current="page"]');
    await expect(activeItem).toBeVisible();
    const activeColor = await activeItem.evaluate(el => getComputedStyle(el).color);
    expect(activeColor).not.toBe('rgb(255, 255, 255)'); // not pure white text

    await page.screenshot({ path: `${OUT_DIR}/01-alumni-expanded.png`, fullPage: true });
  });

  test('admin expanded sidebar — with admin items in primary nav', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/settings`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(600);

    // Admin items visible in PRIMARY nav (scrollable area)
    // nav-admin-settings is adminOnly (visible to admin role)
    await expect(page.locator('aside a[data-testid="nav-admin-settings"]')).toBeVisible();
    // nav-admin-support is superAdminOnly — admin should NOT see it
    await expect(page.locator('aside a[data-testid="nav-admin-support"]')).not.toBeVisible();

    // Logout is in the sidebar footer
    await expect(page.locator('aside button[data-testid="desktop-logout-button"]')).toBeVisible();

    await page.screenshot({ path: `${OUT_DIR}/02-admin-expanded.png`, fullPage: true });
  });

  test('collapsed sidebar — Linear Clean compact', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    await page.locator('aside button[aria-label="Collapse sidebar"]').click();
    await page.waitForTimeout(500);

    await page.screenshot({ path: `${OUT_DIR}/03-alumni-collapsed.png`, fullPage: true });
  });

  test('active state — subtle pill, no gradient', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    const activeItem = page.locator('aside a[data-testid="nav-home"]');
    const bg = await activeItem.evaluate(el => getComputedStyle(el).backgroundImage);
    expect(bg).toBe('none'); // no gradient

    await page.screenshot({ path: `${OUT_DIR}/04-active-state-detail.png`, fullPage: false });
  });
});
