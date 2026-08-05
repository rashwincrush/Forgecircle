/**
 * E2E: Placement Officer Role Access — RCA-A6 Guardrail
 *
 * Purpose: Prevent regressions where placement officer (PO) is blocked from
 * their own pages by wrong role checks (e.g. isAdminLike in placement components).
 *
 * Origin: 2026-08-04 RCA found that isAdminLike checks were added to placement
 * components, which blocks PO users because PO is NOT admin-like. This test
 * logs in as PO and verifies access to all placement-staff routes.
 *
 * Skips gracefully when PO credentials are not available.
 */
import { test, expect } from '@playwright/test';
import { BASE_URL, PASSWORD, loginV2, resolveActors } from './_v2-pilot-helpers';

test.describe('Placement Officer role access (RCA-A6)', () => {
  test.skip(({ }, testInfo) => !process.env.PLAYWRIGHT_PO_EMAIL, 'Needs PLAYWRIGHT_PO_EMAIL env var');

  let poEmail: string;

  test.beforeAll(async () => {
    const actors = await resolveActors();
    poEmail = process.env.PLAYWRIGHT_PO_EMAIL || actors?.placementOfficer?.email || '';
    if (!poEmail) test.skip();
  });

  const PLACEMENT_STAFF_ROUTES = [
    '/placement-staff/companies',
    '/placement-staff/drives',
    '/placement-staff/referrals',
    '/placement-staff/audit-trail',
    '/placement-staff/funnel',
    '/placement-staff/accreditation-reports',
    '/placement-staff/outcomes',
  ];

  for (const route of PLACEMENT_STAFF_ROUTES) {
    test(`PO can access ${route} without permission denied`, async ({ page }) => {
      await loginV2(page, BASE_URL, poEmail, PASSWORD);
      await page.goto(`${BASE_URL}${route}`);
      await page.waitForLoadState('networkidle');

      // Should NOT see "You do not have permission" message
      const bodyText = await page.textContent('body');
      expect(bodyText).not.toContain('You do not have permission to access this page');

      // Should NOT be redirected to /access-denied or /
      expect(page.url()).not.toMatch(/\/access-denied/);
      expect(page.url()).not.toEqual(`${BASE_URL}/`);
    });
  }

  test('PO should NOT have access to admin-only routes', async ({ page }) => {
    await loginV2(page, BASE_URL, poEmail, PASSWORD);

    // Try accessing admin-only route
    await page.goto(`${BASE_URL}/admin/users`);
    await page.waitForLoadState('networkidle');

    // Should be redirected away (to / or /access-denied)
    expect(page.url()).not.toMatch(/\/admin\/users/);
  });
});
