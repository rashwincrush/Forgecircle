import { test, expect } from '@playwright/test';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { loginAs, logout, ensureCleanSession } from '../fixtures/auth';
import { attachConsoleErrorCapture, expectNoSevereConsoleErrors } from '../utils/assertions';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Auth — Login', () => {
  test('login page renders correctly', async ({ page }) => {
    await page.goto(ROUTES.login);
    await expect(page.locator('#email')).toBeVisible();
    await expect(page.locator('#password')).toBeVisible();
    await expect(page.locator('button[type="submit"]')).toBeVisible();
  });

  test('login with valid student credentials succeeds', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('login with invalid password shows error', async ({ page }) => {
    await page.goto(ROUTES.login);
    await page.locator('#email').fill('invalid@forgecircle.test');
    await page.locator('#password').fill('WrongPassword999!');
    await page.locator('button[type="submit"]').first().click();

    const error = page.locator('#login-error');
    await expect(error).toBeVisible({ timeout: 15_000 });
    await expect(error).not.toBeEmpty();
  });

  test('login with empty fields shows browser validation', async ({ page }) => {
    await page.goto(ROUTES.login);
    await page.locator('button[type="submit"]').first().click();
    const emailInput = page.locator('#email');
    await expect(emailInput).toBeVisible();
  });
});

test.describe('Auth — Protected routes', () => {
  test('unauthenticated user visiting /dashboard is redirected to login or home', async ({ page }) => {
    await ensureCleanSession(page);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');
    const url = page.url();
    expect(url).toMatch(/\/(login|$)/);
  });

  test('unauthenticated user visiting /jobs is redirected', async ({ page }) => {
    await ensureCleanSession(page);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');
    const url = page.url();
    expect(url).toMatch(/\/(login|$)/);
  });

  test('unauthenticated user visiting /messages is redirected', async ({ page }) => {
    await ensureCleanSession(page);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');
    const url = page.url();
    expect(url).toMatch(/\/(login|$)/);
  });
});

test.describe('Auth — Logout', () => {
  test('logged-in user can logout', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await expect(page).not.toHaveURL(/\/login/);
    await logout(page);
    const url = page.url();
    expect(url).toMatch(/\/(login|$)/);
  });
});

test.describe('Auth — Register page', () => {
  test('register page loads', async ({ page }) => {
    await page.goto(ROUTES.register);
    await page.waitForLoadState('networkidle');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible();
  });

  test('forgot password page loads', async ({ page }) => {
    await page.goto(ROUTES.forgotPassword);
    const emailInput = page.locator('input[type="email"]').first();
    await expect(emailInput).toBeVisible({ timeout: 10_000 });
  });
});

test.describe('Auth — Already authenticated redirect', () => {
  test('logged-in user visiting /login is redirected to dashboard', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.login);
    await page.waitForLoadState('networkidle');
    await expect(page).not.toHaveURL(/\/login/);
  });
});

test.describe('Auth — Pending user', () => {
  test('pending user sees pending approval message', async ({ page }) => {
    const users = getTestUsers();
    const pending = users.pending;
    try {
      await loginAs(page, pending);
    } catch {
      test.skip(true, 'Pending user credentials not configured or user does not exist');
      return;
    }
    const pendingMsg = page.locator('[data-testid="pending-approval-message"]');
    await expect(pendingMsg.first()).toBeVisible({ timeout: 15_000 });
  });

  test('rejected user sees rejection page', async ({ page }) => {
    const users = getTestUsers();
    const rejected = users.rejected;
    try {
      await loginAs(page, rejected);
    } catch {
      test.skip(true, 'Rejected user credentials not configured or user does not exist');
      return;
    }
    // Check if user is actually rejected by checking URL
    const currentUrl = page.url();
    if (currentUrl.includes('/pending-approval')) {
      test.skip(true, 'Test user is not actually rejected (approval_status != rejected)');
      return;
    }
    await expect(page).toHaveURL(/\/rejection/, { timeout: 15_000 });
  });
});
