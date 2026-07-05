import { test } from '@playwright/test';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'TestPassword123!';
const SCREENSHOT_DIR = 'tests/e2e/screenshots-uiux';

async function loginAs(page: any, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 20000 });
  } catch {}
  await page.waitForTimeout(2000);
}

async function capturePage(page: any, path: string, filename: string) {
  await page.goto(`${BASE_URL}${path}`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1500);
  await page.screenshot({ path: `${SCREENSHOT_DIR}/${filename}`, fullPage: true });
}

// ─── Super Admin ───
test.describe('UIUX Audit — Super Admin', () => {
  test.setTimeout(120000);
  test('super admin key pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await capturePage(page, '/dashboard', 'superadmin-01-dashboard.png');
    await capturePage(page, '/admin/users', 'superadmin-02-users.png');
    await capturePage(page, '/admin/settings', 'superadmin-03-settings.png');
    await capturePage(page, '/directory', 'superadmin-04-directory.png');
    await capturePage(page, '/events', 'superadmin-05-events.png');
    await capturePage(page, '/jobs', 'superadmin-06-jobs.png');
    await capturePage(page, '/profile', 'superadmin-07-profile.png');
    await capturePage(page, '/messages', 'superadmin-08-messages.png');
    await capturePage(page, '/notifications', 'superadmin-09-notifications.png');
  });
});

// ─── Admin ───
test.describe('UIUX Audit — Admin', () => {
  test.setTimeout(120000);
  test('admin key pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await capturePage(page, '/dashboard', 'admin-01-dashboard.png');
    await capturePage(page, '/admin/users', 'admin-02-users.png');
    await capturePage(page, '/admin/settings', 'admin-03-settings.png');
    await capturePage(page, '/directory', 'admin-04-directory.png');
    await capturePage(page, '/events', 'admin-05-events.png');
    await capturePage(page, '/jobs', 'admin-06-jobs.png');
    await capturePage(page, '/profile', 'admin-07-profile.png');
    await capturePage(page, '/messages', 'admin-08-messages.png');
  });
});

// ─── Placement Officer ───
test.describe('UIUX Audit — Placement Officer', () => {
  test.setTimeout(120000);
  test('placement officer key pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.placementOfficer.email);
    await capturePage(page, '/dashboard', 'placement-01-dashboard.png');
    await capturePage(page, '/admin/placement/companies', 'placement-02-companies.png');
    await capturePage(page, '/admin/placement/drives', 'placement-03-drives.png');
    await capturePage(page, '/admin/placement/reports', 'placement-04-reports.png');
    await capturePage(page, '/jobs', 'placement-05-jobs.png');
    await capturePage(page, '/profile', 'placement-06-profile.png');
  });
});

// ─── Alumni ───
test.describe('UIUX Audit — Alumni', () => {
  test.setTimeout(120000);
  test('alumni key pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await capturePage(page, '/dashboard', 'alumni-01-dashboard.png');
    await capturePage(page, '/jobs', 'alumni-02-jobs.png');
    await capturePage(page, '/events', 'alumni-03-events.png');
    await capturePage(page, '/directory', 'alumni-04-directory.png');
    await capturePage(page, '/mentorship', 'alumni-05-mentorship.png');
    await capturePage(page, '/groups', 'alumni-06-groups.png');
    await capturePage(page, '/messages', 'alumni-07-messages.png');
    await capturePage(page, '/profile', 'alumni-08-profile.png');
    await capturePage(page, '/alumni-giving', 'alumni-09-giving.png');
    await capturePage(page, '/notifications', 'alumni-10-notifications.png');
  });
});

// ─── Student ───
test.describe('UIUX Audit — Student', () => {
  test.setTimeout(120000);
  test('student key pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.student.email);
    await capturePage(page, '/dashboard', 'student-01-dashboard.png');
    await capturePage(page, '/jobs', 'student-02-jobs.png');
    await capturePage(page, '/events', 'student-03-events.png');
    await capturePage(page, '/directory', 'student-04-directory.png');
    await capturePage(page, '/mentorship', 'student-05-mentorship.png');
    await capturePage(page, '/groups', 'student-06-groups.png');
    await capturePage(page, '/messages', 'student-07-messages.png');
    await capturePage(page, '/profile', 'student-08-profile.png');
    await capturePage(page, '/my-applications', 'student-09-applications.png');
  });
});

// ─── Employer ───
test.describe('UIUX Audit — Employer', () => {
  test.setTimeout(120000);
  test('employer key pages', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await capturePage(page, '/dashboard', 'employer-01-dashboard.png');
    await capturePage(page, '/jobs', 'employer-02-jobs.png');
    await capturePage(page, '/jobs/manage', 'employer-03-manage-jobs.png');
    await capturePage(page, '/jobs/applications', 'employer-04-applications.png');
    await capturePage(page, '/company/edit', 'employer-05-company-profile.png');
    await capturePage(page, '/profile', 'employer-06-profile.png');
    await capturePage(page, '/directory', 'employer-07-directory.png');
  });
});
