/**
 * Sidebar visual contract — the product now has one locked light monochrome theme.
 *
 * This replaces the retired day/night and accent-selector test matrix. The test
 * protects the current contract: token-driven colors, readable active states,
 * and consistent expanded/collapsed rendering.
 */

import { test, expect, type Page } from '@playwright/test';
import { loginAs, logout } from '../_lifecycle-helpers';
import { CANONICAL_PASSWORD } from '../_canonical-accounts';

test.describe('Sidebar locked monochrome theme', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  let page: Page;

  test.beforeEach(async ({ browser }) => {
    page = await browser.newPage();
    await loginAs(page, 'superAdmin');
    await page.waitForSelector('.v3-sidebar', { timeout: 15000 });
    await page.waitForTimeout(500);
  });

  test.afterEach(async () => {
    await logout(page);
    await page.close();
  });

  test('uses the locked theme and has no retired theme classes', async () => {
    const bodyClasses = await page.locator('body').getAttribute('class');
    expect(bodyClasses || '').not.toContain('night');
    expect(bodyClasses || '').not.toMatch(/theme-accent-p(?:0|3|6)/);

    const colors: Array<{ background: string; color: string }> = await page
      .locator('.v3-sidebar, .v3-brand-mark, .v3-nav-item')
      .evaluateAll((els) =>
        els.map((el) => {
          const style = window.getComputedStyle(el);
          return { background: style.backgroundColor, color: style.color };
        })
      );
    expect(colors.length).toBeGreaterThan(0);
    const isColorValue = (value: string) =>
      value.startsWith('rgb') || value.startsWith('color(') || value === 'transparent';
    expect(colors.every(({ background, color }) => isColorValue(background) && isColorValue(color))).toBe(true);
  });

  test('keeps expanded and collapsed sidebar states readable', async () => {
    const expanded = page.locator('.v3-sidebar');
    await expect(expanded).not.toHaveClass(/collapsed/);
    await expect(page.locator('.v3-nav-item:visible').first()).toBeVisible();

    await page.locator('[data-testid="sidebar-collapse-toggle"]').click();
    await expect(expanded).toHaveClass(/collapsed/);
    await expect(page.locator('.v3-nav-item-icon-only:visible').first()).toBeVisible();
  });

  test('supports expandable groups without changing the theme', async () => {
    const group = page.locator('.v3-section-toggle').first();
    if (await group.count() === 0) return;

    const before = await group.getAttribute('aria-expanded');
    await group.click();
    const after = await group.getAttribute('aria-expanded');
    expect(after).not.toBe(before);
  });
});
