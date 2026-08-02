import { test, expect, type Page } from '@playwright/test';

const BASE_URL = process.env.INSPECTOR_BASE_URL || 'http://localhost:3173';
const EMAIL = 'platform.owner@forgecircle.in';
const PASSWORD = 'ForgeP1lot2026!';

test('Platform Routes Verification — /customer-success, /admin/support, /account-management', async ({ page }) => {
  console.log('\n═══════════════════════════════════════════');
  console.log('  PLATFORM ROUTES VERIFICATION');
  console.log('═══════════════════════════════════════════\n');

  // Login
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1000);
  const emailInput = page.locator('input[type="email"]').first();
  const passwordInput = page.locator('input[type="password"]').first();
  for (const char of EMAIL) await emailInput.type(char, { delay: 30 });
  await page.waitForTimeout(200);
  for (const char of PASSWORD) await passwordInput.type(char, { delay: 20 });
  await page.waitForTimeout(500);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30000 });
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  console.log(`  → Landed on: ${page.url()}`);

  // Test /customer-success (customer_success_manager route)
  console.log('\n[1/3] /customer-success (customer_success_manager route)...');
  await page.goto(`${BASE_URL}/customer-success`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  console.log(`  → URL: ${page.url()}`);
  const csTitle = await page.title();
  console.log(`  → Title: "${csTitle}"`);

  // Test /admin/support (platform_support route)
  console.log('\n[2/3] /admin/support (platform_support route)...');
  await page.goto(`${BASE_URL}/admin/support`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  console.log(`  → URL: ${page.url()}`);

  // Test /account-management (account_manager route)
  console.log('\n[3/3] /account-management (account_manager route)...');
  await page.goto(`${BASE_URL}/account-management`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  console.log(`  → URL: ${page.url()}`);

  console.log('\n═══════════════════════════════════════════\n');
});
