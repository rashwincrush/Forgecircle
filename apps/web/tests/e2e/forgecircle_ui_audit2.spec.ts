import { test } from '@playwright/test';

const LANDING = 'http://localhost:3000';
const WEB = 'http://localhost:3001';

test.describe('ForgeCircle UI/UX Content Audit v2', () => {
  test('1. Product Landing (Next.js) - full content', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);

    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const sectionCount = await page.locator('section').count();
    const navLinks = await page.evaluate(() =>
      Array.from(document.querySelectorAll('nav a, nav button')).map(el => el.textContent?.trim()).filter(Boolean)
    );
    const hasPricing = await page.locator('#pricing').count();
    const allH2s = await page.locator('h2').allTextContents();
    const allH3s = await page.locator('h3').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 4000));

    console.log('\n=== 1. PRODUCT LANDING (Next.js :3000) ===');
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('Sections:', sectionCount);
    console.log('Nav links:', JSON.stringify(navLinks));
    console.log('Has #pricing:', hasPricing);
    console.log('All H2s:', JSON.stringify(allH2s));
    console.log('All H3s (first 10):', JSON.stringify(allH3s.slice(0, 10)));
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 3)) : 'none');
    console.log('Body text (first 2000):\n', bodyText.substring(0, 2000));
  });

  test('2. In-App Landing (React :3001) - full content', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(WEB + '/', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);

    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const sectionCount = await page.locator('section').count();
    const allLinks = await page.evaluate(() =>
      Array.from(document.querySelectorAll('a')).map(a => ({ text: a.textContent?.trim()?.substring(0, 30), href: a.getAttribute('href') })).filter(l => l.text)
    );
    const allH2s = await page.locator('h2').allTextContents();
    const allH3s = await page.locator('h3').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 3000));

    console.log('\n=== 2. IN-APP LANDING (React :3001) ===');
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('Sections:', sectionCount);
    console.log('Links:', JSON.stringify(allLinks.slice(0, 15)));
    console.log('H2s:', JSON.stringify(allH2s));
    console.log('H3s:', JSON.stringify(allH3s));
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 3)) : 'none');
    console.log('Body text:\n', bodyText.substring(0, 2000));
  });

  test('3. Institute Landing - Alumni Network (:3001)', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(WEB + '/institute/alumni-network', { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);

    const url = page.url();
    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const headerText = await page.evaluate(() => document.querySelector('header')?.innerText || 'NO HEADER');
    const featureCards = await page.locator('section h3').allTextContents();
    const statsText = await page.evaluate(() => {
      const sections = document.querySelectorAll('section');
      return sections.length > 1 ? sections[1].innerText.substring(0, 300) : 'NO STATS';
    });
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 3000));

    console.log('\n=== 3. INSTITUTE LANDING - ALUMNI NETWORK (:3001) ===');
    console.log('URL:', url);
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('Header:', headerText);
    console.log('Feature H3s:', JSON.stringify(featureCards));
    console.log('Stats:', statsText);
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 3)) : 'none');
    console.log('Body text:\n', bodyText.substring(0, 2000));
  });

  test('4. Institute Landing - Test Provision (:3001)', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(WEB + '/institute/test-provision-20260730023123', { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);

    const url = page.url();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const featureCards = await page.locator('section h3').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 2000));

    console.log('\n=== 4. INSTITUTE LANDING - TEST PROVISION (:3001) ===');
    console.log('URL:', url);
    console.log('H1:', h1Text);
    console.log('Feature H3s:', JSON.stringify(featureCards));
    console.log('Errors:', errors.length ? JSON.stringify(errors.slice(0, 3)) : 'none');
    console.log('Body text:\n', bodyText.substring(0, 1500));
  });

  test('5. Template - Corporate (:3000)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/corporate', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const h2s = await page.locator('h2').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('\n=== 5. TEMPLATE - CORPORATE (:3000) ===');
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('H2s:', JSON.stringify(h2s));
    console.log('Body (first 1000):\n', bodyText.substring(0, 1000));
  });

  test('6. Template - Modern SaaS (:3000)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/modern-saas', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const h2s = await page.locator('h2').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('\n=== 6. TEMPLATE - MODERN SAAS (:3000) ===');
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('H2s:', JSON.stringify(h2s));
    console.log('Body (first 1000):\n', bodyText.substring(0, 1000));
  });

  test('7. Template - Storytelling (:3000)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/storytelling', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const h2s = await page.locator('h2').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('\n=== 7. TEMPLATE - STORYTELLING (:3000) ===');
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('H2s:', JSON.stringify(h2s));
    console.log('Body (first 1000):\n', bodyText.substring(0, 1000));
  });

  test('8. Template - Immersive (:3000)', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING + '/templates/immersive', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    const title = await page.title();
    const h1Text = await page.locator('h1').first().innerText().catch(() => 'NO H1');
    const h2s = await page.locator('h2').allTextContents();
    const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 1500));
    console.log('\n=== 8. TEMPLATE - IMMERSIVE (:3000) ===');
    console.log('Title:', title);
    console.log('H1:', h1Text);
    console.log('H2s:', JSON.stringify(h2s));
    console.log('Body (first 1000):\n', bodyText.substring(0, 1000));
  });
});
