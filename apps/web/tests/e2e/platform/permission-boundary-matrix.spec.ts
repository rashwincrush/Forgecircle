import { test, expect } from '@playwright/test';

/**
 * Permission Boundary Matrix Test (T1, T5, T6)
 *
 * Verifies that each platform role can ONLY access their own routes
 * and is denied access to other roles' routes.
 *
 * Eagle findings:
 *   T1 — No comprehensive permission boundary matrix test
 *   T5 — No test verifies AM CANNOT access /customer-success/health
 *   T6 — No test verifies unauthenticated users cannot access platform routes
 *
 * Permission split (2026-08-05):
 *   PO/PA: platform.tenants.manage → /platform/*
 *   IO: platform.tenants.manage.io → /implementation/*
 *   CSM: platform.tenants.manage.csm → /customer-success/*
 *   AM: platform.tenants.manage.am → /account-management/*
 */

const TEST_ACCOUNTS = {
  po: { email: 'platform-owner@forgecircle.test', password: 'ForgeP1lot2026!' },
  io: { email: 'io@forgecircle.test', password: 'ForgeP1lot2026!' },
  csm: { email: 'csm@forgecircle.test', password: 'ForgeP1lot2026!' },
  am: { email: 'am@forgecircle.test', password: 'ForgeP1lot2026!' },
};

const PLATFORM_ROUTES = [
  '/platform',
  '/platform/tenants',
  '/platform/packages',
  '/platform/health',
  '/platform/users',
  '/platform/template-studio',
  '/platform/feature-coverage',
  '/platform/access-control',
];

const IO_ROUTES = [
  '/implementation',
  '/implementation/onboarding',
];

const CSM_ROUTES = [
  '/customer-success',
  '/customer-success/health',
  '/customer-success/renewals',
  '/customer-success/qbrs',
  '/customer-success/engagement',
];

const AM_ROUTES = [
  '/account-management',
  '/account-management/renewals',
  '/account-management/expansion',
  '/account-management/contracts',
  '/account-management/nrr',
];

async function loginAs(page, account) {
  await page.goto('/login');
  await page.fill('input[type="email"]', account.email);
  await page.fill('input[type="password"]', account.password);
  await page.click('button[type="submit"]');
  await page.waitForURL('**/platform**', { timeout: 15000 }).catch(() => {});
  await page.waitForURL('**/implementation**', { timeout: 15000 }).catch(() => {});
  await page.waitForURL('**/customer-success**', { timeout: 15000 }).catch(() => {});
  await page.waitForURL('**/account-management**', { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(1000);
}

test.describe('Permission Boundary Matrix (T1, T5, T6)', () => {
  test('unauthenticated users cannot access platform routes (T6)', async ({ page }) => {
    for (const route of [...PLATFORM_ROUTES, ...IO_ROUTES, ...CSM_ROUTES, ...AM_ROUTES]) {
      await page.goto(route);
      // Should redirect to login or show access denied
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toMatch(new RegExp(route.replace('/', '\\/') + '$'));
    }
  });

  test('IO can access IO routes but NOT CSM or AM routes (T1)', async ({ page }) => {
    await loginAs(page, TEST_ACCOUNTS.io);

    // IO can access own routes
    for (const route of IO_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      // Should not be redirected to access-denied
      const url = page.url();
      expect(url).toContain(route);
    }

    // IO CANNOT access CSM routes
    for (const route of CSM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toContain(route);
    }

    // IO CANNOT access AM routes
    for (const route of AM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toContain(route);
    }
  });

  test('CSM can access CSM routes but NOT IO or AM routes (T5)', async ({ page }) => {
    await loginAs(page, TEST_ACCOUNTS.csm);

    // CSM can access own routes
    for (const route of CSM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).toContain(route);
    }

    // CSM CANNOT access IO routes
    for (const route of IO_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toContain(route);
    }

    // CSM CANNOT access AM routes
    for (const route of AM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toContain(route);
    }
  });

  test('AM can access AM routes but NOT IO or CSM routes', async ({ page }) => {
    await loginAs(page, TEST_ACCOUNTS.am);

    // AM can access own routes
    for (const route of AM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).toContain(route);
    }

    // AM CANNOT access IO routes
    for (const route of IO_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toContain(route);
    }

    // AM CANNOT access CSM routes
    for (const route of CSM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).not.toContain(route);
    }
  });

  test('PO can access all platform routes', async ({ page }) => {
    await loginAs(page, TEST_ACCOUNTS.po);

    for (const route of PLATFORM_ROUTES) {
      await page.goto(route);
      await page.waitForTimeout(1000);
      const url = page.url();
      expect(url).toContain(route);
    }
  });
});
