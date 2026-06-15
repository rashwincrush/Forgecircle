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

const OUT_DIR = '/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/docs/audits/screenshots/sidebar-collapse';

test.describe('Sidebar Collapse Feature Verification', () => {
  test.setTimeout(30000);

  test('screenshot expanded sidebar (default)', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Verify sidebar is expanded: Dashboard text is visible
    await expect(page.locator('aside nav a[data-testid="nav-dashboard"]')).toContainText('Dashboard');
    await page.screenshot({ path: `${OUT_DIR}/01-expanded-default.png`, fullPage: true });
  });

  test('click collapse and screenshot collapsed sidebar', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Click collapse button (aria-label="Collapse sidebar")
    const collapseBtn = page.locator('aside button[aria-label="Collapse sidebar"]');
    await expect(collapseBtn).toBeVisible();
    await collapseBtn.click();
    await page.waitForTimeout(500);

    // Verify sidebar collapsed: Dashboard text is NOT in DOM, but icon link still exists
    const dashboardLink = page.locator('aside nav a[data-testid="nav-dashboard"]');
    await expect(dashboardLink).toBeVisible();
    // When collapsed, the text span is not rendered at all
    const dashboardText = dashboardLink.locator('span');
    await expect(dashboardText).toHaveCount(0);

    await page.screenshot({ path: `${OUT_DIR}/02-collapsed.png`, fullPage: true });
  });

  test('click expand and verify text returns', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Collapse first
    await page.locator('aside button[aria-label="Collapse sidebar"]').click();
    await page.waitForTimeout(300);

    // Expand
    const expandBtn = page.locator('aside button[aria-label="Expand sidebar"]');
    await expect(expandBtn).toBeVisible();
    await expandBtn.click();
    await page.waitForTimeout(500);

    // Verify text is back
    await expect(page.locator('aside nav a[data-testid="nav-dashboard"]')).toContainText('Dashboard');
    await page.screenshot({ path: `${OUT_DIR}/03-re-expanded.png`, fullPage: true });
  });

  test('collapsed sidebar shows icon-only for all nav items', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Collapse
    await page.locator('aside button[aria-label="Collapse sidebar"]').click();
    await page.waitForTimeout(500);

    // All nav items should have title attributes (tooltips)
    const navItems = await page.locator('aside nav a[data-testid^="nav-"]').all();
    for (const item of navItems) {
      const title = await item.getAttribute('title');
      expect(title).toBeTruthy();
    }

    await page.screenshot({ path: `${OUT_DIR}/04-icon-only-with-tooltips.png`, fullPage: true });
  });

  test('collapsed sidebar persists after refresh', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumni.email);
    await page.goto(`${BASE_URL}/dashboard`);
    await page.waitForLoadState('networkidle');

    // Collapse
    await page.locator('aside button[aria-label="Collapse sidebar"]').click();
    await page.waitForTimeout(500);

    // Refresh page
    await page.reload();
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Verify still collapsed
    await expect(page.locator('aside button[aria-label="Expand sidebar"]')).toBeVisible();
    await page.screenshot({ path: `${OUT_DIR}/05-persisted-after-refresh.png`, fullPage: true });
  });

  test('admin sidebar collapsed — shows admin icons too', async ({ page }) => {
    await loginAs(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    await page.goto(`${BASE_URL}/admin/settings`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);

    // Collapse
    await page.locator('aside button[aria-label="Collapse sidebar"]').click();
    await page.waitForTimeout(500);

    // Admin items should also be icon-only
    await expect(page.locator('aside a[data-testid="nav-admin-settings"]')).toBeVisible();
    await page.screenshot({ path: `${OUT_DIR}/06-admin-collapsed.png`, fullPage: true });
  });
});
