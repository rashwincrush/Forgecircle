import { test, expect } from '@playwright/test';

/**
 * Playwright E2E: Register alumni account for forgeashtech924@gmail.com
 * Target: forgeashtech924@gmail.com / Ashwin@12345
 * Run: npx playwright test tests/e2e/register-forgeash-alumni.spec.ts --headed
 */

test('Register alumni account for ForgeAsh', async ({ page }) => {
  test.setTimeout(120000);

  const TEST_EMAIL = 'forgeashtech924@gmail.com';
  const TEST_PASSWORD = 'Ashwin@12345';

  // Capture browser console logs for diagnostics
  const consoleLogs: string[] = [];
  page.on('console', (msg) => {
    const text = msg.text();
    consoleLogs.push(`[${msg.type()}] ${text}`);
  });

  // Capture page JS errors
  const pageErrors: string[] = [];
  page.on('pageerror', (err) => {
    pageErrors.push(err.message);
  });

  // Capture network responses for the signup call
  let signupResponse: { status?: number; body?: string } = {};
  const networkRequests: string[] = [];
  page.on('request', (req) => {
    const url = req.url();
    if (url.includes('signup') || url.includes('auth') || url.includes('supabase')) {
      networkRequests.push(`REQ ${req.method()} ${url}`);
    }
  });
  page.on('response', async (res) => {
    const url = res.url();
    if (url.includes('signup') || url.includes('auth') || url.includes('supabase')) {
      networkRequests.push(`RES ${res.status()} ${url}`);
      if (url.includes('/auth/v1/signup') || url.includes('/auth/v1/admin/users')) {
        try {
          const body = await res.text();
          signupResponse = { status: res.status(), body: body.slice(0, 800) };
        } catch {
          signupResponse = { status: res.status() };
        }
      }
    }
  });

  // 1. Open app and go to registration (clear any persisted onboarding state)
  // Uses baseURL from playwright.config.ts (local or production via PRODUCTION_E2E_BASE_URL)
  await page.goto('/register');
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => {
    localStorage.removeItem('onboarding_registration_v1');
  });
  await page.reload();
  await page.waitForLoadState('networkidle');

  // 2. ---- STEP 1: Basic info ----
  await page.locator('input[name="firstName"]').fill('ForgeAsh');
  await page.locator('input[name="lastName"]').fill('Technologies');
  await page.locator('input[name="email"]').fill(TEST_EMAIL);

  // Phone: country code + local number
  await page.locator('select[name="phoneCountryCode"]').selectOption('+91');
  await page.locator('input[name="phoneLocal"]').fill('9884047475');

  // Role = alumni
  await page.locator('select[name="primaryRole"]').selectOption('alumni');

  // Passwords
  await page.locator('input[name="password"]').fill(TEST_PASSWORD);
  await page.locator('input[name="confirmPassword"]').fill(TEST_PASSWORD);

  // Advance to Step 2
  await page.locator('button:has-text("Next")').click();
  await page.waitForTimeout(1500);

  // 3. ---- STEP 2: Alumni-specific details ----
  // Graduation year
  await page.locator('input[name="graduationYear"]').fill('2015');

  // Degree: wait for options then pick first real option by value
  const degreeSelect = page.locator('select').filter({ hasText: /Select degree/ }).first();
  await degreeSelect.waitFor({ state: 'visible' });
  await page.waitForFunction(() => {
    const sel = document.querySelector('select');
    return sel && sel.options.length > 1;
  }, { timeout: 10000 });

  const degreeOptions = await degreeSelect.locator('option').all();
  let degreeValue = '';
  for (const opt of degreeOptions) {
    const val = await opt.getAttribute('value');
    const text = await opt.textContent();
    if (val && val !== '' && text && !text.toLowerCase().includes('select')) {
      degreeValue = val;
      break;
    }
  }
  if (!degreeValue) throw new Error('No degree option values found');
  await degreeSelect.selectOption(degreeValue);
  await page.waitForTimeout(800);

  // Department: pick first real option by value
  const deptSelect = page.locator('select').filter({ hasText: /Select department/ }).first();
  await page.waitForFunction(() => {
    const selects = document.querySelectorAll('select');
    for (const sel of selects) {
      if (sel.textContent?.includes('Select department') && !sel.disabled && sel.options.length > 1) {
        return true;
      }
    }
    return false;
  }, { timeout: 10000 });

  const deptOptions = await deptSelect.locator('option').all();
  let deptValue = '';
  for (const opt of deptOptions) {
    const val = await opt.getAttribute('value');
    const text = await opt.textContent();
    if (val && val !== '' && text && !text.toLowerCase().includes('select')) {
      deptValue = val;
      break;
    }
  }
  if (!deptValue) throw new Error('No department option values found');
  await deptSelect.selectOption(deptValue);
  await page.waitForTimeout(500);

  // Company / Job / Location (required for alumni in Step 2)
  await page.locator('input[name="companyName"]').fill('ForgeCircle Maritime');
  await page.locator('input[name="jobTitle"]').fill('Marine Systems Architect');
  await page.locator('input[name="currentLocation"]').fill('Chennai, India');

  // Optional fields
  await page.locator('input[name="linkedinProfile"]').fill('https://linkedin.com/in/forgeash');
  await page.locator('textarea[name="bio"]').fill('Maritime professional with 10+ years in naval architecture and marine engineering.');

  // Terms checkbox
  await page.locator('input[name="agreeToTerms"]').check();

  // 4. Submit registration
  await page.locator('button:has-text("Create Account")').click();

  // 5. Wait for navigation away from /register (generous timeout for signup + upsert + banner delay)
  try {
    await page.waitForURL(url => !url.pathname.includes('/register'), { timeout: 20000 });
  } catch {
    // Navigation didn't happen — inspect page for errors
  }

  // Capture any visible error text
  const bodyText = await page.locator('body').textContent();
  const lowerBody = (bodyText || '').toLowerCase();

  const url = page.url();
  console.log('Final URL:', url);

  if (url.includes('/register')) {
    // Try to capture the specific inline error message
    const errorText = await page.locator('div[class*="bg-red-50"] p, [role="alert"]').textContent().catch(() => null);
    if (errorText) {
      console.log('Registration inline error visible:', errorText);
    }
    await page.screenshot({ path: '/tmp/playwright-register-forgeash-error.png', fullPage: true });
    console.log('Screenshot saved to /tmp/playwright-register-forgeash-error.png');
    // Print diagnostics
    console.log('Page body excerpt:', lowerBody.substring(0, 800));
    console.log('Browser console logs:');
    consoleLogs.forEach(l => console.log(l));
    console.log('Page JS errors:', pageErrors);
    console.log('Network requests/responses:', networkRequests);
    console.log('Signup network response:', signupResponse);
    expect(false, `Registration did not redirect. URL: ${url}. Inline error: ${errorText || 'none'}. Signup response: ${JSON.stringify(signupResponse)}`).toBe(true);
  }

  // Expect redirect to verify-email or dashboard or home
  expect(url).toMatch(/verify-email|dashboard|home|\/$/);

  await page.screenshot({ path: '/tmp/playwright-register-forgeash-success.png', fullPage: true });
  console.log('Screenshot saved to /tmp/playwright-register-forgeash-success.png');
});
