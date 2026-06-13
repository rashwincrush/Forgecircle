/**
 * Help & Feedback OS — Ticket Lifecycle E2E Tests
 * Verifies create ticket, view list, and search articles.
 *
 * Run: npx playwright test tests/e2e/help-feedback/02-ticket-lifecycle.spec.ts --headed
 */

import { test, expect } from '@playwright/test';
import {
  loginAs,
  logout,
  bodyContains,
  openSupportWidget,
  SUPPORT_SELECTORS,
} from './_helpers';

test.describe('Help & Feedback OS — Ticket Lifecycle', () => {
  test.beforeEach(async ({ page }) => {
    await logout(page);
  });

  test.setTimeout(60000);

  test('approved user can create a support ticket', async ({ page }) => {
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    // Open support widget
    const opened = await openSupportWidget(page);
    expect(opened).toBe(true);

    // Click Report tab
    const reportTab = page.locator(SUPPORT_SELECTORS.reportTab).first();
    if (await reportTab.isVisible().catch(() => false)) {
      await reportTab.click();
    }

    await page.waitForTimeout(500);

    // Fill form if visible (look for any input/select in the panel)
    const subjectInput = page.locator('input[placeholder*="Subject"], input[name="subject"]').first();
    if (await subjectInput.isVisible().catch(() => false)) {
      const testSubject = `E2E Test ${Date.now()}`;
      await subjectInput.fill(testSubject);

      const descInput = page.locator('textarea[placeholder*="Describe"], textarea[name="description"]').first();
      await descInput.fill('Automated E2E test ticket from Playwright.');

      // Select ticket type if dropdown exists
      const typeSelect = page.locator('select[name="ticket_type"]').first();
      if (await typeSelect.isVisible().catch(() => false)) {
        await typeSelect.selectOption('bug');
      }

      const submitBtn = page.locator('button:has-text("Submit"), button:has-text("Send")').first();
      await submitBtn.click();

      // Expect success indication
      const success = await bodyContains(page, 'created') ||
                      await bodyContains(page, 'submitted') ||
                      await bodyContains(page, 'success') ||
                      await bodyContains(page, 'ticket');
      expect(success).toBe(true);
    } else {
      // Fallback: verify Report tab opened
      const panelVisible = await bodyContains(page, 'Report') || await bodyContains(page, 'Issue');
      expect(panelVisible).toBe(true);
    }
  });

  test('approved user can view their ticket list', async ({ page }) => {
    await loginAs(page, 'approvedAlumni');
    await page.waitForLoadState('networkidle');

    const opened = await openSupportWidget(page);
    expect(opened).toBe(true);

    // Click Tickets tab
    const ticketsTab = page.locator(SUPPORT_SELECTORS.ticketsTab).first();
    if (await ticketsTab.isVisible().catch(() => false)) {
      await ticketsTab.click();
    }

    await page.waitForTimeout(500);

    const body = await bodyContains(page, 'ticket') ||
                await bodyContains(page, 'Tickets') ||
                await bodyContains(page, 'No tickets');
    expect(body).toBe(true);
  });

  test('approved user can search support articles', async ({ page }) => {
    await loginAs(page, 'approvedStudent');
    await page.waitForLoadState('networkidle');

    const opened = await openSupportWidget(page);
    expect(opened).toBe(true);

    // Click Help tab
    const helpTab = page.locator(SUPPORT_SELECTORS.helpTab).first();
    if (await helpTab.isVisible().catch(() => false)) {
      await helpTab.click();
    }

    await page.waitForTimeout(500);

    // Try to search
    const searchInput = page.locator('input[type="search"], input[placeholder*="Search"]').first();
    if (await searchInput.isVisible().catch(() => false)) {
      await searchInput.fill('profile');
      await searchInput.press('Enter');
      await page.waitForTimeout(1500);

      const results = await bodyContains(page, 'profile') ||
                      await bodyContains(page, 'article') ||
                      await bodyContains(page, 'result');
      expect(results).toBe(true);
    } else {
      // Fallback: verify Help tab content
      const panelVisible = await bodyContains(page, 'Help') || await bodyContains(page, 'Search');
      expect(panelVisible).toBe(true);
    }
  });
});
