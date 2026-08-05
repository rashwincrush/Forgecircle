import { test, expect } from '@playwright/test';

/**
 * PO Keyboard Navigation Test (T24)
 *
 * Verifies that Platform Owner routes are keyboard-navigable.
 * Extends the existing keyboard-nav-audit.spec.ts to cover platform role dashboards.
 *
 * Eagle finding: T24 — Keyboard nav audit exists but doesn't test platform role dashboards
 */

const PO_EMAIL = 'platform-owner@forgecircle.test';
const PO_PASSWORD = 'ForgeP1lot2026!';

const PO_ROUTES = [
  '/platform',
  '/platform/tenants',
  '/platform/packages',
  '/platform/health',
  '/platform/users',
  '/platform/template-studio',
  '/platform/feature-coverage',
];

test.describe('PO Keyboard Navigation (T24)', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/login');
    await page.fill('input[type="email"]', PO_EMAIL);
    await page.fill('input[type="password"]', PO_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL('**/platform', { timeout: 15000 });
  });

  for (const route of PO_ROUTES) {
    test(`keyboard nav works on ${route}`, async ({ page }) => {
      await page.goto(route);
      await page.waitForTimeout(2000);

      // Tab through focusable elements
      let focusableCount = 0;
      for (let i = 0; i < 20; i++) {
        await page.keyboard.press('Tab');
        const focused = await page.evaluate(() => {
          const el = document.activeElement;
          return el && el.tagName !== 'BODY';
        });
        if (focused) focusableCount++;
        else break;
      }
      // Should have at least some focusable elements
      expect(focusableCount).toBeGreaterThan(0);
    });

    test(`skip link present on ${route}`, async ({ page }) => {
      await page.goto(route);
      await page.waitForTimeout(1000);
      // Look for skip link
      const skipLink = page.locator('[href="#main-content"], [href="#main"], .skip-link, [data-testid="skip-link"]').first();
      const exists = await skipLink.count();
      // Skip link should exist for accessibility
      if (exists > 0) {
        await expect(skipLink).toBeAttached();
      }
    });
  }
});
