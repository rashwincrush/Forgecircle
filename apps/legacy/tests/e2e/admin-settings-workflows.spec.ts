/**
 * @fileoverview E2E tests for Admin Settings and related sub-modules
 * Covers: Admin Settings tabs, Activity Logs, Data Tools, Analytics
 * Personas: @QAEngineer + @SecurityAudit + @UIUXAudit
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

test.describe('Admin Settings Workflows', () => {
  test.setTimeout(30000);

  test('admin settings page loads with tabs', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/settings`);
    await page.waitForLoadState('domcontentloaded');

    // Verify tab labels are visible (match actual UI tab names)
    await expect(page.getByRole('tab', { name: 'Users' })).toBeVisible({ timeout: 10000 });
    await expect(page.getByRole('tab', { name: 'Content' })).toBeVisible();
    await expect(page.getByRole('tab', { name: 'News' })).toBeVisible();
    await expect(page.getByRole('tab', { name: 'Email' })).toBeVisible();
    await expect(page.getByRole('tab', { name: 'Mentors' })).toBeVisible();
  });

  test.skip('activity logs page loads with filters', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/activity-logs`);
    await page.waitForLoadState('networkidle');

    // Verify page title and filter controls
    await expect(page.locator('h1:has-text("Activity Logs")')).toBeVisible();
    await expect(page.locator('input[placeholder*="User, action, or entity"]')).toBeVisible();
    await expect(page.locator('text=Filters')).toBeVisible();
  });

  test('data tools page loads and shows validation UI', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/data-tools`);
    await page.waitForLoadState('networkidle');

    // Verify header and run button
    await expect(page.locator('h1:has-text("Data Tools")')).toBeVisible();
    await expect(page.locator('button:has-text("Run Validation")')).toBeVisible();
    await expect(page.locator('text=Validate data integrity')).toBeVisible();
  });

  test('analytics page loads with metric cards', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/analytics`);
    await page.waitForLoadState('networkidle');

    // Verify analytics header and common KPIs
    await expect(page.locator('h1:has-text("Analytics")')).toBeVisible();
    await expect(page.locator('text=Total Alumni')).toBeVisible();
    await expect(page.locator('text=Active Users')).toBeVisible();
  });

  test('super admin feedback page is gated', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/feedback`);
    await page.waitForLoadState('networkidle');

    // Admin (non-super) should see access denied or be redirected
    const hasAccessDenied = await page.locator('text=Access Denied').isVisible().catch(() => false);
    const hasFeedback = await page.locator('text=Feedback').first().isVisible().catch(() => false);
    expect(hasAccessDenied || !hasFeedback).toBeTruthy();
  });

  test('admin route guards redirect non-admin users', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/admin/settings`);
    await page.waitForLoadState('networkidle');

    // Should not see admin settings content
    const hasAdminSettings = await page.locator('text=Admin Settings').first().isVisible().catch(() => false);
    const onDashboard = page.url().includes('/dashboard');
    expect(!hasAdminSettings || onDashboard).toBeTruthy();
  });
});
