/**
 * COMPREHENSIVE VISUAL AUDIT — Every Screen, Every Role
 * Captures screenshots of all accessible routes for each persona
 * Output: docs/audits/screenshots/visual-audit/
 */

import { test } from '@playwright/test';
import * as path from 'path';
import * as fs from 'fs';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;
const OUT_DIR = path.resolve(__dirname, '../../../docs/audits/screenshots/visual-audit');

async function loginAs(page: any, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {
    // Some states may redirect to status pages (pending, rejected, etc.)
  }
}

async function safeScreenshot(page: any, path: string) {
  try {
    const dir = path.substring(0, path.lastIndexOf('/'));
    if (dir) fs.mkdirSync(dir, { recursive: true });
    await page.waitForLoadState('networkidle', { timeout: 10000 });
    // Wait a moment for any animations/fade-ins
    await page.waitForTimeout(500);
    await page.screenshot({ path, fullPage: true });
  } catch (err) {
    console.warn(`Screenshot failed for ${path}:`, err);
  }
}

// ─── Routes accessible to ALL approved authenticated users ───
const COMMON_ROUTES = [
  { path: '/dashboard',           name: 'dashboard' },
  { path: '/profile',             name: 'profile' },
  { path: '/profile/security',    name: 'profile-security' },
  { path: '/settings/notifications', name: 'notifications-settings' },
  { path: '/notifications',       name: 'notifications-center' },
  { path: '/pricing',             name: 'pricing' },
];

// ─── Routes for Alumni, Student, Admin, Super Admin (non-employer) ───
const COMMUNITY_ROUTES = [
  { path: '/directory',           name: 'directory' },
  { path: '/events',              name: 'events-list' },
  { path: '/mentorship',          name: 'mentorship-hub' },
  { path: '/groups',              name: 'groups-list' },
  { path: '/news',                name: 'news-list' },
  { path: '/messages',            name: 'messages' },
];

// ─── Alumni-specific (and admin) ───
const ALUMNI_PLUS_ROUTES = [
  { path: '/alumni-giving',       name: 'alumni-giving' },
  { path: '/alumni-giving/my-contributions', name: 'my-contributions' },
];

// ─── Job routes ───
const JOB_ROUTES = [
  { path: '/jobs',                name: 'jobs-list' },
  { path: '/jobs/alerts',         name: 'job-alerts' },
  { path: '/my-applications',     name: 'my-applications' },
];

// ─── Employer-only or employer-shared ───
const EMPLOYER_ROUTES = [
  { path: '/jobs/post',           name: 'post-job' },
  { path: '/jobs/post/select',    name: 'post-job-select' },
  { path: '/jobs/applications',   name: 'job-applications' },
  { path: '/company/edit',        name: 'edit-company' },
];

// ─── Admin-only routes ───
const ADMIN_ROUTES = [
  { path: '/admin/settings',      name: 'admin-settings' },
  { path: '/admin/users',         name: 'admin-users' },
  { path: '/admin/analytics',     name: 'admin-analytics' },
  { path: '/admin/activity-logs', name: 'admin-activity-logs' },
  { path: '/admin/csv',           name: 'admin-csv' },
  { path: '/admin/data-tools',    name: 'admin-data-tools' },
  { path: '/admin/verify',        name: 'admin-verify' },
  { path: '/admin/groups',        name: 'admin-groups' },
  { path: '/admin/email-templates', name: 'admin-email-templates' },
  { path: '/admin/payments',      name: 'admin-payments' },
  { path: '/admin/campaigns',     name: 'admin-campaigns' },
  { path: '/admin/messaging',     name: 'admin-messaging' },
  { path: '/admin/feedback',     name: 'admin-feedback' },
  { path: '/admin/insights',     name: 'admin-insights' },
  { path: '/admin/support',      name: 'admin-support' },
  { path: '/admin/mentor-approvals', name: 'admin-mentor-approvals' },
  { path: '/admin/events/moderation', name: 'admin-events-moderation' },
  { path: '/admin/alumni-giving', name: 'admin-alumni-giving' },
  { path: '/admin/news',         name: 'admin-news' },
];

// ─── Super Admin only ───
const SUPER_ADMIN_ROUTES = [
  // Same as admin routes + any super-admin-only features
];

// ─── Public routes ───
const PUBLIC_ROUTES = [
  { path: '/',                    name: 'homepage' },
  { path: '/login',               name: 'login' },
  { path: '/register',            name: 'register' },
  { path: '/forgot-password',     name: 'forgot-password' },
  { path: '/terms-of-service',    name: 'terms' },
  { path: '/privacy-policy',      name: 'privacy' },
  { path: '/help',                name: 'help' },
  { path: '/contact',             name: 'contact' },
];

// ─── Student-specific ───
const STUDENT_ROUTES = [
  { path: '/jobs',                name: 'jobs-list' },
  { path: '/jobs/alerts',         name: 'job-alerts' },
  { path: '/my-applications',     name: 'my-applications' },
];

test.setTimeout(45000);

test.describe('VISUAL AUDIT — Public Pages', () => {
  for (const route of PUBLIC_ROUTES) {
    test(`screenshot public ${route.name}`, async ({ page }) => {
      await page.goto(`${BASE_URL}${route.path}`);
      await safeScreenshot(page, `${OUT_DIR}/public/${route.name}.png`);
    });
  }
});

test.describe('VISUAL AUDIT — Super Admin', () => {
  const account = CANONICAL_ACCOUNTS.superAdmin;
  const allRoutes = [
    ...COMMON_ROUTES,
    ...COMMUNITY_ROUTES,
    ...ALUMNI_PLUS_ROUTES,
    ...JOB_ROUTES,
    ...ADMIN_ROUTES,
  ];

  for (const route of allRoutes) {
    test(`screenshot super_admin ${route.name}`, async ({ page }) => {
      await loginAs(page, account.email);
      await page.goto(`${BASE_URL}${route.path}`);
      await safeScreenshot(page, `${OUT_DIR}/super_admin/${route.name}.png`);
    });
  }
});

test.describe('VISUAL AUDIT — Admin', () => {
  const account = CANONICAL_ACCOUNTS.alumniAdmin;
  const allRoutes = [
    ...COMMON_ROUTES,
    ...COMMUNITY_ROUTES,
    ...ALUMNI_PLUS_ROUTES,
    ...JOB_ROUTES,
    ...ADMIN_ROUTES,
  ];

  for (const route of allRoutes) {
    test(`screenshot admin ${route.name}`, async ({ page }) => {
      await loginAs(page, account.email);
      await page.goto(`${BASE_URL}${route.path}`);
      await safeScreenshot(page, `${OUT_DIR}/admin/${route.name}.png`);
    });
  }
});

test.describe('VISUAL AUDIT — Alumni', () => {
  const account = CANONICAL_ACCOUNTS.alumni;
  const allRoutes = [
    ...COMMON_ROUTES,
    ...COMMUNITY_ROUTES,
    ...ALUMNI_PLUS_ROUTES,
    ...JOB_ROUTES,
    { path: '/jobs/post', name: 'post-job' },
  ];

  for (const route of allRoutes) {
    test(`screenshot alumni ${route.name}`, async ({ page }) => {
      await loginAs(page, account.email);
      await page.goto(`${BASE_URL}${route.path}`);
      await safeScreenshot(page, `${OUT_DIR}/alumni/${route.name}.png`);
    });
  }
});

test.describe('VISUAL AUDIT — Student', () => {
  const account = CANONICAL_ACCOUNTS.student;
  const allRoutes = [
    ...COMMON_ROUTES,
    ...COMMUNITY_ROUTES,
    ...STUDENT_ROUTES,
  ];

  for (const route of allRoutes) {
    test(`screenshot student ${route.name}`, async ({ page }) => {
      await loginAs(page, account.email);
      await page.goto(`${BASE_URL}${route.path}`);
      await safeScreenshot(page, `${OUT_DIR}/student/${route.name}.png`);
    });
  }
});

test.describe('VISUAL AUDIT — Employer', () => {
  const account = CANONICAL_ACCOUNTS.employer;
  const allRoutes = [
    ...COMMON_ROUTES.filter(r => !r.path.includes('/profile/security') && !r.path.includes('/settings/notifications')),
    { path: '/jobs', name: 'jobs-list' },
    { path: '/jobs/alerts', name: 'job-alerts' },
    { path: '/jobs/post', name: 'post-job' },
    { path: '/jobs/post/select', name: 'post-job-select' },
    { path: '/jobs/applications', name: 'job-applications' },
    { path: '/company/edit', name: 'edit-company' },
    { path: '/messages', name: 'messages' },
  ];

  for (const route of allRoutes) {
    test(`screenshot employer ${route.name}`, async ({ page }) => {
      await loginAs(page, account.email);
      await page.goto(`${BASE_URL}${route.path}`);
      await safeScreenshot(page, `${OUT_DIR}/employer/${route.name}.png`);
    });
  }
});

test.describe('VISUAL AUDIT — Special States', () => {
  test('screenshot pending-approval page', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniPending.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await safeScreenshot(page, `${OUT_DIR}/states/pending-approval.png`);
  });

  test('screenshot rejected page', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniRejected.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await safeScreenshot(page, `${OUT_DIR}/states/rejected.png`);
  });

  test('screenshot employer restricted mentorship', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await page.goto(`${BASE_URL}/mentorship`);
    await safeScreenshot(page, `${OUT_DIR}/states/employer-restricted-mentorship.png`);
  });

  test('screenshot employer restricted groups', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await page.goto(`${BASE_URL}/groups`);
    await safeScreenshot(page, `${OUT_DIR}/states/employer-restricted-groups.png`);
  });

  test('screenshot employer restricted directory', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);
    await page.goto(`${BASE_URL}/directory`);
    await safeScreenshot(page, `${OUT_DIR}/states/employer-restricted-directory.png`);
  });
});
