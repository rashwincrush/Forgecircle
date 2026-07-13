import { test, expect } from '@playwright/test';

test('debug: what is on login page', async ({ page }) => {
  await page.context().clearCookies();
  await page.goto('http://localhost:3000/login?test-mode=1');
  await page.waitForLoadState('domcontentloaded');
  await page.waitForTimeout(5000);
  // Get page content
  const bodyText = await page.locator('body').innerText();
  console.log('=== BODY TEXT (first 500 chars) ===');
  console.log(bodyText.substring(0, 500));
  console.log('=== URL ===');
  console.log(page.url());
  console.log('=== INPUTS ===');
  const inputs = await page.locator('input').count();
  console.log(`Input count: ${inputs}`);
  if (inputs > 0) {
    for (let i = 0; i < Math.min(inputs, 5); i++) {
      const name = await page.locator('input').nth(i).getAttribute('name');
      const type = await page.locator('input').nth(i).getAttribute('type');
      const visible = await page.locator('input').nth(i).isVisible();
      console.log(`  input[${i}]: name=${name}, type=${type}, visible=${visible}`);
    }
  }
  await page.screenshot({ path: 'tests/e2e/screenshots/debug-login.png', fullPage: true });
});
