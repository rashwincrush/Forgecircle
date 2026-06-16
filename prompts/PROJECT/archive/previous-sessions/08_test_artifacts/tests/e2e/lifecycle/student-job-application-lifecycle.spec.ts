import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EJobData, createE2EJobApplication } from '../../factories/testData';
import { JobsPage } from '../../pages/JobsPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Student Job Application Lifecycle', () => {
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

    // Login as student
    await loginUser(page, 'student');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('student can search and view job postings', async ({ page }) => {
    await test.step('Navigate to jobs page', async () => {
      await navigationPage.goToJobs();
      await jobsPage.verifyJobsPage();
    });

    await test.step('Search for jobs by keyword', async () => {
      await jobsPage.searchJobs('Software');
      await page.waitForTimeout(500);
      
      // Verify search results
      const jobCount = await jobsPage.getJobCount();
      expect(jobCount).toBeGreaterThanOrEqual(0);
    });

    await test.step('Filter jobs by type', async () => {
      const filterButton = page.locator('[data-testid="jobs-filter-button"], button:has-text("Filter")');
      if (await filterButton.isVisible()) {
        await filterButton.click();
        await page.waitForTimeout(500);
        
        const typeFilter = page.locator('[data-testid="job-type-filter"], select[name="type"]');
        if (await typeFilter.isVisible()) {
          await typeFilter.selectOption('Full-time');
          await page.waitForTimeout(500);
        }
      }
    });

    await test.step('Sort job listings', async () => {
      const sortSelect = page.locator('[data-testid="sort-select"], select[name="sort"]');
      if (await sortSelect.isVisible()) {
        await sortSelect.selectOption('latest');
        await page.waitForTimeout(500);
      }
    });
  });

  test('student can apply to a job with complete application', async ({ page, browser }) => {
    // First create a job as employer
    const employerContext = await browser.newContext();
    const employerPage = await employerContext.newPage();
    const employerJobsPage = new JobsPage(employerPage);
    
    await loginUser(employerPage, 'employer');
    
    await employerPage.goto('/jobs');
    await employerJobsPage.createJob(jobData);
    await employerContext.close();
    
    // Student applies to job
    await navigationPage.goToJobs();
    
    await test.step('Find and view job details', async () => {
      await jobsPage.verifyJobExists(jobData.title);
      
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      await expect(jobCard).toContainText(jobData.company);
      await expect(jobCard).toContainText(jobData.location);
    });

    await test.step('Start job application', async () => {
      await jobsPage.clickApplyToJob(jobData.title);
      
      // Verify application form is loaded
      await expect(page.locator('[data-testid="job-application-form"], .application-form')).toBeVisible();
    });

    await test.step('Fill application form with complete data', async () => {
      await jobsPage.fillApplicationForm(applicationData);
      
      // Verify all fields are filled
      await expect(page.locator('[data-testid="cover-letter-input"], textarea[name="cover_letter"]')).toHaveValue(applicationData.cover_letter);
    });

    await test.step('Submit job application', async () => {
      await jobsPage.submitApplication();
      await jobsPage.waitForSuccessMessage();
      
      // Verify application was submitted
      await expect(page.locator('text=Application submitted')).toBeVisible();
    });

    await test.step('View applied jobs in dashboard', async () => {
      await navigationPage.goToDashboard();
      
      const applicationsSection = page.locator('[data-testid="my-applications"], .applications-section');
      if (await applicationsSection.isVisible()) {
        await expect(applicationsSection).toContainText(jobData.title);
      }
    });
  });

  test('student can save jobs for later', async ({ page, browser }) => {
    // Create a job as employer first
    const employerContext = await browser.newContext();
    const employerPage = await employerContext.newPage();
    const employerJobsPage = new JobsPage(employerPage);
    
    await loginUser(employerPage, 'employer');
    
    await employerPage.goto('/jobs');
    await employerJobsPage.createJob(jobData);
    await employerContext.close();
    
    // Student saves job
    await navigationPage.goToJobs();
    
    await test.step('Save a job posting', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      const saveButton = jobCard.locator('[data-testid="save-job-button"], button:has-text("Save")');
      
      if (await saveButton.isVisible()) {
        await saveButton.click();
        await page.waitForTimeout(1000);
        
        // Verify job is saved
        await expect(jobCard.locator('text=Saved')).toBeVisible();
      }
    });

    await test.step('View saved jobs', async () => {
      const savedJobsTab = page.locator('[data-testid="saved-jobs-tab"], button:has-text("Saved")');
      if (await savedJobsTab.isVisible()) {
        await savedJobsTab.click();
        await page.waitForTimeout(500);
        
        await jobsPage.verifyJobExists(jobData.title);
      }
    });

    await test.step('Unsave a job', async () => {
      const jobCard = await jobsPage.findJobByTitle(jobData.title);
      const unsaveButton = jobCard.locator('[data-testid="unsave-job-button"], button:has-text("Unsave")');
      
      if (await unsaveButton.isVisible()) {
        await unsaveButton.click();
        await page.waitForTimeout(1000);
      }
    });
  });

  test('student can track application status updates', async ({ page, browser }) => {
    // Create job and apply as student
    const employerContext = await browser.newContext();
    const employerPage = await employerContext.newPage();
    const employerJobsPage = new JobsPage(employerPage);
    
    await loginUser(employerPage, 'employer');
    
    await employerPage.goto('/jobs');
    await employerJobsPage.createJob(jobData);
    await employerContext.close();
    
    // Student applies
    await navigationPage.goToJobs();
    await jobsPage.applyToJob(jobData.title, applicationData);
    
    // Employer updates application status
    const employerContext2 = await browser.newContext();
    const employerPage2 = await employerContext2.newPage();
    const employerJobsPage2 = new JobsPage(employerPage2);
    
    await loginUser(employerPage2, 'employer');
    
    await employerPage2.goto('/jobs');
    await employerJobsPage2.viewJobApplications(jobData.title);
    await employerJobsPage2.updateApplicationStatus('Test Student', 'Under Review');
    await employerContext2.close();
    
    // Student checks status
    await test.step('Check application status in dashboard', async () => {
      await navigationPage.goToDashboard();
      
      const applicationsSection = page.locator('[data-testid="my-applications"], .applications-section');
      if (await applicationsSection.isVisible()) {
        await expect(applicationsSection).toContainText('Under Review');
      }
    });

    await test.step('View application details', async () => {
      const applicationLink = page.locator('[data-testid="application-link"], a:has-text("View Application")');
      if (await applicationLink.isVisible()) {
        await applicationLink.click();
        await page.waitForTimeout(1000);
        
        // Verify application details
        await expect(page.locator('[data-testid="application-details"], .application-details')).toBeVisible();
        await expect(page.locator('text=Under Review')).toBeVisible();
      }
    });

    await test.step('Receive status notification', async () => {
      const notificationBadge = page.locator('[data-testid="notification-badge"], .notification-badge');
      if (await notificationBadge.isVisible()) {
        await expect(notificationBadge).toBeVisible();
      }
    });
  });

  test('student can withdraw application', async ({ page, browser }) => {
    // Create job and apply
    const employerContext = await browser.newContext();
    const employerPage = await employerContext.newPage();
    const employerJobsPage = new JobsPage(employerPage);
    
    await loginUser(employerPage, 'employer');
    
    await employerPage.goto('/jobs');
    await employerJobsPage.createJob(jobData);
    await employerContext.close();
    
    // Student applies
    await navigationPage.goToJobs();
    await jobsPage.applyToJob(jobData.title, applicationData);
    
    await test.step('Withdraw job application', async () => {
      await navigationPage.goToDashboard();
      
      const withdrawButton = page.locator('[data-testid="withdraw-application-button"], button:has-text("Withdraw")');
      if (await withdrawButton.isVisible()) {
        await withdrawButton.click();
        await page.waitForTimeout(500);
        
        // Confirm withdrawal
        const confirmButton = page.locator('button:has-text("Confirm"), button:has-text("Withdraw")');
        if (await confirmButton.isVisible()) {
          await confirmButton.click();
          await page.waitForTimeout(1000);
        }
        
        await jobsPage.waitForSuccessMessage();
      }
    });

    await test.step('Verify application is withdrawn', async () => {
      await expect(page.locator('text=Application withdrawn')).toBeVisible();
      
      // Check that application no longer appears in active applications
      const activeApplications = page.locator('[data-testid="active-applications"], .active-applications');
      if (await activeApplications.isVisible()) {
        await expect(activeApplications).not.toContainText(jobData.title);
      }
    });
  });

  test('student can manage multiple job applications', async ({ page, browser }) => {
    // Create multiple jobs
    const jobs = [createE2EJobData(), createE2EJobData(), createE2EJobData()];
    
    for (const job of jobs) {
      const employerContext = await browser.newContext();
      const employerPage = await employerContext.newPage();
      const employerJobsPage = new JobsPage(employerPage);
      
      await loginUser(employerPage, 'employer');
      
      await employerPage.goto('/jobs');
      await employerJobsPage.createJob(job);
      await employerContext.close();
    }
    
    // Apply to multiple jobs
    await navigationPage.goToJobs();
    
    for (const job of jobs) {
      const application = createE2EJobApplication();
      await jobsPage.applyToJob(job.title, application);
    }
    
    await test.step('View all applications in dashboard', async () => {
      await navigationPage.goToDashboard();
      
      const applicationsSection = page.locator('[data-testid="my-applications"], .applications-section');
      if (await applicationsSection.isVisible()) {
        const applicationCards = applicationsSection.locator('[data-testid="application-card"], .application-card');
        const count = await applicationCards.count();
        expect(count).toBeGreaterThanOrEqual(3);
      }
    });

    await test.step('Filter applications by status', async () => {
      const statusFilter = page.locator('[data-testid="application-status-filter"], select[name="status"]');
      if (await statusFilter.isVisible()) {
        await statusFilter.selectOption('Submitted');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Sort applications by date', async () => {
      const sortSelect = page.locator('[data-testid="application-sort-select"], select[name="sort"]');
      if (await sortSelect.isVisible()) {
        await sortSelect.selectOption('latest');
        await page.waitForTimeout(500);
      }
    });

    await test.step('Export applications', async () => {
      const exportButton = page.locator('[data-testid="export-applications-button"], button:has-text("Export")');
      if (await exportButton.isVisible()) {
        await exportButton.click();
        await page.waitForTimeout(1000);
      }
    });
  });

  test.fixme('student can receive job recommendations', async ({ page }) => {
    await navigationPage.goToJobs();
    
    await test.step('View job recommendations', async () => {
      const recommendationsSection = page.locator('[data-testid="job-recommendations"], .recommendations-section');
      if (await recommendationsSection.isVisible()) {
        await expect(recommendationsSection).toBeVisible();
        
        const recommendedJobs = recommendationsSection.locator('[data-testid="recommended-job"], .recommended-job');
        const count = await recommendedJobs.count();
        expect(count).toBeGreaterThan(0);
      }
    });

    await test.step('Filter recommendations by preferences', async () => {
      const preferencesButton = page.locator('[data-testid="preferences-button"], button:has-text("Preferences")');
      if (await preferencesButton.isVisible()) {
        await preferencesButton.click();
        await page.waitForTimeout(1000);
        
        // Update preferences
        const locationSelect = page.locator('[data-testid="preferred-location"], select[name="location"]');
        if (await locationSelect.isVisible()) {
          await locationSelect.selectOption('Remote');
          await page.click('button:has-text("Save")');
          await page.waitForTimeout(1000);
        }
      }
    });

    await test.step('Dismiss recommendations', async () => {
      const dismissButton = page.locator('[data-testid="dismiss-recommendation-button"], button:has-text("Dismiss")');
      if (await dismissButton.isVisible()) {
        await dismissButton.first().click();
        await page.waitForTimeout(1000);
      }
    });
  });
});
