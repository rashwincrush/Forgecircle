/**
 * Negative permission checks for placement routes.
 * Covers: placement_officer scope, student/employer/admin isolation,
 * anonymous redirects, and allowed student placement routes.
 */

import { test } from '@playwright/test';
import { loginAs, expectRouteBlocked, expectRouteAllowed } from './_lifecycle-helpers';

const UNRELATED_ADMIN_ROUTES = [
  '/admin/users',
  '/admin/settings',
  '/admin/payments',
  '/admin/csv',
  '/admin/activity-logs',
  '/admin/super-admin',
  '/admin/feedback',
  '/admin/support',
  '/admin/data-tools',
  '/admin/verify',
];

const PLACEMENT_ADMIN_ROUTES = [
  '/admin/companies',
  '/admin/placement-drives',
  '/admin/placement-reports',
];

const STUDENT_PLACEMENT_ROUTES = [
  '/placement/profile',
  '/placement/status',
];

test.describe('Placement route permission checks', () => {
  test('placement_officer cannot access unrelated admin routes', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    for (const route of UNRELATED_ADMIN_ROUTES) {
      await expectRouteBlocked(page, route);
    }
  });

  test('student cannot access placement admin routes', async ({ page }) => {
    await loginAs(page, 'student');
    for (const route of PLACEMENT_ADMIN_ROUTES) {
      await expectRouteBlocked(page, route);
    }
  });

  test('employer cannot access placement admin routes', async ({ page }) => {
    await loginAs(page, 'employer');
    for (const route of PLACEMENT_ADMIN_ROUTES) {
      await expectRouteBlocked(page, route);
    }
  });

  test('anonymous user is blocked from placement protected routes', async ({ browser }) => {
    const context = await browser.newContext();
    const page = await context.newPage();
    try {
      for (const route of [...PLACEMENT_ADMIN_ROUTES, ...STUDENT_PLACEMENT_ROUTES]) {
        await expectRouteBlocked(page, route);
      }
    } finally {
      await context.close();
    }
  });

  test('student can access intended student placement routes', async ({ page }) => {
    await loginAs(page, 'student');
    for (const route of STUDENT_PLACEMENT_ROUTES) {
      await expectRouteAllowed(page, route);
    }
  });

  test('alumni can access intended student placement routes', async ({ page }) => {
    await loginAs(page, 'alumni');
    for (const route of STUDENT_PLACEMENT_ROUTES) {
      await expectRouteAllowed(page, route);
    }
  });
});
