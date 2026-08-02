import { Page, TestInfo } from '@playwright/test';

/**
 * Shared helpers for Platform Owner demo specs.
 * Captures console errors, page errors, network failures, and screenshots
 * for every route visited.
 */

export interface RouteResult {
  path: string;
  label: string;
  status: 'ok' | 'redirect' | 'error' | 'feature-unavailable' | 'access-denied' | 'empty';
  finalUrl: string;
  httpStatus?: number;
  consoleErrors: string[];
  consoleWarnings: string[];
  pageErrors: string[];
  networkErrors: string[];
  rpcErrors: string[];
  screenshot: string;
  loadTimeMs: number;
  hasContent: boolean;
  headingText?: string;
}

export class DemoCapture {
  page: Page;
  results: RouteResult[] = [];
  consoleErrors: string[] = [];
  consoleWarnings: string[] = [];
  pageErrors: string[] = [];
  networkErrors: string[] = [];
  rpcErrors: string[] = [];

  constructor(page: Page) {
    this.page = page;

    // Attach listeners once
    this.page.on('console', (msg) => {
      const text = msg.text();
      if (msg.type() === 'error') this.consoleErrors.push(text);
      if (msg.type() === 'warning') this.consoleWarnings.push(text);
      // PGRST202 = schema cache miss
      if (text.includes('PGRST') || text.includes('Could not find the function')) {
        this.rpcErrors.push(text);
      }
    });

    this.page.on('pageerror', (err) => {
      this.pageErrors.push(err.message);
    });

    this.page.on('requestfailed', (req) => {
      const url = req.url();
      // Skip favicon and static asset failures
      if (!url.includes('favicon') && !url.endsWith('.ico') && !url.endsWith('.png')) {
        this.networkErrors.push(`${req.method()} ${url} — ${req.failure()?.errorText || 'failed'}`);
      }
    });

    this.page.on('response', (res) => {
      const url = res.url();
      // Capture RPC failures (Supabase REST)
      if (url.includes('/rest/v1/') || url.includes('/functions/v1/')) {
        if (res.status() >= 400) {
          this.rpcErrors.push(`${res.status()} ${url}`);
        }
      }
    });
  }

  /** Reset per-route error buffers */
  reset() {
    this.consoleErrors = [];
    this.consoleWarnings = [];
    this.pageErrors = [];
    this.networkErrors = [];
    this.rpcErrors = [];
  }

  /** Visit a route, capture everything, return a RouteResult */
  async visit(path: string, label: string, screenshotDir: string): Promise<RouteResult> {
    this.reset();
    const start = Date.now();
    const screenshotPath = `${screenshotDir}/${path.replace(/\//g, '_').replace(/^_/, '') || 'root'}.png`;

    console.log(`\n  → [${label}] ${path}`);

    let finalUrl = path;
    let httpStatus: number | undefined;
    let hasContent = false;
    let headingText: string | undefined;

    try {
      const response = await this.page.goto(`http://localhost:3000${path}`, {
        waitUntil: 'networkidle',
        timeout: 30000,
      });
      httpStatus = response?.status();
      await this.page.waitForTimeout(3000); // Let lazy components load

      finalUrl = this.page.url();
      finalUrl = finalUrl.replace('http://localhost:3000', '');

      // Check for content
      const bodyText = await this.page.locator('body').innerText({ timeout: 5000 }).catch(() => '');
      hasContent = bodyText.trim().length > 50;

      // Try to get the main heading
      const h1 = this.page.locator('h1').first();
      if (await h1.count() > 0) {
        headingText = await h1.innerText().catch(() => undefined);
      }

      // Determine status
      const pageText = bodyText.toLowerCase();
      let status: RouteResult['status'] = 'ok';

      if (finalUrl !== path && !finalUrl.startsWith(path)) {
        status = 'redirect';
      } else if (pageText.includes('feature unavailable') || pageText.includes('not available on your current plan')) {
        status = 'feature-unavailable';
      } else if (pageText.includes('access denied') || pageText.includes('you do not have permission')) {
        status = 'access-denied';
      } else if (this.pageErrors.length > 0 || this.rpcErrors.length > 0) {
        status = 'error';
      } else if (!hasContent) {
        status = 'empty';
      }

      // Take screenshot
      await this.page.screenshot({ path: screenshotPath, fullPage: false }).catch(() => {});

      const loadTimeMs = Date.now() - start;

      const result: RouteResult = {
        path,
        label,
        status,
        finalUrl,
        httpStatus,
        consoleErrors: [...this.consoleErrors],
        consoleWarnings: [...this.consoleWarnings],
        pageErrors: [...this.pageErrors],
        networkErrors: [...this.networkErrors],
        rpcErrors: [...this.rpcErrors],
        screenshot: screenshotPath,
        loadTimeMs,
        hasContent,
        headingText,
      };

      this.results.push(result);

      // Log summary
      const errCount = result.consoleErrors.length + result.pageErrors.length + result.rpcErrors.length;
      console.log(`    status=${status} | load=${loadTimeMs}ms | errors=${errCount} | heading="${headingText || 'none'}"`);
      if (result.consoleErrors.length > 0) {
        result.consoleErrors.slice(0, 3).forEach((e) => console.log(`    [console.error] ${e.slice(0, 150)}`));
      }
      if (result.pageErrors.length > 0) {
        result.pageErrors.slice(0, 3).forEach((e) => console.log(`    [pageerror] ${e.slice(0, 150)}`));
      }
      if (result.rpcErrors.length > 0) {
        result.rpcErrors.slice(0, 3).forEach((e) => console.log(`    [rpc] ${e.slice(0, 150)}`));
      }
      if (result.networkErrors.length > 0) {
        result.networkErrors.slice(0, 3).forEach((e) => console.log(`    [net] ${e.slice(0, 150)}`));
      }

      return result;
    } catch (err: any) {
      const loadTimeMs = Date.now() - start;
      console.log(`    [FATAL] ${err.message?.slice(0, 200)}`);

      await this.page.screenshot({ path: screenshotPath, fullPage: false }).catch(() => {});

      const result: RouteResult = {
        path,
        label,
        status: 'error',
        finalUrl,
        httpStatus,
        consoleErrors: [...this.consoleErrors],
        consoleWarnings: [...this.consoleWarnings],
        pageErrors: [...this.pageErrors, err.message || String(err)],
        networkErrors: [...this.networkErrors],
        rpcErrors: [...this.rpcErrors],
        screenshot: screenshotPath,
        loadTimeMs,
        hasContent: false,
      };
      this.results.push(result);
      return result;
    }
  }

  /** Inject production Supabase env vars into the browser before any page loads */
  async injectProductionEnv() {
    const PROD_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';
    const PROD_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68';

    await this.page.addInitScript(({ url, key }: { url: string; key: string }) => {
      // Ensure process.env exists, then override Supabase vars
      if (typeof (window as any).process === 'undefined') {
        (window as any).process = { env: {} };
      }
      (window as any).process.env = (window as any).process.env || {};
      (window as any).process.env.REACT_APP_SUPABASE_URL = url;
      (window as any).process.env.REACT_APP_SUPABASE_ANON_KEY = key;
      (window as any).process.env.REACT_APP_SUPABASE_KEY = key;
      (window as any).process.env.VITE_SUPABASE_URL = url;
      (window as any).process.env.VITE_SUPABASE_ANON_KEY = key;
      (window as any).process.env.NODE_ENV = 'development';
    }, { url: PROD_URL, key: PROD_KEY });
    console.log('  [env] Injected production Supabase env vars into browser');
  }

  /** Login as platform owner */
  async login(email: string, password: string) {
    console.log('\n━━ Logging in as Platform Owner ━━');
    console.log(`  Email: ${email}`);

    // Inject production env BEFORE navigating to any page
    await this.injectProductionEnv();

    await this.page.goto('http://localhost:3000/login', { waitUntil: 'networkidle' });
    await this.page.waitForTimeout(2000);
    await this.page.setViewportSize({ width: 1440, height: 900 });

    const emailInput = this.page.locator('input#email, input[name="email"], input[type="email"]').first();
    await emailInput.click();
    await emailInput.fill(email);

    const passwordInput = this.page.locator('input#password, input[name="password"], input[type="password"]').first();
    await passwordInput.click();
    await passwordInput.fill(password);

    const submitButton = this.page.locator('button[type="submit"]').first();
    await submitButton.click();

    // Wait for redirect
    await this.page.waitForURL('**/super-admin-dashboard**', { timeout: 30000 }).catch(() => {
      console.log('  [warn] Did not land on super-admin-dashboard, checking URL...');
    });

    await this.page.waitForTimeout(5000); // Let all post-login RPCs settle
    const url = this.page.url();
    console.log(`  Landed on: ${url}`);
    await this.page.screenshot({
      path: 'tests/e2e/demo/screenshots/po-00-login-result.png',
      fullPage: false,
    }).catch(() => {});
  }

  /** Print a summary report of all visited routes */
  printSummary() {
    console.log('\n\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log('  PLATFORM OWNER — FULL DEMO SUMMARY');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    const ok = this.results.filter((r) => r.status === 'ok');
    const redirects = this.results.filter((r) => r.status === 'redirect');
    const errors = this.results.filter((r) => r.status === 'error');
    const denied = this.results.filter((r) => r.status === 'access-denied');
    const unavailable = this.results.filter((r) => r.status === 'feature-unavailable');
    const empty = this.results.filter((r) => r.status === 'empty');

    console.log(`  Total routes visited: ${this.results.length}`);
    console.log(`  ✅ OK:               ${ok.length}`);
    console.log(`  ↗️  Redirects:        ${redirects.length}`);
    console.log(`  ❌ Errors:            ${errors.length}`);
    console.log(`  🚫 Access Denied:     ${denied.length}`);
    console.log(`  📦 Feature Unavail:   ${unavailable.length}`);
    console.log(`  ⬜ Empty:             ${empty.length}`);

    const totalErrors = this.results.reduce((sum, r) => sum + r.consoleErrors.length + r.pageErrors.length + r.rpcErrors.length, 0);
    const totalWarnings = this.results.reduce((sum, r) => sum + r.consoleWarnings.length, 0);
    const totalNetErrors = this.results.reduce((sum, r) => sum + r.networkErrors.length, 0);

    console.log(`\n  Console errors:   ${totalErrors}`);
    console.log(`  Console warnings: ${totalWarnings}`);
    console.log(`  Network errors:   ${totalNetErrors}`);

    if (errors.length > 0) {
      console.log('\n  ── Routes with errors ──');
      errors.forEach((r) => {
        console.log(`    ❌ ${r.path} — ${r.label}`);
        r.pageErrors.slice(0, 2).forEach((e) => console.log(`       pageerror: ${e.slice(0, 120)}`));
        r.rpcErrors.slice(0, 2).forEach((e) => console.log(`       rpc: ${e.slice(0, 120)}`));
        r.consoleErrors.slice(0, 2).forEach((e) => console.log(`       console: ${e.slice(0, 120)}`));
      });
    }

    if (denied.length > 0) {
      console.log('\n  ── Access denied routes ──');
      denied.forEach((r) => console.log(`    🚫 ${r.path} — ${r.label}`));
    }

    if (unavailable.length > 0) {
      console.log('\n  ── Feature unavailable routes ──');
      unavailable.forEach((r) => console.log(`    📦 ${r.path} — ${r.label}`));
    }

    if (redirects.length > 0) {
      console.log('\n  ── Redirected routes ──');
      redirects.forEach((r) => console.log(`    ↗️  ${r.path} → ${r.finalUrl}`));
    }

    console.log('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');
  }
}
