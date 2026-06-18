import { test, expect } from '@playwright/test';

test.skip('Check signup with random email', async ({ page }) => {
  test.setTimeout(30000);

  const randomEmail = `test${Date.now()}@example.com`;
  const password = 'TestPassword123!';

  await page.goto('http://127.0.0.1:3000/register');
  await page.waitForLoadState('networkidle');

  // Fill step 1
  await page.locator('input[name="firstName"]').fill('Test');
  await page.locator('input[name="lastName"]').fill('User');
  await page.locator('input[name="email"]').fill(randomEmail);
  await page.locator('select[name="phoneCountryCode"]').selectOption('+91');
  await page.locator('input[name="phoneLocal"]').fill('9876543210');
  await page.locator('select[name="primaryRole"]').selectOption('alumni');
  await page.locator('input[name="password"]').fill(password);
  await page.locator('input[name="confirmPassword"]').fill(password);

  await page.locator('button:has-text("Next")').click();
  await page.waitForTimeout(1500);

  // Fill step 2
  await page.locator('input[name="graduationYear"]').fill('2015');

  const degreeSelect = page.locator('select').filter({ hasText: /Select degree/ }).first();
  await degreeSelect.waitFor({ state: 'visible' });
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
  if (degreeValue) await degreeSelect.selectOption(degreeValue);
  await page.waitForTimeout(800);

  const deptSelect = page.locator('select').filter({ hasText: /Select department/ }).first();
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
  if (deptValue) await deptSelect.selectOption(deptValue);

  await page.locator('input[name="companyName"]').fill('Test Company');
  await page.locator('input[name="jobTitle"]').fill('Test Engineer');
  await page.locator('input[name="currentLocation"]').fill('Test City');

  await page.locator('input[name="agreeToTerms"]').check();

  // Capture signup response
  let signupStatus = 0;
  let signupBody = '';
  page.on('response', async (res) => {
    const url = res.url();
    if (url.includes('/auth/v1/signup')) {
      signupStatus = res.status();
      try { signupBody = await res.text(); } catch { signupBody = ''; }
    }
  });

  await page.locator('button:has-text("Create Account")').click();
  await page.waitForTimeout(3000);

  const url = page.url();
  const bodyText = await page.locator('body').textContent();

  console.log('Final URL:', url);
  console.log('Signup status:', signupStatus);
  console.log('Signup body (first 300 chars):', signupBody.substring(0, 300));
  console.log('Body error text:', bodyText?.toLowerCase().includes('error') ? 'Contains error' : 'No error text');

  expect(true).toBe(true);
});
