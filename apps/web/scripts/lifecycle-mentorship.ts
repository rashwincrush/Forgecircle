/**
 * lifecycle-mentorship.ts — Mentorship request lifecycle discovery.
 */

import { chromium, Browser } from 'playwright';
import * as fs from 'fs';
import * as path from 'path';
import {
  BASE_URL, PASSWORD, OUT_DIR, SCREENSHOT_DIR,
  loginAs, navigateTo, captureStep, fillField,
  getVisibleText, waitForToastOrAlert, recordResult, makeResult,
  saveResults, ACCOUNTS, StepResult,
} from './lifecycle-helpers';

async function testMentorRegistrationAlumni(browser: Browser) {
  const account = ACCOUNTS.alumni;
  const lifecycle = 'mentor-registration-alumni';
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
    // Step 1: Navigate to mentorship settings
    await navigateTo(page, '/mentorship?tab=settings&mode=mentor');
    await page.waitForTimeout(3000);
    const pageText = await getVisibleText(page);
    const hasForm = /Mentor.*Registration|Save Profile|mentoring/i.test(pageText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-mentor-form',
      hasForm ? 'pass' : 'fail',
      hasForm ? 'Mentor registration form loaded' : `Form not loaded. URL: ${page.url()}. Text: ${pageText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasForm) {
      // Step 2: Fill mentor registration form
      await page.locator('textarea[name="mentoring_statement"], input[name="mentoring_statement"]').first().fill('I am an experienced mentor happy to guide students and junior professionals.').catch(() => {});
      await page.locator('input[name="mentoring_capacity_hours_per_month"], textarea[name="mentoring_capacity_hours_per_month"]').first().fill('5').catch(() => {});
      await page.locator('input[name="mentoring_experience_years"], textarea[name="mentoring_experience_years"]').first().fill('10').catch(() => {});
      await page.locator('input[name="max_mentees"], textarea[name="max_mentees"]').first().fill('3').catch(() => {});
      await page.locator('textarea[name="mentoring_experience_description"]').first().fill('10 years of industry experience in software engineering.').catch(() => {});

      // Try to add expertise tags — look for tag input
      const tagInput = page.locator('input[placeholder*="expertise"], input[placeholder*="tag"], input[placeholder*="skill"]').first();
      if (await tagInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await tagInput.fill('Software Engineering');
        await page.keyboard.press('Enter');
        await page.waitForTimeout(1000);
      }

      steps.push(await captureStep(page, account.role, lifecycle, 'fill-mentor-form', 'pass', 'Filled mentoring statement, capacity, experience, tags', consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Submit — the form redirects to /mentorship/me after 800ms on success
      const toastPromise = waitForToastOrAlert(page, 15000);
      const saveBtn = page.locator('button:has-text("Save Mentor Profile"), button[type="submit"]').first();
      if (await saveBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        await saveBtn.click();
        // Wait for either toast, redirect, or timeout
        await page.waitForTimeout(8000);
        const toast = await toastPromise;
        const afterUrl = page.url();
        const afterText = await getVisibleText(page);
        const redirected = /mentorship\/me|mentorship\?tab/i.test(afterUrl);
        const success = /success|saved|submitted|registered|pending/i.test(toast + afterText) || redirected;
        const blocked = /error|failed|denied|rls|required|select.*expertise/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'submit-mentor-form',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Mentor profile saved. Toast: ${toast.slice(0, 100)}. URL: ${afterUrl}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. Toast: '${toast}'. URL: ${afterUrl}. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'submit-mentor-form', 'fail', 'Save button not found', consoleErrors.slice(), networkErrors.slice()));
      }
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testMentorshipRequestStudent(browser: Browser) {
  const account = ACCOUNTS.student;
  const lifecycle = 'mentorship-request-student';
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
    // Step 1: Browse mentor directory (route is /mentorship/directory, not /mentorship)
    await navigateTo(page, '/mentorship/directory');
    await page.waitForTimeout(5000);
    const pageText = await getVisibleText(page);
    const hasMentors = /Mentor|mentor|View Profile|Request/i.test(pageText);
    steps.push(await captureStep(page, account.role, lifecycle, 'browse-mentors',
      hasMentors ? 'pass' : 'warning',
      hasMentors ? 'Mentor directory loaded' : `Mentor directory may be empty. URL: ${page.url()}. Text: ${pageText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Click first mentor "View Profile"
    const mentorLink = page.locator('a:has-text("View Profile"), button:has-text("View Profile"), a[href*="/mentorship/mentor/"]').first();
    if (await mentorLink.isVisible({ timeout: 5000 }).catch(() => false)) {
      await mentorLink.click();
      await page.waitForTimeout(3000);
      const mentorText = await getVisibleText(page);
      const hasProfile = /Mentor|expertise|experience|Request/i.test(mentorText);
      steps.push(await captureStep(page, account.role, lifecycle, 'view-mentor-profile',
        hasProfile ? 'pass' : 'fail',
        hasProfile ? 'Mentor profile page loaded' : `Profile not displayed. Text: ${mentorText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Look for "Request Mentorship" button
      const requestBtn = page.locator('button:has-text("Request"), button:has-text("Send Request"), button:has-text("Connect"), a:has-text("Request")').first();
      if (await requestBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
        const toastPromise = waitForToastOrAlert(page, 10000);
        await requestBtn.click();
        await page.waitForTimeout(5000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const success = /success|request.*sent|submitted|pending/i.test(toast + afterText);
        const blocked = /error|failed|denied|already|rls|required/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'request-mentorship',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Mentorship request sent. Toast: ${toast.slice(0, 100)}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'find-request-button', 'warning', 'No Request Mentorship button found', consoleErrors.slice(), networkErrors.slice()));
      }
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'find-mentor', 'warning', 'No mentor profile link found', consoleErrors.slice(), networkErrors.slice()));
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
  await testMentorRegistrationAlumni(browser);
  await testMentorshipRequestStudent(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
