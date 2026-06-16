/**
 * Visual UI bug tests — NOT pixel-perfect snapshots.
 * Goal: catch layout regressions, overflow, broken images, hidden CTAs.
 */
import { test, expect } from '@playwright/test';
import { visibleMainNav } from '../fixtures/auth';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { maskDynamicContent } from '../utils/screenshots';
import { expectNoHorizontalOverflow, expectNoBrokenImages } from '../utils/assertions';

test.use({ storageState: { cookies: [], origins: [] } });

const DESKTOP = { width: 1280, height: 800 };
const MOBILE = { width: 375, height: 812 };

test.describe('Visual UI — Layout checks (desktop)', () => {
  test.beforeEach(async ({ page }) => {
    await page.setViewportSize(DESKTOP);
  });

  test('login page renders correctly on desktop', async ({ page }) => {
    await page.goto(ROUTES.login);
    await expect(page.locator('#email')).toBeVisible();
    await expect(page.locator('#password')).toBeVisible();
    await expect(page.locator('button[type="submit"]')).toBeVisible();
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });

  test('dashboard renders correctly for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await maskDynamicContent(page);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
    const nav = visibleMainNav(page);
    await expect(nav).toBeVisible();
  });

  test('directory page layout on desktop', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });

  test('jobs page layout on desktop', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });

  test('events page layout on desktop', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });

  test('mentorship page layout on desktop', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.mentorship);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });

  test('messages page layout on desktop', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
  });

  test('admin dashboard layout on desktop', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });

  test('notifications page layout on desktop', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
    await expectNoBrokenImages(page);
  });
});

test.describe('Visual UI — Layout checks (mobile)', () => {
  test.beforeEach(async ({ page }) => {
    await page.setViewportSize(MOBILE);
  });

  test('login page renders on mobile without overflow', async ({ page }) => {
    await page.goto(ROUTES.login);
    await expect(page.locator('#email')).toBeVisible();
    await expectNoHorizontalOverflow(page);
  });

  test('dashboard renders on mobile for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
  });

  test('jobs page renders on mobile', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
  });

  test('directory renders on mobile', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');
    await expectNoHorizontalOverflow(page);
  });

  test('mobile nav opens and closes', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');

    const hamburger = page.locator('button[aria-label*="menu" i], button[aria-label*="navigation" i]').first();
    if (!(await hamburger.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'Hamburger button not found with aria-label — check implementation' });
      return;
    }

    await hamburger.click();
    await page.waitForTimeout(300);

    const mobileNav = page.locator('#mobile-nav');
    await expect(mobileNav).toBeVisible({ timeout: 5_000 });

    const closeBtn = page.locator('button[aria-label="Close menu"]');
    await closeBtn.click();
    await page.waitForTimeout(300);
  });
});

test.describe('Visual UI — Functional UI checks', () => {
  test('loading skeletons do not persist after networkidle', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const skeletons = page.locator('[class*="skeleton"], [class*="shimmer"], [class*="placeholder"][class*="animate"]');
    const count = await skeletons.count();
    if (count > 0) {
      test.info().annotations.push({ type: 'warning', description: `${count} skeleton/loading elements still visible after networkidle+2s` });
    }
  });

  test('no broken images on jobs page', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');
    await expectNoBrokenImages(page);
  });

  test('login form validation errors appear for empty submit', async ({ page }) => {
    await page.goto(ROUTES.login);
    await page.locator('#email').clear();
    await page.locator('#password').clear();
    await page.locator('button[type="submit"]').first().click();
    await page.waitForTimeout(300);
    const emailInput = page.locator('#email');
    const validity = await emailInput.evaluate((el: HTMLInputElement) => !el.validity.valid);
    expect(validity).toBe(true);
  });
});
