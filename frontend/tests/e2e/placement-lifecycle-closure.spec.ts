import { test, expect, Page } from '@playwright/test';
import { loginAs, BASE_URL } from './_lifecycle-helpers';

/**
 * Placement lifecycle E2E closure
 *
 * Covers the full placement workflow through the UI:
 * - placement_officer creates company and drive
 * - placement_officer adds eligibility rule
 * - placement_officer creates a drive job
 * - placement_officer publishes the drive
 * - student saves placement profile
 * - student browses drives and applies to a job
 * - placement_officer reviews, shortlists, schedules interview, records feedback
 * - placement_officer creates offer
 * - student accepts offer
 */

const sharedTimestamp = Date.now();
const COMPANY_NAME = `E2E Lifecycle Company ${sharedTimestamp}`;
const DRIVE_TITLE = `E2E Lifecycle Drive ${sharedTimestamp}`;
const JOB_TITLE = `E2E Lifecycle Job ${sharedTimestamp}`;
const UUID_PATTERN = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';

async function publishDrive(page: Page) {
  const publishButton = page.locator('button:has-text("Publish")').first();
  await expect(publishButton).toBeVisible({ timeout: 10000 });
  await publishButton.click();
  // Wait for the publish action to persist: Publish button must disappear and the
  // Status field must show "Open" (not just the "Open At" label or the old draft state).
  await expect(publishButton).not.toBeVisible({ timeout: 10000 });
  await expect(page.locator('text=Status').first()).toBeVisible();
  await expect(page.locator('dt:has-text("Status") + dd:has-text("Open")').first()).toBeVisible({ timeout: 10000 });
}

test.describe('Placement lifecycle closure', () => {
  test.setTimeout(120000);

  test('placement_officer creates company, drive, job, eligibility and publishes', async ({ page }) => {
    await loginAs(page, 'placementOfficer');
    const waitForAppReady = async () => {
      // App-level auth spinner (App.js)
      await expect(page.locator('text=Initializing...').first()).not.toBeVisible({ timeout: 20000 });
      // Feature gate spinner (FeatureGate.jsx)
      await expect(page.locator('text=Loading feature...').first()).not.toBeVisible({ timeout: 20000 });
    };

    // Create company
    await page.goto(`${BASE_URL}/admin/companies/new`);
    await page.waitForLoadState('domcontentloaded');
    await waitForAppReady();
    await expect(page.locator('h1:has-text("Create Company")').first()).toBeVisible({ timeout: 10000 });
    await page.locator('input[name="name"]').first().fill(COMPANY_NAME);
    await page.locator('input[name="industry"]').first().fill('Technology');
    await page.locator('input[name="location"]').first().fill('Bangalore');
    await page.locator('select[name="verification_status"]').first().selectOption('verified');
    await page.locator('[data-testid="company-create-submit"]').first().click();

    // After creation, detail page loads
    await expect(page.locator('h1:has-text("Company CRM Detail")').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator(`text=${COMPANY_NAME}`).first()).toBeVisible({ timeout: 10000 });

    // Create drive
    await page.goto(`${BASE_URL}/admin/placement-drives/new`);
    await page.waitForLoadState('domcontentloaded');
    await waitForAppReady();
    await expect(page.locator('h1:has-text("Create Placement Drive")').first()).toBeVisible({ timeout: 10000 });
    await page.locator('input[name="title"]').first().fill(DRIVE_TITLE);
    await page.locator('input[name="academic_year"]').first().fill('2026-27');
    await page.locator('select[name="season"]').first().selectOption('autumn');
    await page.locator('select[name="drive_type"]').first().selectOption('campus');
    await page.locator('select[name="company_id"]').first().selectOption({ label: COMPANY_NAME });
    await page.locator('button[type="submit"]').first().click();

    // Drive detail page
    await page.waitForURL(new RegExp(`/admin/placement-drives/${UUID_PATTERN}`), { timeout: 10000 });
    await expect(page.locator('text=Loading feature...').first()).not.toBeVisible();
    await expect(page.locator('h1:has-text("Placement Drive Detail")').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator(`text=${DRIVE_TITLE}`).first()).toBeVisible({ timeout: 10000 });

    // Create drive job
    await page.locator('[data-testid="drive-create-job"]').first().click();
    await expect(page.locator('h1:has-text("Create Drive Job")').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="placement-job-title"]').first().fill(JOB_TITLE);
    await page.locator('[data-testid="placement-job-location"]').first().fill('Bangalore');
    await page.locator('[data-testid="placement-job-create-submit"]').first().click();

    // Back on drive detail
    await expect(page.locator('h1:has-text("Placement Drive Detail")').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator(`text=${JOB_TITLE}`).first()).toBeVisible({ timeout: 10000 });

    // Add eligibility rule
    await page.locator('[data-testid="drive-link-eligibility"]').first().click();
    await expect(page.locator('h1:has-text("Eligibility Rules")').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="add-eligibility-rule"]').first().click();
    await page.locator('[data-testid="eligibility-rule-name"]').first().fill('Minimum CGPA rule');
    await page.locator('[data-testid="eligibility-rule-cgpa"]').first().fill('7');
    await page.locator('[data-testid="eligibility-rule-backlogs"]').first().fill('1');
    await page.locator('[data-testid="eligibility-rule-save"]').first().click();
    await expect(page.locator('text=Minimum CGPA rule').first()).toBeVisible({ timeout: 10000 });

    // Publish drive
    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');
    await waitForAppReady();
    const driveRow = page.locator(`tr:has-text("${DRIVE_TITLE}")`).first();
    await expect(driveRow).toBeVisible({ timeout: 10000 });
    await driveRow.locator('text=View').first().click();
    await publishDrive(page);
  });

  test('student completes profile and applies to drive', async ({ page }) => {
    await loginAs(page, 'student');

    // Save placement profile
    await page.goto(`${BASE_URL}/placement/profile`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="placement-profile-edit"]').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="placement-profile-edit"]').first().click();
    await page.locator('input[name="cgpa"]').first().fill('8.5');
    await page.locator('select[name="backlog_status"]').first().selectOption('none');
    await page.locator('[data-testid="placement-profile-save"]').first().click();
    await expect(page.locator('[data-testid="placement-profile-edit"]').first()).toBeVisible({ timeout: 15000 });

    // Browse drives and apply
    await page.goto(`${BASE_URL}/placement/drives`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="student-placement-drives"]').first()).toBeVisible({ timeout: 10000 });
    const driveCard = page.locator(`div:has-text("${DRIVE_TITLE}")`).first();
    await expect(driveCard).toBeVisible({ timeout: 10000 });
    const applyButton = driveCard.locator(`button:has-text("Apply")`).first();
    await expect(applyButton).toBeVisible({ timeout: 10000 });
    await applyButton.click();
    await expect(driveCard.locator(`button:has-text("Applied")`).first()).toBeVisible({ timeout: 10000 });
  });

  test('placement_officer reviews applicant, schedules interview, records feedback, creates offer', async ({ page }) => {
    await loginAs(page, 'placementOfficer');

    // Open drive applicants
    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');
    const driveRow = page.locator(`tr:has-text("${DRIVE_TITLE}")`).first();
    await expect(driveRow).toBeVisible({ timeout: 10000 });
    await driveRow.locator('text=View').first().click();
    await page.locator('[data-testid="drive-link-applicants"]').first().click();
    await expect(page.locator('h1:has-text("Applicants")').first().or(page.locator('text=Applicants').first())).toBeVisible({ timeout: 10000 });

    // Review and shortlist
    const applicantRow = page.locator(`tr:has-text("${JOB_TITLE}")`).first();
    await expect(applicantRow).toBeVisible({ timeout: 10000 });
    await applicantRow.locator('button:has-text("Review")').first().click();
    await expect(applicantRow.locator('button:has-text("Shortlist")').first()).toBeVisible({ timeout: 10000 });
    await applicantRow.locator('button:has-text("Shortlist")').first().click();
    await expect(applicantRow.locator('button:has-text("Schedule")').first()).toBeVisible({ timeout: 10000 });

    // Schedule interview
    await applicantRow.locator('button:has-text("Schedule")').first().click();
    await expect(page.locator('[data-testid="interview-scheduled-at"]').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="interview-scheduled-at"]').first().fill('2026-12-31T10:00');
    await page.locator('[data-testid="interview-schedule-save"]').first().click();
    await expect(applicantRow.locator('button:has-text("Feedback")').first()).toBeVisible({ timeout: 10000 });

    // Record feedback
    await applicantRow.locator('button:has-text("Feedback")').first().click();
    await expect(page.locator('[data-testid="interview-feedback-text"]').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="interview-feedback-text"]').first().fill('Strong technical performance');
    await page.locator('[data-testid="interview-feedback-outcome"]').first().selectOption('offer');
    await page.locator('[data-testid="interview-feedback-save"]').first().click();
    await expect(page.locator('[data-testid="interview-feedback-text"]').first()).not.toBeVisible({ timeout: 10000 });
    await expect(applicantRow.locator('text=Interview Completed').first()).toBeVisible({ timeout: 10000 });

    // Create offer via offers page
    await page.goto(`${BASE_URL}/admin/placement-drives`);
    await page.waitForLoadState('domcontentloaded');
    const driveRow2 = page.locator(`tr:has-text("${DRIVE_TITLE}")`).first();
    await expect(driveRow2).toBeVisible({ timeout: 10000 });
    await driveRow2.locator('text=View').first().click();
    await page.locator('[data-testid="drive-link-offers"]').first().click();
    await expect(page.locator('h1:has-text("Offers")').first()).toBeVisible({ timeout: 10000 });

    const eligibleRow = page.locator(`tr:has-text("${JOB_TITLE}")`).first();
    await expect(eligibleRow).toBeVisible({ timeout: 10000 });
    await eligibleRow.locator('button:has-text("Make Offer")').first().click();
    await expect(page.locator('[data-testid="offer-ctc-input"]').first()).toBeVisible({ timeout: 10000 });
    await page.locator('[data-testid="offer-ctc-input"]').first().fill('1200000');
    await page.locator('[data-testid="offer-role-input"]').first().fill('Software Engineer');
    await page.locator('[data-testid="offer-location-input"]').first().fill('Bangalore');
    await page.locator('[data-testid="offer-joining-date-input"]').first().fill('2026-08-01');
    await page.locator('[data-testid="offer-submit"]').first().click();
    await expect(page.locator('[data-testid="offer-ctc-input"]').first()).not.toBeVisible({ timeout: 10000 });
    await expect(page.locator('text=No offers created yet').first()).not.toBeVisible({ timeout: 15000 });
    await expect(page.locator('th:has-text("Role")').first()).toBeVisible({ timeout: 15000 });
    await expect(page.locator('text=Software Engineer').first()).toBeVisible({ timeout: 15000 });
    await expect(page.locator('text=sent').first().or(page.locator('text=Sent').first())).toBeVisible({ timeout: 15000 });
  });

  test('student accepts placement offer', async ({ page }) => {
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/placement/status`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="student-placement-status"]').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator('text=Placement Offers').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator('text=Software Engineer').first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator('text=₹12,00,000').first()).toBeVisible({ timeout: 10000 });
    await page.locator('button:has-text("Accept")').first().click();
    await page.locator('button:has-text("Yes, Accept")').first().click();
    await expect(page.locator('text=Offer Accepted').first()).toBeVisible({ timeout: 10000 });
  });
});
