import { test } from '@playwright/test';

const LANDING = 'http://localhost:3000';
const WEB = 'http://localhost:3001';
const SHOT = '/tmp/forgecircle-screenshots-v2';

test.describe('ForgeCircle UI/UX Audit v3 - Correct Ports', () => {
  test('1. Product Landing (Next.js) - content + screenshot', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);

    const h1 = await page.locator('h1').first().innerText();
    const sectionCount = await page.locator('section').count();
    const hasPricing = await page.locator('#pricing').count();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    const bodyLen = await page.evaluate(() => document.body.innerText.length);

    // Screenshot hero
    await page.screenshot({ path: `${SHOT}/01-product-hero.png` });
    // Scroll to pricing
    if (hasPricing) {
      await page.locator('#pricing').scrollIntoViewIfNeeded();
      await page.waitForTimeout(1000);
      await page.screenshot({ path: `${SHOT}/01b-product-pricing.png` });
    }
    // Full page
    await page.screenshot({ path: `${SHOT}/01c-product-full.png`, fullPage: true });

    console.log(`\n=== 1. PRODUCT LANDING ===`);
    console.log(`H1: ${h1}`);
    console.log(`Sections: ${sectionCount} | Has pricing: ${hasPricing} | Body length: ${bodyLen}`);
    console.log(`H2s (${h2s.length}): ${JSON.stringify(h2s)}`);
    console.log(`H3s (${h3s.length}): ${JSON.stringify(h3s.slice(0, 12))}`);
    console.log(`Errors: ${errors.length}`);
  });

  test('2. In-App Landing (React) - content + screenshot', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(WEB + '/', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);

    const h1 = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const sectionCount = await page.locator('section').count();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    const bodyLen = await page.evaluate(() => document.body.innerText.length);
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 2000));

    await page.screenshot({ path: `${SHOT}/02-in-app-landing.png`, fullPage: true });

    console.log(`\n=== 2. IN-APP LANDING ===`);
    console.log(`H1: ${h1}`);
    console.log(`Sections: ${sectionCount} | Body length: ${bodyLen}`);
    console.log(`H2s: ${JSON.stringify(h2s)}`);
    console.log(`H3s: ${JSON.stringify(h3s)}`);
    console.log(`Body:\n${bodyText.substring(0, 1500)}`);
    console.log(`Errors: ${errors.length}`);
  });

  test('3. Institute Landing - default (local Acme Institute)', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(WEB + '/institute/default', { waitUntil: 'networkidle' });
    await page.waitForTimeout(5000);

    const url = page.url();
    const h1 = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const sectionCount = await page.locator('section').count();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 3000));

    await page.screenshot({ path: `${SHOT}/03-institute-default.png`, fullPage: true });
    await page.screenshot({ path: `${SHOT}/03a-institute-default-hero.png` });

    console.log(`\n=== 3. INSTITUTE LANDING - DEFAULT ===`);
    console.log(`URL: ${url}`);
    console.log(`H1: ${h1}`);
    console.log(`Sections: ${sectionCount}`);
    console.log(`H2s: ${JSON.stringify(h2s)}`);
    console.log(`H3s: ${JSON.stringify(h3s)}`);
    console.log(`Body:\n${bodyText.substring(0, 2000)}`);
    console.log(`Errors: ${errors.length ? JSON.stringify(errors.slice(0, 3)) : 'none'}`);
  });

  test('4. Template - Corporate', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/corporate', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1 = await page.locator('h1').first().innerText();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    await page.screenshot({ path: `${SHOT}/04-template-corporate.png` });
    console.log(`\n=== 4. CORPORATE TEMPLATE ===`);
    console.log(`H1: ${h1}`);
    console.log(`H2s (${h2s.length}): ${JSON.stringify(h2s)}`);
    console.log(`H3s (${h3s.length}): ${JSON.stringify(h3s.slice(0, 8))}`);
  });

  test('5. Template - Modern SaaS', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/modern-saas', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1 = await page.locator('h1').first().innerText();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    await page.screenshot({ path: `${SHOT}/05-template-modern-saas.png` });
    console.log(`\n=== 5. MODERN SAAS TEMPLATE ===`);
    console.log(`H1: ${h1}`);
    console.log(`H2s (${h2s.length}): ${JSON.stringify(h2s)}`);
    console.log(`H3s (${h3s.length}): ${JSON.stringify(h3s.slice(0, 8))}`);
  });

  test('6. Template - Storytelling', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/storytelling', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1 = await page.locator('h1').first().innerText();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    await page.screenshot({ path: `${SHOT}/06-template-storytelling.png` });
    console.log(`\n=== 6. STORYTELLING TEMPLATE ===`);
    console.log(`H1: ${h1}`);
    console.log(`H2s (${h2s.length}): ${JSON.stringify(h2s)}`);
    console.log(`H3s (${h3s.length}): ${JSON.stringify(h3s.slice(0, 8))}`);
  });

  test('7. Template - Immersive', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/immersive', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1 = await page.locator('h1').first().innerText();
    const h2s = await page.locator('h2').allTextContents();
    const h3s = await page.locator('h3').allTextContents();
    await page.screenshot({ path: `${SHOT}/07-template-immersive.png` });
    console.log(`\n=== 7. IMMERSIVE TEMPLATE ===`);
    console.log(`H1: ${h1}`);
    console.log(`H2s (${h2s.length}): ${JSON.stringify(h2s)}`);
    console.log(`H3s (${h3s.length}): ${JSON.stringify(h3s.slice(0, 8))}`);
  });
});
