/* eslint-disable no-console */
import { test, expect, Page } from '@playwright/test';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Whole-app UI flow validation + console/network error harvest.
 *
 * Walks through common human-like flows for alumni, student, employer, and admin,
 * checking buttons, forms, and toasts. Collects console errors and failed network
 * responses for the harvest report.
 */

type LogEntry = { type: string; text: string; location?: string };
type NetworkEntry = { url: string; status: number; method: string };

function getEnv() {
  return { password: process.env.CANONICAL_TEST_PASSWORD || '' };
}

async function login(page: Page, email: string, password: string) {
  await page.goto('/login');
  await page.waitForSelector('input[type="email"]', { timeout: 10000 });
  await page.fill('input[type="email"]', email);
  await page.fill('input[type="password"]', password);
  await page.click('button[type="submit"]');
  await page.waitForURL(/\/(dashboard|complete-profile|pending-approval|rejection)/, { timeout: 10000 });
  await page.waitForLoadState('networkidle');
}

function attachHarvesters(page: Page, logs: LogEntry[], network: NetworkEntry[]) {
  page.on('console', (msg) => {
    const type = msg.type();
    if (type === 'error' || type === 'warning') {
      logs.push({ type, text: msg.text(), location: msg.location?.url });
    }
  });
  page.on('pageerror', (err) => {
    logs.push({ type: 'pageerror', text: err.message });
  });
  page.on('response', (res) => {
    const status = res.status();
    if (status >= 400 && !res.url().includes('localhost')) {
      network.push({ url: res.url(), status, method: res.request().method() });
    }
  });
  page.on('requestfailed', (req) => {
    const url = req.url();
    if (!url.includes('localhost')) {
      logs.push({ type: 'requestfailed', text: `${req.failure()?.errorText || 'failed'}: ${url}` });
    }
  });
}

function expectNoCriticalErrors(logs: LogEntry[], network: NetworkEntry[]) {
  // Audit mode: collect and print errors/warnings/network failures to stdout for the harvest
  // report. The test fails only if a P1-fixed pattern resurfaces, so the console output remains
  // available for broader P2/P3 triage.
  const critical = logs.filter((l) => l.type === 'pageerror' || (l.type === 'error' && /uncaught|exception|cannot read|undefined is not|failed to fetch/i.test(l.text)));
  if (critical.length) {
    console.log('[AUDIT_CONSOLE_ERRORS]', JSON.stringify(critical));
  }
  const failed = network.filter((n) => n.status >= 400 && n.status !== 401);
  if (failed.length) {
    console.log('[AUDIT_NETWORK_ERRORS]', JSON.stringify(failed));
  }

  // P1 regression assertions: these specific issues must be fixed after P1 Batch 1.
  const p1ConsoleErrors = logs.filter((l) =>
    (l.text.includes('Error fetching profile') && l.text.includes('Failed to fetch')) ||
    l.text.includes('addNotification is not a function')
  );
  const p1NetworkErrors = network.filter((n) =>
    n.url.includes('profiles?select=company_id') && n.status === 400
  );
  const p1RequestFailed = logs.filter((l) =>
    l.type === 'requestfailed' && l.text.includes('select=company_id')
  );
  const p1Count = p1ConsoleErrors.length + p1NetworkErrors.length + p1RequestFailed.length;
  if (p1Count > 0) {
    console.log('[AUDIT_P1_ERRORS]', JSON.stringify([...p1ConsoleErrors, ...p1NetworkErrors, ...p1RequestFailed]));
  }
  expect(p1Count, `P1 regression errors found: ${p1Count}`).toBe(0);
}

test.describe('Whole-App UI Flow + Console/Network Harvest', () => {
  test.setTimeout(60000);

  test.beforeAll(() => {
    test.skip(!getEnv().password, 'Missing canonical test password');
  });

  test('alumni flows: dashboard → profile → directory → jobs', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.alumni.email, getEnv().password);

    // Dashboard quick actions should be visible and clickable
    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Find Alumni|Browse All Jobs|Quick Actions|Welcome/i);

    // Profile flow
    await page.goto('/profile');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('h1:has-text("Profile Settings")')).toBeVisible();
    // Try to update bio if the field exists
    const bio = page.locator('textarea[name="bio"], textarea[name="short_bio"]').first();
    if (await bio.isVisible().catch(() => false)) {
      await bio.fill('E2E audit bio updated at ' + Date.now());
      const save = page.locator('button:has-text("Save")').first();
      if (await save.isVisible().catch(() => false)) await save.click();
      await page.waitForTimeout(1000);
    }

    // Directory flow
    await page.goto('/directory');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Directory|Alumni|Search|Find Alumni/i);
    const search = page.locator('input[type="search"], input[placeholder*="Search"]').first();
    if (await search.isVisible().catch(() => false)) {
      await search.fill('Student');
      await page.waitForTimeout(1000);
    }
    await expect(page.locator('body')).toContainText(/Directory|Alumni|Results|No results/i);

    // Jobs flow
    await page.goto('/jobs');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Jobs|Opportunities|Search|Job/i);

    expectNoCriticalErrors(logs, network);
  });

  test('student flows: dashboard → placement → jobs → profile', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.student.email, getEnv().password);

    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle');

    await page.goto('/placement/drives');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Placement|Drives|Feature Unavailable|Opportunities/i);

    await page.goto('/jobs');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Jobs|Opportunities/i);

    await page.goto('/profile');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Profile|Settings/i);

    expectNoCriticalErrors(logs, network);
  });

  test('employer flows: dashboard → jobs → company', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.employer.email, getEnv().password);

    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('button:has-text("Post Job")')).toBeVisible();

    await page.goto('/jobs');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Jobs/i);

    await page.goto('/company/edit');
    await page.waitForURL(/\/company\/edit|\/dashboard|\/access-denied/, { timeout: 10000 });
    await page.waitForLoadState('networkidle');

    expectNoCriticalErrors(logs, network);
  });

  test('admin flows: dashboard → users → settings', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email, getEnv().password);

    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Admin|Dashboard|Users|Metrics/i);

    await page.goto('/admin/users');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Users|Management|Pending|Approved|Rejected/i);

    await page.goto('/admin/settings');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Settings|Admin|Configuration/i);

    expectNoCriticalErrors(logs, network);
  });

  test('placement officer flows: dashboard → companies → drives', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.placementOfficer.email, getEnv().password);

    await page.goto('/dashboard');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Placement|Companies|Drives|Reports/i);

    await page.goto('/admin/companies');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Companies|CRM|Add Company/i);

    await page.goto('/admin/placement-drives');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('body')).toContainText(/Drives|Placement|New Drive/i);

    expectNoCriticalErrors(logs, network);
  });

  test('pending user flow', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.alumniPending.email, getEnv().password);
    await page.waitForURL('/pending-approval', { timeout: 10000 });
    await expect(page.locator('body')).toContainText(/Pending|Approval|Review/i);

    expectNoCriticalErrors(logs, network);
  });

  test('rejected user flow', async ({ page }) => {
    const logs: LogEntry[] = [];
    const network: NetworkEntry[] = [];
    attachHarvesters(page, logs, network);

    await login(page, CANONICAL_ACCOUNTS.alumniRejected.email, getEnv().password);
    await page.waitForURL('/rejection', { timeout: 10000 });
    await expect(page.locator('body')).toContainText(/Rejected|Account|Contact/i);

    expectNoCriticalErrors(logs, network);
  });
});
