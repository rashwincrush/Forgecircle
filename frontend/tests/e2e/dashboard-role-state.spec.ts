import { test, expect } from '@playwright/test';

/**
 * Dashboard Role-State E2E Skeleton
 *
 * These tests verify dashboard rendering and interactivity for each
 * major user state: blocked, inactive/read-only, approved alumni,
 * approved employer, admin, and super_admin.
 *
 * TODO: These tests require test accounts with the following states:
 *   - blockedAlumni: approval_status='approved', is_active=false, blocked_at set
 *   - inactiveAlumni: approval_status='approved', is_active=false, blocked_at null
 *   - approvedAlumni: approval_status='approved', is_active=true
 *   - approvedStudent: approval_status='approved', is_active=true, role='student'
 *   - approvedEmployer: approval_status='approved', is_active=true, role='employer'
 *   - admin: role='admin'
 *   - superAdmin: role='super_admin'
 *
 * Once fixtures are available, replace the login steps with the helper
 * and remove the conditional expect blocks.
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3001';

async function loginAs(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[name="email"], input[type="email"]').first().fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(3000);
}

test.describe('Dashboard Role-State Matrix', () => {
  test.setTimeout(30000);

  test('blocked user sees restricted dashboard without actionable CTAs', async ({ page }) => {
    // TODO: Replace with blockedAlumni fixture login
    // await loginAs(page, 'blocked.alumni@test.local', 'TestPass123!');
    test.skip(true, 'Blocked test account not yet available');

    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Restricted banner should be visible
    await expect(page.locator('[role="alert"]', { hasText: /Account Restricted/i })).toBeVisible();

    // Quick Actions should NOT be visible
    await expect(page.locator('a[href="/directory"]')).not.toBeVisible();
    await expect(page.locator('a[href="/mentorship"]')).not.toBeVisible();

    // WelcomeGuide should NOT be visible
    await expect(page.locator('text=Complete your profile')).not.toBeVisible();

    // Profile Settings nav link should NOT be visible for blocked users
    await expect(page.locator('nav >> text=Profile Settings')).not.toBeVisible();
  });

  test('inactive / read-only user sees restricted dashboard without actionable CTAs', async ({ page }) => {
    // TODO: Replace with inactiveAlumni fixture login
    // await loginAs(page, 'inactive.alumni@test.local', 'TestPass123!');
    test.skip(true, 'Inactive test account not yet available');

    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Read-only banner should be visible
    await expect(page.locator('[role="alert"]', { hasText: /Read-Only Mode/i })).toBeVisible();

    // Quick Actions should NOT be visible
    await expect(page.locator('a[href="/directory"]')).not.toBeVisible();

    // Profile Settings nav link should NOT be visible
    await expect(page.locator('nav >> text=Profile Settings')).not.toBeVisible();
  });

  test('approved alumni sees normal interactive dashboard', async ({ page }) => {
    // TODO: Replace with approvedAlumni fixture login
    // await loginAs(page, 'approved.alumni@test.local', 'TestPass123!');
    test.skip(true, 'Approved alumni test account not yet available');

    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Welcome banner
    await expect(page.locator('text=Welcome back,')).toBeVisible();

    // Quick Actions visible
    await expect(page.locator('a[href="/directory"]')).toBeVisible();
    await expect(page.locator('a[href="/mentorship"]')).toBeVisible();

    // Profile Settings nav link visible
    await expect(page.locator('nav >> text=Profile Settings')).toBeVisible();

    // Restricted banner should NOT be visible
    await expect(page.locator('[role="alert"]', { hasText: /Account Restricted|Read-Only Mode/i })).not.toBeVisible();
  });

  test('approved employer sees employer dashboard with honest labels', async ({ page }) => {
    // TODO: Replace with approvedEmployer fixture login
    // await loginAs(page, 'approved.employer@test.local', 'TestPass123!');
    test.skip(true, 'Approved employer test account not yet available');

    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Employer-specific greeting or labels
    await expect(page.locator('text=Active Job Postings')).toBeVisible();
    await expect(page.locator('text=Alumni Network')).toBeVisible();
    await expect(page.locator('text=Your Connections')).toBeVisible();

    // Misleading old labels should NOT appear
    await expect(page.locator('text=Total Applications')).not.toBeVisible();
    await expect(page.locator('text=Pending Review')).not.toBeVisible();

    // Employer quick actions
    await expect(page.locator('a[href="/jobs/create"]')).toBeVisible();
  });

  test('admin sees admin dashboard', async ({ page }) => {
    // TODO: Replace with admin fixture login
    // await loginAs(page, 'admin@test.local', 'TestPass123!');
    test.skip(true, 'Admin test account not yet available');

    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Admin dashboard markers
    await expect(page.locator('text=Pending Users')).toBeVisible();
    await expect(page.locator('text=Pending Jobs')).toBeVisible();
  });

  test('super_admin sees admin dashboard', async ({ page }) => {
    // TODO: Replace with superAdmin fixture login
    // await loginAs(page, 'superadmin@test.local', 'TestPass123!');
    test.skip(true, 'Super admin test account not yet available');

    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Same admin dashboard as admin role
    await expect(page.locator('text=Pending Users')).toBeVisible();
    await expect(page.locator('text=Pending Jobs')).toBeVisible();
  });
});
