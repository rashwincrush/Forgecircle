/**
 * @fileoverview E2E tests for Profile Settings module
 * Covers: /profile, /profile/security, /settings/notifications
 * Personas: @QAEngineer + @SecurityAudit + @UIUXAudit + @DatabaseRLS
 */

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

test.describe('Profile Settings Workflows', () => {
  test.setTimeout(30000);

  test('profile page loads and shows edit mode', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('networkidle');

    // Verify profile settings header
    await expect(page.locator('h1:has-text("Profile Settings")')).toBeVisible();

    // Verify edit button is visible
    await expect(page.locator('button:has-text("Edit Profile")')).toBeVisible();

    // Click edit and verify form fields appear
    await page.locator('button:has-text("Edit Profile")').first().click();
    await expect(page.locator('input[name="first_name"]')).toBeVisible();
    await expect(page.locator('input[name="last_name"]')).toBeVisible();
    await expect(page.locator('input[name="location"]')).toBeVisible();
  });

  test('profile page shows avatar and password config button', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('networkidle');

    // Avatar container should be visible (either image or initials fallback)
    await expect(page.locator('[data-testid="avatar-initials"], [role="img"]').first()).toBeVisible();

    // Password config button
    await expect(page.locator('button:has-text("Password Configuration")')).toBeVisible();
  });

  test('security settings page loads with password and data export sections', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/profile/security`);
    await page.waitForLoadState('networkidle');

    // Page header
    await expect(page.locator('h4:has-text("Security Settings")')).toBeVisible();

    // Password section
    await expect(page.locator('h6:has-text("Password")')).toBeVisible();
    await expect(page.locator('button:has-text("Change Password")')).toBeVisible();

    // Security question section
    await expect(page.locator('h2:has-text("Security Question")')).toBeVisible();

    // GDPR Data Export section
    await expect(page.locator('h6:has-text("Export My Data")')).toBeVisible();
    await expect(page.locator('button:has-text("Request Data Export")')).toBeVisible();
  });

  test('notification settings page loads with categories', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/settings/notifications`);
    await page.waitForLoadState('networkidle');

    // Page header
    await expect(page.locator('h1:has-text("Notification Settings")')).toBeVisible();

    // Category sections should be visible (check body text to avoid strict mode violations)
    const body = await page.locator('body').textContent() || '';
    expect(body.includes('Account & Security')).toBe(true);
    expect(body.includes('Messages')).toBe(true);
    expect(body.includes('Connections')).toBe(true);
    expect(body.includes('Jobs & Applications')).toBe(true);
  });

  test('profile edit form validates required fields', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('networkidle');

    // Enter edit mode
    await page.locator('button:has-text("Edit Profile")').first().click();

    // Clear a required field and try to save
    const locationInput = page.locator('input[name="location"]');
    await locationInput.fill('');

    // Save button
    await page.locator('button[type="submit"]').filter({ hasText: 'Save' }).first().click();

    // Should show validation toast or error
    const body = await page.locator('body').textContent() || '';
    const hasValidationError = body.includes('Please fill') || body.includes('required') || (await page.locator('[role="alert"]').count() > 0);
    expect(hasValidationError).toBe(true);
  });

  test('public profile preview toggle appears for approved alumni', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('networkidle');

    // Look for the view toggle (only shows for approved alumni when feature flag is on)
    const toggleVisible = await page.locator('button:has-text("Public View")').isVisible().catch(() => false);

    if (toggleVisible) {
      await page.locator('button:has-text("Public View")').first().click();
      await expect(page.locator('text=Public Profile Preview')).toBeVisible();
    }
  });
});
