/**
 * Shared helpers for Messaging E2E tests
 */

import { Page, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from '../_canonical-accounts';

export const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
export const TEST_PASSWORD = CANONICAL_PASSWORD;

export const ACCOUNTS = {
  alumniOne:     { email: CANONICAL_ACCOUNTS.alumni.email,     password: TEST_PASSWORD },
  alumniTwo:     { email: CANONICAL_ACCOUNTS.alumniTwo.email,  password: TEST_PASSWORD },
  student:       { email: CANONICAL_ACCOUNTS.student.email,    password: TEST_PASSWORD },
  employer:      { email: CANONICAL_ACCOUNTS.employer.email,   password: TEST_PASSWORD },
  admin:         { email: CANONICAL_ACCOUNTS.alumniAdmin.email, password: TEST_PASSWORD },
  alumniPending: { email: CANONICAL_ACCOUNTS.alumniPending.email, password: TEST_PASSWORD },
  alumniRejected:{ email: CANONICAL_ACCOUNTS.alumniRejected.email, password: TEST_PASSWORD },
} as const;

export type MessagingAccountKey = keyof typeof ACCOUNTS;

export async function loginAs(page: Page, accountKey: MessagingAccountKey) {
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
    throw new Error(`Login timeout for ${account.email}. URL: ${page.url()}. Body: ${(bodyText || '').substring(0, 200)}`);
  }
}

export async function logout(page: Page) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => {
    try { localStorage.clear(); sessionStorage.clear(); } catch {}
  });
}

export async function goToMessages(page: Page, query?: string) {
  let url = `${BASE_URL}/messages`;
  if (query) url += `?${query}`;
  await page.goto(url);
  await page.waitForLoadState('networkidle');
}

export async function assertToast(page: Page, text: string | RegExp) {
  const toast = page.locator('[role="status"], [role="alert"]').filter({ hasText: text }).first();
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

export async function serverIsReachable(page: Page): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

export const MESSAGING_SELECTORS = {
  messageInput: 'textarea[placeholder*="message" i], textarea[placeholder*="type" i], input[type="text"]',
  sendButton: 'button[aria-label*="send" i], button:has-text("Send"), svg[class*="paper-airplane"]',
  conversationList: '[data-testid="conversation-list"], [class*="conversation"]',
  chatWindow: '[data-testid="chat-window"], [class*="chat-window"]',
  connectionBanner: '[class*="connection-banner" i], text=must be connected, text=You must be connected',
  attachmentButton: 'button[aria-label*="attach" i], button:has-text("Attach"), svg[class*="paper-clip"]',
  newConversationBtn: 'button:has-text("New"), button:has-text("Start")',
} as const;
