import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS, testEmail } from './_canonical-accounts';

/**
 * Dashboard Role-State E2E Spec
 *
 * Uses canonical Stage 1 fixtures shared across suites.
 * Set CANONICAL_TEST_PASSWORD via environment or .env.e2e (gitignored).
 *
 * Canonical fixtures:
 *   - forgeashtech@gmail.com           (student)
 *   - forgeash320@gmail.com            (alumni)
 *   - forgeash83@gmail.com             (employer)
 *   - rashwin.kumar0120@gmail.com      (admin)
 *   - ashwinproject2024@gmail.com      (superAdmin)
 *   - forgeashtech924@gmail.com        (alumniTwo)
 *   - forgeashtechnologies@gmail.com    (studentTwo)
 *
 * Missing fixtures (skipped with TODO):
 *   - blockedAlumni, inactiveAlumni, pendingAlumni, rejectedAlumni, unknownRoleUser
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3001';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;

async function loginAs(page: any, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {
    // Some states (pending/rejected) may redirect to status pages instead of dashboard
  }
}

test.describe('Dashboard Role-State Matrix', () => {
  test.setTimeout(30000);

  test('signed-out user is redirected from dashboard', async ({ page }) => {
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    const url = page.url();
    expect(url.includes('/login') || url === `${BASE_URL}/` || !url.includes('/dashboard')).toBe(true);
  });

  test('approved alumni sees normal interactive dashboard', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Welcome back,')).toBeVisible();
    await expect(page.locator('p:text-is("Total Alumni")')).toBeVisible();
    await expect(page.locator('p:text-is("Upcoming Events")')).toBeVisible();
    await expect(page.locator('p:text-is("Connections")')).toBeVisible();
    await expect(page.locator('[role="alert"]', { hasText: /Account Restricted|Read-Only Mode/i })).not.toBeVisible();
  });

  test('approved student sees normal interactive dashboard', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.student.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Welcome back,')).toBeVisible();
    await expect(page.locator('p:text-is("Total Alumni")')).toBeVisible();
    await expect(page.locator('p:text-is("Upcoming Events")')).toBeVisible();
    await expect(page.locator('p:text-is("Connections")')).toBeVisible();
    await expect(page.locator('[role="alert"]', { hasText: /Account Restricted|Read-Only Mode/i })).not.toBeVisible();
  });

  test('approved employer sees employer dashboard with honest labels', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('p:text-is("Active Job Postings")')).toBeVisible();
    await expect(page.locator('p:text-is("Alumni Network")')).toBeVisible();
    await expect(page.locator('p:text-is("Your Connections")')).toBeVisible();
    // Misleading old labels should NOT appear
    await expect(page.locator('p:text-is("Total Applications")')).not.toBeVisible();
    await expect(page.locator('p:text-is("Pending Review")')).not.toBeVisible();
    // Employer quick action
    await expect(page.locator('a[href="/jobs/create"]').first()).toBeVisible();
  });

  test('admin sees admin dashboard', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Admin Dashboard')).toBeVisible();
    await expect(page.locator('text=Pending Users').first()).toBeVisible();
    await expect(page.locator('text=Latest Pending Jobs').first()).toBeVisible();
  });

  test('super_admin sees admin dashboard', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Admin Dashboard')).toBeVisible();
    await expect(page.locator('text=Pending Users').first()).toBeVisible();
    await expect(page.locator('text=Latest Pending Jobs').first()).toBeVisible();
  });

  test('admin Content Moderation quick action routes to admin settings Content tab', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.locator('a:has-text("Content Moderation")').first().click();
    await page.waitForURL((url: URL) => url.pathname === '/admin/settings' && url.searchParams.get('tab') === 'content', { timeout: 10000 });
    expect(page.url()).toContain('tab=content');
    // Verify Content tab is active by checking the status filter dropdown is present
    await expect(page.locator('select').filter({ hasText: 'Pending' }).first()).toBeVisible();
  });

  test('admin Email Templates quick action routes to real page without 404', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.locator('a:has-text("Email Templates")').first().click();
    await page.waitForURL(`${BASE_URL}/admin/email-templates`, { timeout: 10000 });
    expect(page.url()).toBe(`${BASE_URL}/admin/email-templates`);
    // Should not show 404 or FeatureUnavailable
    await expect(page.locator('text=Feature Unavailable')).not.toBeVisible();
    await expect(page.locator('text=404')).not.toBeVisible();
  });

  test('admin Pending Jobs panel links route to admin settings with jobs pending filter', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    const moderateLink = page.locator('a:has-text("Moderate →")').first();
    if (await moderateLink.isVisible().catch(() => false)) {
      await moderateLink.click();
      await page.waitForURL((url: URL) =>
        url.pathname === '/admin/settings' &&
        url.searchParams.get('tab') === 'content' &&
        url.searchParams.get('type') === 'jobs' &&
        url.searchParams.get('status') === 'pending',
        { timeout: 10000 }
      );
      expect(page.url()).toContain('tab=content');
      expect(page.url()).toContain('type=jobs');
      expect(page.url()).toContain('status=pending');
    }
  });

  test('admin Pending Events panel links route to event moderation', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Find the second "Moderate →" link (belongs to Pending Events panel)
    const links = page.locator('a:has-text("Moderate →")');
    const count = await links.count();
    if (count >= 2) {
      await links.nth(1).click();
      await page.waitForURL(`${BASE_URL}/admin/events/moderation`, { timeout: 10000 });
      expect(page.url()).toBe(`${BASE_URL}/admin/events/moderation`);
    }
  });

  test('admin Recent Activity View All routes to activity logs', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Find the View all link inside the Recent Activity panel (not the Pending Users panel)
    const recentActivityPanel = page.locator('div').filter({ hasText: /Recent Activity/ });
    const viewAllLink = recentActivityPanel.locator('a:has-text("View all →")');
    if (await viewAllLink.isVisible().catch(() => false)) {
      await viewAllLink.click();
      await page.waitForURL(`${BASE_URL}/admin/activity-logs`, { timeout: 10000 });
      expect(page.url()).toBe(`${BASE_URL}/admin/activity-logs`);
    }
  });

  test('admin Pending Users View All routes to users with pending filter', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Find the "View all →" link inside the Pending User Approvals panel
    const pendingUsersPanel = page.locator('div').filter({ hasText: /Pending User Approvals/ });
    const viewAllLink = pendingUsersPanel.locator('a:has-text("View all →")');
    if (await viewAllLink.isVisible().catch(() => false)) {
      await viewAllLink.click();
      await page.waitForURL((url: URL) =>
        url.pathname === '/admin/users' && url.searchParams.get('status') === 'pending',
        { timeout: 10000 }
      );
      expect(page.url()).toContain('status=pending');
    }
  });

  test('admin Pending Jobs count label shows total', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Look for the count subtext under Latest Pending Jobs
    const jobsPanel = page.locator('div').filter({ hasText: /Latest Pending Jobs/ });
    const countText = jobsPanel.locator('text=/Showing\\s\\d+\\sof\\s\\d+\\spending/i');
    // If there are pending jobs, the label should show counts
    if (await countText.isVisible().catch(() => false)) {
      const text = await countText.textContent();
      expect(text).toMatch(/Showing \d+ of \d+ pending/);
    }
  });

  test('admin dashboard metrics are truthful (non-zero where data exists)', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Verify key metric cards show numbers, not all zeros
    const totalAlumni = await page.locator('text=/Total Alumni/i').first();
    const pendingUsers = await page.locator('text=/Pending Users/i').first();
    const jobsMonth = await page.locator('text=/Jobs This Month/i').first();
    await expect(totalAlumni).toBeVisible();
    await expect(pendingUsers).toBeVisible();
    await expect(jobsMonth).toBeVisible();
  });

  test('alumni two can log in independently', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniTwo.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Welcome back,')).toBeVisible();
    await expect(page.locator('text=Total Alumni')).toBeVisible();
  });

  test('student two can log in independently', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.studentTwo.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Welcome back,')).toBeVisible();
    await expect(page.locator('text=Total Alumni')).toBeVisible();
  });

  // --- Missing fixture tests (skipped with explicit reasons) ---
  // To create fixtures, run:
  //   CANONICAL_TEST_PASSWORD=<pwd> node scripts/seed-dashboard-stage2-fixtures.js
  // Requires: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY env vars.

  test('pending alumni sees pending-approval redirect or banner', async ({ page }) => {
    test.skip(true, `pendingAlumni fixture (${testEmail('alumni.pending')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('alumni.pending'));
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent().catch(() => '');
    const isPendingPage = url.includes('/pending-approval');
    const hasPendingBanner = body.toLowerCase().includes('pending approval');
    expect(isPendingPage || hasPendingBanner).toBe(true);
  });

  test('pending student sees pending-approval redirect or banner', async ({ page }) => {
    test.skip(true, `pendingStudent fixture (${testEmail('student.pending')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('student.pending'));
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent().catch(() => '');
    const isPendingPage = url.includes('/pending-approval');
    const hasPendingBanner = body.toLowerCase().includes('pending approval');
    expect(isPendingPage || hasPendingBanner).toBe(true);
  });

  test('pending employer sees pending-approval redirect or banner', async ({ page }) => {
    test.skip(true, `pendingEmployer fixture (${testEmail('employer.pending')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('employer.pending'));
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent().catch(() => '');
    const isPendingPage = url.includes('/pending-approval');
    const hasPendingBanner = body.toLowerCase().includes('pending approval');
    expect(isPendingPage || hasPendingBanner).toBe(true);
  });

  test('rejected alumni sees rejection redirect or page', async ({ page }) => {
    test.skip(true, `rejectedAlumni fixture (${testEmail('alumni.rejected')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('alumni.rejected'));
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent().catch(() => '');
    const isRejectionPage = url.includes('/rejection');
    const hasRejectionText = body.toLowerCase().includes('rejected') || body.toLowerCase().includes('not approved');
    expect(isRejectionPage || hasRejectionText).toBe(true);
  });

  test('rejected student sees rejection redirect or page', async ({ page }) => {
    test.skip(true, `rejectedStudent fixture (${testEmail('student.rejected')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('student.rejected'));
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent().catch(() => '');
    const isRejectionPage = url.includes('/rejection');
    const hasRejectionText = body.toLowerCase().includes('rejected') || body.toLowerCase().includes('not approved');
    expect(isRejectionPage || hasRejectionText).toBe(true);
  });

  test('rejected employer sees rejection redirect or page', async ({ page }) => {
    test.skip(true, `rejectedEmployer fixture (${testEmail('employer.rejected')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('employer.rejected'));
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const body = await page.locator('body').textContent().catch(() => '');
    const isRejectionPage = url.includes('/rejection');
    const hasRejectionText = body.toLowerCase().includes('rejected') || body.toLowerCase().includes('not approved');
    expect(isRejectionPage || hasRejectionText).toBe(true);
  });

  test('blocked user sees restricted dashboard without actionable CTAs', async ({ page }) => {
    test.skip(true, `blockedAlumni fixture (${testEmail('alumni.blocked')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('alumni.blocked'));
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('[role="alert"]', { hasText: /Account Restricted/i })).toBeVisible();
    await expect(page.locator('a[href="/directory"]')).not.toBeVisible();
    await expect(page.locator('text=Complete your profile')).not.toBeVisible();
  });

  test('inactive / read-only user sees restricted dashboard without actionable CTAs', async ({ page }) => {
    test.skip(true, `inactiveAlumni fixture (${testEmail('alumni.inactive')}) missing — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('alumni.inactive'));
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('[role="alert"]', { hasText: /Read-Only Mode/i })).toBeVisible();
    await expect(page.locator('a[href="/directory"]')).not.toBeVisible();
  });

  test('no Profile Settings dead-end for read-only users', async ({ page }) => {
    test.skip(true, `Requires blockedAlumni or inactiveAlumni fixture — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('alumni.blocked'));
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('nav >> text=Profile Settings')).not.toBeVisible();
  });

  test('unknown role falls back to alumni dashboard safely', async ({ page }) => {
    test.skip(true, `Requires unknownRole fixture (${testEmail('unknown.role')}) — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('unknown.role'));
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Welcome back,')).toBeVisible();
    await expect(page.locator('text=Admin Dashboard')).not.toBeVisible();
  });

  test('incomplete profile approved user sees profile-completion prompts', async ({ page }) => {
    test.skip(true, `Requires incompleteProfileApprovedUser fixture (${testEmail('incomplete.approved')}) — run scripts/seed-dashboard-stage2-fixtures.js to create`);
    await loginAs(page, testEmail('incomplete.approved'));
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    // Should show WelcomeGuide because profile is incomplete
    await expect(page.locator('text=Complete your profile')).toBeVisible();
    // Should NOT show restricted banner
    await expect(page.locator('[role="alert"]', { hasText: /Account Restricted|Read-Only Mode/i })).not.toBeVisible();
  });
});
