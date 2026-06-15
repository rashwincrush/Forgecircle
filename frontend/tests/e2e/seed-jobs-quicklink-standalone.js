/**
 * Standalone script: Post quick-link jobs via employer UI
 * Uses the dedicated /jobs/post/link route
 * Run: node tests/e2e/seed-jobs-quicklink-standalone.js
 */

const { chromium } = require('playwright');

const BASE_URL = 'http://localhost:3001';
const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || 'forgeash83@gmail.com';
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || 'Ashwin@12345';

const QUICK_LINK_JOBS = [
  {
    title: 'Principal Engineer — Uber',
    url: 'https://www.uber.com/careers/list/138625/',
  },
  {
    title: 'Staff Software Engineer — Shopify',
    url: 'https://www.shopify.com/careers/staff-software-engineer',
  },
];

(async () => {
  console.log('🚀 Starting browser for quick-link job posting...');
  const browser = await chromium.launch({ headless: false, slowMo: 100 });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
  const page = await context.newPage();

  try {
    // ── Login ──
    console.log(`🔐 Logging in as ${EMPLOYER_EMAIL}...`);
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.locator('input[type="email"]').first().waitFor({ state: 'visible', timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(EMPLOYER_EMAIL);
    await page.locator('input[type="password"]').first().fill(EMPLOYER_PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL((url) => !url.pathname.includes('login'), { timeout: 15000 });
    console.log('   Logged in successfully');

    // ── Post quick-link jobs ──
    for (let i = 0; i < QUICK_LINK_JOBS.length; i++) {
      const job = QUICK_LINK_JOBS[i];
      console.log(`\n📎 [${i + 1}/${QUICK_LINK_JOBS.length}] Posting quick-link: ${job.title}`);

      await page.goto(`${BASE_URL}/jobs/post/link`);
      await page.locator('input#job-title').waitFor({ state: 'visible', timeout: 15000 });
      console.log('   Loaded quick-link form');

      await page.locator('input#job-title').fill(job.title);
      await page.locator('input#job-url').fill(job.url);
      console.log('   Filled title and URL');

      await page.locator('button[type="submit"]').click();
      await page.waitForTimeout(2500);

      const url = page.url();
      if (!url.includes('/jobs')) {
        throw new Error(`Expected redirect to /jobs but got: ${url}`);
      }

      console.log(`   ✅ Published: ${job.title}`);
    }

    console.log('\n🎉 All quick-link jobs submitted!');
    console.log('   View at: http://localhost:3001/jobs?view=grid (after admin approval)');

  } catch (err) {
    console.error('\n💥 Fatal error:', err.message);
    await page.screenshot({ path: 'tests/e2e/screenshots/quicklink-job-fatal.png', fullPage: true });
  } finally {
    console.log('\n⏹️  Keeping browser open for 30s so you can inspect. Close manually when done.');
    await page.waitForTimeout(30000);
    await browser.close();
  }
})();
