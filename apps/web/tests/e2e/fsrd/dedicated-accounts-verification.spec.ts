import { test, expect } from '@playwright/test';

const BASE_URL = process.env.INSPECTOR_BASE_URL || 'http://localhost:3173';

const ACCOUNTS = [
  { email: 'implementation-officer@forgecircle.test', route: '/implementation', label: 'Implementation Officer' },
  { email: 'customer-success-manager@forgecircle.test', route: '/customer-success', label: 'Customer Success Manager' },
  { email: 'platform-support@forgecircle.test', route: '/admin/support', label: 'Platform Support' },
  { email: 'account-manager@forgecircle.test', route: '/account-management', label: 'Account Manager' },
];

for (const acct of ACCOUNTS) {
  test(`${acct.label} — dedicated account login + route access`, async ({ page }) => {
    console.log(`\n═══════════════════════════════════════════`);
    console.log(`  ${acct.label.toUpperCase()} — DEDICATED ACCOUNT VERIFICATION`);
    console.log(`═══════════════════════════════════════════\n`);

    const errors: string[] = [];
    page.on('pageerror', (e) => errors.push(`${e.name}: ${e.message}`));

    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(500);
    const emailInput = page.locator('input[type="email"]').first();
    const passwordInput = page.locator('input[type="password"]').first();
    for (const char of acct.email) await emailInput.type(char, { delay: 20 });
    await page.waitForTimeout(100);
    for (const char of 'ForgeP1lot2026!') await passwordInput.type(char, { delay: 15 });
    await page.waitForTimeout(300);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30000 });
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1500);
    console.log(`  → Landed on: ${page.url()}`);

    await page.goto(`${BASE_URL}${acct.route}`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1500);
    console.log(`  → Route ${acct.route}: ${page.url()}`);
    console.log(`  → JS exceptions: ${errors.length}`);
    expect(errors.length).toBe(0);
    expect(page.url()).not.toContain('/access-denied');
    expect(page.url()).not.toContain('/login');
    console.log(`\n  ✓ PASS\n`);
  });
}
