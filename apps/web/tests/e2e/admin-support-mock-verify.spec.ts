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

const OUT_DIR = '/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/docs/audits/screenshots/admin-support-mock';

test.describe('Bugs & Issues Tracker — Production Mock Data', () => {
  test.setTimeout(30000);

  test('super_admin bugs tracker shows 26 production mock tickets', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(800);

    // Verify table has rows
    const rows = page.locator('table tbody tr');
    await expect(rows).toHaveCount(26);

    // Verify critical ticket is visible
    await expect(page.locator('text=SUP-00001')).toBeVisible();
    await expect(page.locator('text=Payment failed twice')).toBeVisible();

    // Verify status badges (use table cell context to avoid dropdown matches)
    const table = page.locator('table tbody');
    await expect(table.locator('text=Open').first()).toBeVisible();
    await expect(table.locator('text=In Progress').first()).toBeVisible();
    await expect(table.locator('text=Resolved').first()).toBeVisible();
    await expect(table.locator('text=Closed').first()).toBeVisible();
    await expect(table.locator('text=Spam').first()).toBeVisible();

    // Verify severity dots
    await expect(table.locator('text=Critical').first()).toBeVisible();
    await expect(table.locator('text=High').first()).toBeVisible();
    await expect(table.locator('text=Medium').first()).toBeVisible();
    await expect(table.locator('text=Low').first()).toBeVisible();

    // Screenshot
    await page.screenshot({ path: `${OUT_DIR}/01-admin-queue-all-tickets.png`, fullPage: true });
  });

  test('filter by status works', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Filter to "open" status
    await page.locator('select').first().selectOption('open');
    await page.waitForTimeout(300);

    const rows = page.locator('table tbody tr');
    const count = await rows.count();
    expect(count).toBeGreaterThan(0);
    expect(count).toBeLessThan(26);

    await page.screenshot({ path: `${OUT_DIR}/02-filtered-open-status.png`, fullPage: true });
  });

  test('filter by severity works', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Filter to "critical" severity
    const selects = await page.locator('select').all();
    await selects[1].selectOption('critical');
    await page.waitForTimeout(300);

    await expect(page.locator('table tbody tr')).toHaveCount(3);
    await expect(page.locator('text=SUP-00001')).toBeVisible();
    await expect(page.locator('text=SUP-00004')).toBeVisible();
    await expect(page.locator('text=SUP-00021')).toBeVisible();

    await page.screenshot({ path: `${OUT_DIR}/03-filtered-critical-severity.png`, fullPage: true });
  });

  test('search by bug report number works', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    await page.locator('input[placeholder*="Search"]').fill('SUP-00004');
    await page.waitForTimeout(300);

    await expect(page.locator('table tbody tr')).toHaveCount(1);
    await expect(page.locator('text=Received 5 login attempt emails')).toBeVisible();

    await page.screenshot({ path: `${OUT_DIR}/04-search-ticket-number.png`, fullPage: true });
  });
});
