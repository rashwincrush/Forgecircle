/**
 * lifecycle-profile.ts — Profile editing lifecycle discovery.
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

async function testProfileEditAlumni(browser: Browser) {
  const account = ACCOUNTS.alumni;
  const lifecycle = 'profile-edit-alumni';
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
    // Step 1: Navigate to profile
    await navigateTo(page, '/profile');
    // Wait for the profile page to render — look for profile-related text
    await page.waitForSelector(
      'text=Profile Settings, text=Edit Profile, text=Loading your profile, text=Profile not found, input[name="first_name"]',
      { timeout: 15000 }
    ).catch(() => {});
    await page.waitForTimeout(2000);
    const profileText = await getVisibleText(page);
    const hasProfilePage = /Profile Settings|Edit Profile|Professional Information|My Profile/i.test(profileText);
    const hasFirstNameInput = await page.locator('input[name="first_name"]').isVisible({ timeout: 3000 }).catch(() => false);
    const isLoading = /Loading your profile/i.test(profileText);
    const notFound = /Profile not found/i.test(profileText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-profile',
      hasProfilePage || hasFirstNameInput ? 'pass' : isLoading ? 'warning' : notFound ? 'warning' : 'fail',
      hasProfilePage || hasFirstNameInput ? 'Profile page loaded' :
      isLoading ? 'Profile still loading after 15s' :
      notFound ? 'Profile not found (no profile row in DB)' :
      `Profile form not loaded. URL: ${page.url()}. Text: ${profileText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasProfilePage || hasFirstNameInput) {
      // If in view mode, click "Edit Profile" to enter edit mode
      if (!hasFirstNameInput) {
        const editBtn = page.locator('button:has-text("Edit Profile"), a:has-text("Edit Profile")').first();
        if (await editBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          await editBtn.click();
          await page.waitForTimeout(2000);
          steps.push(await captureStep(page, account.role, lifecycle, 'click-edit-profile', 'pass', 'Clicked Edit Profile button', consoleErrors.slice(), networkErrors.slice()));
        }
      }
      // Step 2: Edit headline and about
      const headlineInput = page.locator('input[name="headline"], textarea[name="headline"]').first();
      if (await headlineInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        const currentValue = await headlineInput.inputValue().catch(() => '');
        const newValue = `QA Discovery Updated Headline - ${Date.now()}`;
        await headlineInput.fill(newValue);
        steps.push(await captureStep(page, account.role, lifecycle, 'edit-headline', 'pass', `Changed headline from '${currentValue}' to '${newValue}'`, consoleErrors.slice(), networkErrors.slice()));
      }

      const aboutInput = page.locator('textarea[name="about"]').first();
      if (await aboutInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await aboutInput.fill('QA Discovery test about section. Experienced professional passionate about mentoring.');
      }

      const locationInput = page.locator('input[name="location"]').first();
      if (await locationInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await locationInput.fill('Bengaluru, India');
      }

      // Step 3: Save changes
      const toastPromise = waitForToastOrAlert(page, 10000);
      const saveBtn = page.locator('button:has-text("Save Changes"), button:has-text("Save"), button[type="submit"]').first();
      if (await saveBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        await saveBtn.click();
        await page.waitForTimeout(5000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const success = /success|saved|updated/i.test(toast + afterText);
        const blocked = /error|failed|denied|rls|required/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'save-profile',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Profile saved. Toast: ${toast.slice(0, 100)}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      } else {
        steps.push(await captureStep(page, account.role, lifecycle, 'save-profile', 'fail', 'Save button not found', consoleErrors.slice(), networkErrors.slice()));
      }

      // Step 4: Verify changes persisted — reload page
      await navigateTo(page, '/profile');
      await page.waitForTimeout(3000);
      const verifyHeadline = page.locator('input[name="headline"]').first();
      if (await verifyHeadline.isVisible({ timeout: 3000 }).catch(() => false)) {
        const savedValue = await verifyHeadline.inputValue().catch(() => '');
        const persisted = /QA Discovery Updated Headline/i.test(savedValue);
        steps.push(await captureStep(page, account.role, lifecycle, 'verify-persisted',
          persisted ? 'pass' : 'warning',
          persisted ? 'Profile changes persisted after reload' : `Changes not persisted. Value: '${savedValue}'`,
          consoleErrors.slice(), networkErrors.slice()));
      }
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testProfileEditStudent(browser: Browser) {
  const account = ACCOUNTS.student;
  const lifecycle = 'profile-edit-student';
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
    await navigateTo(page, '/profile');
    await page.waitForSelector(
      'text=Profile Settings, text=Edit Profile, text=Loading your profile, text=Profile not found, input[name="first_name"]',
      { timeout: 15000 }
    ).catch(() => {});
    await page.waitForTimeout(2000);
    const profileText = await getVisibleText(page);
    const hasProfilePage = /Profile Settings|Edit Profile|Professional Information|My Profile/i.test(profileText);
    const hasFirstNameInput = await page.locator('input[name="first_name"]').isVisible({ timeout: 3000 }).catch(() => false);
    const isLoading = /Loading your profile/i.test(profileText);
    const notFound = /Profile not found/i.test(profileText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-profile',
      hasProfilePage || hasFirstNameInput ? 'pass' : isLoading ? 'warning' : notFound ? 'warning' : 'fail',
      hasProfilePage || hasFirstNameInput ? 'Profile page loaded' :
      isLoading ? 'Profile still loading after 15s' :
      notFound ? 'Profile not found (no profile row in DB)' :
      `Profile form not loaded. URL: ${page.url()}. Text: ${profileText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    if (hasProfilePage || hasFirstNameInput) {
      // If in view mode, click "Edit Profile" to enter edit mode
      if (!hasFirstNameInput) {
        const editBtn = page.locator('button:has-text("Edit Profile"), a:has-text("Edit Profile")').first();
        if (await editBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          await editBtn.click();
          await page.waitForTimeout(2000);
          steps.push(await captureStep(page, account.role, lifecycle, 'click-edit-profile', 'pass', 'Clicked Edit Profile button', consoleErrors.slice(), networkErrors.slice()));
        }
      }
      const headlineInput = page.locator('input[name="headline"], textarea[name="headline"]').first();
      if (await headlineInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await headlineInput.fill('Student QA Discovery Test Headline');
      }
      const aboutInput = page.locator('textarea[name="about"]').first();
      if (await aboutInput.isVisible({ timeout: 3000 }).catch(() => false)) {
        await aboutInput.fill('QA Discovery test student about section.');
      }

      const toastPromise = waitForToastOrAlert(page, 10000);
      const saveBtn = page.locator('button:has-text("Save Changes"), button:has-text("Save"), button[type="submit"]').first();
      if (await saveBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        await saveBtn.click();
        await page.waitForTimeout(5000);
        const toast = await toastPromise;
        const afterText = await getVisibleText(page);
        const success = /success|saved|updated/i.test(toast + afterText);
        const blocked = /error|failed|denied|rls|required/i.test(toast + afterText);
        steps.push(await captureStep(page, account.role, lifecycle, 'save-profile',
          success ? 'pass' : blocked ? 'warning' : 'fail',
          success ? `Profile saved. Toast: ${toast.slice(0, 100)}` :
          blocked ? `Blocked: ${toast.slice(0, 150)}` :
          `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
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
  await testProfileEditAlumni(browser);
  await testProfileEditStudent(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
