/**
 * lifecycle-helpers.ts — Shared utilities for ForgeCircle lifecycle discovery.
 * Pure discovery: real UI clicks, real API calls, no mocks.
 */

import { Browser, BrowserContext, ConsoleMessage, Page } from 'playwright';
import * as fs from 'fs';
import * as path from 'path';

export const BASE_URL = process.env.DISCOVERY_BASE_URL || 'http://localhost:3000';
export const PASSWORD = process.env.DISCOVERY_PASSWORD || '';
export const OUT_DIR = path.resolve(__dirname, '../../reports/tmp/discovery');
export const SCREENSHOT_DIR = path.join(OUT_DIR, 'screenshots');
export const LIFECYCLE_LOG = path.join(OUT_DIR, 'lifecycle-results.json');

if (!PASSWORD) throw new Error('Set DISCOVERY_PASSWORD env var');

export interface StepResult {
  step: string;
  status: 'pass' | 'fail' | 'blocked' | 'warning';
  detail: string;
  screenshot?: string;
  consoleErrors: string[];
  networkErrors: string[];
}

export interface LifecycleResult {
  lifecycle: string;
  role: string;
  email: string;
  steps: StepResult[];
  overallStatus: 'pass' | 'fail' | 'partial';
  summary: string;
}

const allResults: LifecycleResult[] = [];

export function getResults() {
  return allResults;
}

export function saveResults() {
  fs.writeFileSync(LIFECYCLE_LOG, JSON.stringify(allResults, null, 2));
  console.log(`Lifecycle results saved to: ${LIFECYCLE_LOG}`);
}

export function screenshotName(role: string, lifecycle: string, step: string): string {
  const clean = (s: string) => s.replace(/[^a-z0-9]/gi, '_').toLowerCase();
  return `${clean(role)}__${clean(lifecycle)}__${clean(step)}.png`;
}

export async function captureStep(
  page: Page,
  role: string,
  lifecycle: string,
  step: string,
  status: StepResult['status'],
  detail: string,
  consoleErrors: string[],
  networkErrors: string[]
): Promise<StepResult> {
  const sname = screenshotName(role, lifecycle, step);
  try {
    await page.screenshot({ path: path.join(SCREENSHOT_DIR, sname), fullPage: false });
  } catch {
    // ignore
  }
  const result: StepResult = { step, status, detail, screenshot: sname, consoleErrors, networkErrors };
  const icon = status === 'pass' ? '✓' : status === 'fail' ? '✗' : status === 'warning' ? '⚠' : '⛔';
  console.log(`    ${icon} [${step}] ${status.toUpperCase()} — ${detail.slice(0, 120)}`);
  return result;
}

export async function loginAs(
  browser: Browser,
  email: string,
  role: string
): Promise<{ context: BrowserContext; page: Page; results: StepResult[] } | null> {
  const results: StepResult[] = [];
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  // Disable dev auth bypass so real login form renders
  await context.addInitScript(() => {
    localStorage.setItem('FC_DEV_BYPASS_AUTH', '0');
  });

  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];

  const page = await context.newPage();
  page.on('console', (msg: ConsoleMessage) => {
    if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500));
  });
  page.on('response', (response) => {
    if (response.status() >= 400) {
      networkErrors.push(`${response.status()} ${response.url()}`.slice(0, 300));
    }
  });

  try {
    await page.goto(`${BASE_URL}/login`, { waitUntil: 'domcontentloaded', timeout: 20000 });
    await page.waitForSelector('[data-testid="login-email-input"]', { state: 'visible', timeout: 15000 });
    await page.fill('[data-testid="login-email-input"]', email);
    await page.fill('[data-testid="login-password-input"]', PASSWORD);
    await page.click('[data-testid="login-submit-button"]');

    await Promise.race([
      page.waitForURL(/\/dashboard/, { timeout: 20000 }),
      page.waitForSelector('[data-testid="login-error-message"], [data-testid="error-message"]', { timeout: 20000 }).catch(() => null),
    ]);

    if (page.url().includes('/dashboard')) {
      // Wait for AuthContext to finish initializing — the app shows "Initializing..."
      // or a loading spinner while the profile is being fetched.
      // Wait for the dashboard content to appear (not just the sidebar)
      await page.waitForSelector('text=Dashboard, text=Recent Activity, text=OPPORTUNITIES, [data-testid="sidebar"]', { timeout: 15000 }).catch(() => {});
      // Give AuthContext extra time to fetch profile and clear loading state
      await page.waitForTimeout(3000);
      results.push(await captureStep(page, role, 'login', 'login', 'pass', `Logged in as ${email}`, [], []));
      return { context, page, results };
    } else {
      const errText = await page.locator('[data-testid="login-error-message"], [data-testid="error-message"]').innerText({ timeout: 3000 }).catch(() => 'unknown login error');
      results.push(await captureStep(page, role, 'login', 'login', 'fail', `Login failed: ${errText}`, consoleErrors.slice(), networkErrors.slice()));
      await context.close();
      return null;
    }
  } catch (err: any) {
    results.push(await captureStep(page, role, 'login', 'login', 'fail', `Login exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
    await context.close();
    return null;
  }
}

export async function logout(page: Page): Promise<void> {
  try {
    // Look for logout button/link in sidebar or header
    const logoutBtn = page.locator('text=Logout').first();
    if (await logoutBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
      await logoutBtn.click();
      await page.waitForTimeout(2000);
    } else {
      // Try via header menu
      await page.goto(`${BASE_URL}/login`, { waitUntil: 'domcontentloaded' });
    }
  } catch {
    // ignore
  }
}

export async function navigateTo(page: Page, path: string, waitFor: string = 'body'): Promise<boolean> {
  try {
    await page.goto(`${BASE_URL}${path}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
    await page.waitForSelector(waitFor, { timeout: 8000 }).catch(() => {});
    await page.waitForTimeout(1500); // Let React render
    return true;
  } catch {
    return false;
  }
}

export async function clickIfVisible(page: Page, selector: string, timeout = 3000): Promise<boolean> {
  try {
    const el = page.locator(selector).first();
    if (await el.isVisible({ timeout }).catch(() => false)) {
      await el.click();
      await page.waitForTimeout(1000);
      return true;
    }
  } catch {
    // ignore
  }
  return false;
}

export async function fillField(page: Page, selector: string, value: string): Promise<boolean> {
  try {
    await page.fill(selector, value);
    return true;
  } catch {
    return false;
  }
}

export async function getText(page: Page, selector: string): Promise<string> {
  try {
    return await page.locator(selector).first().innerText({ timeout: 3000 });
  } catch {
    return '';
  }
}

export async function getVisibleText(page: Page): Promise<string> {
  try {
    return await page.locator('body').innerText({ timeout: 5000 });
  } catch {
    return '';
  }
}

export async function waitForToastOrAlert(page: Page, timeout = 5000): Promise<string> {
  try {
    // react-hot-toast renders divs with role="status" — wait for any to appear
    // Use a polling approach since toasts may appear and disappear quickly
    const startTime = Date.now();
    while (Date.now() - startTime < timeout) {
      // react-hot-toast
      const toast = page.locator('[role="status"]').first();
      if (await toast.isVisible({ timeout: 500 }).catch(() => false)) {
        const text = await toast.innerText({ timeout: 2000 }).catch(() => '');
        if (text) return text;
      }
      // Alert divs
      const alert = page.locator('[role="alert"], .auth-v2-alert-error, .error-message').first();
      if (await alert.isVisible({ timeout: 500 }).catch(() => false)) {
        const text = await alert.innerText({ timeout: 2000 }).catch(() => '');
        if (text) return text;
      }
      await page.waitForTimeout(500);
    }
  } catch {
    // ignore
  }
  return '';
}

export async function collectErrors(page: Page, consoleErrors: string[], networkErrors: string[]): Promise<{ consoleErrors: string[]; networkErrors: string[] }> {
  return {
    consoleErrors: consoleErrors.slice(-10), // last 10
    networkErrors: networkErrors.slice(-10),
  };
}

export function recordResult(result: LifecycleResult) {
  allResults.push(result);
  const icon = result.overallStatus === 'pass' ? '✓' : result.overallStatus === 'fail' ? '✗' : '◐';
  console.log(`\n  ${icon} LIFECYCLE: ${result.lifecycle} [${result.role}] — ${result.overallStatus.toUpperCase()}: ${result.summary}\n`);
}

export function makeResult(lifecycle: string, role: string, email: string, steps: StepResult[]): LifecycleResult {
  const fails = steps.filter((s) => s.status === 'fail').length;
  const passes = steps.filter((s) => s.status === 'pass').length;
  const blocks = steps.filter((s) => s.status === 'blocked').length;
  const overallStatus: LifecycleResult['overallStatus'] = fails > 0 ? 'fail' : blocks > 0 ? 'partial' : 'pass';
  const summary = `${passes} pass, ${fails} fail, ${blocks} blocked, ${steps.length} total`;
  return { lifecycle, role, email, steps, overallStatus, summary };
}

// Role accounts
export const ACCOUNTS = {
  super_admin: { email: 'ashwinproject2024@gmail.com', role: 'super_admin', label: 'Super Admin' },
  admin: { email: 'rashwin.kumar0120@gmail.com', role: 'admin', label: 'Admin' },
  alumni: { email: 'forgeash320@gmail.com', role: 'alumni', label: 'Alumni' },
  student: { email: 'forgeashtech@gmail.com', role: 'student', label: 'Student' },
  employer: { email: 'forgeash83@gmail.com', role: 'employer', label: 'Employer' },
  placement_officer: { email: 'forgeashtech924@gmail.com', role: 'placement_officer', label: 'Placement Officer' },
};
