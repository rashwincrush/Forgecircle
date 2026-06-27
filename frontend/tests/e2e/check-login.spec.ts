import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

test('Check if alumni account exists by attempting login', async ({ page }) => {
  test.setTimeout(30000);
  await page.goto('http://localhost:3000/login');
  await page.waitForLoadState('networkidle');

  await page.locator('input[name="email"], input[type="email"]').first().fill(CANONICAL_ACCOUNTS.alumni.email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(CANONICAL_PASSWORD);

  // Click login submit
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(4000);

  const url = page.url();
  const bodyText = await page.locator('body').textContent();
  console.log('Login attempt URL:', url);
  console.log('Body text:', bodyText?.substring(0, 500));

  // More precise checks
  const lowerBody = (bodyText || '').toLowerCase();
  const hasSignInFailed = lowerBody.includes('sign-in failed') || lowerBody.includes('sign in failed');
  const hasInvalidCreds = lowerBody.includes('invalid login credentials');
  const hasNotConfirmed = lowerBody.includes('not confirmed') || lowerBody.includes('email not confirmed');
  const isDashboard = url.includes('dashboard') || url === 'http://localhost:3000/' || url === 'http://localhost:3000';

  if (isDashboard) {
    console.log('Login SUCCESS — account exists and is confirmed.');
  } else if (hasNotConfirmed) {
    console.log('Account exists but email is NOT confirmed.');
  } else if (hasInvalidCreds || hasSignInFailed) {
    console.log('Login FAILED — account does NOT exist or credentials are wrong.');
  } else {
    console.log('Unclear login result. See screenshot.');
  }

  await page.screenshot({ path: '/tmp/playwright-login-check.png', fullPage: true });
});
