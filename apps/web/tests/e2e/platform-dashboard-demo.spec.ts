import { test, expect } from '@playwright/test';

const PLATFORM_OWNER_EMAIL = 'platform.owner@forgecircle.test';
const PLATFORM_OWNER_PASSWORD = 'ForgeP1lot2026!';
const BASE_URL = 'http://localhost:3000';

async function loginAndWaitForPermissions(page) {
  const allLogs: string[] = [];
  page.on('console', (msg) => {
    const text = msg.text();
    allLogs.push(`[${msg.type()}] ${text.substring(0, 300)}`);
  });
  page.on('pageerror', (err) => allLogs.push(`[PAGE_ERROR] ${err.message.substring(0, 300)}`));

  // Go to login page
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);

  // Fill login form
  const emailInput = page.locator('input#email, input[name="email"]').first();
  const passwordInput = page.locator('input#password, input[name="password"]').first();

  await emailInput.waitFor({ state: 'visible', timeout: 10000 });
  await emailInput.fill(PLATFORM_OWNER_EMAIL);
  await passwordInput.fill(PLATFORM_OWNER_PASSWORD);

  // Submit
  const submitBtn = page.locator('button[type="submit"]').first();
  await submitBtn.click();

  // Wait for redirect away from /login
  await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 15000 }).catch(() => {});
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(3000);

  // The AuthContext has a 2s safety timeout that sets loading=false before
  // the get_my_permissions RPC completes. So the initial redirect may go to
  // /access-denied. We need to wait for the RPC to complete, then reload.
  console.log('[login] Initial URL after login:', page.url());

  // Wait for the permissions RPC to complete
  await page.waitForTimeout(8000);

  // Reload the page — the session is now established, and the AuthContext
  // will re-fetch permissions synchronously from the session
  console.log('[login] Reloading to pick up loaded permissions...');
  await page.reload();
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(5000);

  console.log('[login] URL after reload:', page.url());

  // Print relevant logs for debugging
  const relevant = allLogs.filter(l =>
    l.includes('permission') || l.includes('get_my') || l.includes('get_app') ||
    l.includes('RPC') || l.includes('error') || l.includes('Error') ||
    l.includes('auth') || l.includes('Auth') || l.includes('context')
  );
  if (relevant.length > 0) {
    console.log('[login] Relevant logs (first 10):');
    relevant.slice(0, 10).forEach(l => console.log(`  ${l}`));
  }

  return allLogs;
}

test.describe.configure({ mode: 'serial' });

test.describe('Platform Dashboard Module — Automated Demo', () => {

  test('1. Login + Platform Dashboard with stat cards', async ({ page }) => {
    await loginAndWaitForPermissions(page);

    // Now navigate to /platform
    await page.goto(`${BASE_URL}/platform`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(5000);

    console.log(`[step 1] URL: ${page.url()}`);
    await page.screenshot({ path: 'screenshots/demo-01-platform-dashboard.png', fullPage: true });

    const pageText = await page.textContent('body') || '';
    console.log('[step 1] Has "Total Tenants":', pageText.includes('Total Tenants'));
    console.log('[step 1] Has "MRR":', pageText.includes('MRR'));
    console.log('[step 1] Has "Active":', pageText.includes('Active'));
    console.log('[step 1] Has "Churn":', pageText.includes('Churn'));
    console.log('[step 1] Has "Platform Health":', pageText.includes('Platform Health'));
    console.log('[step 1] Has "Recent":', pageText.includes('Recent'));

    if (page.url().includes('access-denied')) {
      console.log('[step 1] STILL BLOCKED: /access-denied');
    }
  });

  test('2. Platform Health widget details', async ({ page }) => {
    await loginAndWaitForPermissions(page);
    await page.goto(`${BASE_URL}/platform`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(5000);

    const healthSection = page.locator('section:has(h2:has-text("Platform Health"))');
    if (await healthSection.isVisible({ timeout: 5000 }).catch(() => false)) {
      const healthItems = await healthSection.locator('li').allTextContents();
      console.log('[step 2] Health items:', JSON.stringify(healthItems));
      await page.screenshot({ path: 'screenshots/demo-02-health.png', fullPage: true });
    } else {
      console.log('[step 2] Platform Health section not visible');
      console.log('[step 2] URL:', page.url());
      await page.screenshot({ path: 'screenshots/demo-02-no-health.png', fullPage: true });
    }
  });

  test('3. Tenants list page', async ({ page }) => {
    await loginAndWaitForPermissions(page);
    await page.goto(`${BASE_URL}/platform/tenants`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(5000);

    console.log(`[step 3] URL: ${page.url()}`);
    await page.screenshot({ path: 'screenshots/demo-03-tenants-list.png', fullPage: true });

    const tenantLinks = await page.locator('a[href*="/platform/tenants/"]').count();
    console.log(`[step 3] Tenant cards: ${tenantLinks}`);

    if (tenantLinks > 0) {
      const firstTenantText = await page.locator('a[href*="/platform/tenants/"]').first().textContent();
      console.log(`[step 3] First tenant: ${firstTenantText?.trim().substring(0, 80)}`);
    }
  });

  test('4. Tenant detail page', async ({ page }) => {
    await loginAndWaitForPermissions(page);
    await page.goto(`${BASE_URL}/platform/tenants`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(5000);

    const firstTenant = page.locator('a[href*="/platform/tenants/"]').first();
    if (await firstTenant.isVisible({ timeout: 5000 }).catch(() => false)) {
      const tenantName = await firstTenant.textContent();
      console.log(`[step 4] Clicking: ${tenantName?.trim().substring(0, 60)}`);
      await firstTenant.click();
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(3000);

      console.log(`[step 4] URL: ${page.url()}`);
      await page.screenshot({ path: 'screenshots/demo-04a-tenant-overview.png', fullPage: true });

      const tabs = await page.locator('.flex.border-b button').allTextContents();
      console.log('[step 4] Tabs:', JSON.stringify(tabs));

      const membersTab = page.locator('button:has-text("Members")').first();
      if (await membersTab.isVisible()) {
        await membersTab.click();
        await page.waitForTimeout(2000);
        const memberRows = await page.locator('tbody tr').count();
        console.log(`[step 4] Member rows: ${memberRows}`);
        await page.screenshot({ path: 'screenshots/demo-04b-tenant-members.png', fullPage: true });
      }

      const packageTab = page.locator('button:has-text("Package")').first();
      if (await packageTab.isVisible()) {
        await packageTab.click();
        await page.waitForTimeout(2000);
        await page.screenshot({ path: 'screenshots/demo-04c-tenant-package.png', fullPage: true });
      }
    } else {
      console.log('[step 4] No tenant cards visible');
      await page.screenshot({ path: 'screenshots/demo-04-no-tenants.png', fullPage: true });
    }
  });

  test('5. Platform Users page with 5 roles', async ({ page }) => {
    await loginAndWaitForPermissions(page);
    await page.goto(`${BASE_URL}/platform/users`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(5000);

    console.log(`[step 5] URL: ${page.url()}`);
    await page.screenshot({ path: 'screenshots/demo-05-platform-users.png', fullPage: true });

    const pageText = await page.textContent('body') || '';
    console.log('[step 5] Has "platform_owner":', pageText.includes('platform_owner') || pageText.includes('Platform Owner'));
    console.log('[step 5] Has "platform_admin":', pageText.includes('platform_admin') || pageText.includes('Platform Admin'));
    console.log('[step 5] Has "customer_success":', pageText.includes('customer_success') || pageText.includes('Customer Success'));
    console.log('[step 5] Has "account_manager":', pageText.includes('account_manager') || pageText.includes('Account Manager'));
  });
});
