/**
 * Sandbox Shell E2E Inspection — Tests the actual sandbox experience.
 *
 * Uses a pre-created session token to bypass OTP and test the sandbox shell directly.
 * Tests: session loading, seed data display, role switcher, language switcher,
 * CSV export, guided tour, security panel, session end screen.
 *
 * Prerequisite: A test session must exist in the DB. Run the SQL setup first.
 */

import { test, expect, Page, ConsoleMessage, Request, Response } from '@playwright/test';

const BASE_URL = process.env.INSPECTION_BASE_URL || 'http://localhost:3001';

// This token is created by the inspection setup SQL.
// It expires in 15 minutes — run this test immediately after creation.
const SESSION_TOKEN = process.env.SANDBOX_TEST_TOKEN || 'eacee639b71e989256278704c556ee6188e36eba2d25af34dc0a6799796768a4';

const capturedErrors: { step: string; type: string; severity: string; message: string; url?: string; status?: number; body?: string }[] = [];
const rpcCalls: { step: string; rpcName: string; status: number }[] = [];

function setupCapture(page: Page, step: string) {
  page.on('console', (msg: ConsoleMessage) => {
    const type = msg.type();
    if (type === 'error' || type === 'warning') {
      capturedErrors.push({
        step, type: 'console', severity: type, message: msg.text(),
      });
    }
  });

  page.on('pageerror', (err: Error) => {
    capturedErrors.push({
      step, type: 'console', severity: 'error', message: `PAGE ERROR: ${err.message}`,
    });
  });

  page.on('response', (response: Response) => {
    const url = response.url();
    if (url.includes('/rest/v1/') || url.includes('/functions/v1/')) {
      const status = response.status();
      const rpcMatch = url.match(/\/rpc\/(\w+)/);
      const rpcName = rpcMatch ? rpcMatch[1] : url.split('/').pop() || 'unknown';

      if (status >= 400) {
        response.text().then((body) => {
          capturedErrors.push({
            step, type: 'rpc', severity: 'error',
            message: `RPC ${rpcName} failed: ${status}`,
            url, status, body: body.substring(0, 500),
          });
        });
      }

      rpcCalls.push({ step, rpcName, status });
    }

    if (url.includes('/auth/v1/') && response.status() >= 400) {
      response.text().then((body) => {
        capturedErrors.push({
          step, type: 'network', severity: 'error',
          message: `Auth call failed: ${response.status()}`,
          url, status: response.status(), body: body.substring(0, 500),
        });
      });
    }
  });

  page.on('requestfailed', (request: Request) => {
    capturedErrors.push({
      step, type: 'network', severity: 'error',
      message: `Request failed: ${request.failure()?.errorText || 'unknown'}`,
      url: request.url(),
    });
  });
}

test.describe('Sandbox Shell Inspection', () => {
  test.setTimeout(180000);

  test('Step 1: Session loads via /sandbox?session=TOKEN', async ({ page }) => {
    setupCapture(page, 'session-load');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Should NOT redirect to /explore (session is valid)
    const url = page.url();
    console.log(`[Step 1] Current URL: ${url}`);
    expect(url).toContain('/sandbox');

    // Should show the sandbox shell (not the loading or error state)
    const sandboxShell = page.locator('[data-testid="sandbox-shell"], .bg-\\[\\#111b2e\\]').first();
    const shellVisible = await sandboxShell.isVisible({ timeout: 10000 }).catch(() => false);
    console.log(`[Step 1] Sandbox shell visible: ${shellVisible}`);

    // Check for "Sandbox Mode" badge or "ForgeCircle Sandbox" text
    const sandboxBadge = page.locator('text=/Sandbox Mode|ForgeCircle Sandbox/i');
    const badgeCount = await sandboxBadge.count();
    console.log(`[Step 1] Sandbox badge found: ${badgeCount}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/10-session-loaded.png', fullPage: true });
  });

  test('Step 2: Seed data displays — Dashboard with real stats', async ({ page }) => {
    setupCapture(page, 'dashboard');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Check for Dashboard view
    const dashboardTitle = page.locator('text=/Dashboard/i').first();
    const dashboardVisible = await dashboardTitle.isVisible({ timeout: 10000 }).catch(() => false);
    console.log(`[Step 2] Dashboard visible: ${dashboardVisible}`);

    // Check for seed data stats (should show real numbers, not "10,247")
    const statsCards = page.locator('text=/Alumni|Events|Jobs|Mentors/i');
    const statsCount = await statsCards.count();
    console.log(`[Step 2] Stats cards found: ${statsCount}`);

    // Check that stats show small numbers (5 alumni, 3 events, etc.) not fake "10,247"
    const bodyText = await page.locator('body').innerText();
    const hasFakeStats = bodyText.includes('10,247') || bodyText.includes('3,891');
    console.log(`[Step 2] Has fake stats (10,247): ${hasFakeStats}`);

    // Check for data isolation proof callout
    const isolationProof = page.locator('text=/data is isolated|Row-Level Security|RLS/i');
    const isolationCount = await isolationProof.count();
    console.log(`[Step 2] Data isolation proof found: ${isolationCount}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/11-dashboard.png', fullPage: true });
  });

  test('Step 3: Directory view — alumni profiles from seed data', async ({ page }) => {
    setupCapture(page, 'directory');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Click Directory in sidebar
    const directoryNav = page.locator('text=/Directory|Alumni Directory/i').first();
    await directoryNav.click().catch(() => {});
    await page.waitForTimeout(2000);

    // Check for alumni cards
    const alumniCards = page.locator('text=/alumni profiles|Alumni Directory/i');
    const titleVisible = await alumniCards.first().isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 3] Directory title visible: ${titleVisible}`);

    // Check for actual alumni data (names, graduation years)
    const profileCards = page.locator('.rounded-xl.border.border-gray-200.bg-white.p-4');
    const profileCount = await profileCards.count();
    console.log(`[Step 3] Profile cards found: ${profileCount}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/12-directory.png', fullPage: true });
  });

  test('Step 4: Role switcher — switch to Alumni role', async ({ page }) => {
    setupCapture(page, 'role-switch');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Find and click the role switcher button
    const roleSwitcher = page.locator('button:has-text("Institute Owner"), button:has-text("Alumni Coordinator"), button:has-text("View as")').first();
    const roleSwitcherVisible = await roleSwitcher.isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 4] Role switcher visible: ${roleSwitcherVisible}`);

    if (roleSwitcherVisible) {
      await roleSwitcher.click();
      await page.waitForTimeout(1000);

      // Click "Alumni Member" role
      const alumniRole = page.locator('text=/Alumni Member/i').first();
      if (await alumniRole.isVisible({ timeout: 3000 }).catch(() => false)) {
        await alumniRole.click();
        await page.waitForTimeout(2000);
        console.log('[Step 4] Switched to Alumni role');
      }
    }

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/13-role-switch.png', fullPage: true });
  });

  test('Step 5: Language switcher — switch to Hindi', async ({ page }) => {
    setupCapture(page, 'language-switch');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Find language switcher (button with flag or language name)
    const langSwitcher = page.locator('button[title*="language"], button:has-text("English"), button:has-text("हिन्दी")').first();
    const langVisible = await langSwitcher.isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 5] Language switcher visible: ${langVisible}`);

    if (langVisible) {
      await langSwitcher.click();
      await page.waitForTimeout(1000);

      // Click Hindi option
      const hindiOption = page.locator('text=/हिन्दी|Hindi/i').first();
      if (await hindiOption.isVisible({ timeout: 3000 }).catch(() => false)) {
        await hindiOption.click();
        await page.waitForTimeout(2000);
        console.log('[Step 5] Switched to Hindi');
      }
    }

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/14-language-switch.png', fullPage: true });
  });

  test('Step 6: CSV Export — verify download works', async ({ page }) => {
    setupCapture(page, 'csv-export');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`, { waitUntil: 'commit' });
    await page.waitForTimeout(5000);

    // Navigate to Export view — try multiple selectors
    // The sidebar item is "CSV Import/Export" under the "Data" group
    const exportNav = page.locator('text=/CSV Import|Data Export|Export/i').first();
    const exportVisible = await exportNav.isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 6] Export nav visible: ${exportVisible}`);

    if (exportVisible) {
      await exportNav.click().catch(() => {});
    } else {
      // Try expanding the "Data" group first, then click
      const dataGroup = page.locator('button:has-text("Data")').first();
      await dataGroup.click({ timeout: 5000 }).catch(() => {});
      await page.waitForTimeout(1000);
      const csvItem = page.locator('text=/CSV Import|Export/i').first();
      await csvItem.click({ timeout: 5000 }).catch(() => {});
    }
    await page.waitForTimeout(2000);

    // Check for export buttons
    const exportButtons = page.locator('text=/Export.*CSV|Download/i');
    const exportCount = await exportButtons.count();
    console.log(`[Step 6] Export buttons found: ${exportCount}`);

    // Check for "No lock-in" message
    const noLockin = page.locator('text=/No lock-in|your data/i');
    const noLockinCount = await noLockin.count();
    console.log(`[Step 6] "No lock-in" message found: ${noLockinCount}`);

    // Check for API access preview
    const apiPreview = page.locator('text=/API Access|curl/i');
    const apiCount = await apiPreview.count();
    console.log(`[Step 6] API access preview found: ${apiCount}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/15-csv-export.png', fullPage: true });
  });

  test('Step 7: Security panel — trust signals', async ({ page }) => {
    setupCapture(page, 'security-panel');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Find security button (shield icon)
    const securityBtn = page.locator('button[title*="Security"], button[title*="Trust"]').first();
    const securityVisible = await securityBtn.isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 7] Security button visible: ${securityVisible}`);

    if (securityVisible) {
      await securityBtn.click();
      await page.waitForTimeout(2000);

      // Check for security panel content
      const securityContent = page.locator('text=/RLS|encryption|DPDP|compliance|audit/i');
      const securityCount = await securityContent.count();
      console.log(`[Step 7] Security panel content found: ${securityCount}`);
    }

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/16-security-panel.png', fullPage: true });
  });

  test('Step 8: Session end screen — pricing + demo request', async ({ page }) => {
    setupCapture(page, 'session-end');

    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(3000);

    // Click "End Session" button
    const endBtn = page.locator('button:has-text("End Session"), button:has-text("Exit Sandbox")').first();
    const endVisible = await endBtn.isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 8] End session button visible: ${endVisible}`);

    if (endVisible) {
      await endBtn.click();
      await page.waitForTimeout(3000);

      // Check for session end screen
      const endScreenTitle = page.locator('text=/Session Complete|explored ForgeCircle|15 minutes/i');
      const endTitleVisible = await endScreenTitle.first().isVisible({ timeout: 5000 }).catch(() => false);
      console.log(`[Step 8] Session end screen visible: ${endTitleVisible}`);

      // Check for pricing plans
      const pricing = page.locator('text=/Starter|Professional|Enterprise/i');
      const pricingCount = await pricing.count();
      console.log(`[Step 8] Pricing plans found: ${pricingCount}`);

      // Check for crown jewels
      const crownJewels = page.locator('text=/Advanced Analytics|Bulk Email|Custom Branding|API Keys|Multi-campus/i');
      const jewelsCount = await crownJewels.count();
      console.log(`[Step 8] Crown jewels found: ${jewelsCount}`);

      // Check for demo request button
      const demoBtn = page.locator('button:has-text("Request"), button:has-text("demo"), button:has-text("Talk")').first();
      const demoVisible = await demoBtn.isVisible({ timeout: 3000 }).catch(() => false);
      console.log(`[Step 8] Demo request button visible: ${demoVisible}`);
    }

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/17-session-end.png', fullPage: true });
  });

  test.afterAll(() => {
    console.log('\n========== SANDBOX SHELL INSPECTION REPORT ==========\n');

    console.log(`Total RPC calls captured: ${rpcCalls.length}`);
    rpcCalls.forEach((rpc) => {
      console.log(`  [${rpc.step}] ${rpc.rpcName}: ${rpc.status}`);
    });

    const errors = capturedErrors.filter((e) => e.severity === 'error');
    const warnings = capturedErrors.filter((e) => e.severity === 'warning');

    console.log(`\nTotal errors/warnings: ${capturedErrors.length}`);
    console.log(`  Errors: ${errors.length}`);
    console.log(`  Warnings: ${warnings.length}`);

    if (errors.length > 0) {
      console.log('\n--- ERRORS ---');
      errors.forEach((err) => {
        console.log(`  [${err.step}] [${err.type}] ${err.message}`);
        if (err.url) console.log(`    URL: ${err.url}`);
        if (err.status) console.log(`    Status: ${err.status}`);
        if (err.body) console.log(`    Body: ${err.body.substring(0, 200)}`);
      });
    }

    if (warnings.length > 0) {
      console.log('\n--- WARNINGS ---');
      warnings.forEach((warn) => {
        console.log(`  [${warn.step}] [${warn.type}] ${warn.message}`);
      });
    }

    console.log('\n========== END REPORT ==========\n');
  });
});
