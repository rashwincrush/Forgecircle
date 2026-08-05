import { test } from '@playwright/test';

test.describe('ForgeCircle UI/UX Content Audit', () => {
  test('Product Landing - capture content + errors', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);

    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 3000));
    const bgImage = await page.evaluate(() => {
      const hero = document.querySelector('section') as HTMLElement;
      return hero ? window.getComputedStyle(hero).background : 'no section found';
    });
    const hasHero = await page.locator('h1').first().isVisible().catch(() => false);
    const heroText = hasHero ? await page.locator('h1').first().innerText() : 'NO H1 FOUND';
    const navLinks = await page.evaluate(() =>
      Array.from(document.querySelectorAll('nav a, nav button')).map(el => el.textContent?.trim()).filter(Boolean)
    );
    const sectionCount = await page.locator('section').count();
    const hasPricing = await page.locator('#pricing').count();
    const pricingText = hasPricing ? await page.locator('#pricing').first().innerText().substring(0, 500) : 'NO PRICING SECTION';

    console.log('=== PRODUCT LANDING (Next.js) ===');
    console.log('URL:', page.url());
    console.log('H1:', heroText);
    console.log('Sections:', sectionCount);
    console.log('Nav links:', JSON.stringify(navLinks));
    console.log('Has #pricing:', hasPricing);
    console.log('Pricing text (first 500 chars):', pricingText);
    console.log('Hero bg:', bgImage.substring(0, 200));
    console.log('Errors:', errors.length ? JSON.stringify(errors) : 'none');
    console.log('Body text (first 1000 chars):', bodyText.substring(0, 1000));
  });

  test('In-App Landing - capture content + errors', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3001/', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);

    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 2000));
    const hasH1 = await page.locator('h1').count();
    const h1Text = hasH1 ? await page.locator('h1').first().innerText() : 'NO H1';
    const links = await page.evaluate(() =>
      Array.from(document.querySelectorAll('a')).map(a => ({ text: a.textContent?.trim(), href: a.getAttribute('href') })).filter(l => l.text)
    );
    const bgColor = await page.evaluate(() => {
      const main = document.querySelector('main, #main-content, .min-h-screen') as HTMLElement;
      return main ? window.getComputedStyle(main).background.substring(0, 200) : 'no main found';
    });

    console.log('=== IN-APP LANDING (React) ===');
    console.log('URL:', page.url());
    console.log('H1:', h1Text);
    console.log('Links:', JSON.stringify(links.slice(0, 15)));
    console.log('Background:', bgColor);
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 5)) : 'none');
    console.log('Body text:', bodyText.substring(0, 1500));
  });

  test('Institute Landing - Alumni Network - capture content + errors', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3001/institute/alumni-network', { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);

    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 3000));
    const hasH1 = await page.locator('h1').count();
    const h1Text = hasH1 ? await page.locator('h1').first().innerText() : 'NO H1';
    const headerText = await page.evaluate(() => {
      const header = document.querySelector('header');
      return header ? header.innerText : 'NO HEADER';
    });
    const featureCards = await page.locator('section h3').allTextContents();
    const statsText = await page.evaluate(() => {
      const statsSection = document.querySelectorAll('section')[1];
      return statsSection ? statsSection.innerText : 'NO STATS SECTION';
    });

    console.log('=== INSTITUTE LANDING - ALUMNI NETWORK ===');
    console.log('URL:', page.url());
    console.log('H1:', h1Text);
    console.log('Header:', headerText);
    console.log('Feature cards:', JSON.stringify(featureCards));
    console.log('Stats:', statsText);
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 5)) : 'none');
    console.log('Body text (first 2000):', bodyText.substring(0, 2000));
  });

  test('Institute Landing - Test Provision - capture content + errors', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3001/institute/test-provision-20260730023123', { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);

    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 3000));
    const hasH1 = await page.locator('h1').count();
    const h1Text = hasH1 ? await page.locator('h1').first().innerText() : 'NO H1';

    console.log('=== INSTITUTE LANDING - TEST PROVISION ===');
    console.log('URL:', page.url());
    console.log('H1:', h1Text);
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 5)) : 'none');
    console.log('Body text (first 2000):', bodyText.substring(0, 2000));
  });

  test('Template - Corporate - capture content', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/corporate', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('=== TEMPLATE - CORPORATE ===');
    console.log('H1:', h1Text);
    console.log('Body (first 1000):', bodyText.substring(0, 1000));
  });

  test('Template - Modern SaaS - capture content', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/modern-saas', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('=== TEMPLATE - MODERN SAAS ===');
    console.log('H1:', h1Text);
    console.log('Body (first 1000):', bodyText.substring(0, 1000));
  });

  test('Template - Storytelling - capture content', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/storytelling', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('=== TEMPLATE - STORYTELLING ===');
    console.log('H1:', h1Text);
    console.log('Body (first 1000):', bodyText.substring(0, 1000));
  });

  test('Template - Immersive - capture content', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('http://localhost:3000/templates/immersive', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('=== TEMPLATE - IMMERSIVE ===');
    console.log('H1:', h1Text);
    console.log('Body (first 1000):', bodyText.substring(0, 1000));
  });
});
