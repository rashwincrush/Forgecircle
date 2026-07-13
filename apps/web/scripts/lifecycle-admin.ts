/**
 * lifecycle-admin.ts — Admin approval workflows lifecycle discovery.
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

async function testAdminUserApprovals(browser: Browser) {
  const account = ACCOUNTS.super_admin;
  const lifecycle = 'admin-user-approvals';
  console.log(`\n[${lifecycle}] Starting as ${account.label}...`);
  const steps: StepResult[] = [];
  const session = await loginAs(browser, account.email, account.role);
  if (!session) { recordResult(makeResult(lifecycle, account.role, account.email, [{ step: 'login', status: 'fail', detail: 'Login failed', consoleErrors: [], networkErrors: [] }])); return; }
  const { page, context } = session;
  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];
  page.on('console', (msg) => { if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500)); });
  page.on('response', (r) => { if (r.status() >= 400) networkErrors.push(`${r.status()} ${r.url()}`.slice(0, 300)); });

  try {
    // Step 1: Navigate to admin user approval dashboard
    await navigateTo(page, '/admin/users');
    await page.waitForTimeout(5000);
    const adminText = await getVisibleText(page);
    const hasAdmin = /Approve|Reject|User|Pending/i.test(adminText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-admin-users',
      hasAdmin ? 'pass' : 'fail',
      hasAdmin ? 'Admin user management loaded' : `Admin page not loaded. URL: ${page.url()}. Text: ${adminText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Look for pending users table or empty state
    const pendingTable = page.locator('[data-testid="pending-users-table"]').first();
    const emptyState = page.locator('[data-testid="empty-pending-users"]').first();
    const tableVisible = await pendingTable.isVisible({ timeout: 5000 }).catch(() => false);
    const emptyVisible = await emptyState.isVisible({ timeout: 3000 }).catch(() => false);

    if (tableVisible) {
      steps.push(await captureStep(page, account.role, lifecycle, 'pending-table', 'pass', 'Pending users table found', consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Click first "View" button
      const viewBtn = page.locator('[data-testid*="view-user-button"]').first();
      if (await viewBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        await viewBtn.click();
        await page.waitForTimeout(2000);
        steps.push(await captureStep(page, account.role, lifecycle, 'view-user', 'pass', 'User detail view opened', consoleErrors.slice(), networkErrors.slice()));

        // Step 4: Look for Approve/Reject buttons
        const approveBtn = page.locator('[data-testid*="approve-user-button"], button:has-text("Approve")').first();
        if (await approveBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          steps.push(await captureStep(page, account.role, lifecycle, 'approval-buttons', 'pass', 'Approve and Reject buttons found (not clicking to preserve data)', consoleErrors.slice(), networkErrors.slice()));
        } else {
          steps.push(await captureStep(page, account.role, lifecycle, 'approval-buttons', 'warning', 'No Approve button found', consoleErrors.slice(), networkErrors.slice()));
        }
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'view-user', 'warning', 'No View button found (may be no pending users)', consoleErrors.slice(), networkErrors.slice()));
      }
    } else if (emptyVisible) {
      steps.push(await captureStep(page, account.role, lifecycle, 'empty-state', 'pass', 'No pending users — empty state displayed correctly', consoleErrors.slice(), networkErrors.slice()));
    } else {
      // Try general user management
      const userTable = page.locator('table, [class*="table"], [class*="user-list"]').first();
      if (await userTable.isVisible({ timeout: 3000 }).catch(() => false)) {
        steps.push(await captureStep(page, account.role, lifecycle, 'user-table', 'pass', 'User management table found (not pending-specific)', consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'pending-table', 'warning', 'No pending users table or empty state found', consoleErrors.slice(), networkErrors.slice()));
      }
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testAdminMentorApprovals(browser: Browser) {
  const account = ACCOUNTS.super_admin;
  const lifecycle = 'admin-mentor-approvals';
  console.log(`\n[${lifecycle}] Starting as ${account.label}...`);
  const steps: StepResult[] = [];
  const session = await loginAs(browser, account.email, account.role);
  if (!session) { recordResult(makeResult(lifecycle, account.role, account.email, [{ step: 'login', status: 'fail', detail: 'Login failed', consoleErrors: [], networkErrors: [] }])); return; }
  const { page, context } = session;
  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];
  page.on('console', (msg) => { if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500)); });
  page.on('response', (r) => { if (r.status() >= 400) networkErrors.push(`${r.status()} ${r.url()}`.slice(0, 300)); });

  try {
    // Step 1: Navigate to mentor approvals
    await navigateTo(page, '/admin/mentors');
    await page.waitForTimeout(5000);
    const mentorText = await getVisibleText(page);
    const hasApprovals = /Approve|Reject|Mentor|pending/i.test(mentorText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-mentor-approvals',
      hasApprovals ? 'pass' : 'warning',
      hasApprovals ? 'Mentor approval dashboard loaded' : `Page not loaded. URL: ${page.url()}. Text: ${mentorText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasApprovals) {
      // Step 2: Look for Approve/Reject/Bulk buttons
      const approveBtn = page.locator('button:has-text("Approve")').first();
      const bulkApproveBtn = page.locator('button:has-text("Bulk Approve")').first();
      const hasButtons = (await approveBtn.isVisible({ timeout: 3000 }).catch(() => false)) || (await bulkApproveBtn.isVisible({ timeout: 3000 }).catch(() => false));
      steps.push(await captureStep(page, account.role, lifecycle, 'approval-buttons',
        hasButtons ? 'pass' : 'warning',
        hasButtons ? 'Approval buttons found (not clicking to preserve data)' : 'No approval buttons found (may be no pending mentors)',
        consoleErrors.slice(), networkErrors.slice()));
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testAdminJobApprovals(browser: Browser) {
  const account = ACCOUNTS.admin;
  const lifecycle = 'admin-job-approvals';
  console.log(`\n[${lifecycle}] Starting as ${account.label}...`);
  const steps: StepResult[] = [];
  const session = await loginAs(browser, account.email, account.role);
  if (!session) { recordResult(makeResult(lifecycle, account.role, account.email, [{ step: 'login', status: 'fail', detail: 'Login failed', consoleErrors: [], networkErrors: [] }])); return; }
  const { page, context } = session;
  const consoleErrors: string[] = [];
  const networkErrors: string[] = [];
  page.on('console', (msg) => { if (msg.type() === 'error') consoleErrors.push(`[${msg.type()}] ${msg.text()}`.slice(0, 500)); });
  page.on('response', (r) => { if (r.status() >= 400) networkErrors.push(`${r.status()} ${r.url()}`.slice(0, 300)); });

  try {
    // Step 1: Navigate to admin job approvals / content approval
    await navigateTo(page, '/admin/jobs');
    await page.waitForTimeout(5000);
    const jobText = await getVisibleText(page);
    const hasJobs = /Approve|Reject|Job|pending|review/i.test(jobText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-admin-jobs',
      hasJobs ? 'pass' : 'warning',
      hasJobs ? 'Admin job approval page loaded' : `Page not loaded. URL: ${page.url()}. Text: ${jobText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Also try /admin/content-approval
    if (!hasJobs) {
      await navigateTo(page, '/admin/content-approval');
      await page.waitForTimeout(3000);
      const contentText = await getVisibleText(page);
      const hasContent = /Approve|Reject|pending|review/i.test(contentText);
      steps.push(await captureStep(page, account.role, lifecycle, 'navigate-content-approval',
        hasContent ? 'pass' : 'warning',
        hasContent ? 'Content approval page loaded' : `Content approval not loaded. Text: ${contentText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function main() {
  fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });
  const browser = await chromium.launch({ headless: true });
  await testAdminUserApprovals(browser);
  await testAdminMentorApprovals(browser);
  await testAdminJobApprovals(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
