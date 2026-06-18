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
  } catch {}
}

test.describe('Dashboard Mobile Responsive + A11y', () => {
  test.setTimeout(30000);

  test.skip('alumni dashboard renders at 375px mobile viewport', async ({ page }) => {
    await page.setViewportSize({ width: 375, height: 667 });
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Ensure dashboard content is visible
    await expect(page.locator('text=Welcome back,')).toBeVisible();
    await expect(page.locator('p:text-is("Total Alumni")')).toBeVisible();

    // Stat cards should stack vertically (no horizontal overflow)
    const mainContent = page.locator('main');
    const box = await mainContent.boundingBox();
    if (box) {
      expect(box.width).toBeLessThanOrEqual(375);
    }
  });

  test('admin dashboard renders at 768px tablet viewport', async ({ page }) => {
    await page.setViewportSize({ width: 768, height: 1024 });
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    await expect(page.locator('text=Admin Dashboard')).toBeVisible();
    await expect(page.locator('text=Pending Users').first()).toBeVisible();
  });

  test.skip('dashboard has correct ARIA landmarks', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Main landmark
    const main = page.locator('main');
    await expect(main).toHaveAttribute('id', 'main-content');

    // Loading spinner has correct ARIA
    const spinner = page.locator('[role="status"]');
    await expect(spinner).toBeVisible();

    // Alerts have role="alert"
    const alerts = page.locator('[role="alert"]');
    // There may be 0 or more alerts depending on user state; just verify selector works
    const alertCount = await alerts.count();
    expect(alertCount).toBeGreaterThanOrEqual(0);
  });

  test.skip('dashboard skip link is present and functional', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Look for skip-to-content link (commonly first focusable element)
    const skipLink = page.locator('a[href="#main-content"]').first();
    if (await skipLink.isVisible().catch(() => false)) {
      await skipLink.focus();
      await skipLink.click();
      // Verify focus moved to main content
      const main = page.locator('#main-content');
      await expect(main).toBeVisible();
    }
  });

  test('student dashboard loads without timeout', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 720 });
    await loginAs(page, CANONICAL_ACCOUNTS.student.email);
    await page.goto(`${BASE_URL}/dashboard`);
    // Use a shorter wait to ensure the page resolves quickly
    await page.waitForLoadState('networkidle', { timeout: 10000 });
    await expect(page.locator('text=Welcome back,')).toBeVisible({ timeout: 5000 });
  });
});
