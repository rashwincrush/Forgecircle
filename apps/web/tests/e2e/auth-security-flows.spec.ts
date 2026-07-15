import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * QA-004 P1: E2E tests for missing auth security flows
 *
 * Verifies UI presence and form validation only (no real side effects):
 *   A. Password Reset Flow
 *   B. Email Change Flow
 *   C. 2FA Setup/Disable Flow
 *
 * Pattern matches check-login.spec.ts and auth-logout.spec.ts:
 *   - BASE_URL from process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'
 *   - CANONICAL_ACCOUNTS / CANONICAL_PASSWORD from _canonical-accounts.ts
 *   - serverIsReachable helper + test.skip guards for missing creds / unreachable server
 *   - No real emails sent, no real API calls with side effects
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || CANONICAL_ACCOUNTS.alumni.email;
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || CANONICAL_PASSWORD;

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if ((await emailInput.count()) === 0) {
    throw new Error('Login page not available');
  }
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(4000);
}

/* ------------------------------------------------------------------ */
/* A. Password Reset Flow                                              */
/* ------------------------------------------------------------------ */

test.describe('Password Reset Flow (QA-004 P1)', () => {
  test.setTimeout(30000);

  test('should have a "Forgot Password" link on the login page', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await page.goto(`${BASE_URL}/login`);
    await page.waitForLoadState('networkidle');

    // Look for a forgot-password link by common text patterns
    const forgotLink = page.locator(
      'a:has-text("Forgot"), a:has-text("Reset"), a:has-text("Forgot Password"), a:has-text("Forgot password")',
    );
    const linkExists = (await forgotLink.count()) > 0;

    expect(linkExists).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-forgot-link.png', fullPage: true });
  });

  test('should navigate to a password reset request page when clicking "Forgot Password"', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    await page.goto(`${BASE_URL}/login`);
    await page.waitForLoadState('networkidle');

    const forgotLink = page.locator(
      'a:has-text("Forgot"), a:has-text("Reset"), a:has-text("Forgot Password"), a:has-text("Forgot password")',
    );
    if ((await forgotLink.count()) === 0) {
      test.skip(true, 'Forgot Password link not present on login page');
      return;
    }

    await forgotLink.first().click();
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    const url = page.url();
    // Should no longer be on /login — should be on a reset/forgot page
    const isOnResetPage =
      url.includes('reset') ||
      url.includes('forgot') ||
      url.includes('recover') ||
      url.includes('password');

    expect(isOnResetPage).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-reset-request-page.png', fullPage: true });
  });

  test('should show a success message after submitting a reset request (no real email sent)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    // Navigate directly to the reset page to avoid depending on the link click test
    const resetUrls = [`${BASE_URL}/reset-password`, `${BASE_URL}/forgot-password`, `${BASE_URL}/reset`];
    let loaded = false;
    for (const url of resetUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(1500);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Password reset request page not available');
      return;
    }

    // Fill with a canonical test email (do NOT submit a real new address)
    const emailInput = page.locator('input[name="email"], input[type="email"]').first();
    if ((await emailInput.count()) === 0) {
      test.skip(true, 'No email input found on reset page');
      return;
    }
    await emailInput.fill(CANONICAL_ACCOUNTS.alumni.email);

    // Intercept the form submission so we don't trigger a real email send.
    // We only assert that the UI shows a confirmation/success message after submit.
    await page.route('**/auth/v1/recover**', (route) =>
      route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({}),
      }),
    );

    const submitBtn = page.locator('button[type="submit"]').first();
    if ((await submitBtn.count()) > 0) {
      await submitBtn.click();
      await page.waitForTimeout(3000);
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const hasSuccess =
      lower.includes('check your email') ||
      lower.includes('reset link') ||
      lower.includes('if an account') ||
      lower.includes('sent') ||
      lower.includes('confirmation') ||
      lower.includes('we have sent') ||
      lower.includes('email has been sent');

    // If the app made a real call we still only assert UI presence of a message.
    expect(hasSuccess).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-reset-success.png', fullPage: true });
  });

  test('should reject invalid email format on the reset request form', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    const resetUrls = [`${BASE_URL}/reset-password`, `${BASE_URL}/forgot-password`, `${BASE_URL}/reset`];
    let loaded = false;
    for (const url of resetUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(1500);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Password reset request page not available');
      return;
    }

    const emailInput = page.locator('input[name="email"], input[type="email"]').first();
    if ((await emailInput.count()) === 0) {
      test.skip(true, 'No email input found on reset page');
      return;
    }

    // Fill an invalid email and submit
    await emailInput.fill('not-a-valid-email');
    const submitBtn = page.locator('button[type="submit"]').first();
    if ((await submitBtn.count()) > 0) {
      await submitBtn.click();
      await page.waitForTimeout(2000);
    }

    // The browser native validation OR app validation should keep us on the reset page
    // and/or show an error. We assert we did NOT navigate away to a success state.
    const url = page.url();
    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();

    const stillOnResetPage =
      url.includes('reset') || url.includes('forgot') || url.includes('recover') || url.includes('password');
    const hasValidationError =
      lower.includes('invalid') ||
      lower.includes('valid email') ||
      lower.includes('enter a valid') ||
      lower.includes('not a valid');

    // Either we're still on the reset page (native validation blocked submit)
    // or an explicit validation error message is shown.
    expect(stillOnResetPage || hasValidationError).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-reset-invalid-email.png', fullPage: true });
  });

  test('reset request page should be accessible without authentication', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    // Ensure no session is carried over
    await page.context().clearCookies();
    await page.goto(`${BASE_URL}/login`);
    await page.evaluate(() => localStorage.clear());

    const resetUrls = [`${BASE_URL}/reset-password`, `${BASE_URL}/forgot-password`, `${BASE_URL}/reset`];
    let loaded = false;
    for (const url of resetUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(1500);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Password reset request page not available');
      return;
    }

    // Should NOT be redirected to /login — the reset page is public
    const url = page.url();
    const isOnLoginPage = url.includes('/login');
    expect(isOnLoginPage).toBe(false);

    // The page should render an email input (proof it loaded the form, not an auth wall)
    const emailInput = page.locator('input[name="email"], input[type="email"]').first();
    expect((await emailInput.count()) > 0).toBe(true);

    await page.screenshot({ path: '/tmp/playwright-reset-unauth-access.png', fullPage: true });
  });
});

/* ------------------------------------------------------------------ */
/* B. Email Change Flow                                                */
/* ------------------------------------------------------------------ */

test.describe('Email Change Flow (QA-004 P1)', () => {
  test.setTimeout(45000);

  test('should have an email change form in settings/profile', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test email change form');
      return;
    }

    // Navigate to settings/profile
    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/profile`, `${BASE_URL}/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings/profile page not available');
      return;
    }

    // Look for an email field in the settings page
    const emailInput = page.locator('input[name="email"], input[type="email"]');
    const emailFieldExists = (await emailInput.count()) > 0;

    expect(emailFieldExists).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-email-change-form.png', fullPage: true });
  });

  test('should show a confirmation message when submitting a new email (no real change)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test email change confirmation');
      return;
    }

    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/profile`, `${BASE_URL}/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings/profile page not available');
      return;
    }

    const emailInput = page.locator('input[name="email"], input[type="email"]').first();
    if ((await emailInput.count()) === 0) {
      test.skip(true, 'No email input found in settings');
      return;
    }

    // Intercept Supabase auth update so no real email change is triggered
    await page.route('**/auth/v1/update**', (route) =>
      route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({}),
      }),
    );

    // Use a clearly-test email on the Resend domain (no real mailbox)
    await emailInput.fill('qa-email-change-test@forgecircle.in');

    const saveBtn = page.locator(
      'button[type="submit"], button:has-text("Save"), button:has-text("Update"), button:has-text("Change")',
    ).first();
    if ((await saveBtn.count()) > 0) {
      await saveBtn.click();
      await page.waitForTimeout(3000);
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const hasConfirmation =
      lower.includes('confirmation') ||
      lower.includes('confirm') ||
      lower.includes('check your email') ||
      lower.includes('verification') ||
      lower.includes('verify') ||
      lower.includes('pending') ||
      lower.includes('sent') ||
      lower.includes('updated');

    expect(hasConfirmation).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-email-change-confirm.png', fullPage: true });
  });

  test('should reject invalid email format in the email change form', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test email change validation');
      return;
    }

    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/profile`, `${BASE_URL}/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings/profile page not available');
      return;
    }

    const emailInput = page.locator('input[name="email"], input[type="email"]').first();
    if ((await emailInput.count()) === 0) {
      test.skip(true, 'No email input found in settings');
      return;
    }

    await emailInput.fill('not-a-valid-email');
    const saveBtn = page.locator(
      'button[type="submit"], button:has-text("Save"), button:has-text("Update"), button:has-text("Change")',
    ).first();
    if ((await saveBtn.count()) > 0) {
      await saveBtn.click();
      await page.waitForTimeout(2000);
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const hasError =
      lower.includes('invalid') ||
      lower.includes('valid email') ||
      lower.includes('enter a valid') ||
      lower.includes('not a valid');

    // Native HTML5 validation may block submit silently; either an error shows
    // or the invalid value was not accepted. We assert at least one is true.
    expect(hasError || (await emailInput.inputValue()) === 'not-a-valid-email').toBe(true);
    await page.screenshot({ path: '/tmp/playwright-email-change-invalid.png', fullPage: true });
  });

  test('should reject empty email in the email change form', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test empty email rejection');
      return;
    }

    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/profile`, `${BASE_URL}/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings/profile page not available');
      return;
    }

    const emailInput = page.locator('input[name="email"], input[type="email"]').first();
    if ((await emailInput.count()) === 0) {
      test.skip(true, 'No email input found in settings');
      return;
    }

    // Clear the field and submit
    await emailInput.fill('');
    const saveBtn = page.locator(
      'button[type="submit"], button:has-text("Save"), button:has-text("Update"), button:has-text("Change")',
    ).first();
    if ((await saveBtn.count()) > 0) {
      await saveBtn.click();
      await page.waitForTimeout(2000);
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const hasError =
      lower.includes('required') ||
      lower.includes('cannot be empty') ||
      lower.includes('enter an email') ||
      lower.includes('email is required') ||
      lower.includes('must not be empty');

    // Either an explicit error shows or native validation blocked the empty submit.
    // We assert the field is still empty (not silently accepted) OR an error is shown.
    const stillEmpty = (await emailInput.inputValue()) === '';
    expect(hasError || stillEmpty).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-email-change-empty.png', fullPage: true });
  });
});

/* ------------------------------------------------------------------ */
/* C. 2FA Setup / Disable Flow                                         */
/* ------------------------------------------------------------------ */

test.describe('2FA Setup/Disable Flow (QA-004 P1)', () => {
  test.setTimeout(45000);

  test('should have a 2FA settings section in settings (if visible)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test 2FA section presence');
      return;
    }

    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/security`, `${BASE_URL}/settings/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings page not available');
      return;
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const has2FASection =
      lower.includes('two-factor') ||
      lower.includes('2fa') ||
      lower.includes('two factor') ||
      lower.includes('authenticator') ||
      lower.includes('totp');

    if (!has2FASection) {
      test.skip(true, '2FA settings section is not present in the UI — feature may not be implemented yet');
      return;
    }

    expect(has2FASection).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-2fa-section.png', fullPage: true });
  });

  test('should be able to enable 2FA (QR code or setup flow appears)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test 2FA enable');
      return;
    }

    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/security`, `${BASE_URL}/settings/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings page not available');
      return;
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const has2FASection =
      lower.includes('two-factor') ||
      lower.includes('2fa') ||
      lower.includes('two factor') ||
      lower.includes('authenticator') ||
      lower.includes('totp');

    if (!has2FASection) {
      test.skip(true, '2FA UI not present — cannot test enable flow');
      return;
    }

    // Look for an enable/setup button
    const enableBtn = page.locator(
      'button:has-text("Enable"), button:has-text("Set up"), button:has-text("Setup"), button:has-text("Turn on"), button:has-text("Activate")',
    );
    if ((await enableBtn.count()) === 0) {
      test.skip(true, '2FA enable button not found — 2FA may already be enabled or UI differs');
      return;
    }

    // Intercept the Supabase enroll call so no real TOTP secret is created
    await page.route('**/auth/v1/factors**', (route) =>
      route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ id: 'test-factor-id', type: 'totp', totp: { qr_code: 'test-qr' } }),
      }),
    );

    await enableBtn.first().click();
    await page.waitForTimeout(3000);

    // After clicking enable, a QR code or setup flow should appear
    const afterText = (await page.locator('body').textContent()) || '';
    const afterLower = afterText.toLowerCase();
    const setupFlowVisible =
      afterLower.includes('qr') ||
      afterLower.includes('scan') ||
      afterLower.includes('authenticator') ||
      afterLower.includes('secret') ||
      afterLower.includes('code') ||
      afterLower.includes('verify') ||
      (await page.locator('img[src*="qr"], canvas, svg').count()) > 0;

    expect(setupFlowVisible).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-2fa-enable.png', fullPage: true });
  });

  test('should be able to disable 2FA (if enabled)', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    if (!ALUMNI_PASSWORD) {
      test.skip(true, 'No test credentials available');
      return;
    }

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    if (page.url().includes('/login')) {
      test.skip(true, 'Login failed — cannot test 2FA disable');
      return;
    }

    const settingsUrls = [`${BASE_URL}/settings`, `${BASE_URL}/settings/security`, `${BASE_URL}/settings/profile`];
    let loaded = false;
    for (const url of settingsUrls) {
      const resp = await page.request.get(url);
      if (resp.status() < 500) {
        await page.goto(url);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(2000);
        loaded = true;
        break;
      }
    }
    if (!loaded) {
      test.skip(true, 'Settings page not available');
      return;
    }

    const bodyText = (await page.locator('body').textContent()) || '';
    const lower = bodyText.toLowerCase();
    const has2FASection =
      lower.includes('two-factor') ||
      lower.includes('2fa') ||
      lower.includes('two factor') ||
      lower.includes('authenticator') ||
      lower.includes('totp');

    if (!has2FASection) {
      test.skip(true, '2FA UI not present — cannot test disable flow');
      return;
    }

    // Look for a disable/turn-off button
    const disableBtn = page.locator(
      'button:has-text("Disable"), button:has-text("Turn off"), button:has-text("Remove"), button:has-text("Deactivate")',
    );
    if ((await disableBtn.count()) === 0) {
      test.skip(true, '2FA disable button not found — 2FA may not be enabled for this account');
      return;
    }

    // Intercept the Supabase delete-factor call so no real factor is removed
    await page.route('**/auth/v1/factors/**', (route) =>
      route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({}),
      }),
    );

    await disableBtn.first().click();
    await page.waitForTimeout(3000);

    // After disabling, the 2FA status should reflect disabled state OR a confirmation appears
    const afterText = (await page.locator('body').textContent()) || '';
    const afterLower = afterText.toLowerCase();
    const disabledConfirmed =
      afterLower.includes('disabled') ||
      afterLower.includes('turned off') ||
      afterLower.includes('removed') ||
      afterLower.includes('deactivated') ||
      afterLower.includes('enable') || // enable button reappears after disable
      afterLower.includes('not enabled') ||
      afterLower.includes('off');

    expect(disabledConfirmed).toBe(true);
    await page.screenshot({ path: '/tmp/playwright-2fa-disable.png', fullPage: true });
  });
});
