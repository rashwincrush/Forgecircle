import { test } from '@playwright/test';

const LANDING = 'http://localhost:3000';

test.describe('GTM Landing Page Content Audit', () => {
  test('Full page content audit — all sections', async ({ page }) => {
    const errors: string[] = [];
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    page.on('pageerror', err => errors.push(err.message));

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING, { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);

    const title = await page.title();
    const h1 = await page.locator('h1').first().innerText();
    const sectionCount = await page.locator('section').count();
    const allH2s = await page.locator('h2').allTextContents();
    const allH3s = await page.locator('h3').allTextContents();
    const allH4s = await page.locator('h4').allTextContents();
    const bodyLen = await page.evaluate(() => document.body.innerText.length);
    const bodyText = await page.evaluate(() => document.body.innerText);

    // Check for key GTM content
    const hasStakeholderSelector = bodyText.includes('Who are you?');
    const hasInstitutionSelector = bodyText.includes('Built for your type of institution');
    const hasProblem = bodyText.includes('Your alumni are everywhere');
    const hasSolution = bodyText.includes('One platform');
    const hasComparison = bodyText.includes('ForgeCircle vs the old way');
    const hasPricing = bodyText.includes('Simple pricing for every institution');
    const hasFree = bodyText.includes('Free');
    const hasFAQ = bodyText.includes('Frequently asked questions');
    const hasLinkedInComparison = bodyText.includes('LinkedIn');
    const hasNAAC = bodyText.includes('NAAC');
    const hasEngineering = bodyText.includes('Engineering');
    const hasMedical = bodyText.includes('Medical');
    const hasManagement = bodyText.includes('B-School');
    const hasLaw = bodyText.includes('Law');
    const hasArts = bodyText.includes('Arts & Science');
    const hasMaritime = bodyText.includes('Maritime');
    const hasPrincipal = bodyText.includes('Principal');
    const hasPlacement = bodyText.includes('Placement Officer');
    const hasStudent = bodyText.includes('Student');
    const hasAlumnus = bodyText.includes('Alumnus');

    console.log('\n=== GTM LANDING PAGE AUDIT ===');
    console.log('Title:', title);
    console.log('H1:', h1);
    console.log('Sections:', sectionCount);
    console.log('Body length:', bodyLen, 'chars');
    console.log('H2s (' + allH2s.length + '):', JSON.stringify(allH2s));
    console.log('H3s (' + allH3s.length + '):', JSON.stringify(allH3s.slice(0, 15)));
    console.log('H4s (' + allH4s.length + '):', JSON.stringify(allH4s.slice(0, 15)));
    console.log('\n--- GTM Content Checks ---');
    console.log('Stakeholder selector:', hasStakeholderSelector ? 'PASS' : 'FAIL');
    console.log('Institution selector:', hasInstitutionSelector ? 'PASS' : 'FAIL');
    console.log('Problem section:', hasProblem ? 'PASS' : 'FAIL');
    console.log('Solution section:', hasSolution ? 'PASS' : 'FAIL');
    console.log('Comparison section:', hasComparison ? 'PASS' : 'FAIL');
    console.log('Pricing section:', hasPricing ? 'PASS' : 'FAIL');
    console.log('Free tier mentioned:', hasFree ? 'PASS' : 'FAIL');
    console.log('FAQ section:', hasFAQ ? 'PASS' : 'FAIL');
    console.log('LinkedIn comparison:', hasLinkedInComparison ? 'PASS' : 'FAIL');
    console.log('NAAC mentioned:', hasNAAC ? 'PASS' : 'FAIL');
    console.log('\n--- Institution Types ---');
    console.log('Engineering:', hasEngineering ? 'PASS' : 'FAIL');
    console.log('Medical:', hasMedical ? 'PASS' : 'FAIL');
    console.log('Management/B-School:', hasManagement ? 'PASS' : 'FAIL');
    console.log('Law:', hasLaw ? 'PASS' : 'FAIL');
    console.log('Arts & Science:', hasArts ? 'PASS' : 'FAIL');
    console.log('Maritime:', hasMaritime ? 'PASS' : 'FAIL');
    console.log('\n--- Stakeholder Types ---');
    console.log('Principal:', hasPrincipal ? 'PASS' : 'FAIL');
    console.log('Placement Officer:', hasPlacement ? 'PASS' : 'FAIL');
    console.log('Student:', hasStudent ? 'PASS' : 'FAIL');
    console.log('Alumnus:', hasAlumnus ? 'PASS' : 'FAIL');
    console.log('\nErrors:', errors.length ? JSON.stringify(errors.slice(0, 3)) : 'none');

    // Take screenshots at different scroll points
    await page.screenshot({ path: '/tmp/gtm-landing-hero.png' });

    // Scroll to stakeholder selector
    await page.evaluate(() => {
      const el = document.querySelector('h2');
      if (el) el.scrollIntoView();
    });
    await page.waitForTimeout(1000);
    await page.screenshot({ path: '/tmp/gtm-landing-stakeholder.png' });

    // Full page
    await page.screenshot({ path: '/tmp/gtm-landing-full.png', fullPage: true });
  });

  test('Stakeholder selector interaction', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(LANDING, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);

    // Click each stakeholder tab and verify content changes
    const tabs = ['Principal / Director', 'Placement Officer', 'Student', 'Alumnus'];
    for (const tab of tabs) {
      await page.locator('button', { hasText: tab }).first().click().catch(() => {});
      await page.waitForTimeout(500);
      const h3 = await page.locator('h3').first().innerText().catch(() => 'NO H3');
      console.log(`Tab "${tab}" → H3: ${h3}`);
    }

    // Click each institution tab
    const instTabs = ['Engineering', 'Medical', 'B-School / Management', 'Law', 'Arts & Science', 'Maritime'];
    for (const tab of instTabs) {
      await page.locator('button', { hasText: tab }).first().click().catch(() => {});
      await page.waitForTimeout(500);
      const tagline = await page.locator('.text-teal-600').first().innerText().catch(() => 'NO TAGLINE');
      console.log(`Institution "${tab}" → tagline: ${tagline}`);
    }
  });
});
