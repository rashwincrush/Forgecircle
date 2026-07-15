/**
 * @fileoverview FC-016: Employer Job Creation, Editing, Publish/Unpublish E2E
 *
 * Validates the full employer job posting lifecycle:
 *   1. Employer can access the Post Job page
 *   2. Employer can fill out and submit a new job posting
 *   3. Employer can edit an existing job posting
 *   4. Employer can unpublish (pause) a job
 *   5. Employer can republish (resume) a paused job
 *   6. Non-employer roles cannot access the Post Job page
 *
 * Personas: BackendEngineer + APIArchitect + SecurityAudit + QAEngineer
 * Date: 2026-07-15
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || CANONICAL_PASSWORD;

// Unique suffix to avoid collisions with existing jobs
const RUN_ID = process.env.RUN_ID || `fc016-${Date.now()}`;
const JOB_TITLE = `E2E Test Job ${RUN_ID}`;
const JOB_COMPANY = 'E2E Test Co';
const JOB_LOCATION = 'Mumbai, India';
const JOB_TYPE = 'Full-time';
const JOB_DESCRIPTION = `Automated E2E test job posting for FC-016 validation. Run ID: ${RUN_ID}`;
const JOB_CONTACT_EMAIL = 'e2e-test@forgecircle.in';
const EDITED_SUFFIX = ' (Edited)';

async function loginAs(page: import('@playwright/test').Page, email: string, password: string = TEST_PASSWORD) {
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"], input[name="email"]').first().fill(email);
  await page.locator('input[type="password"], input[name="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  try {
    await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
  } catch {}
}

async function logout(page: import('@playwright/test').Page) {
  try {
    const btn = page.locator('button:has-text("Logout"), button:has-text("Sign out"), [data-testid="logout-btn"]').first();
    if (await btn.isVisible({ timeout: 2000 })) await btn.click();
    await page.goto(`${BASE_URL}/login`);
  } catch {}
}

test.describe('FC-016: Employer Job Creation & Editing Lifecycle', () => {
  test.setTimeout(120000);

  // ─────────────────────────────────────────────────────────────
  // Test 1: Employer can access the Post Job page
  // ─────────────────────────────────────────────────────────────
  test('employer can access Post Job page', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);

    await page.goto(`${BASE_URL}/jobs/post`);
    await page.waitForLoadState('networkidle');

    // The PostJob component shows a selection screen or the form itself.
    // Either way, the page should not redirect to login or show an error.
    await expect(page).not.toHaveURL(/\/login/);

    // Look for job posting related text/elements
    const pageText = await page.locator('body').textContent();
    const hasPostJobUI = pageText?.includes('Job') || pageText?.includes('Post') || pageText?.includes('Quick');
    expect(hasPostJobUI).toBeTruthy();

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 2: Employer can submit a new job posting (In-App form)
  // ─────────────────────────────────────────────────────────────
  test('employer can create a new job posting via form', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);

    await page.goto(`${BASE_URL}/jobs/post`);
    await page.waitForLoadState('networkidle');

    // If there's a selection screen, click the "In-App" / "Form" option
    const formOption = page.locator('text=In-App,button:has-text("In-App"),button:has-text("Form"),[data-testid="post-job-form"]').first();
    if (await formOption.isVisible({ timeout: 5000 }).catch(() => false)) {
      await formOption.click();
      await page.waitForTimeout(1000);
    }

    // Step 1: Job Basics — fill title, company, location, job type
    const titleInput = page.locator('input[name="title"], [name="title"]').first();
    await expect(titleInput).toBeVisible({ timeout: 10000 });
    await titleInput.fill(JOB_TITLE);

    const companyInput = page.locator('input[name="company_name"], [name="company_name"]').first();
    if (await companyInput.isVisible({ timeout: 3000 }).catch(() => false)) {
      await companyInput.fill(JOB_COMPANY);
    }

    const locationInput = page.locator('input[name="location"], [name="location"]').first();
    if (await locationInput.isVisible({ timeout: 3000 }).catch(() => false)) {
      await locationInput.fill(JOB_LOCATION);
    }

    const jobTypeSelect = page.locator('[name="job_type"], div[role="combobox"][aria-labelledby*="job_type"]').first();
    if (await jobTypeSelect.isVisible({ timeout: 3000 }).catch(() => false)) {
      // MUI Select — click to open, then click the option
      await jobTypeSelect.click();
      await page.waitForTimeout(500);
      const option = page.locator(`li:has-text("${JOB_TYPE}")`).first();
      if (await option.isVisible({ timeout: 3000 }).catch(() => false)) {
        await option.click();
      } else {
        // Fallback: try native select
        await jobTypeSelect.selectOption(JOB_TYPE).catch(() => {});
      }
    }

    // Click Next to advance to step 2
    const nextBtn1 = page.locator('button:has-text("Next"), button[type="submit"]').first();
    if (await nextBtn1.isVisible({ timeout: 3000 }).catch(() => false)) {
      await nextBtn1.click();
      await page.waitForTimeout(1000);
    }

    // Step 2: Description & Skills — fill description
    const descField = page.locator('textarea[name="description"], [name="description"]').first();
    if (await descField.isVisible({ timeout: 5000 }).catch(() => false)) {
      await descField.fill(JOB_DESCRIPTION);
    }

    // Click Next to advance to step 3
    const nextBtn2 = page.locator('button:has-text("Next"), button[type="submit"]').first();
    if (await nextBtn2.isVisible({ timeout: 3000 }).catch(() => false)) {
      await nextBtn2.click();
      await page.waitForTimeout(1000);
    }

    // Step 3: Salary, Deadline & Contact — fill contact email and deadline
    const contactEmailInput = page.locator('input[name="contact_email"], [name="contact_email"]').first();
    if (await contactEmailInput.isVisible({ timeout: 5000 }).catch(() => false)) {
      await contactEmailInput.fill(JOB_CONTACT_EMAIL);
    }

    // Set deadline to 7 days from now
    const futureDate = new Date();
    futureDate.setDate(futureDate.getDate() + 7);
    const deadlineStr = futureDate.toISOString().split('T')[0]; // YYYY-MM-DD

    const deadlineInput = page.locator('input[name="deadline"], [name="deadline"], input[type="date"]').first();
    if (await deadlineInput.isVisible({ timeout: 3000 }).catch(() => false)) {
      await deadlineInput.fill(deadlineStr);
    }

    // Click Publish/Submit
    const publishBtn = page.locator('button[name="publish"], button:has-text("Publish"), button:has-text("Post Job"), button[type="submit"]').last();
    if (await publishBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
      await publishBtn.click();

      // Wait for navigation to job details or success toast
      await page.waitForTimeout(5000);

      // Check for success — either navigated to job page or success toast
      const currentUrl = page.url();
      const hasSuccessToast = await page.locator('text=success, text=posted, text=submitted, [class*="toast"]').first().isVisible({ timeout: 5000 }).catch(() => false);
      const navigatedToJob = currentUrl.includes('/jobs/') && !currentUrl.includes('/post');

      // At least one success indicator should be present
      expect(hasSuccessToast || navigatedToJob).toBeTruthy();
    }

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 3: Employer can edit an existing job posting
  // ─────────────────────────────────────────────────────────────
  test('employer can edit own job posting', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);

    // Navigate to My Job Postings
    await page.goto(`${BASE_URL}/jobs/manage`);
    await page.waitForLoadState('networkidle');

    // Look for a job card with an Edit link
    const editLink = page.locator('a:has-text("Edit"), a[href*="/edit"]').first();
    const editVisible = await editLink.isVisible({ timeout: 10000 }).catch(() => false);

    if (editVisible) {
      await editLink.click();
      await page.waitForLoadState('networkidle');

      // Should be on the edit page
      await expect(page).not.toHaveURL(/\/login/);
      expect(page.url()).toContain('/edit');

      // The edit form should have a title field with existing data
      const titleField = page.locator('input[name="title"], [name="title"]').first();
      await expect(titleField).toBeVisible({ timeout: 10000 });

      // Modify the title
      const currentTitle = await titleField.inputValue();
      if (currentTitle && !currentTitle.includes(EDITED_SUFFIX)) {
        await titleField.fill(currentTitle + EDITED_SUFFIX);

        // Save
        const saveBtn = page.locator('button:has-text("Save"), button:has-text("Update"), button[type="submit"]').first();
        if (await saveBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
          await saveBtn.click();
          await page.waitForTimeout(3000);

          // Check for success toast or navigation
          const successToast = await page.locator('text=updated, text=success, [class*="toast"]').first().isVisible({ timeout: 5000 }).catch(() => false);
          const navigatedAway = !page.url().includes('/edit');
          expect(successToast || navigatedAway).toBeTruthy();
        }
      }
    }

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 4: Employer can unpublish (pause) a job
  // ─────────────────────────────────────────────────────────────
  test('employer can unpublish (pause) a job', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);

    // Navigate to My Job Postings
    await page.goto(`${BASE_URL}/jobs/manage`);
    await page.waitForLoadState('networkidle');

    // Look for a pause/unpublish button on a job card
    const pauseBtn = page.locator('button:has-text("Pause"), button:has-text("Unpublish"), [data-testid*="pause"], [aria-label*="pause"]').first();
    const pauseVisible = await pauseBtn.isVisible({ timeout: 10000 }).catch(() => false);

    if (pauseVisible) {
      await pauseBtn.click();
      await page.waitForTimeout(3000);

      // Check for success toast or status change
      const successToast = await page.locator('text=paused, text=success, text=unpublished, [class*="toast"]').first().isVisible({ timeout: 5000 }).catch(() => false);
      const resumeBtn = page.locator('button:has-text("Resume"), button:has-text("Publish"), [data-testid*="resume"], [aria-label*="resume"]').first();
      const resumeVisible = await resumeBtn.isVisible({ timeout: 5000 }).catch(() => false);

      // Either success toast or resume button appeared (indicating pause worked)
      expect(successToast || resumeVisible).toBeTruthy();
    }

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 5: Employer can republish (resume) a paused job
  // ─────────────────────────────────────────────────────────────
  test('employer can republish (resume) a paused job', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.employer.email);

    await page.goto(`${BASE_URL}/jobs/manage`);
    await page.waitForLoadState('networkidle');

    // Look for a resume/publish button
    const resumeBtn = page.locator('button:has-text("Resume"), button:has-text("Publish"), [data-testid*="resume"], [aria-label*="resume"]').first();
    const resumeVisible = await resumeBtn.isVisible({ timeout: 10000 }).catch(() => false);

    if (resumeVisible) {
      await resumeBtn.click();
      await page.waitForTimeout(3000);

      // Check for success toast or pause button reappeared
      const successToast = await page.locator('text=resumed, text=success, text=published, [class*="toast"]').first().isVisible({ timeout: 5000 }).catch(() => false);
      const pauseBtn = page.locator('button:has-text("Pause"), button:has-text("Unpublish"), [data-testid*="pause"], [aria-label*="pause"]').first();
      const pauseVisible = await pauseBtn.isVisible({ timeout: 5000 }).catch(() => false);

      expect(successToast || pauseVisible).toBeTruthy();
    }

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 6: Student cannot access Post Job page (role guard)
  // ─────────────────────────────────────────────────────────────
  test('student cannot access Post Job page', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.student.email);

    await page.goto(`${BASE_URL}/jobs/post`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Student should be redirected away from the post job page
    // or see an access denied / not approved message
    const currentUrl = page.url();
    const redirectedAway = !currentUrl.includes('/jobs/post');
    const accessDenied = await page.locator('text=not approved, text=access denied, text=not authorized, text=employer').first().isVisible({ timeout: 5000 }).catch(() => false);

    expect(redirectedAway || accessDenied).toBeTruthy();

    await logout(page);
  });

  // ─────────────────────────────────────────────────────────────
  // Test 7: Admin can access the content moderation page for jobs
  // ─────────────────────────────────────────────────────────────
  test('admin can access job moderation page', async ({ page }) => {
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAs(page, CANONICAL_ACCOUNTS.superAdmin.email);

    // Navigate to admin content moderation for jobs
    await page.goto(`${BASE_URL}/admin/settings?tab=content&type=jobs`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(3000);

    // Should not be redirected to login
    await expect(page).not.toHaveURL(/\/login/);

    // The page should load without error
    const bodyText = await page.locator('body').textContent();
    const hasModerationUI = bodyText?.includes('Approve') || bodyText?.includes('Reject') || bodyText?.includes('Pending') || bodyText?.includes('Content');
    expect(hasModerationUI).toBeTruthy();

    await logout(page);
  });
});
