import { chromium } from 'playwright';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const EMAIL = 'acme.alumni@forgecircle.test';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'ForgeP1lot2026!';

const browser = await chromium.launch({ headless: true });
const page = await browser.newPage();

const errors = [];
const consoleLogs = [];

page.on('pageerror', (err) => {
  errors.push({ type: 'pageerror', message: err.message, stack: err.stack });
});
page.on('console', (msg) => {
  consoleLogs.push({ type: msg.type(), text: msg.text() });
});

await page.goto(`${BASE_URL}/login?test-mode=1`);
await page.locator('input[type="email"]').first().fill(EMAIL);
await page.locator('input[type="password"]').first().fill(PASSWORD);
await page.locator('button[type="submit"]').first().click();
await page.waitForURL(/dashboard|admin|placement|alumni|student|super-admin/, { timeout: 20000 });
await page.waitForSelector('[data-testid="nav-home"]', { timeout: 15000 });

await page.goto(`${BASE_URL}/directory/d0c0974d-469a-4017-afc0-5e4f4b59dc8c`);
await page.waitForLoadState('domcontentloaded');
await page.waitForTimeout(3000);

console.log('--- PAGE ERRORS ---');
console.log(JSON.stringify(errors, null, 2));
console.log('--- CONSOLE ---');
console.log(JSON.stringify(consoleLogs.slice(0, 100), null, 2));

await browser.close();
