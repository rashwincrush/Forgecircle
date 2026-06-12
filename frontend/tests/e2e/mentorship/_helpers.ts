/**
 * Shared helpers for Mentorship 360° Playwright E2E tests
 */

import { Page, expect } from '@playwright/test';

export const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3001';
export const TEST_PASSWORD = process.env.MENTORSHIP_TEST_PASSWORD || 'TestPass123!';

export const ACCOUNTS = {
  studentMentee:    { email: 'student.mentee@test.local',     password: TEST_PASSWORD, role: 'student', mentee: true, mentor: false },
  alumniMentee:     { email: 'alumni.mentee@test.local',      password: TEST_PASSWORD, role: 'alumni',  mentee: true, mentor: false },
  mentorPending:    { email: 'alumni.mentor.pending@test.local',  password: TEST_PASSWORD, role: 'alumni',  mentee: false, mentor: 'pending' },
  mentorRejected:   { email: 'alumni.mentor.rejected@test.local', password: TEST_PASSWORD, role: 'alumni',  mentee: false, mentor: 'rejected' },
  mentorApproved:   { email: 'alumni.mentor.approved@test.local', password: TEST_PASSWORD, role: 'alumni',  mentee: false, mentor: 'approved' },
  mentorCapacity:   { email: 'alumni.mentor.capacity@test.local', password: TEST_PASSWORD, role: 'alumni',  mentee: false, mentor: 'approved' },
  mentorUnavailable:{ email: 'alumni.mentor.unavailable@test.local', password: TEST_PASSWORD, role: 'alumni', mentee: false, mentor: 'approved' },
  dual:             { email: 'alumni.dual@test.local',          password: TEST_PASSWORD, role: 'alumni',  mentee: true, mentor: 'approved' },
  admin:            { email: 'admin@test.local',                password: TEST_PASSWORD, role: 'admin',   mentee: false, mentor: false },
  superAdmin:       { email: 'superadmin@test.local',             password: TEST_PASSWORD, role: 'super_admin', mentee: false, mentor: false },
  employer:         { email: 'employer@test.local',               password: TEST_PASSWORD, role: 'employer',mentee: false, mentor: false },
} as const;

export type AccountKey = keyof typeof ACCOUNTS;

/**
 * Log in as a given test account.
 * Throws a descriptive error if the seed account does not exist.
 */
export async function loginAs(page: Page, accountKey: AccountKey) {
  const account = ACCOUNTS[accountKey];
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  // Wait for React to hydrate and render the login form with retry
  const emailInput = page.locator('[data-testid="login-email-input"], input[type="email"], input[name="email"]').first();
  try {
    await emailInput.waitFor({ state: 'visible', timeout: 15000 });
  } catch {
    // Page might still be loading - wait longer and retry
    await page.waitForTimeout(3000);
    await emailInput.waitFor({ state: 'visible', timeout: 15000 });
  }
  await emailInput.fill(account.email);
  const passwordInput = page.locator('[data-testid="login-password-input"], input[type="password"]').first();
  await passwordInput.fill(account.password);
  await page.locator('button[type="submit"]').first().click();

  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {
    const bodyText = await page.locator('body').textContent().catch(() => '');
    const lowerBody = (bodyText || '').toLowerCase();
    if (lowerBody.includes('invalid login') || lowerBody.includes('incorrect') || lowerBody.includes('sign-in failed')) {
      throw new Error(
        `Seed account ${account.email} does not exist or password is wrong.\n` +
        `Run: node scripts/seed-mentorship-e2e.js (requires SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY)`
      );
    }
    throw new Error(`Login timeout for ${account.email}. URL: ${page.url()}. Body: ${lowerBody.substring(0, 200)}`);
  }
}

/**
 * Check if seed data exists by attempting login with studentMentee.
 * Returns true if login succeeds.
 */


/**
 * Log out current user.
 * The app has no /logout route; we navigate to login then clear auth state.
 */
export async function logout(page: Page) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  // Clear all storage to ensure clean auth state
  await page.evaluate(() => {
    try {
      localStorage.clear();
      sessionStorage.clear();
    } catch {
      // Some pages may restrict storage access
    }
  });
}

/**
 * Navigate to a mentorship tab.
 */
export async function goToMentorshipTab(page: Page, tab: string, sub?: string) {
  let url = `${BASE_URL}/mentorship?tab=${tab}`;
  if (sub) url += `&sub=${sub}`;
  await page.goto(url);
  await page.waitForLoadState('networkidle');
}

/**
 * Assert a toast message appears.
 */
export async function assertToast(page: Page, text: string | RegExp) {
  const toast = page.locator('div').filter({ hasText: text }).first();
  await expect(toast).toBeVisible({ timeout: 8000 });
}

/**
 * Assert a toast does NOT appear (within a short timeout).
 */
export async function assertNoToast(page: Page, text: string | RegExp) {
  const toast = page.locator('div').filter({ hasText: text }).first();
  await expect(toast).not.toBeVisible({ timeout: 3000 });
}

/**
 * Safe click: clicks only if the locator is visible.
 */
export async function safeClick(page: Page, selector: string, label?: string) {
  const loc = page.locator(selector).first();
  if (await loc.isVisible().catch(() => false)) {
    await loc.click();
    return true;
  }
  if (label) console.log(`  [skip] ${label} not visible`);
  return false;
}

/**
 * Wait for network to be idle then grab body text.
 */
export async function getBodyText(page: Page): Promise<string> {
  await page.waitForLoadState('networkidle');
  return (await page.locator('body').textContent()) || '';
}

/**
 * Check if body text contains a string (case-insensitive).
 */
export async function bodyContains(page: Page, text: string): Promise<boolean> {
  const body = await getBodyText(page);
  return body.toLowerCase().includes(text.toLowerCase());
}

/**
 * Fill a textarea by placeholder text.
 */
export async function fillTextarea(page: Page, placeholderPattern: string | RegExp, value: string) {
  const textarea = page.locator('textarea').filter({ hasText: placeholderPattern }).first();
  if (await textarea.isVisible().catch(() => false)) {
    await textarea.fill(value);
    return true;
  }
  // Fallback: by placeholder attribute
  const byPlaceholder = page.locator(`textarea[placeholder*="${placeholderPattern}" i]`).first();
  if (await byPlaceholder.isVisible().catch(() => false)) {
    await byPlaceholder.fill(value);
    return true;
  }
  return false;
}

/**
 * Common mentorship UI selectors / actions.
 */
export const MENTORSHIP_SELECTORS = {
  navMentorship: '[data-testid="nav-mentorship"]',
  findMentorsTab: 'text=Find Mentors',
  myMentorsTab: 'text=My Mentors',
  myMenteesTab: 'text=My Mentees',
  requestsTab: 'text=Requests',
  settingsTab: 'text=Settings',
  sendRequestBtn: 'button:has-text("Request Mentorship"), button:has-text("Send Request")',
  acceptBtn: 'button:has-text("Accept")',
  rejectBtn: 'button:has-text("Decline"), button:has-text("Reject")',
  cancelBtn: 'button:has-text("Cancel")',
  scheduleMeetingBtn: 'button:has-text("Schedule Meeting"), button:has-text("Reschedule")',
  endMentorshipBtn: 'button:has-text("End Mentorship")',
  confirmBtn: 'button:has-text("Confirm")',
  saveBtn: 'button:has-text("Save")',
  chatBtn: 'button:has-text("Chat"), button:has-text("Message")',
  sessionHistoryBtn: 'button:has-text("Session History")',
  giveFeedbackBtn: 'button:has-text("Give Feedback")',
  moreOptionsBtn: 'button[aria-label="More options"]',
} as const;
