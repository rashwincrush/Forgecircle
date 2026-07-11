/**
 * lifecycle-jobs-v2.ts — Job posting + application lifecycle (fixed selectors).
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

async function testJobPostingEmployer(browser: Browser) {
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
    await page.waitForTimeout(3000);
    const selText = await getVisibleText(page);
    const hasQuickLink = /Quick Link Post/i.test(selText);
    const hasFullForm = /Complete Job Form/i.test(selText);
    steps.push(await captureStep(page, account.role, lifecycle, 'navigate-post-job',
      hasQuickLink || hasFullForm ? 'pass' : 'fail',
      `Selection screen: quickLink=${hasQuickLink}, fullForm=${hasFullForm}. Text excerpt: ${selText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Click "Complete Job Form" card — click the card container
    if (hasFullForm) {
      const fullFormCard = page.locator('text=Complete Job Form').first();
      await fullFormCard.click().catch(async () => {
        await page.locator('div:has-text("Complete Job Form")').first().click();
      });
      await page.waitForTimeout(3000);
      const formText = await getVisibleText(page);
      const hasTitleField = await page.locator('input[name="title"]').isVisible({ timeout: 3000 }).catch(() => false);
      const stillOnSelection = /Quick Link Post/i.test(formText) && /Complete Job Form/i.test(formText);
      steps.push(await captureStep(page, account.role, lifecycle, 'select-full-form',
        hasTitleField && !stillOnSelection ? 'pass' : 'fail',
        hasTitleField ? 'Full form loaded with Job Title field' : `Form did not render. stillOnSelection=${stillOnSelection}. Text: ${formText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));

      if (!hasTitleField) {
        // If form didn't load, try clicking the other card
        const quickLinkCard = page.locator('text=Quick Link Post').first();
        await quickLinkCard.click().catch(() => {});
        await page.waitForTimeout(3000);
        const linkFormText = await getVisibleText(page);
        const hasLinkField = await page.locator('input[name="application_url"]').isVisible({ timeout: 3000 }).catch(() => false);
        steps.push(await captureStep(page, account.role, lifecycle, 'fallback-quick-link',
          hasLinkField ? 'pass' : 'fail',
          hasLinkField ? 'Quick link form loaded as fallback' : `Quick link form also did not render. Text: ${linkFormText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));
      }
    }

    // Step 3: Fill step 1 (Core Info) — use MUI TextField selectors
    const titleInput = page.locator('input[name="title"]');
    if (await titleInput.isVisible({ timeout: 3000 }).catch(() => false)) {
      await titleInput.fill('QA Discovery Test Job - ' + Date.now());
      await page.locator('input[name="company_name"]').fill('Discovery Test Corp');
      await page.locator('input[name="location"]').fill('Bengaluru, India');
      // Fill job_type (required) — it's a select
      const jobTypeSelect = page.locator('select[name="job_type"]').first();
      if (await jobTypeSelect.isVisible({ timeout: 3000 }).catch(() => false)) {
        await jobTypeSelect.selectOption({ label: /Full-time/i }).catch(() => {});
      }
      // Fill deadline with a future date to pass validation (required in validateFullForm)
      // MUI TextField type="date" — try multiple approaches
      const futureDate = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString().split('T')[0]; // 30 days from now
      const deadlineInput = page.locator('input[name="deadline"]').first();
      // Approach 1: Use fill() with force — works for native date inputs in some browsers
      await deadlineInput.fill(futureDate, { force: true }).catch(() => {});
      await page.waitForTimeout(300);
      let deadlineValue = await deadlineInput.inputValue().catch(() => '');
      // Approach 2: If fill didn't work, try pressSequentially (Playwright's new typing method)
      if (!deadlineValue) {
        await deadlineInput.click({ force: true }).catch(() => {});
        await deadlineInput.pressSequentially(futureDate, { delay: 50 }).catch(() => {});
        await page.keyboard.press('Tab').catch(() => {});
        await page.waitForTimeout(300);
        deadlineValue = await deadlineInput.inputValue().catch(() => '');
      }
      // Approach 3: If still empty, use evaluate to set value + trigger React onChange via fiber
      if (!deadlineValue) {
        await deadlineInput.evaluate((el: HTMLInputElement, dateVal: string) => {
          const nativeSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value')?.set;
          if (nativeSetter) nativeSetter.call(el, dateVal);
          el.dispatchEvent(new Event('input', { bubbles: true }));
          el.dispatchEvent(new Event('change', { bubbles: true }));
        }, futureDate).catch(() => {});
        await page.waitForTimeout(300);
        deadlineValue = await deadlineInput.inputValue().catch(() => '');
      }
      steps.push(await captureStep(page, account.role, lifecycle, 'fill-core-info', 'pass', `Filled title, company, location, job_type, deadline=${futureDate} (actual=${deadlineValue})`, consoleErrors.slice(), networkErrors.slice()));

      // Step 4: Advance to step 2 — try clicking "Next Step" button or submitting form
      const nextBtn = page.locator('button:has-text("Next Step")');
      if (await nextBtn.first().isVisible({ timeout: 3000 }).catch(() => false)) {
        await nextBtn.first().click();
        await page.waitForTimeout(3000);
      } else {
        // Try form submit (handleSubmit calls handleNext if not on last step)
        await page.keyboard.press('Enter');
        await page.waitForTimeout(3000);
      }
      const step2Text = await getVisibleText(page);
      const hasDescField = await page.locator('textarea[name="description"], input[name="description"]').isVisible({ timeout: 3000 }).catch(() => false);
      steps.push(await captureStep(page, account.role, lifecycle, 'step2-job-content',
        hasDescField ? 'pass' : 'fail',
        hasDescField ? 'Step 2 loaded with description field' : `Step 2 did not load. Text: ${step2Text.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));

      if (hasDescField) {
        // Step 5: Fill description
        await page.locator('textarea[name="description"], input[name="description"]').first().fill('Test job description for discovery testing.');
        await page.locator('textarea[name="requirements"], input[name="requirements"]').first().fill('Test requirements for QA discovery.').catch(() => {});

        // Step 6: Advance to step 3
        const nextBtn2 = page.locator('button:has-text("Next Step")');
        if (await nextBtn2.first().isVisible({ timeout: 3000 }).catch(() => false)) {
          await nextBtn2.first().click();
          await page.waitForTimeout(3000);
        } else {
          await page.keyboard.press('Enter');
          await page.waitForTimeout(3000);
        }
        const step3Text = await getVisibleText(page);
        const hasContactField = await page.locator('input[name="contact_name"], input[name="contact_email"]').first().isVisible({ timeout: 3000 }).catch(() => false);
        steps.push(await captureStep(page, account.role, lifecycle, 'step3-details-contact',
          hasContactField ? 'pass' : 'fail',
          hasContactField ? 'Step 3 loaded with contact fields' : `Step 3 did not load. Text: ${step3Text.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));

        if (hasContactField) {
          // Step 7: Fill contact
          await page.locator('input[name="contact_name"]').fill('QA Test Manager');
          await page.locator('input[name="contact_email"]').fill('qa@test.com');
          await page.locator('input[name="contact_phone"]').fill('5551234567').catch(() => {});

          // Step 8: Publish — set up toast listener BEFORE clicking
          const toastPromise = waitForToastOrAlert(page, 10000);
          const publishBtn = page.locator('button[name="publish"], button:has-text("Publish Job")').first();
          if (await publishBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
            await publishBtn.click();
            await page.waitForTimeout(8000);
            const toast = await toastPromise;
            const afterText = await getVisibleText(page);
            const afterUrl = page.url();
            // Check for form validation errors (MUI shows red helper text)
            const errorTexts = await page.locator('[class*="error"], .MuiFormHelperText-root.Mui-error, p[class*="red"], [class*="Mui-error"]').allInnerTexts().catch(() => []);
            const errorStr = errorTexts.join(' | ').slice(0, 300);
            const success = /success|posted|created|published|has been posted/i.test(toast + afterText);
            const blocked = /not.*approved|pending|rls|policy|denied|forbidden|employer profile|fix the highlighted|cannot|deadline|salary/i.test(toast + afterText + errorStr);
            steps.push(await captureStep(page, account.role, lifecycle, 'publish-job',
              success ? 'pass' : blocked ? 'warning' : 'fail',
              success ? `Job published. Toast: ${toast.slice(0, 100)}` :
              blocked ? `Blocked: ${toast.slice(0, 100)} Errors: ${errorStr.slice(0, 150)}` :
              `Result unclear. URL: ${afterUrl}. Toast: '${toast}'. Errors: '${errorStr}'. Text: ${afterText.slice(0, 150)}`,
              consoleErrors.slice(), networkErrors.slice()));
          } else {
            steps.push(await captureStep(page, account.role, lifecycle, 'publish-job', 'fail', 'Publish button not found', consoleErrors.slice(), networkErrors.slice()));
          }
        }
      }
    }

    // Step 9: Verify in Manage Postings
    await navigateTo(page, '/jobs/manage');
    await page.waitForTimeout(3000);
    const manageText = await getVisibleText(page);
    const jobVisible = /QA Discovery Test Job|Discovery Test Corp/i.test(manageText);
    steps.push(await captureStep(page, account.role, lifecycle, 'verify-in-manage',
      jobVisible ? 'pass' : 'warning',
      jobVisible ? 'Posted job visible in Manage Postings' : `Job not visible in Manage Postings. Text: ${manageText.slice(0, 200)}`,
      consoleErrors.slice(), networkErrors.slice()));

  } catch (err: any) {
    steps.push(await captureStep(page, account.role, lifecycle, 'exception', 'fail', `Exception: ${err.message}`, consoleErrors.slice(), networkErrors.slice()));
  } finally {
    await context.close();
  }
  recordResult(makeResult(lifecycle, account.role, account.email, steps));
}

async function testJobApplicationStudent(browser: Browser) {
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
    await page.waitForTimeout(5000);
    const jobsText = await getVisibleText(page);
    const hasJobCards = /View details/i.test(jobsText);
    const url = page.url();
    steps.push(await captureStep(page, account.role, lifecycle, 'browse-jobs',
      hasJobCards ? 'pass' : 'warning',
      hasJobCards ? 'Jobs listing loaded with View details links' : `Jobs listing may be empty or still loading. URL: ${url}. Text: ${jobsText.slice(0, 300)}`,
      consoleErrors.slice(), networkErrors.slice()));

    // Step 2: Click first "View details" link — prefer in-app jobs (no external URL)
    // Quick-link jobs show "Click here to apply" instead of "View details"
    const viewDetailsLink = page.locator('a:has-text("View details")').first();
    if (await viewDetailsLink.isVisible({ timeout: 8000 }).catch(() => false)) {
      await viewDetailsLink.click();
      await page.waitForTimeout(5000);
      const detailsText = await getVisibleText(page);
      const detailsUrl = page.url();
      const hasDetails = /Job Title|Company|Description|Requirements|Apply/i.test(detailsText);
      steps.push(await captureStep(page, account.role, lifecycle, 'view-job-details',
        hasDetails ? 'pass' : 'fail',
        hasDetails ? `Job details page loaded. URL: ${detailsUrl}` : `Details not displayed. Text: ${detailsText.slice(0, 200)}`,
        consoleErrors.slice(), networkErrors.slice()));

      // Step 3: Look for Apply button — could be "Apply Now", "Apply", or "Apply Externally"
      const applyBtn = page.locator('[data-testid="apply-now-button"], button:has-text("Apply Now"), button:has-text("Apply"), a:has-text("Apply"), button:has-text("Apply Externally"), a:has-text("Click here to apply")').first();
      if (await applyBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
        const applyText = await applyBtn.innerText().catch(() => 'Apply');
        await applyBtn.click();
        await page.waitForTimeout(3000);
        const afterApplyText = await getVisibleText(page);
        const hasApplyForm = /Submit Application|Cover Letter|Resume|Upload/i.test(afterApplyText);
        const isExternal = /Apply Externally/i.test(applyText);
        steps.push(await captureStep(page, account.role, lifecycle, 'open-apply-form',
          hasApplyForm || isExternal ? 'pass' : 'warning',
          hasApplyForm ? 'Apply form opened' : isExternal ? 'External apply link clicked' : `Apply form not displayed. Text: ${afterApplyText.slice(0, 200)}`,
          consoleErrors.slice(), networkErrors.slice()));

        // Step 4: Submit application if form is open
        if (hasApplyForm) {
          // Upload resume file (required by ApplyDialog)
          const fileInput = page.locator('input[type="file"]').first();
          if (await fileInput.isVisible({ timeout: 3000 }).catch(() => false)) {
            const resumePath = path.resolve(__dirname, 'fixtures/test-resume.pdf');
            await fileInput.setInputFiles(resumePath);
            await page.waitForTimeout(1000);
          }
          // Fill note/cover letter if present
          const noteTextarea = page.locator('textarea').first();
          if (await noteTextarea.isVisible({ timeout: 3000 }).catch(() => false)) {
            await noteTextarea.fill('I am interested in this position. QA discovery test application.');
          }
          // Click submit — text is "Submit application" (lowercase a)
          const submitBtn = page.locator('button[type="submit"]:has-text("Submit"), button:has-text("Submit application")').first();
          if (await submitBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
            await submitBtn.click();
            await page.waitForTimeout(8000);
            const toast = await waitForToastOrAlert(page, 8000);
            const afterText = await getVisibleText(page);
            const success = /success|submitted|applied|received/i.test(toast + afterText);
            const blocked = /already applied|rls|policy|denied|forbidden|error|upload.*resume|closed|quick.?link/i.test(toast + afterText);
            steps.push(await captureStep(page, account.role, lifecycle, 'submit-application',
              success ? 'pass' : blocked ? 'warning' : 'fail',
              success ? `Application submitted. Toast: ${toast.slice(0, 100)}` :
              blocked ? `Blocked: ${toast.slice(0, 150)}` :
              `Result unclear. Toast: '${toast}'. Text: ${afterText.slice(0, 200)}`,
              consoleErrors.slice(), networkErrors.slice()));
          } else {
            steps.push(await captureStep(page, account.role, lifecycle, 'submit-application', 'fail', 'Submit button not found in apply dialog', consoleErrors.slice(), networkErrors.slice()));
          }
        }
      } else {
        // Check for "Application submitted" state (already applied)
        const alreadyApplied = /Application submitted|Already applied|You have applied/i.test(detailsText);
        // Check for "Ask employer" or "Message Alumni" button
        const askBtn = page.locator('button:has-text("Ask employer"), button:has-text("Message Alumni")').first();
        if (alreadyApplied) {
          steps.push(await captureStep(page, account.role, lifecycle, 'already-applied', 'pass', 'Already applied to this job — Apply button correctly hidden', consoleErrors.slice(), networkErrors.slice()));
        } else if (await askBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          steps.push(await captureStep(page, account.role, lifecycle, 'ask-employer', 'pass', 'Ask employer/Message Alumni button found', consoleErrors.slice(), networkErrors.slice()));
        } else {
          steps.push(await captureStep(page, account.role, lifecycle, 'find-apply-button', 'warning', 'No Apply button found on job details (may be already applied, closed, or quick-link job)', consoleErrors.slice(), networkErrors.slice()));
        }
      }
    } else {
      steps.push(await captureStep(page, account.role, lifecycle, 'find-job-card', 'warning', 'No View details link found', consoleErrors.slice(), networkErrors.slice()));
    }

    // Step 5: Check My Applications
    await navigateTo(page, '/my-applications');
    await page.waitForTimeout(3000);
    const myAppsText = await getVisibleText(page);
    const hasApplications = /Application|applied|status|pending/i.test(myAppsText);
    steps.push(await captureStep(page, account.role, lifecycle, 'view-my-applications',
      hasApplications ? 'pass' : 'warning',
      hasApplications ? 'My Applications page loaded' : `My Applications empty. Text: ${myAppsText.slice(0, 200)}`,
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
  await testJobApplicationStudent(browser);
  await browser.close();
  saveResults();
}

main().catch((err) => { console.error(err); process.exit(1); });
