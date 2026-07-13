/**
 * Shared helpers for Help & Feedback OS Playwright E2E tests
 *
 * Stage 1 canonical accounts + @forgecircle.in for Resend log inspection.
 */

import { Page, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS, testEmail } from '../_canonical-accounts';

export const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
export const TEST_PASSWORD = process.env.HELP_FEEDBACK_TEST_PASSWORD || CANONICAL_PASSWORD;

export const ACCOUNTS = {
  approvedStudent:  { email: CANONICAL_ACCOUNTS.student.email,     password: TEST_PASSWORD, role: 'student',     approval: 'approved' },
  approvedAlumni:   { email: CANONICAL_ACCOUNTS.alumni.email,      password: TEST_PASSWORD, role: 'alumni',      approval: 'approved' },
  approvedEmployer: { email: CANONICAL_ACCOUNTS.employer.email,    password: TEST_PASSWORD, role: 'employer',    approval: 'approved' },
  admin:            { email: CANONICAL_ACCOUNTS.alumniAdmin.email, password: TEST_PASSWORD, role: 'admin',       approval: 'approved' },
  superAdmin:       { email: CANONICAL_ACCOUNTS.superAdmin.email,  password: TEST_PASSWORD, role: 'super_admin', approval: 'approved' },
  pendingAlumni:    { email: testEmail('alumni.pending'),          password: TEST_PASSWORD, role: 'alumni',      approval: 'pending' },
  rejectedAlumni:   { email: testEmail('alumni.rejected'),         password: TEST_PASSWORD, role: 'alumni',      approval: 'rejected' },
} as const;

export type AccountKey = keyof typeof ACCOUNTS;

export async function loginAs(page: Page, accountKey: AccountKey) {
  const account = ACCOUNTS[accountKey];
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');

  const emailInput = page.locator('[data-testid="login-email-input"], input[type="email"]').first();
  try {
    await emailInput.waitFor({ state: 'visible', timeout: 15000 });
  } catch {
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
        `Run: npx ts-node tests/seed/bootstrapE2EAuthUsers.ts (requires SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY)`
      );
    }
    throw new Error(`Login timeout for ${account.email}. URL: ${page.url()}. Body: ${lowerBody.substring(0, 200)}`);
  }
}

export async function logout(page: Page) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => {
    try {
      localStorage.clear();
      sessionStorage.clear();
    } catch {}
  });
}

export async function assertToast(page: Page, text: string | RegExp) {
  const toast = page.locator('div').filter({ hasText: text }).first();
  await expect(toast).toBeVisible({ timeout: 8000 });
}

export async function getBodyText(page: Page): Promise<string> {
  await page.waitForLoadState('networkidle');
  return (await page.locator('body').textContent()) || '';
}

export async function bodyContains(page: Page, text: string): Promise<boolean> {
  const body = await getBodyText(page);
  return body.toLowerCase().includes(text.toLowerCase());
}

export async function safeClick(page: Page, selector: string, label?: string) {
  const loc = page.locator(selector).first();
  if (await loc.isVisible().catch(() => false)) {
    await loc.click();
    return true;
  }
  if (label) console.log(`  [skip] ${label} not visible`);
  return false;
}

// Open the SupportWidget launcher
export async function openSupportWidget(page: Page) {
  const launcher = page.locator('button[aria-label="Open Help and Feedback"]').first();
  if (await launcher.isVisible({ timeout: 3000 }).catch(() => false)) {
    await launcher.click();
    await page.waitForTimeout(500);
    return true;
  }
  return false;
}

export const SUPPORT_SELECTORS = {
  // SupportWidget launcher (new floating button when flag is ON)
  supportLauncher: 'button[aria-label="Open Help and Feedback"], button[aria-label="Close Help and Feedback"]',
  // Legacy FeedbackWidget (when flag is OFF)
  legacyFeedbackWidget: '[data-testid="feedback-widget"], .feedback-widget',
  // Support panel tabs
  helpTab: 'button:has-text("Help")',
  actionsTab: 'button:has-text("Actions")',
  reportTab: 'button:has-text("Report")',
  ticketsTab: 'button:has-text("Tickets")',
  // Bugs & Issues nav link (super_admin only)
  supportQueueNav: 'text=Bugs & Issues',
  // Admin bugs tracker page
  adminQueueHeading: 'text=Bugs & Issues Tracker',
  refreshButton: 'text=Refresh',
} as const;
