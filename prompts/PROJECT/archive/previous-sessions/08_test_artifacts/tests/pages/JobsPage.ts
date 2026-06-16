import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';
import { E2EJobData, E2EJobApplication } from '../factories/testData';

export class JobsPage extends BasePage {
  // Jobs listing elements
  get jobsList() {
    return this.page.locator('[data-testid="jobs-list"], .jobs-list');
  }

  get jobCard() {
    return this.page.locator('[data-testid="job-card"], .job-card');
  }

  get searchInput() {
    return this.page.locator('[data-testid="jobs-search-input"], #job-search');
  }

  get filterButton() {
    return this.page.locator('[data-testid="jobs-filter-button"], button:has-text("Filter")');
  }

  get createJobButton() {
    return this.page.locator('[data-testid="create-job-button"], button:has-text("Post Job")');
  }

  get applyJobButton() {
    return this.page.locator('[data-testid="apply-job-button"], button:has-text("Apply")');
  }

  get saveJobButton() {
    return this.page.locator('[data-testid="save-job-button"], button:has-text("Save")');
  }

  // Job creation form elements
  get jobTitleInput() {
    return this.page.locator('[data-testid="job-title-input"], #job-title, input[name="title"]');
  }

  get jobDescriptionInput() {
    return this.page.locator('[data-testid="job-description-input"], #job-description, textarea[name="description"]');
  }

  get jobLocationInput() {
    return this.page.locator('[data-testid="job-location-input"], #job-location');
  }

  get jobTypeSelect() {
    return this.page.locator('[data-testid="job-type-select"], select[name="type"]');
  }

  get jobSalaryInput() {
    return this.page.locator('[data-testid="job-salary-input"], #job-salary');
  }

  get jobCompanyInput() {
    return this.page.locator('[data-testid="job-company-input"], #job-company');
  }

  get jobDepartmentInput() {
    return this.page.locator('[data-testid="job-department-input"], #job-department');
  }

  get jobExperienceLevelSelect() {
    return this.page.locator('[data-testid="job-experience-level-select"], select[name="experience_level"]');
  }

  get jobSkillsInput() {
    return this.page.locator('[data-testid="job-skills-input"], #job-skills');
  }

  get jobDeadlineInput() {
    return this.page.locator('[data-testid="job-deadline-input"], #application-deadline');
  }

  get remoteAllowedCheckbox() {
    return this.page.locator('[data-testid="remote-allowed-checkbox"], input[name="remote_allowed"]');
  }

  get submitJobButton() {
    return this.page.locator('[data-testid="submit-job-button"], button[type="submit"]:has-text("Post Job")');
  }

  // Job application form elements
  get coverLetterInput() {
    return this.page.locator('[data-testid="cover-letter-input"], #cover-letter, textarea[name="cover_letter"]');
  }

  get resumeUrlInput() {
    return this.page.locator('[data-testid="resume-url-input"], #resume-url, input[name="resume_url"]');
  }

  get portfolioUrlInput() {
    return this.page.locator('[data-testid="portfolio-url-input"], #portfolio-url, input[name="portfolio_url"]');
  }

  get githubUrlInput() {
    return this.page.locator('[data-testid="github-url-input"], #github-url, input[name="github_url"]');
  }

  get linkedinUrlInput() {
    return this.page.locator('[data-testid="linkedin-url-input"], #linkedin-url, input[name="linkedin_url"]');
  }

  get salaryExpectationInput() {
    return this.page.locator('[data-testid="salary-expectation-input"], #salary-expectation, input[name="salary_expectation"]');
  }

  get availableStartDateInput() {
    return this.page.locator('[data-testid="available-start-date-input"], #available-start-date, input[name="available_start_date"]');
  }

  get submitApplicationButton() {
    return this.page.locator('[data-testid="submit-application-button"], button[type="submit"]:has-text("Submit Application")');
  }

  // Job management elements
  get editJobButton() {
    return this.page.locator('[data-testid="edit-job-button"], button:has-text("Edit")');
  }

  get deleteJobButton() {
    return this.page.locator('[data-testid="delete-job-button"], button:has-text("Delete")');
  }

  get applicationsTab() {
    return this.page.locator('[data-testid="applications-tab"], button:has-text("Applications")');
  }

  get applicationCard() {
    return this.page.locator('[data-testid="application-card"], .application-card');
  }

  get applicationStatusSelect() {
    return this.page.locator('[data-testid="application-status-select"], select[name="status"]');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/jobs');
    await this.waitForPageLoad();
  }

  async verifyJobsPage() {
    await expect(this.jobsList).toBeVisible({ timeout: 10_000 });
  }

  async searchJobs(query: string) {
    await this.searchInput.fill(query);
    await this.page.waitForTimeout(500); // Wait for search results
  }

  async clickCreateJob() {
    await this.createJobButton.click();
    await this.waitForPageLoad();
  }

  async fillJobForm(jobData: E2EJobData) {
    await this.jobTitleInput.fill(jobData.title);
    await this.jobDescriptionInput.fill(jobData.description);
    await this.jobLocationInput.fill(jobData.location);
    
    if (await this.jobTypeSelect.isVisible()) {
      await this.jobTypeSelect.selectOption(jobData.type);
    }
    
    await this.jobSalaryInput.fill(jobData.salary);
    await this.jobCompanyInput.fill(jobData.company);
    
    if (await this.jobDepartmentInput.isVisible()) {
      await this.jobDepartmentInput.fill(jobData.department || '');
    }
    
    if (await this.jobExperienceLevelSelect.isVisible()) {
      await this.jobExperienceLevelSelect.selectOption(jobData.experience_level);
    }
    
    if (await this.jobSkillsInput.isVisible()) {
      await this.jobSkillsInput.fill(jobData.skills.join(', '));
    }
    
    if (await this.jobDeadlineInput.isVisible()) {
      await this.jobDeadlineInput.fill(jobData.application_deadline);
    }
    
    if (jobData.remote_allowed && await this.remoteAllowedCheckbox.isVisible()) {
      await this.remoteAllowedCheckbox.check();
    }
  }

  async submitJob() {
    await this.submitJobButton.click();
    await this.page.waitForTimeout(2000);
  }

  async createJob(jobData: E2EJobData) {
    await this.clickCreateJob();
    await this.fillJobForm(jobData);
    await this.submitJob();
    await this.waitForSuccessMessage();
  }

  async findJobByTitle(title: string) {
    return this.jobCard.locator(`:has-text("${title}")`);
  }

  async clickApplyToJob(jobTitle: string) {
    const jobCard = await this.findJobByTitle(jobTitle);
    await jobCard.locator(this.applyJobButton).click();
    await this.waitForPageLoad();
  }

  async fillApplicationForm(applicationData: E2EJobApplication) {
    await this.coverLetterInput.fill(applicationData.cover_letter);
    
    if (await this.resumeUrlInput.isVisible()) {
      await this.resumeUrlInput.fill(applicationData.resume_url || '');
    }
    
    if (await this.portfolioUrlInput.isVisible()) {
      await this.portfolioUrlInput.fill(applicationData.portfolio_url || '');
    }
    
    if (await this.githubUrlInput.isVisible()) {
      await this.githubUrlInput.fill(applicationData.github_url || '');
    }
    
    if (await this.linkedinUrlInput.isVisible()) {
      await this.linkedinUrlInput.fill(applicationData.linkedin_url || '');
    }
    
    if (await this.salaryExpectationInput.isVisible()) {
      await this.salaryExpectationInput.fill(applicationData.salary_expectation || '');
    }
    
    if (await this.availableStartDateInput.isVisible()) {
      await this.availableStartDateInput.fill(applicationData.available_start_date);
    }
  }

  async submitApplication() {
    await this.submitApplicationButton.click();
    await this.page.waitForTimeout(2000);
  }

  async applyToJob(jobTitle: string, applicationData: E2EJobApplication) {
    await this.clickApplyToJob(jobTitle);
    await this.fillApplicationForm(applicationData);
    await this.submitApplication();
    await this.waitForSuccessMessage();
  }

  async viewJobApplications(jobTitle: string) {
    const jobCard = await this.findJobByTitle(jobTitle);
    await jobCard.locator(this.editJobButton).click();
    await this.applicationsTab.click();
    await this.waitForPageLoad();
  }

  async updateApplicationStatus(applicantName: string, newStatus: string) {
    const applicationCard = this.applicationCard.locator(`:has-text("${applicantName}")`);
    await applicationCard.locator(this.applicationStatusSelect).selectOption(newStatus);
    await this.page.waitForTimeout(1000);
  }

  async verifyJobExists(title: string) {
    const jobCard = await this.findJobByTitle(title);
    await expect(jobCard).toBeVisible();
  }

  async verifyJobNotExists(title: string) {
    const jobCard = await this.findJobByTitle(title);
    await expect(jobCard).not.toBeVisible();
  }

  async verifyApplicationExists(applicantName: string) {
    const applicationCard = this.applicationCard.locator(`:has-text("${applicantName}")`);
    await expect(applicationCard).toBeVisible();
  }

  async getJobCount() {
    return await this.jobCard.count();
  }

  async getApplicationCount() {
    return await this.applicationCard.count();
  }
}
