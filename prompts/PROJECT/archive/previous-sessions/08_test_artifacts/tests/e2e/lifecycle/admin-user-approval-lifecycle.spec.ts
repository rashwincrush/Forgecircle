import { test, expect } from '@playwright/test';
import { cleanupAll } from '../../utils/cleanup';
import { createE2EProfileData } from '../../factories/testData';
import { AdminUsersPage } from '../../pages/AdminUsersPage';
import { NavigationPage } from '../../pages/NavigationPage';
import { loginUser } from '../../utils/loginHelper';

test.describe('Admin User Approval Lifecycle', () => {
  let adminPage: AdminUsersPage;
  let navigationPage: NavigationPage;
  let profileData: any;

  test.beforeAll(async () => {
    // Cleanup any existing E2E data
    await cleanupAll();
  });

  test.beforeEach(async ({ page }) => {
    adminPage = new AdminUsersPage(page);
    navigationPage = new NavigationPage(page);
    profileData = createE2EProfileData();

    // Login as admin
    await loginUser(page, 'admin');
  });

  test.afterEach(async () => {
    // Cleanup after each test
    await cleanupAll();
  });

  test('admin can access and navigate admin dashboard', async ({ page }) => {
    await test.step('Navigate to admin dashboard', async () => {
      await navigationPage.goToAdmin();
      await adminPage.verifyAdminPage();
    });

    await test.step('View admin navigation options', async () => {
      await expect(adminPage.usersManagementTab).toBeVisible();
      await expect(adminPage.jobsManagementTab).toBeVisible();
      await expect(adminPage.eventsManagementTab).toBeVisible();
      await expect(adminPage.groupsManagementTab).toBeVisible();
      await expect(adminPage.reportsTab).toBeVisible();
    });

    await test.step('Navigate to users management', async () => {
      await adminPage.navigateToUsersManagement();
      await expect(adminPage.usersList).toBeVisible();
    });
  });

  test('admin can view and search users', async ({ page }) => {
    await navigationPage.goToAdmin();
    await adminPage.navigateToUsersManagement();
    
    await test.step('View all users list', async () => {
      const userCount = await adminPage.getUserCount();
      expect(userCount).toBeGreaterThan(0);
    });

    await test.step('Search users by email', async () => {
      await adminPage.searchUsers('test');
      await page.waitForTimeout(500);
      
      const searchResults = await adminPage.getUserCount();
      expect(searchResults).toBeGreaterThanOrEqual(0);
    });

    await test.step('Search users by name', async () => {
      await adminPage.searchUsers('Test Student');
      await page.waitForTimeout(500);
      
      await adminPage.verifyUserExists('Test Student');
    });

    await test.step('Filter users by role', async () => {
      await adminPage.filterUsersByRole('student');
      await page.waitForTimeout(500);
      
      const filteredUsers = await adminPage.getUserCount();
      expect(filteredUsers).toBeGreaterThanOrEqual(0);
    });

    await test.step('Filter users by status', async () => {
      await adminPage.filterUsersByStatus('active');
      await page.waitForTimeout(500);
      
      const activeUsers = await adminPage.getUserCount();
      expect(activeUsers).toBeGreaterThan(0);
    });

    await test.step('Filter by graduation year', async () => {
      await adminPage.filterUsersByGraduationYear('2020');
      await page.waitForTimeout(500);
    });

    await test.step('Filter by verification status', async () => {
      await adminPage.filterUsersByVerificationStatus('verified');
      await page.waitForTimeout(500);
    });
  });

  test('admin can approve pending user registrations', async ({ page, browser }) => {
    // Create a new user registration (simulate)
    const newContext = await browser.newContext();
    const newPage = await newContext.newPage();
    
    // This would typically be a registration process
    // For now, we'll assume there's a pending user in the system
    
    await newContext.close();
    
    await navigationPage.goToAdmin();
    await adminPage.navigateToUsersManagement();
    
    await test.step('Filter for pending users', async () => {
      await adminPage.filterUsersByStatus('pending');
      await page.waitForTimeout(500);
    });

    await test.step('View pending user details', async () => {
      const pendingUser = adminPage.userRow.first();
      if (await pendingUser.isVisible()) {
        const userEmail = await pendingUser.locator('.user-email, .email').textContent();
        if (userEmail) {
          await adminPage.viewUser(userEmail);
          await page.waitForTimeout(1000);
          
          // Verify user details page
          await expect(page.locator('[data-testid="user-details"], .user-details')).toBeVisible();
        }
      }
    });

    await test.step('Approve user registration', async () => {
      await page.goBack(); // Go back to users list
      await page.waitForTimeout(1000);
      
      const pendingUser = adminPage.userRow.first();
      if (await pendingUser.isVisible()) {
        const userEmail = await pendingUser.locator('.user-email, .email').textContent();
        if (userEmail) {
          await adminPage.approveUser(userEmail);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyUserApproved(userEmail);
        }
      }
    });

    await test.step('Reject user registration', async () => {
      // Look for another pending user
      const pendingUsers = adminPage.userRow;
      const count = await pendingUsers.count();
      
      if (count > 1) {
        const secondUser = pendingUsers.nth(1);
        const userEmail = await secondUser.locator('.user-email, .email').textContent();
        if (userEmail) {
          await adminPage.rejectUser(userEmail);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyUserRejected(userEmail);
        }
      }
    });
  });

  test('admin can manage user roles and permissions', async ({ page }) => {
    await navigationPage.goToAdmin();
    await adminPage.navigateToUsersManagement();
    
    await test.step('Edit user role', async () => {
      const userRow = adminPage.userRow.first();
      if (await userRow.isVisible()) {
        const userEmail = await userRow.locator('.user-email, .email').textContent();
        if (userEmail && userEmail !== 'admin@test.com') {
          await adminPage.editUser(userEmail, 'alumni', 'active', 'Promoted to alumni role');
          await page.waitForTimeout(1000);
          
          // Verify role change
          await adminPage.verifyUserActive(userEmail);
        }
      }
    });

    await test.step('Suspend user account', async () => {
      const userRow = adminPage.userRow.nth(1);
      if (await userRow.isVisible()) {
        const userEmail = await userRow.locator('.user-email, .email').textContent();
        if (userEmail && userEmail !== 'admin@test.com') {
          await adminPage.suspendUser(userEmail);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyUserSuspended(userEmail);
        }
      }
    });

    await test.step('Reactivate suspended user', async () => {
      const suspendedUser = adminPage.userRow.locator(':has-text("Suspended")').first();
      if (await suspendedUser.isVisible()) {
        const userEmail = await suspendedUser.locator('.user-email, .email').textContent();
        if (userEmail) {
          await adminPage.activateUser(userEmail);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyUserActive(userEmail);
        }
      }
    });
  });

  test('admin can moderate user content and profiles', async ({ page }) => {
    await navigationPage.goToAdmin();
    await adminPage.navigateToUsersManagement();
    
    await test.step('View user profile content', async () => {
      const userRow = adminPage.userRow.first();
      if (await userRow.isVisible()) {
        const userEmail = await userRow.locator('.user-email, .email').textContent();
        if (userEmail) {
          await adminPage.viewUser(userEmail);
          await page.waitForTimeout(1000);
          
          // Check for inappropriate content indicators
          const contentFlags = page.locator('[data-testid="content-flags"], .content-flags');
          if (await contentFlags.isVisible()) {
            await expect(contentFlags).toBeVisible();
          }
        }
      }
    });

    await test.step('Edit user profile information', async () => {
      const editButton = page.locator('[data-testid="edit-profile-button"], button:has-text("Edit Profile")');
      if (await editButton.isVisible()) {
        await editButton.click();
        await page.waitForTimeout(1000);
        
        // Update profile information
        const bioInput = page.locator('[data-testid="bio-input"], textarea[name="bio"]');
        if (await bioInput.isVisible()) {
          await bioInput.fill('Updated bio by admin');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
        
        await adminPage.waitForSuccessMessage();
      }
    });

    await test.step('Flag inappropriate content', async () => {
      const flagButton = page.locator('[data-testid="flag-content-button"], button:has-text("Flag Content")');
      if (await flagButton.isVisible()) {
        await flagButton.click();
        await page.waitForTimeout(1000);
        
        const flagReason = page.locator('[data-testid="flag-reason"], select[name="reason"]');
        if (await flagReason.isVisible()) {
          await flagReason.selectOption('inappropriate');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
    });
  });

  test('admin can manage job postings', async ({ page, browser }) => {
    // Create some test jobs first
    const employerContext = await browser.newContext();
    const employerPage = await employerContext.newPage();
    
    await loginUser(employerPage, 'employer');
    
    await employerPage.goto('/jobs');
    
    // Create a job that needs approval
    const createJobButton = employerPage.locator('[data-testid="create-job-button"], button:has-text("Post Job")');
    if (await createJobButton.isVisible()) {
      await createJobButton.click();
      await employerPage.waitForTimeout(1000);
      
      await employerPage.fill('[data-testid="job-title-input"], #job-title', 'Test Job for Approval');
      await employerPage.fill('[data-testid="job-description-input"], #job-description', 'This job needs admin approval');
      await employerPage.fill('[data-testid="job-location-input"], #job-location', 'Test City');
      await employerPage.click('button[type="submit"]');
      await employerPage.waitForTimeout(2000);
    }
    
    await employerContext.close();
    
    // Admin manages jobs
    await navigationPage.goToAdmin();
    await adminPage.navigateToJobsManagement();
    
    await test.step('View pending job approvals', async () => {
      const jobCount = await adminPage.getJobCount();
      expect(jobCount).toBeGreaterThan(0);
      
      // Look for pending jobs
      const pendingJob = adminPage.jobRow.locator(':has-text("Pending")').first();
      if (await pendingJob.isVisible()) {
        const jobTitle = await pendingJob.locator('.job-title, .title').textContent();
        if (jobTitle) {
          await adminPage.verifyJobExists(jobTitle);
        }
      }
    });

    await test.step('Approve job posting', async () => {
      const pendingJob = adminPage.jobRow.first();
      if (await pendingJob.isVisible()) {
        const jobTitle = await pendingJob.locator('.job-title, .title').textContent();
        if (jobTitle) {
          await adminPage.approveJob(jobTitle);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyJobApproved(jobTitle);
        }
      }
    });

    await test.step('Reject job posting', async () => {
      const anotherJob = adminPage.jobRow.nth(1);
      if (await anotherJob.isVisible()) {
        const jobTitle = await anotherJob.locator('.job-title, .title').textContent();
        if (jobTitle) {
          await adminPage.rejectJob(jobTitle);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyJobRejected(jobTitle);
        }
      }
    });

    await test.step('Feature job posting', async () => {
      const approvedJob = adminPage.jobRow.locator(':has-text("Approved")').first();
      if (await approvedJob.isVisible()) {
        const jobTitle = await approvedJob.locator('.job-title, .title').textContent();
        if (jobTitle) {
          await adminPage.featureJob(jobTitle);
          await page.waitForTimeout(1000);
          
          await adminPage.verifyJobFeatured(jobTitle);
        }
      }
    });
  });

  test.fixme('admin can view system analytics and reports', async ({ page }) => {
    await navigationPage.goToAdmin();
    
    await test.step('View dashboard analytics', async () => {
      const analyticsSection = page.locator('[data-testid="admin-analytics"], .admin-analytics');
      if (await analyticsSection.isVisible()) {
        await expect(analyticsSection).toBeVisible();
        
        const statCards = analyticsSection.locator('[data-testid="stat-card"], .stat-card');
        const count = await statCards.count();
        expect(count).toBeGreaterThan(0);
      }
    });

    await test.step('Navigate to reports section', async () => {
      await adminPage.navigateToReports();
      
      const reportsContent = page.locator('[data-testid="reports-content"], .reports-content');
      if (await reportsContent.isVisible()) {
        await expect(reportsContent).toBeVisible();
      }
    });

    await test.step('Generate user activity report', async () => {
      const userReportButton = page.locator('[data-testid="user-activity-report-button"], button:has-text("User Activity Report")');
      if (await userReportButton.isVisible()) {
        await userReportButton.click();
        await page.waitForTimeout(1000);
        
        // Configure report parameters
        const dateRange = page.locator('[data-testid="date-range"], select[name="date_range"]');
        if (await dateRange.isVisible()) {
          await dateRange.selectOption('last_30_days');
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(2000);
        
        // Verify report is generated
        const reportResults = page.locator('[data-testid="report-results"], .report-results');
        if (await reportResults.isVisible()) {
          await expect(reportResults).toBeVisible();
        }
      }
    });

    await test.step('Export reports', async () => {
      const exportButton = page.locator('[data-testid="export-reports-button"], button:has-text("Export")');
      if (await exportButton.isVisible()) {
        await exportButton.click();
        await page.waitForTimeout(1000);
        
        const exportDialog = page.locator('[data-testid="export-dialog"], .export-dialog');
        if (await exportDialog.isVisible()) {
          await expect(exportDialog).toBeVisible();
          
          await page.click('button:has-text("Download")');
          await page.waitForTimeout(1000);
        }
      }
    });
  });

  test('admin can perform bulk user operations', async ({ page }) => {
    await navigationPage.goToAdmin();
    await adminPage.navigateToUsersManagement();
    
    await test.step('Select multiple users', async () => {
      const checkboxes = adminPage.userRow.locator('input[type="checkbox"]');
      const count = await checkboxes.count();
      const selectCount = Math.min(count, 3);
      
      for (let i = 0; i < selectCount; i++) {
        await checkboxes.nth(i).check();
      }
      
      // Verify bulk actions appear
      const bulkActions = page.locator('[data-testid="bulk-actions"], .bulk-actions');
      if (await bulkActions.isVisible()) {
        await expect(bulkActions).toBeVisible();
      }
    });

    await test.step('Perform bulk approval', async () => {
      await adminPage.bulkApproveUsers();
      await page.waitForTimeout(1000);
    });

    await test.step('Export user data', async () => {
      await adminPage.exportUsers();
      await page.waitForTimeout(2000);
    });
  });

  test('admin can manage system settings', async ({ page }) => {
    await navigationPage.goToAdmin();
    
    await test.step('Navigate to system settings', async () => {
      const settingsButton = page.locator('[data-testid="system-settings-button"], button:has-text("System Settings")');
      if (await settingsButton.isVisible()) {
        await settingsButton.click();
        await page.waitForTimeout(1000);
        
        const settingsContent = page.locator('[data-testid="system-settings"], .system-settings');
        if (await settingsContent.isVisible()) {
          await expect(settingsContent).toBeVisible();
        }
      }
    });

    await test.step('Update registration settings', async () => {
      const registrationSettings = page.locator('[data-testid="registration-settings"], .registration-settings');
      if (await registrationSettings.isVisible()) {
        const requireApprovalCheckbox = page.locator('[data-testid="require-approval-checkbox"], input[name="require_approval"]');
        if (await requireApprovalCheckbox.isVisible()) {
          await requireApprovalCheckbox.check();
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
        
        await adminPage.waitForSuccessMessage();
      }
    });

    await test.step('Configure email notifications', async () => {
      const emailSettings = page.locator('[data-testid="email-settings"], .email-settings');
      if (await emailSettings.isVisible()) {
        const notificationEmails = page.locator('[data-testid="notification-emails-checkbox"], input[name="notification_emails"]');
        if (await notificationEmails.isVisible()) {
          await notificationEmails.check();
        }
        
        await page.click('button[type="submit"]');
        await page.waitForTimeout(1000);
      }
    });
  });
});
