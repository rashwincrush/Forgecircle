const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');

const SCREENSHOT_DIR = path.join(__dirname, 'screenshots', 'review');
if (!fs.existsSync(SCREENSHOT_DIR)) fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });

const BASE_URL = 'http://localhost:3456';

// Pages that were modified, in review order
const PAGES = [
  { name: '01_landing', path: '/', desc: 'Landing Page — color contrast fix (gray-500→gray-700)' },
  { name: '02_privacy_policy', path: '/privacy-policy', desc: 'Privacy Policy — rounded-xl + shadow-lg fix' },
  { name: '03_help_center', path: '/help', desc: 'Help Center — rounded-xl + shadow-lg fix' },
  { name: '04_contact', path: '/contact', desc: 'Contact Us — rounded-xl + shadow-lg fix' },
  { name: '05_pricing', path: '/pricing', desc: 'Pricing Page — unchanged (reference)' },
  { name: '06_login', path: '/login', desc: 'Login — unchanged (reference, best a11y)' },
  { name: '07_register', path: '/register', desc: 'Register — unchanged (reference)' },
  { name: '08_mentorship_info', path: '/mentorship-info', desc: 'Mentorship Info — unchanged (reference)' },
  { name: '09_about', path: '/about', desc: 'About — unchanged (reference)' },
  { name: '10_terms', path: '/terms-of-service', desc: 'Terms — unchanged (reference)' },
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
      console.log(`\n[${page.name}] ${page.desc}`);
      console.log(`  URL: ${url}`);
      await p.goto(url, { waitUntil: 'networkidle', timeout: 30000 });
      await p.waitForTimeout(2000);
      await p.screenshot({
        path: path.join(SCREENSHOT_DIR, `${page.name}.png`),
        fullPage: true,
      });
      console.log(`  Screenshot: ${SCREENSHOT_DIR}/${page.name}.png`);
    } catch (err) {
      console.error(`  ERROR: ${err.message}`);
    }
    await p.close();
  }

  await browser.close();
  console.log('\n=== All screenshots captured ===');
  console.log(`Open them at: ${SCREENSHOT_DIR}`);
})();
