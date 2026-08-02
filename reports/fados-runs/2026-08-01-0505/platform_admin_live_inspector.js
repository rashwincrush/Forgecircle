const { chromium } = require('playwright');
const dotenv = require('dotenv');
const fs = require('fs');
const path = require('path');

const runDir = __dirname;
const webDir = path.resolve('/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web');

dotenv.config({ path: path.join(webDir, '.env.e2e.local') });
dotenv.config({ path: path.join(webDir, '.env') });

const baseURL = process.env.DEMO_BASE_URL || 'http://localhost:3002';
const email = process.env.V2_PLATFORM_ADMIN_EMAIL;
const password = process.env.CANONICAL_TEST_PASSWORD;

if (!email || !password) {
  console.error('Missing V2_PLATFORM_ADMIN_EMAIL or CANONICAL_TEST_PASSWORD');
  process.exit(1);
}

(async () => {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await context.newPage();

  const consoleLogs = [];
  const networkErrors = [];
  const rpcCalls = [];

  page.on('console', (msg) => {
    const text = msg.text();
    consoleLogs.push({ type: msg.type(), text });
    if (msg.type() === 'error' || msg.type() === 'warning') {
      console.error(`[${msg.type()}] ${text.substring(0, 200)}`);
    }
  });

  page.on('pageerror', (err) => {
    networkErrors.push({ type: 'pageerror', text: err.message });
    console.error(`[pageerror] ${err.message.substring(0, 200)}`);
  });

  page.on('response', async (resp) => {
    const url = resp.url();
    if (resp.status() >= 400 && !url.includes('/auth/v1/token')) {
      networkErrors.push({ type: 'http', status: resp.status(), url: url.substring(0, 200) });
    }
    if (url.includes('/rpc/')) {
      const rpcName = url.split('/rpc/')[1]?.split('?')[0];
      const body = await resp.text().catch(() => '');
      rpcCalls.push({ name: rpcName, status: resp.status(), body: body.substring(0, 300) });
      // Persist full canonical context RPCs for later analysis (sanitized in reports)
      if (rpcName === 'get_app_context' || rpcName === 'get_my_permissions' || rpcName === 'get_current_user_flags') {
        try {
          fs.writeFileSync(path.join(runDir, `live_${rpcName}.json`), JSON.stringify({ status: resp.status(), body: JSON.parse(body) }, null, 2));
        } catch (_) {
          fs.writeFileSync(path.join(runDir, `live_${rpcName}_raw.txt`), body);
        }
      }
    }
  });

  try {
    // 1. Login
    await page.goto(`${baseURL}/login?test-mode=1`, { waitUntil: 'networkidle' });
    await page.locator('input[type="email"]').first().fill(email);
    await page.locator('input[type="password"]').first().fill(password);
    await page.locator('button[type="submit"]').first().click();

    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 45000 });
    await page.waitForTimeout(3000);

    const postLoginUrl = page.url();
    const postLoginTitle = await page.title().catch(() => 'N/A');
    await page.screenshot({ path: path.join(runDir, 'live_inspector_post_login.png') });

    // 2. Navigate to platform dashboard
    console.log('Navigating to /platform');
    await page.goto(`${baseURL}/platform`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(5000);
    const platformUrl = page.url();
    const platformTitle = await page.title().catch(() => 'N/A');
    const platformText = await page.locator('body').textContent().catch(() => '');
    await page.screenshot({ path: path.join(runDir, 'live_inspector_platform.png') });

    // 3. Navigate to /platform/tenants
    await page.goto(`${baseURL}/platform/tenants`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);
    const tenantsUrl = page.url();
    const tenantsText = await page.locator('body').textContent().catch(() => '');
    await page.screenshot({ path: path.join(runDir, 'live_inspector_tenants.png') });

    const result = {
      baseURL,
      postLoginUrl,
      postLoginTitle,
      platformUrl,
      platformTitle,
      platformTextPreview: platformText.replace(/\s+/g, ' ').substring(0, 400),
      tenantsUrl,
      tenantsTextPreview: tenantsText.replace(/\s+/g, ' ').substring(0, 400),
      consoleErrors: consoleLogs.filter((l) => l.type === 'error'),
      consoleWarnings: consoleLogs.filter((l) => l.type === 'warning'),
      networkErrors,
      rpcCalls,
      timestamp: new Date().toISOString(),
    };

    fs.writeFileSync(path.join(runDir, 'live_inspector_result.json'), JSON.stringify(result, null, 2));
    console.log('Live inspector done. Result:', path.join(runDir, 'live_inspector_result.json'));
  } catch (err) {
    console.error('Live inspector failed:', err.message);
    await page.screenshot({ path: path.join(runDir, 'live_inspector_failure.png') });
    fs.writeFileSync(path.join(runDir, 'live_inspector_failure.json'), JSON.stringify({ error: err.message, stack: err.stack, consoleLogs, networkErrors, rpcCalls }, null, 2));
    process.exitCode = 1;
  } finally {
    await browser.close();
  }
})();
