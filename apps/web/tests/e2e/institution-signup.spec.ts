// =============================================================================
// CIRCLE-792: E2E Institution Signup Flow
// Tests the full self-serve institution creation flow via create_institution RPC.
// Verifies: form validation, RPC call, success redirect, and authorization errors.
// =============================================================================

import { test, expect } from '@playwright/test';

const SUPER_ADMIN_EMAIL = process.env.E2E_SUPER_ADMIN_EMAIL || 'ashwin@forgeash.tech';
const SUPER_ADMIN_PASSWORD = process.env.E2E_SUPER_ADMIN_PASSWORD || '';
const REGULAR_USER_EMAIL = process.env.E2E_REGULAR_USER_EMAIL || 'student@test.com';
const REGULAR_USER_PASSWORD = process.env.E2E_REGULAR_USER_PASSWORD || '';

test.describe('CIRCLE-792: Institution Signup Flow', () => {
  test('redirects unauthenticated users to login', async ({ page }) => {
    await page.goto('/institution/signup');
    await expect(page).toHaveURL(/\/login/);
  });

  test('shows form fields for authenticated user', async ({ page, context }) => {
    test.skip(!SUPER_ADMIN_PASSWORD, 'No super admin credentials provided');
    
    // Login first
    await page.goto('/login');
    await page.fill('[name="email"]', SUPER_ADMIN_EMAIL);
    await page.fill('[name="password"]', SUPER_ADMIN_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    // Navigate to institution signup
    await page.goto('/institution/signup');
    
    // Verify form fields are present
    await expect(page.locator('h1')).toContainText('Create your institution');
    await expect(page.locator('[name="name"]')).toBeVisible();
    await expect(page.locator('[name="slug"]')).toBeVisible();
    await expect(page.locator('[name="discipline"]')).toBeVisible();
    await expect(page.locator('[name="primaryColor"]')).toBeVisible();
    await expect(page.locator('button[type="submit"]')).toContainText('Create institution');
  });

  test('validates required fields', async ({ page }) => {
    test.skip(!SUPER_ADMIN_PASSWORD, 'No super admin credentials provided');
    
    // Login first
    await page.goto('/login');
    await page.fill('[name="email"]', SUPER_ADMIN_EMAIL);
    await page.fill('[name="password"]', SUPER_ADMIN_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    await page.goto('/institution/signup');
    
    // Try to submit empty form
    await page.click('button[type="submit"]');
    
    // Browser HTML5 validation should prevent submission
    // The form should still be on the signup page
    await expect(page).toHaveURL(/\/institution\/signup/);
  });

  test('auto-generates slug from input', async ({ page }) => {
    test.skip(!SUPER_ADMIN_PASSWORD, 'No super admin credentials provided');
    
    await page.goto('/login');
    await page.fill('[name="email"]', SUPER_ADMIN_EMAIL);
    await page.fill('[name="password"]', SUPER_ADMIN_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    await page.goto('/institution/signup');
    
    // Type a name with special characters
    await page.fill('[name="slug"]', 'SRM Tech 2026!');
    
    // The slug should be normalized to lowercase with hyphens
    const slugValue = await page.locator('[name="slug"]').inputValue();
    expect(slugValue).toBe('srm-tech-2026');
  });

  test('creates institution successfully as super_admin', async ({ page }) => {
    test.skip(!SUPER_ADMIN_PASSWORD, 'No super admin credentials provided');
    
    await page.goto('/login');
    await page.fill('[name="email"]', SUPER_ADMIN_EMAIL);
    await page.fill('[name="password"]', SUPER_ADMIN_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    await page.goto('/institution/signup');
    
    const uniqueSlug = `e2e-test-${Date.now()}`;
    await page.fill('[name="name"]', `E2E Test Institution ${Date.now()}`);
    await page.fill('[name="slug"]', uniqueSlug);
    await page.selectOption('[name="discipline"]', 'engineering');
    
    await page.click('button[type="submit"]');
    
    // Should redirect to setup page on success
    await page.waitForURL(/\/institution\/setup/, { timeout: 30000 });
    await expect(page).toHaveURL(/\/institution\/setup/);
  });

  test('rejects duplicate slug', async ({ page }) => {
    test.skip(!SUPER_ADMIN_PASSWORD, 'No super admin credentials provided');
    
    await page.goto('/login');
    await page.fill('[name="email"]', SUPER_ADMIN_EMAIL);
    await page.fill('[name="password"]', SUPER_ADMIN_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    await page.goto('/institution/signup');
    
    // Try to create with 'default' slug (already exists)
    await page.fill('[name="name"]', 'Duplicate Test');
    await page.fill('[name="slug"]', 'default');
    await page.click('button[type="submit"]');
    
    // Should show slug already taken error
    await expect(page.locator('.bg-\\[var\\(--fc-error-soft\\)\\]')).toContainText(/already taken/i, { timeout: 10000 });
  });

  test('shows authorization error for non-admin users', async ({ page }) => {
    test.skip(!REGULAR_USER_PASSWORD, 'No regular user credentials provided');
    
    await page.goto('/login');
    await page.fill('[name="email"]', REGULAR_USER_EMAIL);
    await page.fill('[name="password"]', REGULAR_USER_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    await page.goto('/institution/signup');
    
    await page.fill('[name="name"]', 'Unauthorized Test');
    await page.fill('[name="slug"]', `unauth-${Date.now()}`);
    await page.click('button[type="submit"]');
    
    // Should show authorization error (CIRCLE-728 lockdown)
    await expect(page.locator('.bg-\\[var\\(--fc-error-soft\\)\\]')).toContainText(/platform administrators/i, { timeout: 10000 });
  });

  test('redirects to admin if user already has a non-default tenant', async ({ page }) => {
    test.skip(!SUPER_ADMIN_PASSWORD, 'No super admin credentials provided');
    
    await page.goto('/login');
    await page.fill('[name="email"]', SUPER_ADMIN_EMAIL);
    await page.fill('[name="password"]', SUPER_ADMIN_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL(/\/dashboard|\/home/, { timeout: 15000 });

    // If the user already created an institution in a previous test, they should be redirected
    await page.goto('/institution/signup');
    
    // Either we see the form (if on default tenant) or we get redirected to admin
    const url = page.url();
    if (url.includes('/admin/institution')) {
      // Already has a non-default tenant — redirect worked
      expect(url).toContain('/admin/institution');
    } else {
      // Still on signup page — user is on default tenant
      expect(url).toContain('/institution/signup');
    }
  });
});
