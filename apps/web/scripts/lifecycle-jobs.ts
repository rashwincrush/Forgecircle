/**
 * lifecycle-jobs.ts — Job posting + application lifecycle discovery.
 * Real UI clicks, real API calls, no mocks.
 */

import { chromium } from 'playwright';
import * as path from 'path';
import {
  BASE_URL, PASSWORD, OUT_DIR, SCREENSHOT_DIR,
  loginAs, navigateTo, captureStep, clickIfVisible, fillField,
  getVisibleText, waitForToastOrAlert, recordResult, makeResult,
  saveResults, ACCOUNTS, StepResult,
} from './lifecycle-helpers';

import * as fs from 'fs';

async function testJobPostingEmployer(browser: import('playwright').Browser) {
  const account = ACCOUNTS.employer;
  const lifecycle = 'job-posting-employer';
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
    // Step 1: Navigate to post job page
    await navigateTo(page, '/jobs/post');
    const hasSelection = await getVisibleText(page);
    const hasQuickLink = /Quick Link Post/i.test(hasSelection);
    const hasFullForm = /Full Job Form/i.test(hasSelection);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-post-job',
      hasQuickLink || hasFullForm ? 'pass' : 'fail',
      hasQuickLink ? 'Selection screen with Quick Link + Full Form options' : 'Selection screen not displayed',
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Click "Full Job Form"
    if (hasFullForm) {
      await page.locator('text=Full Job Form').first().click();
      await page.waitForTimeout(2000);
      const stepText = await getVisibleText(page);
      const hasTitleField = /Job Title/i.test(stepText);
      steps.push(await captureStep(page, account.role, lifecycle, 'select-full-form',
        hasTitleField ? 'pass' : 'fail',
        hasTitleField ? 'Full form loaded with Job Title field' : 'Full form did not render',
        consoleErrors.slice(), networkErrors.slice()));
    }

    // Step 3: Fill step 1 (Core Info)
    await fillField(page, 'input[name="title"]', 'QA Discovery Test Job - ' + Date.now());
    await fillField(page, 'input[name="company_name"]', 'Discovery Test Corp');
    await fillField(page, 'input[name="location"]', 'Bengaluru, India');
    // job_type is a select
    const jobTypeSelect = page.locator('select[name="job_type"], [data-testid] select').first();
    if (await jobTypeSelect.isVisible({ timeout: 3000 }).catch(() => false)) {
      await jobTypeSelect.selectOption({ label: /Full-time/i }).catch(() => {});
    }
    steps.push(await captureStep(page, account.role, lifecycle, 'fill-core-info',
      'pass', 'Filled title, company, location', consoleErrors.slice(), networkErrors.slice()));

    // Step 4: Click "Next Step"
    const nextBtn = page.locator('button:has-text("Next Step")').first();
    if (await nextBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
      await nextBtn.click();
      await page.waitForTimeout(2000);
      const step2Text = await getVisibleText(page);
      const hasDescription = /Job Description|Responsibilities/i.test(step2Text);
      steps.push(await captureStep(page, account.role, lifecycle, 'step2-job-content',
        hasDescription ? 'pass' : 'fail',
        hasDescription ? 'Step 2 loaded with description field' : 'Step 2 did not load',
        consoleErrors.slice(), networkErrors.slice()));
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'step2-job-content', 'fail', 'Next Step button not found', consoleErrors.slice(), networkErrors.slice()));
    }

    // Step 5: Fill description
    await fillField(page, 'textarea[name="description"], input[name="description"]', 'Test job description for discovery testing. This is a QA test job.');
    await fillField(page, 'textarea[name="requirements"], input[name="requirements"]', 'Test requirements: 1. Playwright 2. React testing 3. Discovery mode');

    // Step 6: Click "Next Step" again
    const nextBtn2 = page.locator('button:has-text("Next Step")').first();
    if (await nextBtn2.isVisible({ timeout: 3000 }).catch(() => false)) {
      await nextBtn2.click();
      await page.waitForTimeout(2000);
      const step3Text = await getVisibleText(page);
      const hasContact = /Hiring|Contact/i.test(step3Text);
      steps.push(await captureStep(page, account.role, lifecycle, 'step3-details-contact',
        hasContact ? 'pass' : 'fail',
        hasContact ? 'Step 3 loaded with contact fields' : 'Step 3 did not load',
        consoleErrors.slice(), networkErrors.slice()));
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'step3-details-contact', 'fail', 'Next Step button not found on step 2', consoleErrors.slice(), networkErrors.slice()));
    }

    // Step 7: Fill contact info
    await fillField(page, 'input[name="contact_name"]', 'QA Test Manager');
    await fillField(page, 'input[name="contact_email"]', 'qa@test.com');
    await fillField(page, 'input[name="contact_phone"]', '5551234567');

    // Step 8: Click "Publish Job"
    const publishBtn = page.locator('button[name="publish"], button:has-text("Publish Job")').first();
    if (await publishBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
      await publishBtn.click();
      await page.waitForTimeout(5000);
      const toast = await waitForToastOrAlert(page, 5000);
      const afterText = await getVisibleText(page);
      const success = /success|posted|created|published/i.test(toast + afterText);
      const blocked = /not.*approved|pending|rls|policy|denied|forbidden/i.test(toast + afterText);
      steps.push(await captureStep(page, account.role, lifecycle, 'publish-job',
        success ? 'pass' : blocked ? 'warning' : 'fail',
        success ? `Job published successfully. Toast: ${toast.slice(0, 100)}` :
        blocked ? `Job blocked (likely pending approval): ${toast.slice(0, 150)}` :
        `Publish result unclear. Toast: ${toast.slice(0, 150)}`,
        consoleErrors.slice(), networkErrors.slice()));
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'publish-job', 'fail', 'Publish button not found', consoleErrors.slice(), networkErrors.slice()));
    }

    // Step 9: Verify job appears in Manage Postings
    await navigateTo(page, '/jobs/manage');
    const manageText = await getVisibleText(page);
    const jobVisible = /QA Discovery Test Job|Discovery Test Corp/i.test(manageText);
    steps.push(await captureStep(page, account.role, lifecycle, 'verify-in-manage',
      jobVisible ? 'pass' : 'warning',
      jobVisible ? 'Posted job visible in Manage Postings' : 'Posted job not visible in Manage Postings (may be pending approval)',
      consoleErrors.slice(), networkErrors.slice()));

  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testJobPostingAlumni(browser: import('playwright').Browser) {
  const account = ACCOUNTS.alumni;
  const lifecycle = 'job-posting-alumni';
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
    await navigateTo(page, '/jobs/post');
    const selectionText = await getVisibleText(page);
    const hasOptions = /Quick Link Post|Full Job Form/i.test(selectionText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-post-job',
      hasOptions ? 'pass' : 'fail',
      hasOptions ? 'Post job selection screen visible' : 'Selection screen not visible',
      consoleErrors.slice(), networkErrors.slice()));

    if (hasOptions) {
      // Try Quick Link Post (simpler for alumni)
      await page.locator('text=Quick Link Post').first().click();
      await page.waitForTimeout(2000);
      const formText = await getVisibleText(page);
      const hasLinkForm = /Application URL|Post with a Link/i.test(formText);
      steps.push(await captureStep(page, account.role, lifecycle, 'select-quick-link',
        hasLinkForm ? 'pass' : 'fail',
        hasLinkForm ? 'Quick link form loaded' : 'Quick link form not loaded',
        consoleErrors.slice(), networkErrors.slice()));

      if (hasLinkForm) {
        await fillField(page, 'input[name="title"]', 'Alumni Shared Job - ' + Date.now());
        await fillField(page, 'input[name="company_name"]', 'Alumni Test Co');
        await fillField(page, 'input[name="application_url"]', 'https://example.com/job-posting');
        const submitBtn = page.locator('button[type="submit"]').first();
        if (await submitBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          await submitBtn.click();
          await page.waitForTimeout(5000);
          const toast = await waitForToastOrAlert(page, 5000);
          const afterText = await getVisibleText(page);
          const success = /success|posted|shared|created/i.test(toast + afterText);
          const blocked = /not.*approved|pending|rls|policy|denied|forbidden/i.test(toast + afterText);
          steps.push(await captureStep(page, account.role, lifecycle, 'submit-quick-link',
            success ? 'pass' : blocked ? 'warning' : 'fail',
            success ? `Quick link job posted. Toast: ${toast.slice(0, 100)}` :
            blocked ? `Blocked: ${toast.slice(0, 150)}` :
            `Result unclear: ${toast.slice(0, 150)}`,
            consoleErrors.slice(), networkErrors.slice()));
        }
      }
    }
  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testJobApplicationStudent(browser: import('playwright').Browser) {
  const account = ACCOUNTS.student;
  const lifecycle = 'job-application-student';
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
    // Step 1: Browse jobs
    await navigateTo(page, '/jobs');
    await page.waitForTimeout(3000);
    const jobsText = await getVisibleText(page);
    const hasJobs = /Apply|View Details|Job/i.test(jobsText);
    steps.push(await captureStep(page, account.role, lifecycle, 'browse-jobs',
      hasJobs ? 'pass' : 'warning',
      hasJobs ? 'Jobs listing page loaded with job cards' : 'Jobs listing empty or not loaded',
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Click first job card
    const jobLink = page.locator('a[href*="/jobs/"], [data-testid*="job-card"], .job-card, button:has-text("View Details"), button:has-text("Apply")').first();
    if (await jobLink.isVisible({ timeout: 5000 }).catch(() => false)) {
      await jobLink.click();
      await page.waitForTimeout(3000);
      const detailsText = await getVisibleText(page);
      const hasDetails = /Job Title|Company|Description|Requirements/i.test(detailsText);
      steps.push(await captureStep(page, account.role, lifecycle, 'view-job-details',
        hasDetails ? 'pass' : 'fail',
        hasDetails ? 'Job details page loaded' : 'Job details not displayed',
        consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Look for Apply button
      const applyBtn = page.locator('button:has-text("Apply"), a:has-text("Apply"), button:has-text("Submit Application"), [data-testid*="apply"]').first();
      if (await applyBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
        await applyBtn.click();
        await page.waitForTimeout(3000);
        const applyFormText = await getVisibleText(page);
        const hasApplyForm = /Submit Application|Cover Letter|Resume|Upload/i.test(applyFormText);
        steps.push(await captureStep(page, account.role, lifecycle, 'open-apply-form',
          hasApplyForm ? 'pass' : 'warning',
          hasApplyForm ? 'Apply form/dialog opened' : 'Apply form not displayed (may be external link)',
          consoleErrors.slice(), networkErrors.slice()));

        // Step 4: Try to submit application
        if (hasApplyForm) {
          // Fill cover letter if present
          const coverLetter = page.locator('textarea').first();
          if (await coverLetter.isVisible({ timeout: 3000 }).catch(() => false)) {
            await coverLetter.fill('I am interested in this position. This is a QA discovery test application.');
          }
          // Click submit
          const submitBtn = page.locator('button:has-text("Submit Application"), button[type="submit"]').first();
          if (await submitBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
            await submitBtn.click();
            await page.waitForTimeout(5000);
            const toast = await waitForToastOrAlert(page, 5000);
            const afterText = await getVisibleText(page);
            const success = /success|submitted|applied|received/i.test(toast + afterText);
            const blocked = /already applied|rls|policy|denied|forbidden|error/i.test(toast + afterText);
            steps.push(await captureStep(page, account.role, lifecycle, 'submit-application',
              success ? 'pass' : blocked ? 'warning' : 'fail',
              success ? `Application submitted. Toast: ${toast.slice(0, 100)}` :
              blocked ? `Application blocked: ${toast.slice(0, 150)}` :
              `Result unclear: ${toast.slice(0, 150)}`,
              consoleErrors.slice(), networkErrors.slice()));
          }
        }
      } else {
        // Check for external apply link
        const externalLink = page.locator('a[href*="example.com"], a:has-text("Apply Externally"), a[href*="/jobs/"][href*="/apply"]').first();
        if (await externalLink.isVisible({ timeout: 3000 }).catch(() => false)) {
          steps.push(await captureStep(page, account.role, lifecycle, 'external-apply-link', 'pass', 'External apply link found', consoleErrors.slice(), networkErrors.slice()));
        } else {
          steps.push(await captureStep(page, account.role, lifecycle, 'find-apply-button', 'warning', 'No Apply button or form found on job details', consoleErrors.slice(), networkErrors.slice()));
        }
      }
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'click-job-card', 'warning', 'No clickable job card found', consoleErrors.slice(), networkErrors.slice()));
    }

    // Step 5: Check My Applications
    await navigateTo(page, '/my-applications');
    const myAppsText = await getVisibleText(page);
    const hasApplications = /Application|applied|status|pending/i.test(myAppsText);
    steps.push(await captureStep(page, account.role, lifecycle, 'view-my-applications',
      hasApplications ? 'pass' : 'warning',
      hasApplications ? 'My Applications page loaded' : 'My Applications empty or not loaded',
      consoleErrors.slice(), networkErrors.slice()));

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

  await testJobPostingEmployer(browser);
  await testJobPostingAlumni(browser);
  await testJobApplicationStudent(browser);

  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
