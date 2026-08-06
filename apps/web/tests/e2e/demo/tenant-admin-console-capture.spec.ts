/**
 * ForgeCircle — Console Error Capture: Tenant Admin role
 * ---------------------------------------------------------------------------
 * Runs the same Tenant Admin flow as the live demo but FAST + headless,
 * capturing every console message, uncaught exception, and network failure.
 *
 * Output → apps/web/reports/demo-ui-audit/tenant-admin-console-errors.json
 *
 * Run:
 *   cd apps/web
 *   npx playwright test --config=playwright.console.config.ts \
 *     tests/e2e/demo/tenant-admin-console-capture.spec.ts
 */
import { test, expect, type Page, type ConsoleMessage, type Request } from '@playwright/test';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';
const ADMIN_EMAIL =
  process.env.V2_TENANT_A_ADMIN_EMAIL ||
  process.env.V2_TENANT_A_OWNER_EMAIL ||
  'acme.admin@forgecircle.test';

const REPORT_DIR = path.resolve(__dirname, '../../../reports/demo-ui-audit');
const OUT_PATH = path.join(REPORT_DIR, 'tenant-admin-console-errors.json');

type CapturedError = {
  timestamp: string;
  screen: string;
  type: 'console.error' | 'console.warn' | 'pageerror' | 'requestfailed' | 'response.error';
  text: string;
  url?: string;
  method?: string;
  status?: number;
  stack?: string;
  location?: string;
};

const errors: CapturedError[] = [];
let currentScreen = 'init';

function ensureDirs() {
  if (!fs.existsSync(REPORT_DIR)) fs.mkdirSync(REPORT_DIR, { recursive: true });
}

function attachListeners(page: Page) {
  page.on('console', (msg: ConsoleMessage) => {
    const t = msg.type();
    if (t === 'error' || t === 'warning') {
      const loc = msg.location();
      errors.push({
        timestamp: new Date().toISOString(),
        screen: currentScreen,
        type: t === 'error' ? 'console.error' : 'console.warn',
        text: msg.text(),
        url: loc.url,
        location: `${loc.url}:${loc.lineNumber}:${loc.columnNumber}`,
      });
    }
  });

  page.on('pageerror', (err: Error) => {
    errors.push({
      timestamp: new Date().toISOString(),
      screen: currentScreen,
      type: 'pageerror',
      text: err.message,
      stack: err.stack,
    });
  });

  page.on('requestfailed', (req: Request) => {
    errors.push({
      timestamp: new Date().toISOString(),
      screen: currentScreen,
      type: 'requestfailed',
      text: req.failure()?.errorText || 'request failed',
      url: req.url(),
      method: req.method(),
    });
  });

  page.on('response', (res) => {
    if (res.status() >= 400) {
      errors.push({
        timestamp: new Date().toISOString(),
        screen: currentScreen,
        type: 'response.error',
        text: `HTTP ${res.status()} ${res.statusText()}`,
        url: res.url(),
        status: res.status(),
        method: res.request().method(),
      });
    }
  });
}

async function visit(page: Page, name: string, url: string) {
  currentScreen = name;
  await page.goto(url, { waitUntil: 'domcontentloaded' });
  await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
  // Give late console errors a moment to fire.
  await page.waitForTimeout(2500);
}

test.describe('Console error capture — Tenant Admin', () => {
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('Capture all console errors across the Tenant Admin flow', async ({ page }) => {
    ensureDirs();
    errors.length = 0;
    attachListeners(page);

    // Login
    currentScreen = 'login';
    await page.goto(`${BASE_URL}/login?test-mode=1`, { waitUntil: 'networkidle' });
    await page.locator('input[type="email"]').first().fill(ADMIN_EMAIL);
    await page.locator('input[type="password"]').first().fill(PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL((u) => !u.pathname.includes('/login'), { timeout: 45000 });
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2500);

    // Walk every module
    const modules = [
      { name: 'admin-dashboard', path: '/admin-dashboard' },
      { name: 'worklist', path: '/admin/worklist' },
      { name: 'users', path: '/admin/users' },
      { name: 'groups', path: '/admin/groups' },
      { name: 'news', path: '/admin/news' },
      { name: 'alumni-giving', path: '/admin/alumni-giving' },
      { name: 'activity-logs', path: '/admin/activity-logs' },
      { name: 'settings', path: '/admin/settings' },
      { name: 'analytics', path: '/admin/analytics' },
      { name: 'invites', path: '/admin/invites' },
      { name: 'csv', path: '/admin/csv' },
      { name: 'data-tools', path: '/admin/data-tools' },
      { name: 'verify', path: '/admin/verify' },
      { name: 'mentor-approvals', path: '/admin/mentor-approvals' },
      { name: 'directory', path: '/directory' },
      { name: 'jobs', path: '/jobs' },
      { name: 'events', path: '/events' },
      { name: 'groups-list', path: '/groups' },
      { name: 'alumni-giving-public', path: '/alumni-giving' },
      { name: 'mentorship', path: '/mentorship' },
    ];

    for (const m of modules) {
      await visit(page, m.name, `${BASE_URL}${m.path}`);
    }

    // Write report
    const byType: Record<string, number> = {};
    const byScreen: Record<string, number> = {};
    for (const e of errors) {
      byType[e.type] = (byType[e.type] || 0) + 1;
      byScreen[e.screen] = (byScreen[e.screen] || 0) + 1;
    }

    fs.writeFileSync(
      OUT_PATH,
      JSON.stringify(
        {
          role: 'institute_admin',
          email: ADMIN_EMAIL,
          baseUrl: BASE_URL,
          runAt: new Date().toISOString(),
          totalErrors: errors.length,
          summaryByType: byType,
          summaryByScreen: byScreen,
          errors,
        },
        null,
        2,
      ),
    );
    console.log(`[console-capture] ${errors.length} errors captured → ${OUT_PATH}`);
    console.log(`[console-capture] by type: ${JSON.stringify(byType)}`);
    console.log(`[console-capture] by screen: ${JSON.stringify(byScreen)}`);
  });
});
