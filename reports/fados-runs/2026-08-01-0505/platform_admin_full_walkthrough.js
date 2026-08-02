const { chromium } = require('playwright');
const dotenv = require('dotenv');
const fs = require('fs');
const path = require('path');

const runDir = __dirname;
const webDir = path.resolve('/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web');

dotenv.config({ path: path.join(webDir, '.env'), override: true });

const baseURL = process.env.DEMO_BASE_URL || 'http://localhost:3002';
const email = process.env.REMOTE_PLATFORM_ADMIN_EMAIL;
const password = process.env.REMOTE_TEST_PASSWORD;
const runPrefix = process.env.RUN_PREFIX || 'full_';

if (!email || !password) {
  console.error('Missing V2_PLATFORM_ADMIN_EMAIL or CANONICAL_TEST_PASSWORD');
  process.exit(1);
}

const sanitizeText = (text) =>
  text
    ?.replace(/\s+/g, ' ')
    .replace(/[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}/gi, '<UUID>')
    .substring(0, 300);

const ROUTES = [
  { path: '/platform', label: 'Platform Dashboard' },
  { path: '/platform/health', label: 'Platform Health' },
  { path: '/platform/tenants', label: 'Tenant List' },
  { path: '/platform/tenants/new', label: 'Create Tenant' },
  { path: '/platform/packages', label: 'Packages' },
  { path: '/platform/template-studio', label: 'Template Studio' },
  { path: '/platform/users', label: 'Platform Users' },
  { path: '/platform/feature-coverage', label: 'Feature Coverage' },
  { path: '/platform/access-control', label: 'Access Control' },
  { path: '/admin/support', label: 'Support Tickets' },
];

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
      if (rpcName === 'get_app_context' || rpcName === 'get_my_permissions' || rpcName === 'get_current_user_flags') {
        try {
          fs.writeFileSync(path.join(runDir, `${runPrefix}${rpcName}.json`), JSON.stringify({ status: resp.status(), body: JSON.parse(body) }, null, 2));
        } catch (_) {
          fs.writeFileSync(path.join(runDir, `${runPrefix}${rpcName}_raw.txt`), body);
        }
      }
    }
  });

  const stepResults = [];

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
    await page.screenshot({ path: path.join(runDir, `${runPrefix}post_login.png`) });
    stepResults.push({ label: 'post-login', url: postLoginUrl, title: postLoginTitle });

    // 2. Walk through each platform admin route
    for (const route of ROUTES) {
      console.log(`Navigating to ${route.path}`);
      const beforeConsole = consoleLogs.length;
      const beforeNetwork = networkErrors.length;

      try {
        await page.goto(`${baseURL}${route.path}`, { waitUntil: 'networkidle' });
        await page.waitForTimeout(4000);
      } catch (navErr) {
        console.error(`Navigation to ${route.path} failed: ${navErr.message}`);
      }

      const url = page.url();
      const title = await page.title().catch(() => 'N/A');
      const bodyText = await page.locator('body').textContent().catch(() => '');
      const screenshotPath = path.join(runDir, `${runPrefix}${route.label.replace(/\s+/g, '_').toLowerCase()}.png`);
      await page.screenshot({ path: screenshotPath });

      stepResults.push({
        label: route.label,
        path: route.path,
        url,
        title,
        textPreview: sanitizeText(bodyText),
        screenshot: screenshotPath,
        consoleErrors: consoleLogs.slice(beforeConsole).filter((l) => l.type === 'error'),
        consoleWarnings: consoleLogs.slice(beforeConsole).filter((l) => l.type === 'warning'),
        networkErrors: networkErrors.slice(beforeNetwork),
      });

      // Try to enter a tenant detail if on tenant list
      if (route.path === '/platform/tenants' && url === `${baseURL}/platform/tenants`) {
        try {
          const tenantLink = await page.locator('a[href^="/platform/tenants/"]').first().getAttribute('href');
          if (tenantLink) {
            console.log(`Opening tenant detail ${tenantLink}`);
            const before = consoleLogs.length;
            const beforeNet = networkErrors.length;
            await page.goto(`${baseURL}${tenantLink}`, { waitUntil: 'networkidle' });
            await page.waitForTimeout(4000);
            const detailUrl = page.url();
            const detailTitle = await page.title().catch(() => 'N/A');
            const detailText = await page.locator('body').textContent().catch(() => '');
            const detailScreenshot = path.join(runDir, `${runPrefix}tenant_detail.png`);
            await page.screenshot({ path: detailScreenshot });
            stepResults.push({
              label: 'Tenant Detail',
              path: tenantLink,
              url: detailUrl,
              title: detailTitle,
              textPreview: sanitizeText(detailText),
              screenshot: detailScreenshot,
              consoleErrors: consoleLogs.slice(before).filter((l) => l.type === 'error'),
              consoleWarnings: consoleLogs.slice(before).filter((l) => l.type === 'warning'),
              networkErrors: networkErrors.slice(beforeNet),
            });
          }
        } catch (e) {
          console.error('Could not open tenant detail:', e.message);
        }
      }
    }

    // 3. Logout
    try {
      const beforeConsole = consoleLogs.length;
      const beforeNetwork = networkErrors.length;
      await page.goto(`${baseURL}/login`, { waitUntil: 'networkidle' });
      await page.waitForTimeout(2000);
      const logoutUrl = page.url();
      const logoutTitle = await page.title().catch(() => 'N/A');
      await page.screenshot({ path: path.join(runDir, `${runPrefix}logout.png`) });
      stepResults.push({
        label: 'logout',
        url: logoutUrl,
        title: logoutTitle,
        consoleErrors: consoleLogs.slice(beforeConsole).filter((l) => l.type === 'error'),
        consoleWarnings: consoleLogs.slice(beforeConsole).filter((l) => l.type === 'warning'),
        networkErrors: networkErrors.slice(beforeNetwork),
      });
    } catch (e) {
      console.error('Logout step failed:', e.message);
    }

    const result = {
      baseURL,
      startTime: new Date().toISOString(),
      steps: stepResults,
      allConsoleErrors: consoleLogs.filter((l) => l.type === 'error'),
      allConsoleWarnings: consoleLogs.filter((l) => l.type === 'warning'),
      allNetworkErrors: networkErrors,
      rpcSummary: rpcCalls,
    };

    fs.writeFileSync(path.join(runDir, `${runPrefix}walkthrough_result.json`), JSON.stringify(result, null, 2));
    console.log('Full walkthrough done:', path.join(runDir, `${runPrefix}walkthrough_result.json`));
  } catch (err) {
    console.error('Full walkthrough failed:', err.message);
    await page.screenshot({ path: path.join(runDir, `${runPrefix}walkthrough_failure.png`) });
    fs.writeFileSync(path.join(runDir, `${runPrefix}walkthrough_failure.json`), JSON.stringify({ error: err.message, stack: err.stack, consoleLogs, networkErrors, rpcCalls }, null, 2));
    process.exitCode = 1;
  } finally {
    await browser.close();
  }
})();
