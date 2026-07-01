/**
 * FC-OUTCOME-3C evidence capture spec
 * Not part of the production test suite; run manually to generate screenshots/CSV for the handoff report.
 */

import { test, expect } from '@playwright/test';
import { loginAs, BASE_URL } from './_lifecycle-helpers';
import * as fs from 'fs';
import * as path from 'path';

const OUT_DIR = path.resolve(__dirname, '../../../reports/FC_OUTCOME_3C_EVIDENCE');
const OUTCOME_ROUTE = '/admin/outcomes';

if (!fs.existsSync(OUT_DIR)) {
  fs.mkdirSync(OUT_DIR, { recursive: true });
}

test.describe('FC-OUTCOME-3C evidence capture', () => {
  test('Leadership Summary tab as admin', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Leadership Summary').first()).toBeVisible({ timeout: 15000 });
    await page.waitForTimeout(500);
    await page.screenshot({ path: path.join(OUT_DIR, '01_leadership_summary_tab.png'), fullPage: true });
  });

  test('Placement Outcomes tab as admin', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    const placementTab = page.locator('[data-testid="tab-placement-outcomes"]');
    await expect(placementTab).toBeVisible({ timeout: 15000 });
    await placementTab.click();
    await expect(page.locator('[data-testid="placement-outcomes-tab"]')).toBeVisible({ timeout: 15000 });
    await page.waitForTimeout(500);
    await page.screenshot({ path: path.join(OUT_DIR, '02_placement_outcomes_tab_admin.png'), fullPage: true });
  });

  test('Placement percentage card', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    const placementTab = page.locator('[data-testid="tab-placement-outcomes"]');
    await expect(placementTab).toBeVisible({ timeout: 15000 });
    await placementTab.click();
    const percentageCard = page.locator('[data-testid="placement-card-placement_percentage"]');
    await expect(percentageCard).toBeVisible({ timeout: 15000 });
    await percentageCard.screenshot({ path: path.join(OUT_DIR, '03_placement_percentage_card.png') });
  });

  test('Department-wise section', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    await expect(page.locator('h2:has-text("Department-Wise Placement") + *').first()).toBeVisible({ timeout: 15000 });
    await page.locator('h2:has-text("Department-Wise Placement") + *').first().screenshot({ path: path.join(OUT_DIR, '04_department_wise_section.png') });
  });

  test('Batch-wise section', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    await expect(page.locator('h2:has-text("Batch-Wise Placement") + *').first()).toBeVisible({ timeout: 15000 });
    await page.locator('h2:has-text("Batch-Wise Placement") + *').first().screenshot({ path: path.join(OUT_DIR, '05_batch_wise_section.png') });
  });

  test('Company-wise section', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    await expect(page.locator('h2:has-text("Company-Wise Offers & Hires") + *').first()).toBeVisible({ timeout: 15000 });
    await page.locator('h2:has-text("Company-Wise Offers & Hires") + *').first().screenshot({ path: path.join(OUT_DIR, '06_company_wise_section.png') });
  });

  test('Unplaced eligible students section', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    await expect(page.locator('h2:has-text("Unplaced Eligible Students") + *').first()).toBeVisible({ timeout: 15000 });
    await page.locator('h2:has-text("Unplaced Eligible Students") + *').first().screenshot({ path: path.join(OUT_DIR, '07_unplaced_eligible_students_section.png') });
  });

  test('CSV export', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    const exportBtn = page.locator('[data-testid="placement-export-csv-btn"]');
    await expect(exportBtn).toBeVisible({ timeout: 15000 });
    const [download] = await Promise.all([
      page.waitForEvent('download', { timeout: 10000 }),
      exportBtn.click(),
    ]);
    const csvPath = path.join(OUT_DIR, '08_placement_outcomes_export.csv');
    await download.saveAs(csvPath);
    expect(fs.existsSync(csvPath)).toBe(true);
  });

  test('Placement officer access and default tab', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="placement-outcomes-tab"]')).toBeVisible({ timeout: 15000 });
    await expect(page.locator('[data-testid="tab-leadership-summary"]')).not.toBeVisible();
    await page.waitForTimeout(500);
    await page.screenshot({ path: path.join(OUT_DIR, '09_placement_officer_default_tab.png'), fullPage: true });
  });

  test('Non-admin blocked access', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForFunction(
      () => {
        const bodyText = document.body?.innerText || '';
        return /access denied|unauthorized|not allowed|restricted|feature unavailable|not available/i.test(bodyText) || !window.location.href.includes('/admin/outcomes');
      },
      { timeout: 10000 }
    );
    await page.waitForTimeout(500);
    await page.screenshot({ path: path.join(OUT_DIR, '10_non_admin_blocked.png'), fullPage: true });
  });
});
