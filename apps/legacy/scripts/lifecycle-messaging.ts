/**
 * lifecycle-messaging.ts — Messaging lifecycle discovery across roles.
 */

import { chromium, Browser } from 'playwright';
import * as fs from 'fs';
import * as path from 'path';
import {
  BASE_URL, PASSWORD, OUT_DIR, SCREENSHOT_DIR,
  loginAs, navigateTo, captureStep,
  getVisibleText, waitForToastOrAlert, recordResult, makeResult,
  saveResults, ACCOUNTS, StepResult,
} from './lifecycle-helpers';

async function testMessagingStudentToAlumni(browser: Browser) {
  const lifecycle = 'messaging-student-to-alumni';
  console.log(`\n[${lifecycle}] Starting...`);
  const steps: StepResult[] = [];

  // Step 1: Student logs in and navigates to messages
  const studentAccount = ACCOUNTS.student;
  const session = await loginAs(browser, studentAccount.email, studentAccount.role);
  if (!session) { recordResult(makeResult(lifecycle, studentAccount.role, studentAccount.email, [{ step: 'login', status: 'fail', detail: 'Login failed', consoleErrors: [], networkErrors: [] }])); return; }
  const { page, context } = session;
  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];
  page.on('console', (msg) => { if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500)); });
  page.on('response', (r) => { if (r.status() >= 400) networkErrors.push(`${r.status()} ${r.url()}`.slice(0, 300)); });

  try {
    // Navigate to messages
    await navigateTo(page, '/messages');
    await page.waitForTimeout(3000);
    const msgText = await getVisibleText(page);
    const hasMessaging = /Message|conversation|chat|send/i.test(msgText);
    steps.push(await captureStep(page, studentAccount.role, lifecycle, 'navigate-messages',
      hasMessaging ? 'pass' : 'fail',
      hasMessaging ? 'Messaging page loaded' : `Messaging page not loaded. Text: ${msgText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Look for "New Message" or compose button
    const newMsgBtn = page.locator('[data-testid="new-message-button"], button:has-text("New Message"), button:has-text("Compose"), button:has-text("New Chat"), button:has-text("Start")').first();
    if (await newMsgBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
      await newMsgBtn.click();
      await page.waitForTimeout(2000);
      steps.push(await captureStep(page, studentAccount.role, lifecycle, 'open-compose', 'pass', 'Compose dialog opened', consoleErrors.slice(), networkErrors.slice()));

      // Try to find recipient input and type a message
      const recipientInput = page.locator('input[placeholder*="recipient"], input[placeholder*="To"], input[placeholder*="search"], [data-testid*="recipient"]').first();
      if (await recipientInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await recipientInput.fill('Alumni');
        await page.waitForTimeout(2000);
        // Click first suggestion if available
        const suggestion = page.locator('[class*="suggestion"], [class*="dropdown"] > *, [role="option"]').first();
        if (await suggestion.isVisible({ timeout: 2000 }).catch(() => false)) {
          await suggestion.click();
          await page.waitForTimeout(1000);
        }
      }

      // Type message
      const msgInput = page.locator('textarea, input[placeholder*="message"], input[placeholder*="Type"]').first();
      if (await msgInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await msgInput.fill('QA Discovery test message - ' + Date.now());
      }

      // Send
      const sendBtn = page.locator('button:has-text("Send"), button[type="submit"]').first();
      if (await sendBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        const toastPromise = waitForToastOrAlert(page, 8000);
        await sendBtn.click();
        await page.waitForTimeout(5000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const success = /sent|success|delivered/i.test(toast + afterText);
        const blocked = /error|failed|denied|rls|connection.*required/i.test(toast + afterText);
        steps.push(await captureStep(page, studentAccount.role, lifecycle, 'send-message',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Message sent. Toast: ${toast.slice(0, 100)}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, studentAccount.role, lifecycle, 'send-message', 'warning', 'No Send button found', consoleErrors.slice(), networkErrors.slice()));
      }
    } else {
      // Maybe there's a direct conversation list
      const convList = page.locator('[class*="conversation"], [class*="chat-item"], [data-testid*="conversation"]').first();
      if (await convList.isVisible({ timeout: 3000 }).catch(() => false)) {
        steps.push(await captureStep(page, studentAccount.role, lifecycle, 'conversation-list', 'pass', 'Conversation list found (no compose button)', consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, studentAccount.role, lifecycle, 'find-compose', 'warning', 'No compose/new message button found', consoleErrors.slice(), networkErrors.slice()));
      }
    }
  } catch (err: any) {
    steps.push(await captureStep(page, studentAccount.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, studentAccount.role, studentAccount.email, steps));
}

async function main() {
  fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });
  const browser = await chromium.launch({ headless: true });
  await testMessagingStudentToAlumni(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
