/**
 * Jobs Source Filtering RCA Verification
 *
 * Verifies that Campus Placements, Company Jobs, and Alumni Referrals
 * show DIFFERENT jobs (not the same set). Also verifies that
 * alumni-referred jobs show the "Referred by" attribution.
 */

import { test, expect, Page } from '@playwright/test';

const BASE_URL = process.env.INSPECTION_BASE_URL || 'http://localhost:3000';
const SESSION_TOKEN = process.env.SANDBOX_TEST_TOKEN || 'sandbox-demo-ashwin-2026';

async function switchRole(page: Page, roleKey: string) {
  const roleSwitcher = page.locator('[data-testid="sandbox-role-switcher"]');
  await roleSwitcher.click({ force: true });
  await page.waitForTimeout(500);
  const roleOption = page.locator(`[data-role="${roleKey}"]`);
  await roleOption.click({ force: true });
  await page.waitForTimeout(1500);
}

async function clickNavItem(page: Page, itemText: string) {
  const items = page.locator('.sandbox-nav-item:not(.sandbox-nav-item-locked)');
  const count = await items.count();
  for (let i = 0; i < count; i++) {
    const text = (await items.nth(i).locator('span').last().textContent().catch(() => '')).trim();
    if (text === itemText) {
      await items.nth(i).click({ force: true });
      await page.waitForTimeout(1000);
      return true;
    }
  }
  return false;
}

async function getJobTitles(page: Page): Promise<string[]> {
  const jobTitles = page.locator('.sandbox-main h3');
  const count = await jobTitles.count();
  const titles: string[] = [];
  for (let i = 0; i < count; i++) {
    const text = (await jobTitles.nth(i).textContent().catch(() => '')).trim();
    if (text) titles.push(text);
  }
  return titles;
}

async function getReferredByText(page: Page): Promise<string[]> {
  // The referredBy text appears in a span with font-medium inside a div with UserGroupIcon
  const referredSpans = page.locator('.sandbox-main').locator('text=/Referred by|रेफरल|குறிப்பு|റഫറൽ/');
  const count = await referredSpans.count();
  const refs: string[] = [];
  for (let i = 0; i < count; i++) {
    const text = (await referredSpans.nth(i).textContent().catch(() => '')).trim();
    if (text) refs.push(text);
  }
  return refs;
}

test.describe('Jobs Source Filtering RCA', () => {
  test.setTimeout(120000);

  test('Campus Placements, Company Jobs, Alumni Referrals show different jobs', async ({ page }) => {
    await page.goto(`${BASE_URL}/sandbox?session=${SESSION_TOKEN}`, { waitUntil: 'commit' });
    await page.waitForTimeout(5000);

    const sandboxShell = page.locator('[data-testid="sandbox-shell"]');
    await expect(sandboxShell).toBeVisible({ timeout: 15000 });

    // Switch to student role (has all three job sub-items)
    await switchRole(page, 'student');

    // Expand the Opportunities group if collapsed
    const groupHeader = page.locator('.sandbox-nav-section-header').first();
    const children = page.locator('.sandbox-nav-children');
    const childrenVisible = await children.first().isVisible().catch(() => false);
    if (!childrenVisible) {
      await groupHeader.click({ force: true });
      await page.waitForTimeout(500);
    }

    // 1. Click Campus Placements
    console.log('\n[RCA] Clicking Campus Placements...');
    const campusClicked = await clickNavItem(page, 'Campus Placements');
    expect(campusClicked).toBe(true);
    await page.waitForTimeout(1000);
    const campusJobs = await getJobTitles(page);
    console.log(`[RCA] Campus Placements jobs: ${campusJobs.join(', ')}`);
    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/rca-campus-placements.png', fullPage: false });

    // 2. Click Company Jobs
    console.log('\n[RCA] Clicking Company Jobs...');
    const companyClicked = await clickNavItem(page, 'Company Jobs');
    expect(companyClicked).toBe(true);
    await page.waitForTimeout(1000);
    const companyJobs = await getJobTitles(page);
    console.log(`[RCA] Company Jobs: ${companyJobs.join(', ')}`);
    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/rca-company-jobs.png', fullPage: false });

    // 3. Click Alumni Referrals
    console.log('\n[RCA] Clicking Alumni Referrals...');
    const alumniClicked = await clickNavItem(page, 'Alumni Referrals');
    expect(alumniClicked).toBe(true);
    await page.waitForTimeout(1000);
    const alumniJobs = await getJobTitles(page);
    console.log(`[RCA] Alumni Referrals jobs: ${alumniJobs.join(', ')}`);
    const referrals = await getReferredByText(page);
    console.log(`[RCA] Referral attributions: ${referrals.join(', ')}`);
    await page.screenshot({ path: 'tests/e2e/sandbox/screenshots/rca-alumni-referrals.png', fullPage: false });

    // ─── VERIFICATION ───
    console.log('\n========== JOBS SOURCE FILTERING RCA REPORT ==========\n');

    // All three should have jobs
    console.log(`Campus Placements: ${campusJobs.length} jobs`);
    console.log(`Company Jobs: ${companyJobs.length} jobs`);
    console.log(`Alumni Referrals: ${alumniJobs.length} jobs`);

    // They should be DIFFERENT sets (no overlap)
    const campusSet = new Set(campusJobs);
    const companySet = new Set(companyJobs);
    const alumniSet = new Set(alumniJobs);

    const campusCompanyOverlap = campusJobs.filter(j => companySet.has(j));
    const campusAlumniOverlap = campusJobs.filter(j => alumniSet.has(j));
    const companyAlumniOverlap = companyJobs.filter(j => alumniSet.has(j));

    console.log(`\nOverlap Campus↔Company: ${campusCompanyOverlap.length} (${campusCompanyOverlap.join(', ') || 'none'})`);
    console.log(`Overlap Campus↔Alumni: ${campusAlumniOverlap.length} (${campusAlumniOverlap.join(', ') || 'none'})`);
    console.log(`Overlap Company↔Alumni: ${companyAlumniOverlap.length} (${companyAlumniOverlap.join(', ') || 'none'})`);

    // Assertions
    expect(campusJobs.length).toBeGreaterThan(0);
    expect(companyJobs.length).toBeGreaterThan(0);
    expect(alumniJobs.length).toBeGreaterThan(0);

    // No overlap between the three sets
    expect(campusCompanyOverlap.length).toBe(0);
    expect(campusAlumniOverlap.length).toBe(0);
    expect(companyAlumniOverlap.length).toBe(0);

    // Alumni referrals should show "Referred by" attribution
    expect(referrals.length).toBeGreaterThan(0);

    console.log('\n========== RCA VERIFICATION: ALL CHECKS PASSED ==========\n');
  });
});
