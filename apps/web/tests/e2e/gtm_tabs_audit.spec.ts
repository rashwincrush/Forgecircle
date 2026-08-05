import { test } from '@playwright/test';

const LANDING = 'http://localhost:3000';

test('Stakeholder + Institution tab switching — verify content changes', async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(LANDING, { waitUntil: 'networkidle' });
  await page.waitForTimeout(3000);

  // Scroll to stakeholder section
  await page.locator('h2', { hasText: 'Who are you?' }).scrollIntoViewIfNeeded();
  await page.waitForTimeout(500);

  // Click each stakeholder tab and check the H3 inside that section changes
  const tabs = [
    { label: 'Principal / Director', expected: 'One platform. Complete visibility.' },
    { label: 'Alumni Relations Officer', expected: 'Your alumni are not a spreadsheet.' },
    { label: 'Placement Officer', expected: 'From job posting to offer letter' },
    { label: 'Student', expected: 'Find your first job.' },
    { label: 'Alumnus', expected: 'Give back. Stay connected.' },
  ];

  for (const tab of tabs) {
    // Click the tab button within the stakeholder section
    const section = page.locator('section').filter({ hasText: 'Who are you?' });
    await section.locator('button', { hasText: tab.label }).click();
    await page.waitForTimeout(800);
    const h3Text = await section.locator('h3').first().innerText();
    const matches = h3Text.includes(tab.expected);
    console.log(`Stakeholder "${tab.label}" → H3: "${h3Text.substring(0, 60)}" → ${matches ? 'PASS' : 'FAIL (expected: ' + tab.expected + ')'}`);
  }

  // Scroll to institution selector
  await page.locator('h2', { hasText: 'Built for your type of institution' }).scrollIntoViewIfNeeded();
  await page.waitForTimeout(500);

  const instTabs = [
    { label: 'Engineering', expected: 'Built for engineering colleges' },
    { label: 'Medical', expected: 'For medical colleges' },
    { label: 'B-School / Management', expected: 'For B-schools' },
    { label: 'Law', expected: 'For law schools' },
    { label: 'Arts & Science', expected: 'For arts and science colleges' },
    { label: 'Maritime', expected: 'For maritime academies' },
  ];

  for (const tab of instTabs) {
    const section = page.locator('section').filter({ hasText: 'Built for your type of institution' });
    await section.locator('button', { hasText: tab.label }).click();
    await page.waitForTimeout(800);
    const tagline = await section.locator('.text-teal-600').first().innerText().catch(() => 'NO TAGLINE');
    const matches = tagline.includes(tab.expected);
    console.log(`Institution "${tab.label}" → tagline: "${tagline.substring(0, 60)}" → ${matches ? 'PASS' : 'FAIL'}`);
  }
});
