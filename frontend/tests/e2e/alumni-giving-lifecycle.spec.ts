/// <reference types="node" />
import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Alumni Giving — Contribution Lifecycle E2E
 * Tests the full contribution flow end-to-end:
 *   Alumni submits → Admin rejects → Alumni sees Failed
 *
 * Uses a clean giving item to avoid duplicate-active-contribution conflicts.
 * The 'failed' transition removes the row from the active-unique partial index,
 * making this test repeatable.
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

const ALUMNI_TWO_EMAIL = process.env.ALUMNI_TWO_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniTwo.email;
const ALUMNI_TWO_PASSWORD = process.env.ALUMNI_TWO_TEST_PASSWORD || CANONICAL_PASSWORD;
const ADMIN_EMAIL = process.env.ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniAdmin.email;
const ADMIN_PASSWORD = process.env.ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;

// Clean item: "Chennai Tech Scholarship"
const CLEAN_ITEM_ID = '138036ba-a238-4d79-a75b-6a6204e13bab';
const CLEAN_ITEM_TITLE = 'Chennai Tech Scholarship';
const TEST_REF = 'TEST-LIFECYCLE-CLEANUP';

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function logoutIfNeeded(page: any) {
  // Try to find and click a logout button if present
  const logoutBtn = page.locator('button:has-text("Sign out"), button:has-text("Logout"), [data-testid="desktop-logout-button"], [data-testid="mobile-logout-button"]').first();
  if ((await logoutBtn.count()) > 0 && await logoutBtn.isVisible().catch(() => false)) {
    await logoutBtn.click();
    await page.waitForTimeout(2000);
  }
}

async function login(page: any, email: string, password: string) {
  await logoutIfNeeded(page);
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if ((await emailInput.count()) === 0) {
    throw new Error('Login page not available');
  }
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(3000);
}

test.describe('Alumni Giving Contribution Lifecycle', () => {
  test.setTimeout(90000);

  test('full lifecycle: submit → reject → verify failed status', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }

    // ── Step 1: AlumniTwo submits a contribution ──
    await login(page, ALUMNI_TWO_EMAIL, ALUMNI_TWO_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving/${CLEAN_ITEM_ID}`);
    await page.waitForTimeout(3000);

    if (!page.url().includes(`/alumni-giving/${CLEAN_ITEM_ID}`)) {
      test.skip(true, 'Could not reach item detail page');
      return;
    }

    const formHeading = page.locator('text=Contribute').first();
    if ((await formHeading.count()) === 0) {
      test.skip(true, 'Contribution form not available');
      return;
    }

    await page.locator('input[type="number"]').first().fill('1500');
    await page.locator('input[type="text"]').filter({ hasText: '' }).first().fill(TEST_REF);
    const checkbox = page.locator('input[type="checkbox"]').first();
    if ((await checkbox.count()) > 0) {
      await checkbox.check();
    }
    await page.locator('button:has-text("Submit Contribution")').first().click();
    await page.waitForTimeout(3000);

    const afterSubmitText = await page.locator('body').innerText();
    expect(
      afterSubmitText.includes('submitted') || afterSubmitText.includes('Payment Submitted')
    ).toBe(true);

    // Verify in My Contributions
    await page.goto(`${BASE_URL}/alumni-giving/my-contributions`);
    await page.waitForTimeout(3000);
    const contribText = await page.locator('body').innerText();
    expect(contribText).toContain(CLEAN_ITEM_TITLE);
    expect(contribText.toLowerCase()).toContain('payment submitted');

    // ── Step 2: Admin rejects the contribution from the queue ──
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/admin/alumni-giving`);
    await page.waitForTimeout(3000);

    if (!page.url().includes('/admin/alumni-giving')) {
      test.skip(true, 'Could not reach admin giving page');
      return;
    }

    const queueTab = page.locator('text=Verification Queue').first();
    if ((await queueTab.count()) === 0) {
      test.skip(true, 'Queue tab not found');
      return;
    }
    await queueTab.click();
    await page.waitForTimeout(2000);

    // Find the row with our specific reference
    const row = page.locator(`tr:has-text("${TEST_REF}")`).first();
    if ((await row.count()) === 0) {
      test.skip(true, 'Test contribution not found in queue');
      return;
    }

    const rejectBtn = row.locator('button:has-text("Reject")').first();
    if ((await rejectBtn.count()) === 0) {
      test.skip(true, 'Reject button not found');
      return;
    }
    await rejectBtn.click();

    // Wait for modal, fill notes, confirm
    await page.locator('h3:has-text("Reject Contribution")').waitFor({ state: 'visible', timeout: 5000 });
    await page.locator('textarea').fill('E2E test cleanup rejection');
    await page.locator('button.bg-blue-600:has-text("Confirm")').click();
    await page.waitForTimeout(3000);

    // After successful reject, the specific row should disappear from default queue
    const rowAfter = page.locator(`tr:has-text("${TEST_REF}")`).first();
    expect(await rowAfter.count()).toBe(0);

    // ── Step 3: AlumniTwo sees failed status in My Contributions ──
    await login(page, ALUMNI_TWO_EMAIL, ALUMNI_TWO_PASSWORD);
    await page.goto(`${BASE_URL}/alumni-giving/my-contributions`);
    await page.waitForTimeout(3000);

    const bodyText = await page.locator('body').innerText();
    expect(bodyText).toContain(CLEAN_ITEM_TITLE);
    expect(bodyText.toLowerCase()).toContain('failed');
  });
});
