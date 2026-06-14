import { test } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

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
  } catch {}
}

test.describe('Admin Dashboard Batch C Screenshots', () => {
  test.setTimeout(30000);

  test('screenshot admin dashboard', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/batch-c-01-dashboard.png', fullPage: true });
  });

  test('screenshot pending jobs deep-link', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/settings?tab=content&type=jobs&status=pending`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/batch-c-02-jobs-pending.png', fullPage: true });
  });

  test('screenshot pending events deep-link', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/events/moderation`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/batch-c-03-events-pending.png', fullPage: true });
  });

  test('screenshot pending users deep-link', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/users?status=pending`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/batch-c-04-users-pending.png', fullPage: true });
  });

  test('screenshot content moderation tab', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/settings?tab=content`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/batch-c-05-content-tab.png', fullPage: true });
  });
});
