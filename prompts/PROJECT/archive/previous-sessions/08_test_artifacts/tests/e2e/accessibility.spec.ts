/**
 * Accessibility checks using @axe-core/playwright.
 * Only critical/serious violations fail tests.
 */
import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { checkA11y } from '../utils/accessibility';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Accessibility — Public pages', () => {
  test('login page has no critical a11y violations', async ({ page }) => {
    await page.goto(ROUTES.login);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('register page has no critical a11y violations', async ({ page }) => {
    await page.goto(ROUTES.register);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });
});

test.describe('Accessibility — Authenticated pages', () => {
  test('dashboard has no critical a11y violations', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('directory page has no critical a11y violations', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('jobs page has no critical a11y violations', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('events page has no critical a11y violations', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('mentorship page has no critical a11y violations', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.mentorship);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('messages page has no critical a11y violations', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });

  test('admin dashboard has no critical a11y violations', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await checkA11y(page);
  });
});

test.describe('Accessibility — Keyboard navigation', () => {
  test('login form is keyboard navigable', async ({ page }) => {
    await page.goto(ROUTES.login);
    await page.keyboard.press('Tab');
    const focusedTag = await page.evaluate(() => document.activeElement?.tagName?.toLowerCase());
    expect(['input', 'button', 'a', 'select', 'textarea']).toContain(focusedTag);
  });

  test('mobile nav closes on Escape', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.setViewportSize({ width: 375, height: 812 });
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');

    const hamburger = page.locator('button[aria-label*="menu" i]').first();
    if (!(await hamburger.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.skip(true, 'Hamburger not found on mobile');
      return;
    }
    await hamburger.click();
    await page.waitForTimeout(200);
    await page.keyboard.press('Escape');
    await page.waitForTimeout(200);

    const mobileNav = page.locator('#mobile-nav');
    const isHidden = await mobileNav.evaluate((el) => {
      const s = window.getComputedStyle(el);
      return el.getAttribute('aria-hidden') === 'true' || s.visibility === 'hidden' || s.display === 'none';
    }).catch(() => true);
    expect(isHidden).toBe(true);
  });
});
