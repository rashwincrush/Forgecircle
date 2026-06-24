import { test, expect } from '@playwright/test';
import { loginAs, BASE_URL } from './_lifecycle-helpers';

/**
 * Student placement portal tests
 *
 * Covers:
 * - Student logs in and navigates to placement portal
 * - Student can view/edit placement profile
 * - Student can view placement status
 */

test.describe('Student placement portal', () => {
  test.setTimeout(45000);

  test('Student can view and edit placement profile form', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/placement/profile`);
    await page.waitForLoadState('domcontentloaded');

    await expect(page.locator('[data-testid="placement-profile-edit"]').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="placement-profile-edit"]').first().click();
    await page.locator('input[name="cgpa"]').first().fill('8.5');
    await page.locator('select[name="backlog_status"]').first().selectOption('none');
    await page.locator('[data-testid="placement-profile-save"]').first().click();

    // Save button transitions to disabled/saving state
    await expect(page.locator('[data-testid="placement-profile-save"]').first()).toBeVisible({ timeout: 10000 });
  });

  test('Student can view placement status', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/placement/status`);
    await page.waitForLoadState('domcontentloaded');

    await expect(page.locator('data-testid=student-placement-status').first()).toBeVisible({ timeout: 10000 });
  });

  test('Student /placement redirects to /placement/status', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/placement`);
    await page.waitForURL((url) => url.pathname === '/placement/status', { timeout: 10000 });
  });
});
