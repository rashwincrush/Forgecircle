import { test } from '@playwright/test';

const LANDING = 'http://localhost:3000';

test('Debug tab switching', async ({ page }) => {
  const errors: string[] = [];
  page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
  page.on('pageerror', err => errors.push(err.message));

  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(LANDING, { waitUntil: 'networkidle' });
  await page.waitForTimeout(4000);

  // Check for hydration errors
  console.log('Console errors:', errors.length, JSON.stringify(errors.slice(0, 3)));

  // Find all buttons on the page that contain "Student"
  const studentButtons = await page.locator('button:has-text("Student")').count();
  console.log('Buttons with "Student":', studentButtons);

  // Find all buttons that contain "Alumnus"
  const alumnusButtons = await page.locator('button:has-text("Alumnus")').count();
  console.log('Buttons with "Alumnus":', alumnusButtons);

  // Try clicking the "Student" button directly
  if (studentButtons > 0) {
    await page.locator('button:has-text("Student")').first().click();
    await page.waitForTimeout(1000);

    // Check all H3s on the page
    const allH3s = await page.locator('h3').allTextContents();
    console.log('All H3s after clicking Student:', JSON.stringify(allH3s.slice(0, 5)));

    // Check if "Find your first job" appears anywhere
    const bodyText = await page.evaluate(() => document.body.innerText);
    console.log('Has "Find your first job":', bodyText.includes('Find your first job'));
    console.log('Has "One platform. Complete visibility":', bodyText.includes('One platform. Complete visibility'));
  }

  // Try clicking "Alumnus" button
  if (alumnusButtons > 0) {
    await page.locator('button:has-text("Alumnus")').first().click();
    await page.waitForTimeout(1000);
    const bodyText = await page.evaluate(() => document.body.innerText);
    console.log('Has "Give back" after clicking Alumnus:', bodyText.includes('Give back. Stay connected.'));
  }

  // Check institution tabs
  const medicalButtons = await page.locator('button:has-text("Medical")').count();
  console.log('Buttons with "Medical":', medicalButtons);

  if (medicalButtons > 0) {
    await page.locator('button:has-text("Medical")').first().click();
    await page.waitForTimeout(1000);
    const bodyText = await page.evaluate(() => document.body.innerText);
    console.log('Has "For medical colleges" after clicking Medical:', bodyText.includes('For medical colleges'));
    console.log('Has "Built for engineering" (should still be there if not switched):', bodyText.includes('Built for engineering colleges'));
  }
});
