import { test, expect, Page, ConsoleMessage, Request, Response } from '@playwright/test';

/**
 * ============================================================================
 *  ForgeCircle — Live UI/UX Inspector (Production)
 * ============================================================================
 *
 *  This test logs into the PRODUCTION ForgeCircle app as platform.owner,
 *  captures ALL console output, network requests/responses, RPC calls,
 *  and UI state at each step. It pauses 10-15 seconds at each step so
 *  you can watch the screen and read the console output.
 *
 *  Run:
 *    cd apps/web
 *    npx playwright test --config=playwright.demo.config.ts \
 *      tests/e2e/demo/platform-owner-live-inspector.spec.ts
 * ============================================================================
 */

const BASE_URL = process.env.DEMO_BASE_URL || 'http://localhost:3001';
const EMAIL = process.env.DEMO_EMAIL || 'platform.owner@forgecircle.in';
const PASSWORD = process.env.DEMO_PASSWORD || 'ForgeP1lot2026!';

// ── Capture buffers ──────────────────────────────────────────────────────────

interface CapturedLog {
  type: string;
  text: string;
  url?: string;
}

interface CapturedRPC {
  name: string;
  status: number;
  duration: number;
  requestBody: string;
  responseBody: string;
  error?: string;
}

const consoleLogs: CapturedLog[] = [];
const rpcCalls: CapturedRPC[] = [];
const networkErrors: CapturedLog[] = [];

// ── Helpers ──────────────────────────────────────────────────────────────────

async function breath(page: Page, seconds: number, label = '') {
  if (label) console.log(`  [breath ${seconds}s] ${label}`);
  await page.waitForTimeout(seconds * 1000);
}

function printConsoleSummary(label: string) {
  console.log(`\n  ── Console logs at: ${label} ──`);
  if (consoleLogs.length === 0) {
    console.log('    (no console output)');
  } else {
    for (const log of consoleLogs.slice(-20)) {
      const icon = log.type === 'error' ? '❌' : log.type === 'warning' ? '⚠️' : 'ℹ️';
      console.log(`    ${icon} [${log.type}] ${log.text.substring(0, 200)}`);
    }
  }
}

function printRPCSummary(label: string) {
  console.log(`\n  ── RPC calls at: ${label} ──`);
  if (rpcCalls.length === 0) {
    console.log('    (no RPC calls)');
  } else {
    for (const rpc of rpcCalls.slice(-15)) {
      const icon = rpc.status >= 200 && rpc.status < 300 ? '✅' : '❌';
      console.log(`    ${icon} ${rpc.name} → ${rpc.status} (${rpc.duration}ms)`);
      if (rpc.error) {
        console.log(`       Error: ${rpc.error.substring(0, 200)}`);
      }
    }
  }
}

function printNetworkErrors(label: string) {
  console.log(`\n  ── Network errors at: ${label} ──`);
  if (networkErrors.length === 0) {
    console.log('    (no network errors)');
  } else {
    for (const err of networkErrors.slice(-10)) {
      console.log(`    ❌ ${err.text.substring(0, 200)}`);
    }
  }
}

function printFullReport(label: string) {
  printConsoleSummary(label);
  printRPCSummary(label);
  printNetworkErrors(label);
  console.log(`  ── Summary: ${consoleLogs.length} logs, ${rpcCalls.length} RPCs, ${networkErrors.length} network errors ──\n`);
}

// ── The Test ─────────────────────────────────────────────────────────────────

test.describe('Platform Owner — Live UI/UX Inspector (Production)', () => {
  test('Inspect live production UI: login → dashboard → tenants → users', async ({ page }) => {
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // SETUP: Capture all console output, RPC calls, and network errors
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    page.on('console', (msg: ConsoleMessage) => {
      const text = msg.text();
      consoleLogs.push({ type: msg.type(), text });
      // Only print errors and warnings in real-time
      if (msg.type() === 'error' || msg.type() === 'warning') {
        console.log(`    [LIVE ${msg.type()}] ${text.substring(0, 200)}`);
      }
    });

    page.on('pageerror', (err: Error) => {
      networkErrors.push({ type: 'pageerror', text: err.message });
      console.log(`    [LIVE page-error] ${err.message.substring(0, 200)}`);
    });

    page.on('request', (req: Request) => {
      const url = req.url();
      if (url.includes('/rpc/')) {
        const rpcName = url.split('/rpc/')[1];
        (req as any).__startTime = Date.now();
      }
    });

    page.on('response', async (resp: Response) => {
      const url = resp.url();
      if (url.includes('/rpc/')) {
        const rpcName = url.split('/rpc/')[1];
        const startTime = (resp.request() as any).__startTime || Date.now();
        const duration = Date.now() - startTime;
        let body = '';
        let error: string | undefined;
        try {
          body = await resp.text();
          if (resp.status() >= 400) {
            const parsed = JSON.parse(body);
            error = parsed.message || parsed.error || body.substring(0, 200);
          }
        } catch {
          body = '(could not read body)';
        }
        rpcCalls.push({
          name: rpcName,
          status: resp.status(),
          duration,
          requestBody: resp.request().postData()?.substring(0, 200) || '',
          responseBody: body.substring(0, 500),
          error,
        });
      }
      if (resp.status() >= 400 && !url.includes('/rpc/')) {
        networkErrors.push({ type: 'http', text: `${resp.status()} ${url.substring(0, 150)}` });
      }
    });

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 1: Open login page
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 1: Open Production Login Page');
    console.log(`  URL: ${BASE_URL}/login`);
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    await page.goto(`${BASE_URL}/login`, { waitUntil: 'networkidle' });
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.waitForTimeout(2000);

    // Check what's on the login page
    const loginTitle = await page.locator('h1, h2, .title, [class*="title"]').first().textContent().catch(() => 'N/A');
    console.log(`  Login page title: ${loginTitle}`);
    console.log(`  Current URL: ${page.url()}`);

    await breath(page, 10, 'Login page loaded — inspecting UI');
    printFullReport('Login Page');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 2: Type email and password
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 2: Type Credentials');
    console.log(`  Email: ${EMAIL}`);
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    const emailInput = page.locator('input#email, input[name="email"], input[type="email"]').first();
    const passwordInput = page.locator('input#password, input[name="password"], input[type="password"]').first();

    await emailInput.click();
    await page.waitForTimeout(300);
    for (const char of EMAIL) {
      await emailInput.type(char, { delay: 60 });
    }
    await breath(page, 5, 'Email typed');

    await passwordInput.click();
    await page.waitForTimeout(300);
    for (const char of PASSWORD) {
      await passwordInput.type(char, { delay: 60 });
    }
    await breath(page, 5, 'Password typed');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 3: Click Sign In and watch the auth flow
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 3: Click Sign In — Watching Auth Flow');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    // Clear buffers before login to isolate login-related output
    consoleLogs.length = 0;
    rpcCalls.length = 0;
    networkErrors.length = 0;

    const submitButton = page.locator('button[type="submit"]').first();
    await submitButton.click();

    // Wait for navigation (up to 45s for production)
    console.log('  Waiting for post-login redirect...');
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 45000 }).catch(() => {
      console.log('  [WARN] Still on login page after 45s');
    });

    await page.waitForTimeout(5000); // Give RPCs time to complete

    const postLoginUrl = page.url();
    console.log(`  Post-login URL: ${postLoginUrl}`);
    console.log(`  Redirected to: ${postLoginUrl.includes('access-denied') ? 'ACCESS DENIED ❌' : postLoginUrl.includes('dashboard') ? 'DASHBOARD ✅' : 'OTHER'}`);

    await breath(page, 10, 'Post-login state — inspecting console and RPCs');
    printFullReport('Post-Login');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 4: Inspect the current page state
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 4: Inspect Current Page State');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    // Get the page title
    const pageTitle = await page.locator('h1, h2, .page-title, [class*="title"]').first().textContent().catch(() => 'N/A');
    console.log(`  Page title element: ${pageTitle}`);

    // Get visible text content (first 500 chars)
    const bodyText = await page.locator('body').textContent().catch(() => '');
    console.log(`  Body text (first 300 chars): ${bodyText?.substring(0, 300)?.replace(/\s+/g, ' ')}`);

    // Check for error messages on screen
    const errorElements = page.locator('[class*="error"], [class*="Error"], [role="alert"], .alert');
    const errorCount = await errorElements.count();
    console.log(`  Error elements on screen: ${errorCount}`);
    for (let i = 0; i < Math.min(errorCount, 3); i++) {
      const text = await errorElements.nth(i).textContent().catch(() => 'N/A');
      console.log(`    Error ${i + 1}: ${text?.substring(0, 150)}`);
    }

    // Check localStorage for auth token
    const authToken = await page.evaluate(() => {
      const keys = Object.keys(localStorage);
      const tokenKey = keys.find(k => k.includes('auth-token'));
      if (tokenKey) {
        const data = JSON.parse(localStorage.getItem(tokenKey) || '{}');
        return { hasToken: !!data.access_token, expiresAt: data.expires_at, userId: data.user?.id };
      }
      return { hasToken: false };
    });
    console.log(`  Auth token in localStorage: ${authToken.hasToken ? 'YES ✅' : 'NO ❌'}`);
    if (authToken.userId) console.log(`  User ID: ${authToken.userId}`);

    await breath(page, 10, 'Page state inspected');
    printFullReport('Page State');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 5: Navigate to Platform Dashboard
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 5: Navigate to Platform Dashboard (/platform)');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    consoleLogs.length = 0;
    rpcCalls.length = 0;
    networkErrors.length = 0;

    await page.goto(`${BASE_URL}/platform`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(5000);

    const platformUrl = page.url();
    console.log(`  URL: ${platformUrl}`);
    console.log(`  On platform dashboard: ${platformUrl.includes('/platform') ? 'YES ✅' : 'NO ❌'}`);

    // Check for stat cards
    const statCards = ['Total Tenants', 'MRR', 'Active', 'Churn', 'Platform Health', 'Recent'];
    for (const card of statCards) {
      const found = await page.locator(`text=/${card}/i`).first().isVisible().catch(() => false);
      console.log(`  Stat card "${card}": ${found ? 'VISIBLE ✅' : 'NOT FOUND ❌'}`);
    }

    // Get the dashboard summary RPC result
    const dashboardRpc = rpcCalls.find(r => r.name === 'get_platform_dashboard_summary');
    if (dashboardRpc) {
      console.log(`  Dashboard RPC: ${dashboardRpc.status} (${dashboardRpc.duration}ms)`);
      if (dashboardRpc.error) {
        console.log(`  Dashboard RPC Error: ${dashboardRpc.error}`);
      } else {
        console.log(`  Dashboard RPC Data: ${dashboardRpc.responseBody.substring(0, 300)}`);
      }
    } else {
      console.log(`  Dashboard RPC: NOT CALLED`);
    }

    await breath(page, 12, 'Platform Dashboard inspected');
    printFullReport('Platform Dashboard');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 6: Navigate to Tenants List
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 6: Navigate to Tenants List (/platform/tenants)');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    consoleLogs.length = 0;
    rpcCalls.length = 0;
    networkErrors.length = 0;

    await page.goto(`${BASE_URL}/platform/tenants`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(5000);

    const tenantsUrl = page.url();
    console.log(`  URL: ${tenantsUrl}`);
    console.log(`  On tenants page: ${tenantsUrl.includes('/tenants') ? 'YES ✅' : 'NO ❌'}`);

    // Count tenant cards/rows
    const cards = await page.locator('[class*="card"], [class*="tenant"], [class*="row"]').count();
    console.log(`  Card/row elements: ${cards}`);

    // Check for tenant names
    const tenantText = await page.locator('body').textContent().catch(() => '');
    const tenantNames = ['Alumni Network', 'Test Tenant', 'Create Tenant'];
    for (const name of tenantNames) {
      const found = tenantText?.includes(name);
      console.log(`  Tenant "${name}": ${found ? 'FOUND ✅' : 'NOT FOUND'}`);
    }

    await breath(page, 12, 'Tenants list inspected');
    printFullReport('Tenants List');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 7: Navigate to Platform Users
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('STEP 7: Navigate to Platform Users (/platform/users)');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    consoleLogs.length = 0;
    rpcCalls.length = 0;
    networkErrors.length = 0;

    await page.goto(`${BASE_URL}/platform/users`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(5000);

    const usersUrl = page.url();
    console.log(`  URL: ${usersUrl}`);
    console.log(`  On users page: ${usersUrl.includes('/users') ? 'YES ✅' : 'NO ❌'}`);

    // Check for platform roles
    const roles = ['platform_owner', 'platform_admin', 'customer_success', 'account_manager', 'implementation_officer'];
    for (const role of roles) {
      const found = await page.locator(`text=/${role}/i`).first().isVisible().catch(() => false);
      console.log(`  Role "${role}": ${found ? 'VISIBLE ✅' : 'NOT FOUND ❌'}`);
    }

    await breath(page, 12, 'Platform Users inspected');
    printFullReport('Platform Users');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // FINAL REPORT
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('FINAL REPORT — Full Session Summary');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    // Aggregate all RPCs across the session
    console.log('  All RPC calls this session:');
    const allRpcs = rpcCalls;
    const successRpcs = allRpcs.filter(r => r.status >= 200 && r.status < 300);
    const failedRpcs = allRpcs.filter(r => r.status >= 400);
    console.log(`    Total: ${allRpcs.length}, Success: ${successRpcs.length}, Failed: ${failedRpcs.length}`);

    if (failedRpcs.length > 0) {
      console.log('\n  Failed RPCs:');
      for (const rpc of failedRpcs) {
        console.log(`    ❌ ${rpc.name} → ${rpc.status}: ${rpc.error?.substring(0, 200)}`);
      }
    }

    // Aggregate all console errors
    const allErrors = consoleLogs.filter(l => l.type === 'error');
    const allWarnings = consoleLogs.filter(l => l.type === 'warning');
    console.log(`\n  Console: ${consoleLogs.length} total, ${allErrors.length} errors, ${allWarnings.length} warnings`);

    if (allErrors.length > 0) {
      console.log('\n  Console errors:');
      for (const err of allErrors.slice(0, 10)) {
        console.log(`    ❌ ${err.text.substring(0, 200)}`);
      }
    }

    // Network errors
    console.log(`\n  Network errors: ${networkErrors.length}`);
    for (const err of networkErrors.slice(0, 5)) {
      console.log(`    ❌ ${err.text.substring(0, 200)}`);
    }

    // Take final screenshot
    await page.screenshot({ path: 'tests/e2e/demo/screenshots/platform-owner-prod-inspector-final.png', fullPage: false });
    console.log('\n  Final screenshot saved to tests/e2e/demo/screenshots/platform-owner-prod-inspector-final.png');

    await breath(page, 10, 'Final report complete');
  });
});
