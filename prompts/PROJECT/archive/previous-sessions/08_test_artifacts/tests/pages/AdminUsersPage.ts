import { Page, expect } from '@playwright/test';
import { BasePage } from './BasePage';

export class AdminUsersPage extends BasePage {
  // Admin navigation
  get adminDashboard() {
    return this.page.locator('[data-testid="admin-dashboard"], .admin-dashboard');
  }

  get usersManagementTab() {
    return this.page.locator('[data-testid="users-management-tab"], button:has-text("Users")');
  }

  get jobsManagementTab() {
    return this.page.locator('[data-testid="jobs-management-tab"], button:has-text("Jobs")');
  }

  get eventsManagementTab() {
    return this.page.locator('[data-testid="events-management-tab"], button:has-text("Events")');
  }

  get groupsManagementTab() {
    return this.page.locator('[data-testid="groups-management-tab"], button:has-text("Groups")');
  }

  get reportsTab() {
    return this.page.locator('[data-testid="reports-tab"], button:has-text("Reports")');
  }

  // Users management elements
  get usersList() {
    return this.page.locator('[data-testid="users-list"], .users-list, .admin-users-list');
  }

  get userRow() {
    return this.page.locator('[data-testid="user-row"], .user-row, .admin-user-row');
  }

  get searchUsersInput() {
    return this.page.locator('[data-testid="search-users-input"], #admin-search-users');
  }

  get filterUsersButton() {
    return this.page.locator('[data-testid="filter-users-button"], button:has-text("Filter Users")');
  }

  get approveUserButton() {
    return this.page.locator('[data-testid="approve-user-button"], button:has-text("Approve")');
  }

  get rejectUserButton() {
    return this.page.locator('[data-testid="reject-user-button"], button:has-text("Reject")');
  }

  get suspendUserButton() {
    return this.page.locator('[data-testid="suspend-user-button"], button:has-text("Suspend")');
  }

  get activateUserButton() {
    return this.page.locator('[data-testid="activate-user-button"], button:has-text("Activate")');
  }

  get editUserButton() {
    return this.page.locator('[data-testid="edit-user-button"], button:has-text("Edit")');
  }

  get viewUserButton() {
    return this.page.locator('[data-testid="view-user-button"], button:has-text("View")');
  }

  get deleteUserButton() {
    return this.page.locator('[data-testid="delete-user-button"], button:has-text("Delete")');
  }

  // User filters
  get roleFilter() {
    return this.page.locator('[data-testid="role-filter"], select[name="role"]');
  }

  get statusFilter() {
    return this.page.locator('[data-testid="status-filter"], select[name="status"]');
  }

  get graduationYearFilter() {
    return this.page.locator('[data-testid="graduation-year-filter"], select[name="graduation_year"]');
  }

  get verificationStatusFilter() {
    return this.page.locator('[data-testid="verification-status-filter"], select[name="verification_status"]');
  }

  // User edit modal elements
  get userRoleSelect() {
    return this.page.locator('[data-testid="user-role-select"], select[name="role"]');
  }

  get userStatusSelect() {
    return this.page.locator('[data-testid="user-status-select"], select[name="status"]');
  }

  get userNotesInput() {
    return this.page.locator('[data-testid="user-notes-input"], textarea[name="admin_notes"]');
  }

  get saveUserButton() {
    return this.page.locator('[data-testid="save-user-button"], button[type="submit"]:has-text("Save")');
  }

  // Jobs management elements
  get jobsList() {
    return this.page.locator('[data-testid="admin-jobs-list"], .admin-jobs-list');
  }

  get jobRow() {
    return this.page.locator('[data-testid="admin-job-row"], .admin-job-row');
  }

  get approveJobButton() {
    return this.page.locator('[data-testid="approve-job-button"], button:has-text("Approve Job")');
  }

  get rejectJobButton() {
    return this.page.locator('[data-testid="reject-job-button"], button:has-text("Reject Job")');
  }

  get featureJobButton() {
    return this.page.locator('[data-testid="feature-job-button"], button:has-text("Feature")');
  }

  get editJobButton() {
    return this.page.locator('[data-testid="admin-edit-job-button"], button:has-text("Edit Job")');
  }

  get deleteJobButton() {
    return this.page.locator('[data-testid="admin-delete-job-button"], button:has-text("Delete Job")');
  }

  // Page methods
  async navigate() {
    await this.page.goto('/admin');
    await this.waitForPageLoad();
  }

  async verifyAdminPage() {
    await expect(this.adminDashboard).toBeVisible({ timeout: 10_000 });
  }

  async navigateToUsersManagement() {
    await this.usersManagementTab.click();
    await this.waitForPageLoad();
  }

  async navigateToJobsManagement() {
    await this.jobsManagementTab.click();
    await this.waitForPageLoad();
  }

  async navigateToEventsManagement() {
    await this.eventsManagementTab.click();
    await this.waitForPageLoad();
  }

  async navigateToGroupsManagement() {
    await this.groupsManagementTab.click();
    await this.waitForPageLoad();
  }

  async navigateToReports() {
    await this.reportsTab.click();
    await this.waitForPageLoad();
  }

  // User management methods
  async searchUsers(query: string) {
    await this.searchUsersInput.fill(query);
    await this.page.waitForTimeout(500);
  }

  async filterUsersByRole(role: string) {
    await this.roleFilter.selectOption(role);
    await this.page.waitForTimeout(500);
  }

  async filterUsersByStatus(status: string) {
    await this.statusFilter.selectOption(status);
    await this.page.waitForTimeout(500);
  }

  async filterUsersByGraduationYear(year: string) {
    await this.graduationYearFilter.selectOption(year);
    await this.page.waitForTimeout(500);
  }

  async filterUsersByVerificationStatus(status: string) {
    await this.verificationStatusFilter.selectOption(status);
    await this.page.waitForTimeout(500);
  }

  async findUserByEmail(email: string) {
    return this.userRow.locator(`:has-text("${email}")`);
  }

  async findUserByName(name: string) {
    return this.userRow.locator(`:has-text("${name}")`);
  }

  async approveUser(email: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.approveUserButton).click();
    await this.page.waitForTimeout(1000);
  }

  async rejectUser(email: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.rejectUserButton).click();
    await this.page.waitForTimeout(1000);
  }

  async suspendUser(email: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.suspendUserButton).click();
    await this.page.waitForTimeout(1000);
  }

  async activateUser(email: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.activateUserButton).click();
    await this.page.waitForTimeout(1000);
  }

  async editUser(email: string, role?: string, status?: string, notes?: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.editUserButton).click();
    await this.page.waitForTimeout(1000);

    if (role && await this.userRoleSelect.isVisible()) {
      await this.userRoleSelect.selectOption(role);
    }

    if (status && await this.userStatusSelect.isVisible()) {
      await this.userStatusSelect.selectOption(status);
    }

    if (notes && await this.userNotesInput.isVisible()) {
      await this.userNotesInput.fill(notes);
    }

    await this.saveUserButton.click();
    await this.page.waitForTimeout(1000);
  }

  async viewUser(email: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.viewUserButton).click();
    await this.waitForPageLoad();
  }

  async deleteUser(email: string) {
    const userRow = await this.findUserByEmail(email);
    await userRow.locator(this.deleteUserButton).click();
    
    // Handle confirmation dialog
    const confirmButton = this.page.locator('button:has-text("Confirm"), button:has-text("Delete")');
    if (await confirmButton.isVisible()) {
      await confirmButton.click();
    }
    
    await this.page.waitForTimeout(2000);
  }

  // Job management methods
  async findJobByTitle(title: string) {
    return this.jobRow.locator(`:has-text("${title}")`);
  }

  async approveJob(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await jobRow.locator(this.approveJobButton).click();
    await this.page.waitForTimeout(1000);
  }

  async rejectJob(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await jobRow.locator(this.rejectJobButton).click();
    await this.page.waitForTimeout(1000);
  }

  async featureJob(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await jobRow.locator(this.featureJobButton).click();
    await this.page.waitForTimeout(1000);
  }

  async deleteJob(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await jobRow.locator(this.deleteJobButton).click();
    
    // Handle confirmation dialog
    const confirmButton = this.page.locator('button:has-text("Confirm"), button:has-text("Delete")');
    if (await confirmButton.isVisible()) {
      await confirmButton.click();
    }
    
    await this.page.waitForTimeout(2000);
  }

  // Verification methods
  async verifyUserExists(email: string) {
    const userRow = await this.findUserByEmail(email);
    await expect(userRow).toBeVisible();
  }

  async verifyUserNotExists(email: string) {
    const userRow = await this.findUserByEmail(email);
    await expect(userRow).not.toBeVisible();
  }

  async verifyUserApproved(email: string) {
    const userRow = await this.findUserByEmail(email);
    await expect(userRow.locator('text=Approved')).toBeVisible();
  }

  async verifyUserRejected(email: string) {
    const userRow = await this.findUserByEmail(email);
    await expect(userRow.locator('text=Rejected')).toBeVisible();
  }

  async verifyUserSuspended(email: string) {
    const userRow = await this.findUserByEmail(email);
    await expect(userRow.locator('text=Suspended')).toBeVisible();
  }

  async verifyUserActive(email: string) {
    const userRow = await this.findUserByEmail(email);
    await expect(userRow.locator('text=Active')).toBeVisible();
  }

  async verifyJobExists(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await expect(jobRow).toBeVisible();
  }

  async verifyJobNotExists(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await expect(jobRow).not.toBeVisible();
  }

  async verifyJobApproved(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await expect(jobRow.locator('text=Approved')).toBeVisible();
  }

  async verifyJobRejected(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await expect(jobRow.locator('text=Rejected')).toBeVisible();
  }

  async verifyJobFeatured(title: string) {
    const jobRow = await this.findJobByTitle(title);
    await expect(jobRow.locator('text=Featured')).toBeVisible();
  }

  // Utility methods
  async getUserCount() {
    return await this.userRow.count();
  }

  async getJobCount() {
    return await this.jobRow.count();
  }

  async getUserInfo(email: string) {
    const userRow = await this.findUserByEmail(email);
    return {
      name: await userRow.locator('.user-name, .name').textContent(),
      email: await userRow.locator('.user-email, .email').textContent(),
      role: await userRow.locator('.user-role, .role').textContent(),
      status: await userRow.locator('.user-status, .status').textContent(),
      graduationYear: await userRow.locator('.graduation-year, .year').textContent(),
      verificationStatus: await userRow.locator('.verification-status, .verified').textContent(),
      joinDate: await userRow.locator('.join-date, .created').textContent(),
    };
  }

  async getJobInfo(title: string) {
    const jobRow = await this.findJobByTitle(title);
    return {
      title: await jobRow.locator('.job-title, .title').textContent(),
      company: await jobRow.locator('.company, .employer').textContent(),
      postedBy: await jobRow.locator('.posted-by, .poster').textContent(),
      status: await jobRow.locator('.job-status, .status').textContent(),
      postedDate: await jobRow.locator('.posted-date, .date').textContent(),
      applicationCount: await jobRow.locator('.application-count, .applications').textContent(),
    };
  }

  async openFilters() {
    if (await this.filterUsersButton.isVisible()) {
      await this.filterUsersButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async clearFilters() {
    const clearButton = this.page.locator('[data-testid="clear-filters"], button:has-text("Clear"), button:has-text("Reset")');
    if (await clearButton.isVisible()) {
      await clearButton.click();
      await this.page.waitForTimeout(500);
    }
  }

  async exportUsers() {
    const exportButton = this.page.locator('[data-testid="export-users-button"], button:has-text("Export")');
    if (await exportButton.isVisible()) {
      await exportButton.click();
      await this.page.waitForTimeout(2000);
    }
  }

  async bulkApproveUsers() {
    // Select first few users and bulk approve
    const checkboxes = this.userRow.locator('input[type="checkbox"]');
    const count = await checkboxes.count();
    const selectCount = Math.min(count, 3);
    
    for (let i = 0; i < selectCount; i++) {
      await checkboxes.nth(i).check();
    }
    
    const bulkApproveButton = this.page.locator('[data-testid="bulk-approve-button"], button:has-text("Approve Selected")');
    if (await bulkApproveButton.isVisible()) {
      await bulkApproveButton.click();
      await this.page.waitForTimeout(1000);
    }
  }
}
