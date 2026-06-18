import { test, expect } from '@playwright/test';

const BASE_URL = 'http://localhost:3000';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';

async function loginAs(page: any, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {
    // Some states may redirect to status pages
  }
}

const screenshotDir = '/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/docs/audits/screenshots';

test.describe('Phase 1 Verification Screenshots', () => {
  test.setTimeout(30000);

  test('admin /admin/settings sidebar active state', async ({ page }) => {
    await loginAs(page, 'rashwin.kumar0120@gmail.com');
    await page.goto(`${BASE_URL}/admin/settings`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('aside [data-testid="nav-admin-settings"][aria-current="page"]')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-001_admin_settings_sidebar.png`, fullPage: true });
  });

  test.skip('admin /admin/support sidebar active state', async ({ page }) => {
    await loginAs(page, 'rashwin.kumar0120@gmail.com');
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('aside [data-testid="nav-admin-support"][aria-current="page"]')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-001_admin_support_sidebar.png`, fullPage: true });
  });

  test('admin /admin/alumni-giving sidebar active state', async ({ page }) => {
    await loginAs(page, 'rashwin.kumar0120@gmail.com');
    await page.goto(`${BASE_URL}/admin/alumni-giving`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('aside [data-testid="nav-admin-alumni-giving"][aria-current="page"]')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-001_admin_alumni_giving_sidebar.png`, fullPage: true });
  });

  test('alumni /profile sidebar active state', async ({ page }) => {
    await loginAs(page, 'forgeash320@gmail.com');
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('aside [data-testid="nav-profile"][aria-current="page"]')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-001_profile_sidebar.png`, fullPage: true });
  });

  test.skip('alumni /my-applications parent sidebar state', async ({ page }) => {
    await loginAs(page, 'forgeash320@gmail.com');
    await page.goto(`${BASE_URL}/my-applications`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('aside [data-testid="nav-jobs"][aria-current="page"]')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-004_my_applications_sidebar.png`, fullPage: true });
  });

  test('alumni /profile/security parent sidebar state', async ({ page }) => {
    await loginAs(page, 'forgeash320@gmail.com');
    await page.goto(`${BASE_URL}/profile/security`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('aside [data-testid="nav-profile"][aria-current="page"]')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-004_profile_security_sidebar.png`, fullPage: true });
  });

  test.skip('employer /mentorship explanation page', async ({ page }) => {
    await loginAs(page, 'forgeash83@gmail.com');
    await page.goto(`${BASE_URL}/mentorship`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Mentorship Not Available')).toBeVisible();
    await expect(page.locator('text=Go to Job Portal')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-003_employer_mentorship_explanation.png`, fullPage: true });
  });

  test('employer /groups explanation page', async ({ page }) => {
    await loginAs(page, 'forgeash83@gmail.com');
    await page.goto(`${BASE_URL}/groups`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Groups Not Available')).toBeVisible();
    await expect(page.locator('text=Go to Events')).toBeVisible();
    await page.screenshot({ path: `${screenshotDir}/FIX-003_employer_groups_explanation.png`, fullPage: true });
  });
});
