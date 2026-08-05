/**
 * Sandbox Full E2E Inspection — Live Production UI/UX Inspection Playbook
 *
 * Walks through the ENTIRE sandbox flow and captures:
 * - All console messages (errors, warnings, logs)
 * - All network requests (RPC calls, auth calls, edge functions)
 * - DOM state at each step
 * - RPC response status codes and bodies
 *
 * Flow: /explore landing → discipline select → LeadForm → DualVerification → (OTP step)
 *
 * The OTP step is the gate — we capture everything up to it,
 * then separately test the sandbox shell with a DB-created session.
 */

import { test, expect, Page, ConsoleMessage, Request, Response } from '@playwright/test';

const BASE_URL = process.env.INSPECTION_BASE_URL || 'http://localhost:3001';

interface CapturedError {
  step: string;
  type: 'console' | 'network' | 'rpc';
  severity: 'error' | 'warning';
  message: string;
  url?: string;
  status?: number;
  body?: string;
}

const capturedErrors: CapturedError[] = [];
const rpcCalls: { step: string; rpcName: string; status: number; body: string }[] = [];

function setupCapture(page: Page, step: string) {
  // Capture console messages
  page.on('console', (msg: ConsoleMessage) => {
    const type = msg.type();
    if (type === 'error' || type === 'warning') {
      capturedErrors.push({
        step,
        type: 'console',
        severity: type as 'error' | 'warning',
        message: msg.text(),
      });
    }
  });

  // Capture page errors (uncaught exceptions)
  page.on('pageerror', (err: Error) => {
    capturedErrors.push({
      step,
      type: 'console',
      severity: 'error',
      message: `PAGE ERROR: ${err.message}`,
    });
  });

  // Capture network responses (focus on Supabase RPC calls)
  page.on('response', (response: Response) => {
    const url = response.url();
    // Supabase REST API calls (PostgREST)
    if (url.includes('/rest/v1/') || url.includes('/functions/v1/')) {
      const status = response.status();
      const rpcMatch = url.match(/\/rpc\/(\w+)/);
      const rpcName = rpcMatch ? rpcMatch[1] : url.split('/').pop() || 'unknown';

      if (status >= 400) {
        response.text().then((body) => {
          capturedErrors.push({
            step,
            type: 'rpc',
            severity: 'error',
            message: `RPC ${rpcName} failed: ${status}`,
            url,
            status,
            body: body.substring(0, 500),
          });
        });
      }

      rpcCalls.push({
        step,
        rpcName,
        status,
        body: '',
      });
    }

    // Supabase Auth calls
    if (url.includes('/auth/v1/')) {
      const status = response.status();
      if (status >= 400) {
        response.text().then((body) => {
          capturedErrors.push({
            step,
            type: 'network',
            severity: 'error',
            message: `Auth call failed: ${status}`,
            url,
            status,
            body: body.substring(0, 500),
          });
        });
      }
    }

    // Edge function calls
    if (url.includes('/functions/v1/')) {
      const status = response.status();
      if (status >= 400) {
        response.text().then((body) => {
          capturedErrors.push({
            step,
            type: 'network',
            severity: 'error',
            message: `Edge function failed: ${status}`,
            url,
            status,
            body: body.substring(0, 500),
          });
        });
      }
    }
  });

  // Capture failed requests
  page.on('requestfailed', (request: Request) => {
    capturedErrors.push({
      step,
      type: 'network',
      severity: 'error',
      message: `Request failed: ${request.failure()?.errorText || 'unknown'}`,
      url: request.url(),
    });
  });
}

test.describe('Sandbox Full E2E Inspection', () => {
  test.setTimeout(180000);

  test('Step 1: /explore landing page loads correctly', async ({ page }) => {
    setupCapture(page, 'landing');

    await page.goto(`${BASE_URL}/explore`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Check page title/header
    const bodyText = await page.locator('body').innerText();
    expect(bodyText.toLowerCase()).toMatch(/explore|sandbox|15.*min/);

    // Check for discipline cards
    const disciplineCards = page.locator('text=/engineering|management|medical|arts|law/i');
    const count = await disciplineCards.count();
    console.log(`[Step 1] Discipline cards found: ${count}`);

    // Check trust badges
    const trustBadges = page.locator('text=/DPDP|15-min|No Credit Card|22 Languages/i');
    const badgeCount = await trustBadges.count();
    console.log(`[Step 1] Trust badges found: ${badgeCount}`);

    // Check "What you get" section
    const whatYouGet = page.locator('text=/Alumni Directory|Events.*Reunions|Job Board|Mentorship|Language Switcher|Data Export/i');
    const featureCount = await whatYouGet.count();
    console.log(`[Step 1] "What you get" features found: ${featureCount}`);

    // Screenshot
    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/01-landing.png', fullPage: true });
  });

  test('Step 2: Discipline selection → LeadForm appears', async ({ page }) => {
    setupCapture(page, 'discipline-select');

    await page.goto(`${BASE_URL}/explore`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1000);

    // Click Engineering discipline
    const engineeringCard = page.locator('text=/engineering/i').first();
    await engineeringCard.click();
    await page.waitForTimeout(2000);

    // Check that LeadForm appeared
    const formTitle = page.locator('text=/Your Details/i');
    await expect(formTitle).toBeVisible({ timeout: 10000 });

    // Check form fields exist
    const emailField = page.locator('input[name="email"], #lead-email, input[type="email"]').first();
    await expect(emailField).toBeVisible();

    const phoneField = page.locator('input[name="phone"], #lead-phone, input[type="tel"]').first();
    const phoneVisible = await phoneField.isVisible().catch(() => false);
    console.log(`[Step 2] Phone field visible: ${phoneVisible}`);

    // Check compliance badge
    const complianceBadge = page.locator('text=/DPDP|PDPA|PDPL|GDPR/i');
    const complianceCount = await complianceBadge.count();
    console.log(`[Step 2] Compliance badges found: ${complianceCount}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/02-lead-form.png', fullPage: true });
  });

  test('Step 3: LeadForm validation — rejects non-edu email', async ({ page }) => {
    setupCapture(page, 'form-validation');

    await page.goto(`${BASE_URL}/explore`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1000);

    // Click Engineering
    await page.locator('text=/engineering/i').first().click();
    await page.waitForTimeout(2000);

    // Fill with non-edu email
    const emailField = page.locator('input[name="email"], input[type="email"]').first();
    await emailField.fill('test@gmail.com');

    // Fill other required fields
    const phoneField = page.locator('input[name="phone"], input[type="tel"]').first();
    if (await phoneField.isVisible()) {
      await phoneField.fill('9' + Math.floor(Math.random() * 900000000 + 100000000).toString());
    }

    const firstNameField = page.locator('input[name="firstName"]').first();
    if (await firstNameField.isVisible()) {
      await firstNameField.fill('Test');
    }

    const institutionField = page.locator('input[name="institutionName"]').first();
    if (await institutionField.isVisible()) {
      await institutionField.fill('Test College');
    }

    // Submit button should be DISABLED for non-edu emails (correct behavior)
    const submitBtn = page.locator('button[type="submit"], button:has-text("Continue")').first();
    const isDisabled = await submitBtn.isDisabled({ timeout: 3000 }).catch(() => false);
    console.log(`[Step 3] Submit button disabled for non-edu email: ${isDisabled}`);

    // If not disabled, try clicking and check for error message
    if (!isDisabled) {
      await submitBtn.click().catch(() => {});
      await page.waitForTimeout(2000);
    }

    // Should show error about educational domain OR button should be disabled
    const errorText = page.locator('text=/educational domain|\.edu|\.ac\.in/i');
    const hasError = await errorText.count();
    console.log(`[Step 3] Educational domain validation error shown: ${hasError > 0}`);
    console.log(`[Step 3] Validation working: ${isDisabled || hasError > 0}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/03-validation-error.png', fullPage: true });
  });

  test('Step 4: LeadForm submission with .edu email → eligibility check → lead created', async ({ page }) => {
    setupCapture(page, 'form-submit');

    await page.goto(`${BASE_URL}/explore`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1000);

    // Click Engineering
    await page.locator('text=/engineering/i').first().click();
    await page.waitForTimeout(2000);

    // Fill with .edu email
    const emailField = page.locator('input[name="email"], input[type="email"]').first();
    await emailField.fill(`inspector+${Date.now()}@test-college.ac.in`);

    // Fill phone
    const phoneField = page.locator('input[name="phone"], input[type="tel"]').first();
    if (await phoneField.isVisible()) {
      await phoneField.fill('9' + Math.floor(Math.random() * 900000000 + 100000000).toString());
    }

    // Fill first name
    const firstNameField = page.locator('input[name="firstName"]').first();
    if (await firstNameField.isVisible()) {
      await firstNameField.fill('Inspector');
    }

    // Fill institution
    const institutionField = page.locator('input[name="institutionName"]').first();
    if (await institutionField.isVisible()) {
      await institutionField.fill('Test Engineering College');
    }

    // Submit
    const submitBtn = page.locator('button[type="submit"], button:has-text("Start"), button:has-text("Continue"), button:has-text("Submit")').first();
    if (await submitBtn.isVisible()) {
      await submitBtn.click();
      await page.waitForTimeout(5000);
    }

    // Check if we advanced to verification step
    const verifyTitle = page.locator('text=/Verify Your Identity|verification|OTP|code/i');
    const verifyVisible = await verifyTitle.count();
    console.log(`[Step 4] Advanced to verification step: ${verifyVisible > 0}`);

    // Check for eligibility errors
    const eligibilityError = page.locator('text=/not eligible|rate limit|already exists/i');
    const eligibilityErrorCount = await eligibilityError.count();
    console.log(`[Step 4] Eligibility errors: ${eligibilityErrorCount}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/04-verification-step.png', fullPage: true });
  });

  test('Step 5: Verification step — email-only UI (no SMS/WhatsApp)', async ({ page }) => {
    setupCapture(page, 'verification-ui');

    await page.goto(`${BASE_URL}/explore`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1000);

    // Click Engineering
    await page.locator('text=/engineering/i').first().click();
    await page.waitForTimeout(2000);

    // Fill and submit form
    const emailField = page.locator('input[name="email"], input[type="email"]').first();
    await emailField.fill(`inspector+${Date.now()}@test-college.edu`);

    const phoneField = page.locator('input[name="phone"], input[type="tel"]').first();
    if (await phoneField.isVisible()) {
      await phoneField.fill('9' + Math.floor(Math.random() * 900000000 + 100000000).toString());
    }

    const firstNameField = page.locator('input[name="firstName"]').first();
    if (await firstNameField.isVisible()) {
      await firstNameField.fill('Inspector');
    }

    const institutionField = page.locator('input[name="institutionName"]').first();
    if (await institutionField.isVisible()) {
      await institutionField.fill('Test College');
    }

    const submitBtn = page.locator('button[type="submit"], button:has-text("Start"), button:has-text("Continue"), button:has-text("Submit")').first();
    if (await submitBtn.isVisible()) {
      await submitBtn.click();
      await page.waitForTimeout(5000);
    }

    // Check that the verification screen shows email-only UI
    const verifyTitle = page.locator('text=/Verify Your Email/i');
    const verifyTitleVisible = await verifyTitle.isVisible({ timeout: 5000 }).catch(() => false);
    console.log(`[Step 5] "Verify Your Email" title visible: ${verifyTitleVisible}`);

    // SMS and WhatsApp should NOT be visible
    const smsMethod = page.locator('button:has-text("SMS")');
    const whatsappMethod = page.locator('button:has-text("WhatsApp")');
    const smsVisible = await smsMethod.isVisible({ timeout: 2000 }).catch(() => false);
    const whatsappVisible = await whatsappMethod.isVisible({ timeout: 2000 }).catch(() => false);
    console.log(`[Step 5] SMS method visible (should be false): ${smsVisible}`);
    console.log(`[Step 5] WhatsApp method visible (should be false): ${whatsappVisible}`);

    // Check for "Send verification code" button
    const sendBtn = page.locator('button:has-text("Send verification code")').first();
    const sendVisible = await sendBtn.isVisible({ timeout: 3000 }).catch(() => false);
    console.log(`[Step 5] Send verification code button visible: ${sendVisible}`);

    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/05-verification-email-only.png', fullPage: true });
  });

  test.afterAll(() => {
    console.log('\n========== SANDBOX INSPECTION REPORT ==========\n');

    console.log(`Total RPC calls captured: ${rpcCalls.length}`);
    rpcCalls.forEach((rpc) => {
      console.log(`  [${rpc.step}] ${rpc.rpcName}: ${rpc.status}`);
    });

    console.log(`\nTotal errors/warnings captured: ${capturedErrors.length}`);

    const errors = capturedErrors.filter((e) => e.severity === 'error');
    const warnings = capturedErrors.filter((e) => e.severity === 'warning');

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
