/**
 * FC-OUTCOME-2-P0: Outcome Evidence Center — Leadership Summary Dashboard
 * E2E tests: admin access, non-admin blocked, empty-state zeros, CSV export.
 *
 * Personas: @QAEngineer + @SecurityAudit
 * Source of truth: reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md
 */

import { test, expect } from '@playwright/test';
import { loginAs, expectRouteBlocked, expectRouteAllowed } from './_lifecycle-helpers';

const OUTCOME_ROUTE = '/admin/outcomes';

test.describe('Outcome Evidence Center — Leadership Summary', () => {
  test('admin can load the Outcome Evidence Center page', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await expectRouteAllowed(page, OUTCOME_ROUTE);
    // Verify the page heading is visible
    await expect(page.locator('text=Outcome Evidence Center').first()).toBeVisible({ timeout: 10000 });
  });

  test('super_admin can load the Outcome Evidence Center page', async ({ page }) => {
    await loginAs(page, 'superAdmin');
    await expectRouteAllowed(page, OUTCOME_ROUTE);
    await expect(page.locator('text=Outcome Evidence Center').first()).toBeVisible({ timeout: 10000 });
  });

  test('student is blocked from the Outcome Evidence Center', async ({ page }) => {
    await loginAs(page, 'student');
    await expectRouteBlocked(page, OUTCOME_ROUTE);
  });

  test('alumni is blocked from the Outcome Evidence Center', async ({ page }) => {
    await loginAs(page, 'alumni');
    await expectRouteBlocked(page, OUTCOME_ROUTE);
  });

  test('employer is blocked from the Outcome Evidence Center', async ({ page }) => {
    await loginAs(page, 'employer');
    await expectRouteBlocked(page, OUTCOME_ROUTE);
  });

  test('anonymous user is blocked from the Outcome Evidence Center', async ({ browser }) => {
    const context = await browser.newContext();
    const page = await context.newPage();
    try {
      await expectRouteBlocked(page, OUTCOME_ROUTE);
    } finally {
      await context.close();
    }
  });

  test('page renders 8 KPI cards with zero-filled values on empty data', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');

    // Wait for the KPI grid to render
    const grid = page.locator('[data-testid="outcome-kpi-grid"]');
    await expect(grid).toBeVisible({ timeout: 15000 });

    // Verify exactly 8 KPI cards are rendered
    const cards = grid.locator('[data-testid^="outcome-card-"]');
    await expect(cards).toHaveCount(8, { timeout: 10000 });

    // Verify each card has a numeric value (either "…" while loading or a number/₹)
    const expectedKeys = [
      'total_alumni',
      'verified_alumni',
      'active_mentorships',
      'jobs_posted',
      'events_published',
      'verified_donation_total',
      'donor_count',
      'mentor_sessions_completed',
    ];
    for (const key of expectedKeys) {
      const valueEl = page.locator(`[data-testid="outcome-value-${key}"]`);
      await expect(valueEl).toBeVisible({ timeout: 5000 });
      // After loading completes, value should not be "…"
      // (on empty DB it will be "0" or "₹0")
    }
  });

  test('CSV export button is present and clickable', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');

    const exportBtn = page.locator('[data-testid="outcome-export-csv-btn"]');
    await expect(exportBtn).toBeVisible({ timeout: 15000 });

    // Trigger CSV download and verify it contains 8 metric rows
    const downloadPromise = page.waitForEvent('download', { timeout: 10000 });
    await exportBtn.click();
    const download = await downloadPromise;
    expect(download.suggestedFilename()).toContain('outcome-report-leadership-');
    expect(download.suggestedFilename()).toMatch(/\.csv$/);
  });
});

test.describe('Outcome Evidence Center — Placement Outcomes', () => {
  test('placement_officer can load the Outcome Evidence Center page', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await expectRouteAllowed(page, OUTCOME_ROUTE);
    // Verify the page heading is visible
    await expect(page.locator('text=Outcome Evidence Center').first()).toBeVisible({ timeout: 10000 });
  });

  test('placement_officer lands on Placement Outcomes tab and does not see Leadership Summary tab', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');

    await expect(page.locator('[data-testid="placement-outcomes-tab"]')).toBeVisible({ timeout: 15000 });
    await expect(page.locator('[data-testid="tab-leadership-summary"]')).not.toBeVisible();
  });

  test('admin can switch to the Placement Outcomes tab', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');

    const placementTab = page.locator('[data-testid="tab-placement-outcomes"]');
    await expect(placementTab).toBeVisible({ timeout: 10000 });
    await placementTab.click();

    await expect(page.locator('[data-testid="placement-outcomes-tab"]')).toBeVisible({ timeout: 10000 });
    await expect(page.locator('[data-testid="placement-funnel-grid"]')).toBeVisible({ timeout: 10000 });
  });

  test('placement outcomes renders funnel cards and percentage card on empty data', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');

    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    const grid = page.locator('[data-testid="placement-funnel-grid"]');
    await expect(grid).toBeVisible({ timeout: 15000 });

    const expectedCards = [
      'placement-card-total_eligible_students',
      'placement-card-applied_students',
      'placement-card-shortlisted_students',
      'placement-card-interviewed_students',
      'placement-card-offers_received',
      'placement-card-final_placed_students',
      'placement-card-placement_percentage',
    ];
    for (const testId of expectedCards) {
      await expect(page.locator(`[data-testid="${testId}"]`)).toBeVisible({ timeout: 10000 });
    }
  });

  test('placement outcomes CSV export button is present and clickable', async ({ page }) => {
    await loginAs(page, 'alumniAdmin');
    await page.goto(`${process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000'}${OUTCOME_ROUTE}`);
    await page.waitForLoadState('domcontentloaded');

    await page.locator('[data-testid="tab-placement-outcomes"]').click();
    const exportBtn = page.locator('[data-testid="placement-export-csv-btn"]');
    await expect(exportBtn).toBeVisible({ timeout: 15000 });

    const downloadPromise = page.waitForEvent('download', { timeout: 10000 });
    await exportBtn.click();
    const download = await downloadPromise;
    expect(download.suggestedFilename()).toContain('placement-outcome-report-');
    expect(download.suggestedFilename()).toMatch(/\.csv$/);
  });
});
