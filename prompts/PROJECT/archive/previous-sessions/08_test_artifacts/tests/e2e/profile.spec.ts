import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Profile', () => {
  test('profile page loads for alumni', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.profile);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, form').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('profile page has key form fields visible', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.profile);
    await page.waitForLoadState('networkidle');

    const nameField = page.locator('input[name="full_name"], input[name="first_name"], input[placeholder*="name" i]').first();
    await expect(nameField).toBeVisible({ timeout: 15_000 });
  });

  test('profile page has no horizontal overflow', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.profile);
    await page.waitForLoadState('networkidle');
    const overflow = await page.evaluate(() =>
      document.documentElement.scrollWidth > document.documentElement.clientWidth
    );
    expect(overflow).toBe(false);
  });

  test('profile page loads on mobile viewport', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.setViewportSize({ width: 375, height: 812 });
    await page.goto(ROUTES.profile);
    await page.waitForLoadState('networkidle');
    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('user profile page by userId loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="directory-card"]');
    if ((await cards.count()) === 0) {
      test.skip(true, 'No directory users to view profile');
      return;
    }
    await cards.first().click();
    await page.waitForLoadState('networkidle');
    const profile = page.locator('h1, h2').first();
    await expect(profile).toBeVisible({ timeout: 15_000 });
  });
});
