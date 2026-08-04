import { test, expect, Page, ConsoleMessage, Request, Response } from '@playwright/test';

/**
 * ============================================================================
 *  ForgeCircle — Platform Roles Live Inspector (Production)
 *  Following: Live Production UI/UX Inspection & Error Fix Playbook (Phase 6)
 *
 *  Logs into the PRODUCTION ForgeCircle app as each of the 6 platform roles,
 *  captures ALL console output, network requests/responses, RPC calls,
 *  and UI state at each step. Outputs a telemetry JSON file per role.
 *
 *  Run:
 *    cd apps/web
 *    npx playwright test --config=playwright.demo.config.ts \
 *      tests/e2e/platform/platform-roles-live-inspector.spec.ts \
 *      --grep "ROLE 1"   # for a single role
 *
 *  Or all roles:
 *    npx playwright test --config=playwright.demo.config.ts \
 *      tests/e2e/platform/platform-roles-live-inspector.spec.ts
 * ============================================================================
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'ForgeP1lot2026!';

// ── Role definitions ────────────────────────────────────────────────────────

interface RoleRoute {
  path: string;
  label: string;
  expectHeading?: string;
}

interface RoleDef {
  id: string;
  label: string;
  email: string;
  homeRoute: string;
  routes: RoleRoute[];
}

const ROLES: RoleDef[] = [
  {
    id: 'account_manager',
    label: 'Account Manager',
    email: 'am@forgecircle.test',
    homeRoute: '/account-management',
    routes: [
      { path: '/account-management', label: 'AM Dashboard', expectHeading: 'Account Management Dashboard' },
      { path: '/account-management/renewals', label: 'Renewals Pipeline', expectHeading: 'Renewals Pipeline' },
      { path: '/account-management/expansion', label: 'Expansion Opportunities', expectHeading: 'Expansion Opportunities' },
      { path: '/account-management/contracts', label: 'Contracts Management', expectHeading: 'Contracts' },
      { path: '/account-management/nrr', label: 'NRR Snapshots', expectHeading: 'NRR Snapshots' },
    ],
  },
  {
    id: 'platform_support',
    label: 'Platform Support',
    email: 'platform-support@forgecircle.test',
    homeRoute: '/admin/support',
    routes: [
      { path: '/admin/support', label: 'Support Queue', expectHeading: 'Bugs & Issues Tracker' },
      { path: '/admin/access-requests', label: 'Access Requests (View-As)', expectHeading: 'Access' },
    ],
  },
  {
    id: 'customer_success_manager',
    label: 'Customer Success Manager',
    email: 'csm@forgecircle.test',
    homeRoute: '/customer-success',
    routes: [
      { path: '/customer-success', label: 'CSM Dashboard', expectHeading: 'Customer Success' },
      { path: '/customer-success/health', label: 'Institution Health', expectHeading: 'Institution Health' },
      { path: '/customer-success/qbrs', label: 'QBR Sessions', expectHeading: 'QBR Sessions' },
      { path: '/customer-success/engagement', label: 'Engagement Metrics', expectHeading: 'Engagement' },
      { path: '/account-management/renewals', label: 'Renewals Pipeline (shared)', expectHeading: 'Renewals Pipeline' },
    ],
  },
  {
    id: 'implementation_officer',
    label: 'Implementation Officer',
    email: 'implementation-officer@forgecircle.test',
    homeRoute: '/implementation',
    routes: [
      { path: '/implementation', label: 'Implementation Dashboard', expectHeading: 'Implementation Dashboard' },
      { path: '/implementation/onboarding', label: 'Onboarding Queue', expectHeading: 'Onboarding Queue' },
    ],
  },
  {
    id: 'platform_admin',
    label: 'Platform Admin',
    email: 'platform-admin-pure@forgecircle.test',
    homeRoute: '/platform',
    routes: [
      { path: '/platform', label: 'Platform Dashboard', expectHeading: 'Platform' },
      { path: '/platform/tenants', label: 'Institutions', expectHeading: 'Institutions' },
      { path: '/platform/packages', label: 'Packages', expectHeading: 'Package' },
      { path: '/platform/template-studio', label: 'Template Studio', expectHeading: 'Template' },
      { path: '/platform/health', label: 'Platform Health', expectHeading: 'Platform Health' },
      { path: '/platform/users', label: 'Platform Users', expectHeading: 'Platform Users' },
      { path: '/platform/feature-coverage', label: 'Feature Coverage', expectHeading: 'Feature' },
      { path: '/platform/access-control', label: 'Access Control', expectHeading: 'Super Admin Dashboard' },
      { path: '/admin/support', label: 'Support Tickets', expectHeading: 'Bugs & Issues Tracker' },
    ],
  },
  {
    id: 'platform_owner',
    label: 'Platform Owner',
    email: 'platform-owner@forgecircle.test',
    homeRoute: '/platform',
    routes: [
      { path: '/platform', label: 'Platform Dashboard', expectHeading: 'Platform' },
      { path: '/platform/tenants', label: 'Institutions', expectHeading: 'Institutions' },
      { path: '/platform/tenants/new', label: 'Create Institution', expectHeading: 'Create' },
      { path: '/platform/packages', label: 'Packages', expectHeading: 'Package' },
      { path: '/platform/template-studio', label: 'Template Studio', expectHeading: 'Template' },
      { path: '/platform/health', label: 'Platform Health', expectHeading: 'Platform Health' },
      { path: '/platform/users', label: 'Platform Users', expectHeading: 'Platform Users' },
      { path: '/platform/feature-coverage', label: 'Feature Coverage', expectHeading: 'Feature' },
      { path: '/platform/access-control', label: 'Access Control', expectHeading: 'Super Admin Dashboard' },
      { path: '/admin/support', label: 'Support Tickets', expectHeading: 'Bugs & Issues Tracker' },
    ],
  },
];

// ── Telemetry capture ───────────────────────────────────────────────────────

interface CapturedLog {
  type: string;
  text: string;
  url?: string;
  step?: string;
}

interface CapturedRPC {
  name: string;
  status: number;
  duration: number;
  error?: string;
  step?: string;
}

interface ButtonAudit {
  text: string;
  bg: string;
  color: string;
  contrastRatio: number;
  contrastOk: boolean;
  borderColor: string;
  fontSize: string;
  fontWeight: string;
  visible: boolean;
  disabled: boolean;
}

interface SidebarAudit {
  visibleGroups: string[];
  totalItems: number;
  unexpectedItems: string[];
}

interface RouteResult {
  path: string;
  label: string;
  finalUrl: string;
  redirected: boolean;
  redirectedTo: string;
  headingFound: boolean;
  headingText: string;
  consoleErrors: CapturedLog[];
  rpcErrors: CapturedRPC[];
  networkErrors: CapturedLog[];
  screenshotPath: string;
  buttons: ButtonAudit[];
  sidebar: SidebarAudit | null;
}

interface RoleTelemetry {
  roleId: string;
  roleLabel: string;
  email: string;
  loginSuccess: boolean;
  loginUrl: string;
  loginConsoleErrors: CapturedLog[];
  loginRpcErrors: CapturedRPC[];
  loginNetworkErrors: CapturedLog[];
  routes: RouteResult[];
  totalConsoleErrors: number;
  totalRpcErrors: number;
  totalNetworkErrors: number;
  totalRoutesAccessible: number;
  totalRoutesBlocked: number;
  timestamp: string;
}

// ── Helpers ─────────────────────────────────────────────────────────────────

async function loginAsRole(page: Page, email: string, password: string): Promise<{
  success: boolean;
  url: string;
  consoleErrors: CapturedLog[];
  rpcErrors: CapturedRPC[];
  networkErrors: CapturedLog[];
}> {
  const consoleErrors: CapturedLog[] = [];
  const rpcErrors: CapturedRPC[] = [];
  const networkErrors: CapturedLog[] = [];
  const currentStep = 'login';

  // Set up listeners
  page.on('console', (msg: ConsoleMessage) => {
    if (msg.type() === 'error') {
      consoleErrors.push({ type: 'error', text: msg.text().substring(0, 500), step: currentStep });
    }
  });

  page.on('pageerror', (err: Error) => {
    networkErrors.push({ type: 'pageerror', text: err.message.substring(0, 500), step: currentStep });
  });

  page.on('request', (req: Request) => {
    const url = req.url();
    if (url.includes('/rpc/')) {
      (req as any).__startTime = Date.now();
    }
  });

  page.on('response', async (resp: Response) => {
    const url = resp.url();
    if (url.includes('/rpc/')) {
      const rpcName = url.split('/rpc/')[1];
      const startTime = (resp.request() as any).__startTime || Date.now();
      const duration = Date.now() - startTime;
      if (resp.status() >= 400) {
        let error: string | undefined;
        try {
          const body = await resp.text();
          const parsed = JSON.parse(body);
          error = parsed.message || parsed.error || body.substring(0, 300);
        } catch {
          error = 'Could not read body';
        }
        rpcErrors.push({ name: rpcName, status: resp.status(), duration, error, step: currentStep });
      }
    }
    if (resp.status() >= 400 && !url.includes('/rpc/')) {
      networkErrors.push({ type: 'http', text: `${resp.status()} ${url.substring(0, 200)}`, step: currentStep });
    }
  });

  // Navigate to login
  await page.goto(`${BASE_URL}/login`, { waitUntil: 'networkidle' });
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.waitForTimeout(2000);

  // Type credentials
  const emailInput = page.locator('input#email, input[name="email"], input[type="email"]').first();
  const passwordInput = page.locator('input#password, input[name="password"], input[type="password"]').first();

  await emailInput.fill(email);
  await passwordInput.fill(password);

  // Click submit
  const submitButton = page.locator('button[type="submit"]').first();
  await submitButton.click();

  // Wait for redirect (up to 30s)
  try {
    await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30000 });
  } catch {
    // Still on login page
  }

  await page.waitForTimeout(5000); // Let post-login RPCs complete

  const finalUrl = page.url();
  const success = !finalUrl.includes('/login') && !finalUrl.includes('/access-denied');

  return { success, url: finalUrl, consoleErrors, rpcErrors, networkErrors };
}

async function inspectRoute(page: Page, route: RoleRoute, screenshotDir: string, roleId: string): Promise<RouteResult> {
  const consoleErrors: CapturedLog[] = [];
  const rpcErrors: CapturedRPC[] = [];
  const networkErrors: CapturedLog[] = [];
  const step = route.label;

  // Temporary listeners for this route
  const consoleHandler = (msg: ConsoleMessage) => {
    if (msg.type() === 'error') {
      consoleErrors.push({ type: 'error', text: msg.text().substring(0, 500), step });
    }
  };
  const errorHandler = (err: Error) => {
    networkErrors.push({ type: 'pageerror', text: err.message.substring(0, 500), step });
  };
  const requestHandler = (req: Request) => {
    if (req.url().includes('/rpc/')) {
      (req as any).__startTime = Date.now();
    }
  };
  const responseHandler = async (resp: Response) => {
    const url = resp.url();
    if (url.includes('/rpc/')) {
      const rpcName = url.split('/rpc/')[1];
      const startTime = (resp.request() as any).__startTime || Date.now();
      const duration = Date.now() - startTime;
      if (resp.status() >= 400) {
        let error: string | undefined;
        try {
          const body = await resp.text();
          const parsed = JSON.parse(body);
          error = parsed.message || parsed.error || body.substring(0, 300);
        } catch {
          error = 'Could not read body';
        }
        rpcErrors.push({ name: rpcName, status: resp.status(), duration, error, step });
      }
    }
    if (resp.status() >= 400 && !url.includes('/rpc/')) {
      networkErrors.push({ type: 'http', text: `${resp.status()} ${url.substring(0, 200)}`, step });
    }
  };

  page.on('console', consoleHandler);
  page.on('pageerror', errorHandler);
  page.on('request', requestHandler);
  page.on('response', responseHandler);

  // Navigate
  await page.goto(`${BASE_URL}${route.path}`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(3000); // Let lazy components load

  const finalUrl = page.url();
  const redirected = finalUrl.includes('/access-denied') || finalUrl.includes('/login');
  const redirectedTo = redirected ? finalUrl.replace(BASE_URL, '') : '';

  // Check for heading
  let headingFound = false;
  let headingText = '';
  if (route.expectHeading) {
    try {
      const heading = page.locator(`h1, h2`).filter({ hasText: route.expectHeading }).first();
      headingFound = await heading.isVisible({ timeout: 5000 }).catch(() => false);
      if (headingFound) {
        headingText = await heading.textContent().catch(() => '');
      }
    } catch {
      // Heading not found
    }
  }

  // ── Visual Audit: Buttons ──
  const buttons: ButtonAudit[] = [];
  if (!redirected) {
    try {
      const btnLocator = page.locator('button:visible, a[role="button"]:visible, a.btn:visible, a[class*="button"]:visible, input[type="submit"]:visible');
      const btnCount = await btnLocator.count();
      const maxButtons = Math.min(btnCount, 20); // cap at 20 per page
      for (let i = 0; i < maxButtons; i++) {
        try {
          const btn = btnLocator.nth(i);
          const text = (await btn.textContent().catch(() => '') || '').trim().substring(0, 60);
          if (!text) continue;
          const styles = await btn.evaluate((el) => {
            const cs = window.getComputedStyle(el);
            // Walk up the parent tree to find the first non-transparent background
            let bg = cs.backgroundColor;
            if (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent') {
              let parent = el.parentElement;
              while (parent && (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent')) {
                const ps = window.getComputedStyle(parent);
                bg = ps.backgroundColor;
                parent = parent.parentElement;
              }
            }
            return {
              bg,
              color: cs.color,
              borderColor: cs.borderTopColor || cs.borderColor,
              fontSize: cs.fontSize,
              fontWeight: cs.fontWeight,
              visible: el.offsetParent !== null,
              disabled: el.disabled === true || el.getAttribute('aria-disabled') === 'true' || cs.cursor === 'not-allowed' || parseFloat(cs.opacity) < 0.6,
            };
          }).catch(() => ({ bg: '', color: '', borderColor: '', fontSize: '', fontWeight: '', visible: false, disabled: false }));
          // Calculate contrast ratio (WCAG exempts disabled elements)
          const contrastRatio = calculateContrast(styles.color, styles.bg);
          const isDisabled = styles.disabled;
          buttons.push({
            text,
            bg: styles.bg,
            color: styles.color,
            contrastRatio: Math.round(contrastRatio * 100) / 100,
            contrastOk: isDisabled || contrastRatio >= 4.5,
            borderColor: styles.borderColor,
            fontSize: styles.fontSize,
            fontWeight: styles.fontWeight,
            visible: styles.visible,
            disabled: isDisabled,
          });
        } catch { /* skip */ }
      }
    } catch { /* skip */ }
  }

  // ── Visual Audit: Sidebar ──
  let sidebar: SidebarAudit | null = null;
  if (!redirected) {
    try {
      const sidebarGroups = await page.locator('nav [data-testid*="nav-"], nav a[href]').evaluateAll((els) => {
        return els.map((el) => ({
          text: (el.textContent || '').trim().substring(0, 60),
          href: el.getAttribute('href') || '',
          testId: el.getAttribute('data-testid') || '',
        }));
      }).catch(() => []);
      const visibleGroups = sidebarGroups.map((s) => s.text).filter(Boolean);
      // Check for unexpected tenant-scoped items in platform users
      const unexpectedItems = sidebarGroups
        .filter((s) => {
          const h = s.href || '';
          const t = s.text.toLowerCase();
          // These are tenant-scoped items that pure platform users should NOT see
          return h.includes('/directory') || h.includes('/mentorship') ||
                 h.includes('/jobs') || h.includes('/events') ||
                 h.includes('/groups') || h.includes('/placement-staff') ||
                 h.includes('/alumni-giving') || h.includes('/placement/') ||
                 t.includes('alumni directory') || t.includes('companies') ||
                 t.includes('campus placement') || t.includes('mentorship');
        })
        .map((s) => `${s.text} (${s.href})`);
      sidebar = {
        visibleGroups,
        totalItems: sidebarGroups.length,
        unexpectedItems,
      };
    } catch { /* skip */ }
  }

  // Take screenshot
  const screenshotPath = `${screenshotDir}/${roleId}-${route.path.replace(/\//g, '_')}.png`;
  await page.screenshot({ path: screenshotPath, fullPage: true }).catch(() => {});

  // Clean up listeners
  page.off('console', consoleHandler);
  page.off('pageerror', errorHandler);
  page.off('request', requestHandler);
  page.off('response', responseHandler);

  return {
    path: route.path,
    label: route.label,
    finalUrl: finalUrl.replace(BASE_URL, ''),
    redirected,
    redirectedTo,
    headingFound,
    headingText,
    consoleErrors,
    rpcErrors,
    networkErrors,
    screenshotPath,
    buttons,
    sidebar,
  };
}

// ── Color contrast helper ────────────────────────────────────────────────────
function hexToRgb(color: string): [number, number, number] | null {
  // Parse rgb(r, g, b) or rgba(r, g, b, a) or #rrggbb
  const rgbMatch = color.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
  if (rgbMatch) return [parseInt(rgbMatch[1]), parseInt(rgbMatch[2]), parseInt(rgbMatch[3])];
  const hexMatch = color.match(/#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})/i);
  if (hexMatch) return [parseInt(hexMatch[1], 16), parseInt(hexMatch[2], 16), parseInt(hexMatch[3], 16)];
  return null;
}

function relativeLuminance(rgb: [number, number, number]): number {
  const [r, g, b] = rgb.map((c) => {
    const s = c / 255;
    return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function calculateContrast(color1: string, color2: string): number {
  const rgb1 = hexToRgb(color1);
  const rgb2 = hexToRgb(color2);
  if (!rgb1 || !rgb2) return 999; // Can't parse — assume OK
  const l1 = relativeLuminance(rgb1);
  const l2 = relativeLuminance(rgb2);
  const lighter = Math.max(l1, l2);
  const darker = Math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

function printRoleReport(telemetry: RoleTelemetry) {
  console.log('\n═══════════════════════════════════════════════════════════════');
  console.log(`  ROLE: ${telemetry.roleLabel} (${telemetry.email})`);
  console.log('═══════════════════════════════════════════════════════════════');
  console.log(`  Login: ${telemetry.loginSuccess ? 'SUCCESS ✅' : 'FAILED ❌'} → ${telemetry.loginUrl}`);
  console.log(`  Login errors: ${telemetry.loginConsoleErrors.length} console, ${telemetry.loginRpcErrors.length} RPC, ${telemetry.loginNetworkErrors.length} network`);

  if (telemetry.loginConsoleErrors.length > 0) {
    console.log('  ── Login Console Errors ──');
    telemetry.loginConsoleErrors.forEach((e) => console.log(`    ❌ ${e.text.substring(0, 150)}`));
  }
  if (telemetry.loginRpcErrors.length > 0) {
    console.log('  ── Login RPC Errors ──');
    telemetry.loginRpcErrors.forEach((r) => console.log(`    ❌ ${r.name} → ${r.status}: ${r.error?.substring(0, 150)}`));
  }

  console.log(`\n  Routes: ${telemetry.totalRoutesAccessible} accessible, ${telemetry.totalRoutesBlocked} blocked`);
  console.log('  ────────────────────────────────────────────────────────────');

  telemetry.routes.forEach((r) => {
    const status = r.redirected ? 'BLOCKED ❌' : r.headingFound ? 'OK ✅' : 'NO HEADING ⚠️';
    console.log(`  ${status}  ${r.label.padEnd(30)} ${r.path.padEnd(40)} → ${r.finalUrl}`);
    if (r.consoleErrors.length > 0) {
      r.consoleErrors.forEach((e) => console.log(`         ❌ console: ${e.text.substring(0, 120)}`));
    }
    if (r.rpcErrors.length > 0) {
      r.rpcErrors.forEach((e) => console.log(`         ❌ RPC: ${e.name} → ${e.status}: ${e.error?.substring(0, 120)}`));
    }
    if (r.networkErrors.length > 0) {
      r.networkErrors.forEach((e) => console.log(`         ❌ net: ${e.text.substring(0, 120)}`));
    }
    // Button audit
    if (r.buttons && r.buttons.length > 0) {
      const badButtons = r.buttons.filter((b) => !b.contrastOk);
      if (badButtons.length > 0) {
        console.log(`         ⚠️  Button contrast issues (${badButtons.length}/${r.buttons.length}):`);
        badButtons.forEach((b) => console.log(`            "${b.text.substring(0, 40)}" color=${b.color} bg=${b.bg} ratio=${b.contrastRatio}:1 (needs ≥4.5)`));
      }
      // Check for invisible/empty buttons
      const invisible = r.buttons.filter((b) => !b.visible);
      if (invisible.length > 0) {
        console.log(`         ⚠️  Invisible buttons: ${invisible.length}`);
      }
    }
    // Sidebar audit
    if (r.sidebar) {
      if (r.sidebar.unexpectedItems.length > 0) {
        console.log(`         🚨 SIDEBAR LEAK: ${r.sidebar.unexpectedItems.length} unexpected tenant-scoped items:`);
        r.sidebar.unexpectedItems.forEach((item) => console.log(`            → ${item}`));
      }
    }
  });

  console.log('\n  ── TOTALS ──');
  console.log(`    Console errors: ${telemetry.totalConsoleErrors}`);
  console.log(`    RPC errors:     ${telemetry.totalRpcErrors}`);
  console.log(`    Network errors: ${telemetry.totalNetworkErrors}`);
  console.log(`    Routes OK:      ${telemetry.totalRoutesAccessible}/${telemetry.routes.length}`);
  // Sidebar leak summary
  const sidebarLeaks = telemetry.routes.filter((r) => r.sidebar && r.sidebar.unexpectedItems.length > 0);
  if (sidebarLeaks.length > 0) {
    console.log(`    🚨 SIDEBAR LEAKS: ${sidebarLeaks.length} routes have unexpected tenant-scoped items`);
  }
  // Button contrast summary
  const badContrastRoutes = telemetry.routes.filter((r) => r.buttons && r.buttons.some((b) => !b.contrastOk));
  if (badContrastRoutes.length > 0) {
    const totalBad = badContrastRoutes.reduce((sum, r) => sum + (r.buttons?.filter((b) => !b.contrastOk).length || 0), 0);
    console.log(`    ⚠️  BUTTON CONTRAST: ${totalBad} buttons across ${badContrastRoutes.length} routes fail WCAG 4.5:1`);
  }
  console.log('═══════════════════════════════════════════════════════════════\n');
}

// ── Test factory ─────────────────────────────────────────────────────────────

const SCREENSHOT_DIR = 'tests/e2e/platform/screenshots';

// Create a test for each role
for (const role of ROLES) {
  test(`ROLE ${ROLES.indexOf(role) + 1}: ${role.label} — Live Inspector`, async ({ page }) => {
    console.log(`\n🔍 Starting inspection for ${role.label} (${role.email})`);

    // Login
    const loginResult = await loginAsRole(page, role.email, PASSWORD);

    const telemetry: RoleTelemetry = {
      roleId: role.id,
      roleLabel: role.label,
      email: role.email,
      loginSuccess: loginResult.success,
      loginUrl: loginResult.url.replace(BASE_URL, ''),
      loginConsoleErrors: loginResult.consoleErrors,
      loginRpcErrors: loginResult.rpcErrors,
      loginNetworkErrors: loginResult.networkErrors,
      routes: [],
      totalConsoleErrors: loginResult.consoleErrors.length,
      totalRpcErrors: loginResult.rpcErrors.length,
      totalNetworkErrors: loginResult.networkErrors.length,
      totalRoutesAccessible: 0,
      totalRoutesBlocked: 0,
      timestamp: new Date().toISOString(),
    };

    // If login failed, skip route inspection
    if (!loginResult.success) {
      console.log(`❌ Login failed for ${role.label} — skipping route inspection`);
      printRoleReport(telemetry);
      // Save telemetry
      const fs = require('fs');
      fs.writeFileSync(
        `tests/e2e/platform/${role.id}-telemetry.json`,
        JSON.stringify(telemetry, null, 2)
      );
      expect(telemetry.loginSuccess, `Login should succeed for ${role.label}`).toBe(true);
      return;
    }

    // Inspect each route
    for (const route of role.routes) {
      console.log(`  → Inspecting ${route.label} (${route.path})`);
      const result = await inspectRoute(page, route, SCREENSHOT_DIR, role.id);
      telemetry.routes.push(result);

      if (result.redirected) {
        telemetry.totalRoutesBlocked++;
      } else {
        telemetry.totalRoutesAccessible++;
      }
      telemetry.totalConsoleErrors += result.consoleErrors.length;
      telemetry.totalRpcErrors += result.rpcErrors.length;
      telemetry.totalNetworkErrors += result.networkErrors.length;
    }

    // Print report
    printRoleReport(telemetry);

    // Save telemetry JSON
    const fs = require('fs');
    if (!fs.existsSync('tests/e2e/platform')) {
      fs.mkdirSync('tests/e2e/platform', { recursive: true });
    }
    fs.writeFileSync(
      `tests/e2e/platform/${role.id}-telemetry.json`,
      JSON.stringify(telemetry, null, 2)
    );

    // Assertions — login must succeed, at least 80% of routes accessible
    expect(telemetry.loginSuccess, `Login should succeed for ${role.label}`).toBe(true);
    const accessibilityRate = telemetry.totalRoutesAccessible / telemetry.routes.length;
    expect(
      accessibilityRate,
      `${role.label}: at least 80% of routes should be accessible (got ${telemetry.totalRoutesAccessible}/${telemetry.routes.length})`
    ).toBeGreaterThanOrEqual(0.8);
  });
}
