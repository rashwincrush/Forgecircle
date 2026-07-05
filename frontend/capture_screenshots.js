const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

const SCREENSHOT_DIR = path.join(__dirname, 'screenshots');
if (!fs.existsSync(SCREENSHOT_DIR)) fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });

const BASE_URL = 'http://localhost:3456';

// Pages to capture — both public and auth-required
const PAGES = [
  { name: '01_landing', path: '/', auth: false },
  { name: '02_login', path: '/login', auth: false },
  { name: '03_register', path: '/register', auth: false },
  { name: '04_forgot_password', path: '/forgot-password', auth: false },
  { name: '05_privacy_policy', path: '/privacy-policy', auth: false },
  { name: '06_terms', path: '/terms-of-service', auth: false },
  { name: '07_about', path: '/about', auth: false },
  { name: '08_pricing', path: '/pricing', auth: false },
  { name: '09_help', path: '/help', auth: false },
  { name: '10_contact', path: '/contact', auth: false },
  { name: '11_mentorship_info', path: '/mentorship-info', auth: false },
];

(async () => {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 2,
  });

  for (const page of PAGES) {
    const p = await context.newPage();
    try {
      const url = `${BASE_URL}${page.path}`;
      console.log(`Capturing ${page.name} → ${url}`);
      await p.goto(url, { waitUntil: 'networkidle', timeout: 30000 });
      await p.waitForTimeout(2000); // Let animations settle
      await p.screenshot({
        path: path.join(SCREENSHOT_DIR, `${page.name}.png`),
        fullPage: true,
      });
      console.log(`  ✓ Saved ${page.name}.png`);
    } catch (err) {
      console.error(`  ✗ Failed ${page.name}: ${err.message}`);
      // Try to capture whatever is visible
      try {
        await p.screenshot({
          path: path.join(SCREENSHOT_DIR, `${page.name}_error.png`),
          fullPage: false,
        });
      } catch (_) {}
    }
    await p.close();
  }

  // Also capture mobile viewport for landing
  const mobileContext = await browser.newContext({
    viewport: { width: 375, height: 812 },
    deviceScaleFactor: 2,
  });
  const mobilePage = await mobileContext.newPage();
  try {
    await mobilePage.goto(`${BASE_URL}/`, { waitUntil: 'networkidle', timeout: 30000 });
    await mobilePage.waitForTimeout(2000);
    await mobilePage.screenshot({
      path: path.join(SCREENSHOT_DIR, '00_landing_mobile.png'),
      fullPage: true,
    });
    console.log('  ✓ Saved 00_landing_mobile.png');
  } catch (err) {
    console.error('  ✗ Failed mobile landing:', err.message);
  }
  await mobilePage.close();
  await mobileContext.close();

  await browser.close();
  console.log('\nDone! Screenshots saved to:', SCREENSHOT_DIR);
})();
