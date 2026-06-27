import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Quick check: can we log in with the target credentials?
 */

test('Check if alumni account already exists', async ({ page }) => {
  test.setTimeout(30000);

  const TEST_EMAIL = CANONICAL_ACCOUNTS.alumni.email;
  const TEST_PASSWORD = CANONICAL_PASSWORD;

  await page.goto('http://127.0.0.1:3000/login');
  await page.waitForLoadState('networkidle');

  await page.locator('input[name="email"], input[type="email"]').first().fill(TEST_EMAIL);
  await page.locator('input[name="password"], input[type="password"]').first().fill(TEST_PASSWORD);

  // Click login button
  const loginBtn = page.locator('button:has-text("Sign In"), button:has-text("Login"), button:has-text("Log in"), button[type="submit"]').first();
  await loginBtn.click();

  await page.waitForTimeout(3000);

  const url = page.url();
  const bodyText = await page.locator('body').textContent();
  const lowerBody = (bodyText || '').toLowerCase();

  console.log('Final URL:', url);
  console.log('Body text (first 500 chars):', lowerBody.substring(0, 500));

  if (url.includes('/dashboard') || url.includes('/home')) {
    console.log('SUCCESS: Account exists and login worked!');
    expect(true).toBe(true);
  } else if (lowerBody.includes('email not confirmed') || lowerBody.includes('confirm your email')) {
    console.log('Account exists but email is not confirmed.');
    expect(true).toBe(true);
  } else if (lowerBody.includes('invalid login') || lowerBody.includes('incorrect') || lowerBody.includes('wrong')) {
    console.log('Account does NOT exist (invalid credentials).');
    expect(false, 'Account does not exist').toBe(true);
  } else {
    console.log('Unknown state - check screenshot');
    await page.screenshot({ path: '/tmp/playwright-login-check.png', fullPage: true });
    expect(false, `Unknown login state. URL: ${url}`).toBe(true);
  }
});
