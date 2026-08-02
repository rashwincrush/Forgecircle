/**
 * Program Admin Inspector — Live Production UI/UX Inspection
 */
import { test, expect, type Page, type ConsoleMessage } from '@playwright/test';

const BASE_URL = process.env.INSPECTOR_BASE_URL || 'http://localhost:3173';
const EMAIL = 'pooja.chauhan@forgecircle.edu';
const PASSWORD = 'ForgeP1lot2026!';

interface Telemetry {
  consoleErrors: ConsoleMessage[];
  jsExceptions: any[];
  rpcCalls: { url: string; status: number; method: string; body: string }[];
  httpErrors: { url: string; status: number; method: string }[];
  screenshots: string[];
  domState: { url: string; title: string; sidebarItems: string[]; bodyText: string }[];
}

test('Program Admin — Full Role Lifecycle Inspection', async ({ page, context }) => {
  const telemetry: Telemetry = {
    consoleErrors: [], jsExceptions: [], rpcCalls: [], httpErrors: [], screenshots: [], domState: [],
  };

  page.on('console', (msg) => { if (msg.type() === 'error') telemetry.consoleErrors.push(msg); });
  page.on('pageerror', (error) => {
    telemetry.jsExceptions.push({ name: error.name, message: error.message, stack: error.stack?.split('\n').slice(0, 5).join('\n') });
  });
  page.on('response', async (response) => {
    const url = response.url(); const status = response.status(); const method = response.request().method();
    if (url.includes('/rest/v1/rpc/')) {
      const rpcName = url.split('/rpc/')[1].split('?')[0];
      telemetry.rpcCalls.push({ url: rpcName, status, method, body: '' });
      if (status >= 400) telemetry.httpErrors.push({ url: `rpc:${rpcName}`, status, method });
    }
    if (status >= 400 && !url.includes('/rest/v1/rpc/')) telemetry.httpErrors.push({ url: url.split('?')[0], status, method });
  });

  console.log('\n═══════════════════════════════════════════');
  console.log('  PROGRAM ADMIN — LIVE PRODUCTION INSPECTION');
  console.log('═══════════════════════════════════════════\n');

  console.log('[1/8] Navigating to login page...');
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1000);

  console.log('[2/8] Entering credentials...');
  const emailInput = page.locator('input[type="email"]').first();
  const passwordInput = page.locator('input[type="password"]').first();
  for (const char of EMAIL) await emailInput.type(char, { delay: 30 });
  await page.waitForTimeout(200);
  for (const char of PASSWORD) await passwordInput.type(char, { delay: 20 });
  await page.waitForTimeout(500);

  console.log('[3/8] Submitting login...');
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30000 });
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);

  const currentUrl = page.url();
  console.log(`  → Landed on: ${currentUrl}`);
  console.log(`  → RPC calls: ${telemetry.rpcCalls.length}`);
  console.log(`  → Console errors: ${telemetry.consoleErrors.length}`);
  console.log(`  → JS exceptions: ${telemetry.jsExceptions.length}`);

  const title = await page.title();
  const sidebarItems = await page.locator('nav a, nav button').allTextContents();
  const bodyText = await page.locator('body').innerText();
  telemetry.domState.push({ url: currentUrl, title, sidebarItems, bodyText: bodyText.substring(0, 500) });
  await page.screenshot({ path: `admin-inspector-01-login.png`, fullPage: true });
  telemetry.screenshots.push(`admin-inspector-01-login.png`);

  console.log('\n[4/8] Inspecting dashboard...');
  await page.waitForTimeout(2000);
  const errorBanners = await page.locator('[class*="error"], [class*="Error"], [role="alert"]').count();
  console.log(`  → Error banners: ${errorBanners}`);
  const navItems = await page.locator('nav a, nav [data-testid]').allTextContents();
  console.log(`  → Sidebar items: ${navItems.length}`);
  console.log(`  → Labels: ${navItems.slice(0, 20).join(', ')}`);

  // Admin has admin.console.access but NOT tenant.members.manage or tenant.settings.manage
  // Check if /admin/users and /admin/settings are properly gated
  console.log('\n[5/8] Navigating to /admin/users (should be blocked — no tenant.members.manage)...');
  await page.goto(`${BASE_URL}/admin/users`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  const usersUrl = page.url();
  console.log(`  → URL: ${usersUrl}`);
  console.log(`  → RPC calls: ${telemetry.rpcCalls.length}`);
  await page.screenshot({ path: `admin-inspector-02-users.png`, fullPage: true });
  telemetry.screenshots.push(`admin-inspector-02-users.png`);

  console.log('\n[6/8] Navigating to /admin/settings (should be blocked — no tenant.settings.manage)...');
  await page.goto(`${BASE_URL}/admin/settings`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  const settingsUrl = page.url();
  console.log(`  → URL: ${settingsUrl}`);
  await page.screenshot({ path: `admin-inspector-03-settings.png`, fullPage: true });
  telemetry.screenshots.push(`admin-inspector-03-settings.png`);

  console.log('\n[7/8] Navigating to /admin/invites (should be blocked — no tenant.members.manage)...');
  await page.goto(`${BASE_URL}/admin/invites`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  const invitesUrl = page.url();
  console.log(`  → URL: ${invitesUrl}`);
  await page.screenshot({ path: `admin-inspector-04-invites.png`, fullPage: true });
  telemetry.screenshots.push(`admin-inspector-04-invites.png`);

  console.log('\n[8/8] Navigating to /admin-dashboard (should work — has admin.console.access)...');
  await page.goto(`${BASE_URL}/admin-dashboard`);
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(2000);
  const dashUrl = page.url();
  console.log(`  → URL: ${dashUrl}`);
  console.log(`  → Total RPC calls: ${telemetry.rpcCalls.length}`);
  console.log(`  → Total console errors: ${telemetry.consoleErrors.length}`);
  console.log(`  → Total JS exceptions: ${telemetry.jsExceptions.length}`);
  console.log(`  → Total HTTP errors: ${telemetry.httpErrors.length}`);
  await page.screenshot({ path: `admin-inspector-05-dashboard.png`, fullPage: true });
  telemetry.screenshots.push(`admin-inspector-05-dashboard.png`);

  console.log('\n═══════════════════════════════════════════');
  console.log('  INSPECTION REPORT — PROGRAM ADMIN');
  console.log('═══════════════════════════════════════════\n');

  console.log('CONSOLE ERRORS:');
  if (telemetry.consoleErrors.length === 0) console.log('  (none)');
  else telemetry.consoleErrors.forEach((err, i) => console.log(`  [${i + 1}] ${err.text()}`));

  console.log('\nJS EXCEPTIONS:');
  if (telemetry.jsExceptions.length === 0) console.log('  (none)');
  else telemetry.jsExceptions.forEach((err, i) => console.log(`  [${i + 1}] ${err.name}: ${err.message}`));

  console.log('\nRPC CALLS (errors only):');
  const rpcErrors = telemetry.rpcCalls.filter(c => c.status >= 400);
  if (rpcErrors.length === 0) console.log('  (none)');
  else rpcErrors.forEach((call, i) => console.log(`  [${i + 1}] ${call.url} → ${call.status}`));

  console.log('\nHTTP ERRORS (non-RPC):');
  const nonRpc = telemetry.httpErrors.filter(e => !e.url.startsWith('rpc:'));
  if (nonRpc.length === 0) console.log('  (none)');
  else nonRpc.forEach((err, i) => console.log(`  [${i + 1}] ${err.method} ${err.url} → ${err.status}`));

  console.log('\nDOM STATES:');
  telemetry.domState.forEach((s, i) => console.log(`  [${i + 1}] ${s.url} — "${s.title}" — ${s.sidebarItems.length} sidebar items`));

  console.log('\nSCREENSHOTS:');
  telemetry.screenshots.forEach((s) => console.log(`  ${s}`));
  console.log('\n═══════════════════════════════════════════\n');

  const fs = require('fs');
  fs.writeFileSync('admin-telemetry.json', JSON.stringify(telemetry, null, 2));
  console.log('Telemetry written to: admin-telemetry.json');
});
