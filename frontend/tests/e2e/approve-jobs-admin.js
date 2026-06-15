/**
 * Approve remaining pending quick-link jobs via Admin UI
 * Properly handles ConfirmationDialog portal
 */

const { chromium } = require('playwright');

const BASE_URL = 'http://localhost:3001';
const ADMIN_EMAIL = process.env.ADMIN_TEST_EMAIL || 'ashwinproject2024@gmail.com';
const ADMIN_PASSWORD = process.env.ADMIN_TEST_PASSWORD || 'Ashwin@12345';

const JOB_TITLES_TO_APPROVE = [
  'AI/ML Research Scientist — Meta AI',
  'Principal Engineer — Uber',
  'Staff Software Engineer — Shopify',
];

(async () => {
  console.log('🚀 Starting browser...');
  const browser = await chromium.launch({ headless: false, slowMo: 250 });
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  const page = await context.newPage();

  try {
    // ── Login ──
    console.log(`🔐 Logging in as admin...`);
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.locator('input[type="email"]').first().waitFor({ state: 'visible', timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(ADMIN_EMAIL);
    await page.locator('input[type="password"]').first().fill(ADMIN_PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL((url) => !url.pathname.includes('login'), { timeout: 15000 });
    console.log('   Logged in');

    // ── Navigate ──
    console.log('\n📋 Navigating to Admin Content Moderation...');
    await page.goto(`${BASE_URL}/admin/settings?tab=content&type=jobs&status=pending`);
    await page.waitForTimeout(4000);

    let approvedCount = 0;

    for (const title of JOB_TITLES_TO_APPROVE) {
      console.log(`\n🔍 ${title}`);

      // Refresh page each iteration to get latest state
      if (approvedCount > 0) {
        await page.reload();
        await page.waitForTimeout(2000);
      }

      const titleLocator = page.locator(`text=${title}`).first();
      const isVisible = await titleLocator.isVisible().catch(() => false);
      if (!isVisible) {
        console.log('   Not found (already approved?)');
        continue;
      }
      console.log('   Found');

      await titleLocator.scrollIntoViewIfNeeded();
      await page.waitForTimeout(300);

      // Click approve icon button near the title
      const allApprove = await page.locator('button[title="Approve"]').all();
      const titleBox = await titleLocator.boundingBox().catch(() => null);
      let clicked = false;
      for (const btn of allApprove) {
        const box = await btn.boundingBox().catch(() => null);
        if (box && titleBox && Math.abs(box.y - titleBox.y) < 120) {
          await btn.click();
          clicked = true;
          break;
        }
      }
      if (!clicked) { console.log('   Approve button not found'); continue; }
      console.log('   Clicked approve icon');

      // Wait for confirmation dialog to appear
      // Dialog renders via portal with title "Approve Content"
      await page.waitForTimeout(800);
      const dialogTitle = page.locator('text=Approve Content').first();
      const dialogVisible = await dialogTitle.isVisible().catch(() => false);
      console.log(`   Dialog visible: ${dialogVisible}`);

      if (dialogVisible) {
        // Click the "Approve" button inside the dialog
        // The confirm button is the primary action button (blue for info variant)
        const confirmBtn = page.locator('button:has-text("Approve")').last(); // last() because the icon button is also "Approve"
        const btnVisible = await confirmBtn.isVisible().catch(() => false);
        if (btnVisible) {
          await confirmBtn.click();
          console.log('   Clicked "Approve" in dialog');
        } else {
          console.log('   Confirm button not found in dialog');
        }
      } else {
        console.log('   No dialog appeared');
        await page.screenshot({ path: `tests/e2e/screenshots/no-dialog-${approvedCount}.png`, fullPage: true });
      }

      // Wait for dialog to close and page to update
      await page.waitForTimeout(2500);

      // Check if job is gone
      const stillVisible = await page.locator(`text=${title}`).first().isVisible().catch(() => false);
      if (!stillVisible) {
        console.log('   ✅ Approved and removed from list!');
        approvedCount++;
      } else {
        console.log('   ⚠️ Still on page');
        // Check for error toast
        const bodyText = await page.locator('body').textContent();
        if (bodyText.includes('Failed') || bodyText.includes('error') || bodyText.includes('Not allowed')) {
          console.log('   Error detected in page');
        }
      }
    }

    console.log(`\n🎉 Approved ${approvedCount}/${JOB_TITLES_TO_APPROVE.length}!`);
    console.log('   View: http://localhost:3001/jobs?view=grid');

  } catch (err) {
    console.error('\n💥 Fatal error:', err.message);
    await page.screenshot({ path: 'tests/e2e/screenshots/approve-fatal.png', fullPage: true });
  } finally {
    console.log('\n⏹️  Keeping browser open for 30s.');
    await page.waitForTimeout(30000);
    await browser.close();
  }
})();
