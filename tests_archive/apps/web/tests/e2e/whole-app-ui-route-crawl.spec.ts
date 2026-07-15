import { test, expect, Page } from '@playwright/test';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Whole-app UI route crawl (human-like).
 *
 * Rules:
 * - Use browser navigation and visible UI state only.
 * - No direct API calls from the test to assert page content.
 * - Verify that each role can reach its allowed routes and is blocked from disallowed routes.
 */

function getEnv() {
  return {
    password: process.env.CANONICAL_TEST_PASSWORD || '',
  };
}

async function login(page: Page, email: string, password: string) {
  await page.goto('/login');
  await page.fill('input[type="email"]', email);
  await page.fill('input[type="password"]', password);
  await page.click('button[type="submit"]');
  await page.waitForURL(/\/((alumni|student|employer|admin|super-admin|placement)-dashboard|dashboard|complete-profile|approval-pending|pending-approval|rejection)/, { timeout: 10000 });
}

async function expectBlocked(page: Page, route: string, allowedText: RegExp, forbiddenText: RegExp) {
  await page.goto(route);
  await page.waitForLoadState('networkidle');
  await expect(page.locator('body')).toContainText(allowedText);
  await expect(page.locator('body')).not.toContainText(forbiddenText);
}

test.describe('Whole-App UI Route Crawl', () => {
  test.setTimeout(30000);

  test.beforeAll(() => {
    const env = getEnv();
    test.skip(!env.password, 'Missing canonical test password');
  });

  test('anonymous can reach public routes and is redirected from /dashboard', async ({ page }) => {
    await page.goto('/');
    await expect(page.locator('body')).toContainText(/Alumni|Networking|Directory|Jobs/i);

    await page.goto('/login');
    await expect(page.locator('input[type="email"]')).toBeVisible();

    await page.goto('/register');
    await expect(page.locator('text=Create your account')).toBeVisible();

    await page.goto('/about');
    await expect(page.locator('body')).toContainText(/About/i);

    await page.goto('/dashboard');
    await page.waitForURL(/\/login|\/$/, { timeout: 10000 });
  });

  test('alumni can reach dashboard, directory, jobs, profile and feature-flagged routes load', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.alumni.email, env.password);

    await page.goto('/dashboard');
    await expect(page.locator('body')).toContainText(/Dashboard|Welcome|Jobs|Events/i);

    await page.goto('/directory');
    await expect(page.locator('body')).toContainText(/Directory|Alumni|Search/i);

    await page.goto('/jobs');
    await expect(page.locator('body')).toContainText(/Jobs|Opportunities|Search/i);

    await page.goto('/profile');
    await expect(page.locator('body')).toContainText(/Profile|Settings|Personal/i);

    await page.goto('/mentorship');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).not.toContainText(/\b404\b|Not Found|Access Denied/i);
    await expect(page.locator('body')).toContainText(/Mentorship|Feature Unavailable|Find a Mentor|Become a Mentor/i);

    await page.goto('/groups');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).not.toContainText(/\b404\b|Not Found|Access Denied/i);
    await expect(page.locator('body')).toContainText(/Groups|Chapters|Feature Unavailable|Communities/i);
  });

  test('alumni is blocked from admin and placement routes', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.alumni.email, env.password);
    await expectBlocked(page, '/admin/users', /Dashboard|Welcome back|Access Denied|Feature Unavailable/i, /User Management|Admin Users|Pending Approvals/i);
    await expectBlocked(page, '/admin/companies', /Dashboard|Welcome back|Access Denied|Feature Unavailable|requires role/i, /Add Company|Company CRM|Create Company/i);
  });

  test('student can reach dashboard, directory, jobs, profile and feature-flagged routes load', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.student.email, env.password);

    await page.goto('/dashboard');
    await expect(page.locator('body')).toContainText(/Dashboard|Welcome/i);

    await page.goto('/directory');
    await expect(page.locator('body')).toContainText(/Directory/i);

    await page.goto('/jobs');
    await expect(page.locator('body')).toContainText(/Jobs/i);

    await page.goto('/profile');
    await expect(page.locator('body')).toContainText(/Profile|Settings/i);

    await page.goto('/mentorship');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).not.toContainText(/\b404\b|Not Found|Access Denied/i);
    await expect(page.locator('body')).toContainText(/Mentorship|Feature Unavailable|Find a Mentor/i);

    await page.goto('/groups');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).not.toContainText(/\b404\b|Not Found|Access Denied/i);
    await expect(page.locator('body')).toContainText(/Groups|Chapters|Feature Unavailable|Communities/i);

    await page.goto('/placement/drives');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).not.toContainText(/\b404\b|Not Found|Access Denied/i);
    await expect(page.locator('body')).toContainText(/Placement|Drives|Feature Unavailable|Opportunities/i);
  });

  test('student is blocked from job posting and admin routes', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.student.email, env.password);
    await expectBlocked(page, '/jobs/post', /Dashboard|Access Denied|Feature Unavailable/i, /Post a Job|Create Job/i);
    await expectBlocked(page, '/admin/placement-drives', /Dashboard|Welcome back|Access Denied|Feature Unavailable|requires role/i, /New Drive|Create Drive|Drive Settings/i);
  });

  test('employer can reach dashboard, jobs, company edit, but not directory/groups/mentorship', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.employer.email, env.password);

    await page.goto('/dashboard');
    await expect(page.locator('body')).toContainText(/Welcome back, Employer|Company Profile|Applicants/i);

    await page.goto('/jobs');
    await expect(page.locator('body')).toContainText(/Jobs/i);

    await page.goto('/company/edit');
    await page.waitForURL(/\/company\/edit|\/dashboard|\/access-denied/, { timeout: 10000 });

    await expectBlocked(page, '/directory', /not available|Access Denied|Feature Unavailable|Dashboard|Employer/i, /Alumni Directory|Find Alumni|Search alumni/i);
    await expectBlocked(page, '/groups', /not available|Access Denied|Feature Unavailable|Dashboard/i, /Create Group|Join Group|Explore Groups|My Groups/i);
    await expectBlocked(page, '/mentorship', /not available|Access Denied|Feature Unavailable|Dashboard/i, /Find a Mentor|Become a Mentor|Request Mentorship|My Mentorships/i);
  });

  test('admin can reach admin dashboard, admin settings, worklist, messaging moderation', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email, env.password);

    await page.goto('/dashboard');
    await expect(page.locator('body')).toContainText(/Dashboard|Admin|Users|Metrics/i);

    await page.goto('/admin/users');
    await expect(page.locator('body')).toContainText(/Users|Management|Pending/i);

    await page.goto('/admin/settings');
    await expect(page.locator('body')).toContainText(/Settings|Admin/i);

    await page.goto('/admin/worklist');
    await expect(page.locator('body')).toContainText(/Worklist|Tasks/i);

    await page.goto('/admin/messaging');
    await expect(page.locator('body')).toContainText(/Messaging|Moderation/i);
  });

  test('admin is blocked from super-admin-only support route', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email, env.password);
    await expectBlocked(page, '/admin/support', /Administrator|Welcome back, Admin|Access Denied|Feature Unavailable|requires role/i, /Ticket Detail|Assign Ticket|Internal Note/i);
  });

  test('super_admin can reach all admin routes including support', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.superAdmin.email, env.password);

    await page.goto('/admin/support');
    await expect(page.locator('body')).toContainText(/Support|Tickets|Bugs|Issues/i);

    await page.goto('/admin/super-admin');
    await expect(page.locator('body')).toContainText(/Super Admin|Impersonate|Danger/i);
  });

  test('placement_officer can reach placement dashboard, companies, drives', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.placementOfficer.email, env.password);

    await page.goto('/dashboard');
    await expect(page.locator('body')).toContainText(/Placement|Companies|Drives|Reports/i);

    await page.goto('/admin/companies');
    await expect(page.locator('body')).toContainText(/Companies|CRM|Add Company/i);

    await page.goto('/admin/placement-drives');
    await expect(page.locator('body')).toContainText(/Drives|Placement|New Drive/i);
  });

  test('placement_officer is blocked from user management and admin settings', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.placementOfficer.email, env.password);
    await expectBlocked(page, '/admin/users', /Dashboard|Welcome back|Access Denied|Feature Unavailable/i, /User Management|Admin Users|Pending Approvals/i);
    await expectBlocked(page, '/admin/settings', /Dashboard|Welcome back|Access Denied|Feature Unavailable/i, /Admin Settings|Site Configuration|App Configuration/i);
  });

  test('pending user is redirected to pending-approval and cannot reach feature routes', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.alumniPending.email, env.password);

    await page.waitForURL(/\/(approval-pending|pending-approval)/, { timeout: 10000 });
    await expect(page.locator('body')).toContainText(/Pending|Approval|Review/i);

    await page.goto('/jobs');
    await page.waitForURL(/\/(approval-pending|pending-approval|access-denied|dashboard)/, { timeout: 10000 });
  });

  test('rejected user is redirected to rejection page', async ({ page }) => {
    const env = getEnv();
    await login(page, CANONICAL_ACCOUNTS.alumniRejected.email, env.password);

    await page.waitForURL('/rejection', { timeout: 10000 });
    await expect(page.locator('body')).toContainText(/Rejected|Account|Contact/i);
  });
});
