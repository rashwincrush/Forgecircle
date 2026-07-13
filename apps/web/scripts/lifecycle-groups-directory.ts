/**
 * lifecycle-groups-directory.ts — Group creation + directory lifecycle discovery.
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

async function testGroupCreationAlumni(browser: Browser) {
  const account = ACCOUNTS.alumni;
  const lifecycle = 'group-creation-alumni';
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
    // Step 1: Navigate to create group page (route is /groups/new, not /groups/create)
    await navigateTo(page, '/groups/new');
    await page.waitForTimeout(3000);
    // The form may not have data-testid — check for any form inputs
    const hasForm = await page.locator('[data-testid="create-group-form"]').isVisible({ timeout: 5000 }).catch(() => false)
      || await page.locator('input[name="name"], input[placeholder*="group name"], input[placeholder*="Group Name"]').first().isVisible({ timeout: 3000 }).catch(() => false);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-create-group',
      hasForm ? 'pass' : 'fail',
      hasForm ? 'Create group form loaded' : `Form not loaded. URL: ${page.url()}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasForm) {
      // Step 2: Fill group form
      const groupName = 'QA Discovery Test Group - ' + Date.now();
      await page.locator('[data-testid="group-name-input"]').fill(groupName);
      await page.locator('[data-testid="group-description-input"]').fill('Test group for QA discovery testing.');
      // Try to add tags
      const tagInput = page.locator('[data-testid="group-tags-input"]').first();
      if (await tagInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await tagInput.fill('QA');
        await page.keyboard.press('Enter');
        await page.waitForTimeout(500);
      }
      steps.push(await captureStep(page, account.role, lifecycle, 'fill-group-form', 'pass', `Filled name='${groupName}', description, tags`, consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Submit
      const toastPromise = waitForToastOrAlert(page, 10000);
      const submitBtn = page.locator('[data-testid="create-group-submit-button"]');
      if (await submitBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
        await submitBtn.scrollIntoViewIfNeeded().catch(() => {});
        await submitBtn.click({ timeout: 10000 }).catch(() => {});
        await page.waitForTimeout(8000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const afterUrl = page.url();
        const success = /success|created|posted/i.test(toast + afterText);
        const blocked = /error|failed|denied|rls|required/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'submit-group',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Group created. Toast: ${toast.slice(0, 100)}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. URL: ${afterUrl}. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'submit-group', 'fail', 'Submit button not found', consoleErrors.slice(), networkErrors.slice()));
      }

      // Step 4: Verify group in groups list
      await navigateTo(page, '/groups');
      await page.waitForTimeout(3000);
      const groupsText = await getVisibleText(page);
      const groupVisible = /QA Discovery Test Group/i.test(groupsText);
      steps.push(await captureStep(page, account.role, lifecycle, 'verify-in-list',
        groupVisible ? 'pass' : 'warning',
        groupVisible ? 'Created group visible in groups list' : `Group not visible. Text: ${groupsText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testDirectorySearchStudent(browser: Browser) {
  const account = ACCOUNTS.student;
  const lifecycle = 'directory-search-student';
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
    // Step 1: Navigate to alumni directory
    // The /directory route uses DirectoryPage (not AlumniDirectory)
    // DirectoryPage uses data-testid="directory-search-input" for its search input
    await navigateTo(page, '/directory');
    // Wait for the search input to appear
    await page.waitForSelector('[data-testid="directory-search-input"], [data-testid="alumni-directory-search"]', { timeout: 15000 }).catch(() => {});
    await page.waitForTimeout(3000);
    const hasDirectory = await page.locator('[data-testid="directory-search-input"], [data-testid="alumni-directory-search"]').isVisible({ timeout: 3000 }).catch(() => false);
    const dirText = await getVisibleText(page);
    const isLoading = /Loading Alumni/i.test(dirText);
    const hasError = /Error.*fetch|Failed to fetch/i.test(dirText);
    const isFeatureUnavailable = /Feature.*Unavailable|not.*enabled|unavailable/i.test(dirText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-directory',
      hasDirectory ? 'pass' : isLoading ? 'warning' : hasError ? 'warning' : isFeatureUnavailable ? 'warning' : 'fail',
      hasDirectory ? 'Alumni directory loaded with search' :
      isLoading ? 'Directory still loading' :
      hasError ? `Directory error: ${dirText.slice(0, 200)}` :
      isFeatureUnavailable ? `Feature unavailable (flag may be disabled). Text: ${dirText.slice(0, 200)}` :
      `Directory may not have loaded. URL: ${page.url()}. Text: ${dirText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasDirectory) {
      // Step 2: Search for "Alumni"
      const searchInput = page.locator('[data-testid="directory-search-input"], [data-testid="alumni-directory-search"]').first();
      await searchInput.fill('Alumni');
      await page.waitForTimeout(3000);
      const searchResults = await getVisibleText(page);
      const hasResults = /Alumni|View Profile/i.test(searchResults);
      steps.push(await captureStep(page, account.role, lifecycle, 'search-alumni',
        hasResults ? 'pass' : 'warning',
        hasResults ? 'Search returned results' : `No results for 'Alumni'. Text: ${searchResults.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Click first alumni card
      const alumniCard = page.locator('[data-testid="alumni-card"]').first();
      const viewProfileLink = page.locator('a:has-text("View Profile")').first();
      const clickable = (await alumniCard.isVisible({ timeout: 3000 }).catch(() => false)) ? alumniCard : viewProfileLink;
      if (await clickable.isVisible({ timeout: 3000 }).catch(() => false)) {
        await clickable.click();
        await page.waitForTimeout(3000);
        const profileText = await getVisibleText(page);
        const hasProfile = /Alumni|Headline|About|Experience|Connect|Message/i.test(profileText);
        steps.push(await captureStep(page, account.role, lifecycle, 'view-alumni-profile',
          hasProfile ? 'pass' : 'warning',
          hasProfile ? 'Alumni profile page loaded' : `Profile not displayed. URL: ${page.url()}. Text: ${profileText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));

        // Step 4: Look for Connect/Message button
        const connectBtn = page.locator('button:has-text("Connect"), button:has-text("Message"), a:has-text("Connect"), a:has-text("Message")').first();
        if (await connectBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          const toastPromise = waitForToastOrAlert(page, 8000);
          await connectBtn.click();
          await page.waitForTimeout(5000);
          const toast = await toastPromise;
          const afterText = await getVisibleText(page);
          const success = /sent|success|request/i.test(toast + afterText);
          const blocked = /error|failed|already|denied|rls/i.test(toast + afterText);
          steps.push(await captureStep(page, account.role, lifecycle, 'connect-message',
            success ? 'pass' : blocked ? 'warning' : 'fail',
            success ? `Connect/Message action successful. Toast: ${toast.slice(0, 100)}` :
            blocked ? `Blocked: ${toast.slice(0, 150)}` :
            `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
            consoleErrors.slice(), networkErrors.slice()));
        } else {
          steps.push(await captureStep(page, account.role, lifecycle, 'find-connect-button', 'warning', 'No Connect/Message button found', consoleErrors.slice(), networkErrors.slice()));
        }
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'find-alumni-card', 'warning', 'No alumni card found', consoleErrors.slice(), networkErrors.slice()));
      }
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
  await testGroupCreationAlumni(browser);
  await testDirectorySearchStudent(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
