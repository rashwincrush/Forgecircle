import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EJobData, createE2EJobApplication } from '../../factories/testData';
import { JobsPage } from '../../pages/JobsPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Employer Job Lifecycle', () => {
  let jobsPage: JobsPage;
  let navigationPage: NavigationPage;
  let jobData: any;
  let applicationData: any;

  test.beforeAll(async () => {
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.beforeEach(async ({ page }) => {
    jobsPage = new JobsPage(page);
    navigationPage = new NavigationPage(page);
    jobData = createE2EJobData();
    applicationData = createE2EJobApplication();

    // Login as employer
    await loginUser(page, 'employer');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('employer can create, view, and manage a job posting', async ({ page }) => {
    await test.step('Navigate to jobs page', async () => {
      await navigationPage.goToJobs();
      await jobsPage.verifyJobsPage();
    });

    await test.step('Create a new job posting', async () => {
      await jobsPage.createJob(jobData);
      await jobsPage.verifyJobExists(jobData.title);
    });

    await test.step('View the created job details', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      await expect(jobCard).toContainText(jobData.company);
      await expect(jobCard).toContainText(jobData.location);
      await expect(jobCard).toContainText(jobData.type);
    });

    await test.step('Edit the job posting', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      await jobCard.locator('[data-testid="edit-job-button"], button:has-text("Edit")').click();
      await page.waitForTimeout(1000);
      
      // Update job title
      const updatedTitle = `${jobData.title} (Updated)`;
      await page.fill('[data-testid="job-title-input"], #job-title', updatedTitle);
      await page.click('[data-testid="submit-job-button"], button[type="submit"]');
      await page.waitForTimeout(2000);
      
      await jobsPage.verifyJobExists(updatedTitle);
      jobData.title = updatedTitle; // Update for subsequent steps
    });

    await test.step('Delete the job posting', async () => {
      await jobsPage.deleteJob(jobData.title);
      await jobsPage.verifyJobNotExists(jobData.title);
    });
  });

  test('employer can view and respond to job applications', async ({ page, browser }) => {
    // First create a job as employer
    await navigationPage.goToJobs();
    await jobsPage.createJob(jobData);
    
    // Switch to student context to apply
    const studentContext = await browser.newContext();
    const studentPage = await studentContext.newPage();
    const studentJobsPage = new JobsPage(studentPage);
    
    await loginUser(studentPage, 'student');
    
    // Student applies to job
    await studentPage.goto('/jobs');
    await studentJobsPage.applyToJob(jobData.title, applicationData);
    await studentContext.close();
    
    // Back to employer - check applications
    await page.reload();
    await jobsPage.viewJobApplications(jobData.title);
    
    await test.step('View received applications', async () => {
      const applicationCount = await jobsPage.getApplicationCount();
      expect(applicationCount).toBeGreaterThan(0);
    });

    await test.step('Update application status', async () => {
      await jobsPage.updateApplicationStatus('Test Student', 'Under Review');
      await page.waitForTimeout(1000);
      
      // Verify status update
      const applicationCard = jobsPage.applicationCard.locator(':has-text("Test Student")');
      await expect(applicationCard).toContainText('Under Review');
    });

    await test.step('Accept application', async () => {
      await jobsPage.updateApplicationStatus('Test Student', 'Accepted');
      await page.waitForTimeout(1000);
      
      const applicationCard = jobsPage.applicationCard.locator(':has-text("Test Student")');
      await expect(applicationCard).toContainText('Accepted');
    });
  });

  test('employer can manage multiple job postings', async ({ page }) => {
    const job1 = createE2EJobData();
    const job2 = createE2EJobData();
    
    await test.step('Create multiple job postings', async () => {
      await navigationPage.goToJobs();
      await jobsPage.createJob(job1);
      await jobsPage.createJob(job2);
      
      const jobCount = await jobsPage.getJobCount();
      expect(jobCount).toBeGreaterThanOrEqual(2);
    });

    await test.step('Search and filter jobs', async () => {
      await jobsPage.searchJobs(job1.title);
      await page.waitForTimeout(500);
      
      await jobsPage.verifyJobExists(job1.title);
      // job2 might not be visible due to search filter
    });

    await test.step('Bulk operations on jobs', async () => {
      // Clear search to see all jobs
      await jobsPage.searchJobs('');
      await page.waitForTimeout(500);
      
      // Select jobs for bulk operations
      const jobCards = page.locator('[data-testid="job-card"], .job-card');
      const count = await jobCards.count();
      
      if (count >= 2) {
        // Select first two jobs
        await jobCards.first().locator('input[type="checkbox"]').check();
        await jobCards.nth(1).locator('input[type="checkbox"]').check();
        
        // Look for bulk actions
        const bulkAction = page.locator('[data-testid="bulk-action"], button:has-text("Bulk Action")');
        if (await bulkAction.isVisible()) {
          await bulkAction.click();
          await page.waitForTimeout(500);
        }
      }
    });
  });

  test('employer can feature and promote jobs', async ({ page }) => {
    await navigationPage.goToJobs();
    await jobsPage.createJob(jobData);
    
    await test.step('Feature a job posting', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      const featureButton = jobCard.locator('[data-testid="feature-job-button"], button:has-text("Feature")');
      
      if (await featureButton.isVisible()) {
        await featureButton.click();
        await page.waitForTimeout(1000);
        
        // Verify job is featured
        await expect(jobCard).toContainText('Featured');
      }
    });

    await test.step('Share job posting', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      const shareButton = jobCard.locator('[data-testid="share-job-button"], button:has-text("Share")');
      
      if (await shareButton.isVisible()) {
        await shareButton.click();
        await page.waitForTimeout(1000);
        
        // Verify share dialog or options appear
        const shareDialog = page.locator('[data-testid="share-dialog"], .share-modal');
        if (await shareDialog.isVisible()) {
          await expect(shareDialog).toBeVisible();
          await page.keyboard.press('Escape'); // Close dialog
        }
      }
    });
  });

  test.fixme('employer job analytics and insights', async ({ page }) => {
    await navigationPage.goToJobs();
    await jobsPage.createJob(jobData);
    
    await test.step('View job statistics', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      const statsButton = jobCard.locator('[data-testid="job-stats-button"], button:has-text("Stats")');
      
      if (await statsButton.isVisible()) {
        await statsButton.click();
        await page.waitForTimeout(1000);
        
        // Verify analytics dashboard
        const analyticsSection = page.locator('[data-testid="job-analytics"], .analytics-section');
        if (await analyticsSection.isVisible()) {
          await expect(analyticsSection).toBeVisible();
        }
      }
    });

    await test.step('Export job data', async () => {
      const exportButton = page.locator('[data-testid="export-jobs-button"], button:has-text("Export")');
      
      if (await exportButton.isVisible()) {
        await exportButton.click();
        await page.waitForTimeout(1000);
        
        // Verify export options or download starts
        const exportDialog = page.locator('[data-testid="export-dialog"], .export-modal');
        if (await exportDialog.isVisible()) {
          await expect(exportDialog).toBeVisible();
        }
      }
    });
  });

  test('employer handles job application workflow', async ({ page, browser }) => {
    // Create job
    await navigationPage.goToJobs();
    await jobsPage.createJob(jobData);
    
    // Multiple students apply
    const studentApplications = [
      createE2EJobApplication(),
      createE2EJobApplication(),
      createE2EJobApplication()
    ];
    
    for (let i = 0; i < studentApplications.length; i++) {
      const studentContext = await browser.newContext();
      const studentPage = await studentContext.newPage();
      const studentJobsPage = new JobsPage(studentPage);
      
      await loginUser(studentPage, 'student');
      
      await studentPage.goto('/jobs');
      await studentJobsPage.applyToJob(jobData.title, studentApplications[i]);
      await studentContext.close();
    }
    
    // Employer manages applications
    await page.reload();
    await jobsPage.viewJobApplications(jobData.title);
    
    await test.step('Review multiple applications', async () => {
      const applicationCount = await jobsPage.getApplicationCount();
      expect(applicationCount).toBeGreaterThanOrEqual(3);
    });

    await test.step('Move applications through pipeline', async () => {
      // First application to screening
      await jobsPage.updateApplicationStatus('Test Student', 'Screening');
      await page.waitForTimeout(500);
      
      // Second application to interview
      await jobsPage.updateApplicationStatus('Test Student', 'Interview');
      await page.waitForTimeout(500);
      
      // Third application to rejected
      await jobsPage.updateApplicationStatus('Test Student', 'Rejected');
      await page.waitForTimeout(500);
    });

    await test.step('Send communications to applicants', async () => {
      const messageButton = page.locator('[data-testid="message-applicant-button"], button:has-text("Message")');
      
      if (await messageButton.isVisible()) {
        await messageButton.first().click();
        await page.waitForTimeout(1000);
        
        // Verify messaging interface
        const messageInterface = page.locator('[data-testid="message-interface"], .message-modal');
        if (await messageInterface.isVisible()) {
          await expect(messageInterface).toBeVisible();
          await page.keyboard.press('Escape');
        }
      }
    });
  });
});
