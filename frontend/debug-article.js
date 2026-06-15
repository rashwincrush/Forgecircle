const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  
  page.on('console', msg => console.log('CONSOLE:', msg.type(), msg.text()));
  page.on('pageerror', err => console.log('PAGE ERROR:', err.message));
  
  // Login as alumni
  await page.goto('http://localhost:3000/login');
  await page.fill('input[type="email"]', 'forgeash320@gmail.com');
  await page.fill('input[type="password"]', 'Ashwin@12345');
  await page.click('button[type="submit"]');
  await page.waitForTimeout(5000);
  
  // Go to news list
  await page.goto('http://localhost:3000/news');
  await page.waitForTimeout(3000);
  
  // Click article
  const link = await page.locator('a:has-text("UAT: Global Published Article")').first();
  console.log('Link found:', await link.count() > 0);
  if (await link.count() > 0) {
    await link.click();
    await page.waitForTimeout(5000);
    
    const html = await page.content();
    const h1Text = await page.locator('h1').first().textContent().catch(() => 'NO H1');
    console.log('H1 text:', h1Text);
    console.log('Body text snippet:', (await page.locator('body').textContent()).substring(0, 300));
  }
  
  await browser.close();
})();
