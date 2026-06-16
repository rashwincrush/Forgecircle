import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('RBAC - Role-Based Access Control Tests', () => {
  test.describe('Student Permissions', () => {
    test('student CAN access dashboard', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      
      const dashboard = page.locator('[data-testid="dashboard-page"], h1, h2').first();
      await expect(dashboard).toBeVisible({ timeout: 15_000 });
    });

    test('student CAN view jobs', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      
      const jobsPage = page.locator('[data-testid="jobs-page"], h1, h2').first();
      await expect(jobsPage).toBeVisible({ timeout: 15_000 });
    });

    test('student CAN access events', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      const eventsPage = page.locator('[data-testid="events-page"], h1, h2').first();
      await expect(eventsPage).toBeVisible({ timeout: 15_000 });
    });

    test('student CAN view alumni directory', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.directory);
      await page.waitForLoadState('networkidle');
      
      const directoryPage = page.locator('[data-testid="directory-page"], h1, h2').first();
      await expect(directoryPage).toBeVisible({ timeout: 15_000 });
    });

    test('student CAN access groups', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const groupsPage = page.locator('[data-testid="groups-page"], h1, h2').first();
      await expect(groupsPage).toBeVisible({ timeout: 15_000 });
    });

    test('student CAN access messages', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.messages);
      await page.waitForLoadState('networkidle');
      
      const messagesPage = page.locator('[data-testid="messages-page"], h1, h2').first();
      await expect(messagesPage).toBeVisible({ timeout: 15_000 });
    });

    test('student CAN access mentorship', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const mentorshipPage = page.locator('[data-testid="mentorship-page"], h1, h2').first();
      await expect(mentorshipPage).toBeVisible({ timeout: 15_000 });
    });

    test('student CANNOT post jobs', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      
      // Should redirect to jobs page or show access denied
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/jobs/post');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });

    test('student CANNOT create events', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(`${ROUTES.events}/new`);
      await page.waitForLoadState('networkidle');
      
      // Should redirect to events page
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/events/new');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });

    test('student CANNOT access admin panel', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      // Should redirect or show access denied
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/admin');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });

    test('student CANNOT access admin analytics', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.adminAnalytics);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/admin/analytics');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });
  });

  test.describe('Alumni Permissions', () => {
    test('alumni CAN do all student actions', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Test key student permissions
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="dashboard-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="jobs-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="events-page"], h1').first()).toBeVisible();
    });

    test('alumni CAN post jobs', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      
      const jobForm = page.locator('[data-testid="job-title-input"], input[name="title"]').first();
      await expect(jobForm).toBeVisible({ timeout: 10_000 });
    });

    test('alumni CAN create events', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      await page.goto(`${ROUTES.events}/new`);
      await page.waitForLoadState('networkidle');
      
      const eventForm = page.locator('[data-testid="create-event-form"], input[name="title"]').first();
      await expect(eventForm).toBeVisible({ timeout: 10_000 });
    });

    test('alumni CAN access mentorship as mentor', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const mentorshipPage = page.locator('[data-testid="mentorship-page"], h1, h2').first();
      await expect(mentorshipPage).toBeVisible({ timeout: 15_000 });
    });

    test('alumni CANNOT access admin panel', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/admin');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });

    test('alumni CANNOT delete other users', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      // Should not see delete user buttons
      const deleteButton = page.locator('button', { hasText: /delete|remove/i }).first();
      const isVisible = await deleteButton.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isVisible).toBe(false);
    });
  });

  test.describe('Employer Permissions', () => {
    test('employer CAN post jobs', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      
      const jobForm = page.locator('[data-testid="job-title-input"], input[name="title"]').first();
      await expect(jobForm).toBeVisible({ timeout: 10_000 });
    });

    test('employer CAN view job applications', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.jobsApplications);
      await page.waitForLoadState('networkidle');
      
      const applicationsPage = page.locator('[data-testid="manage-applications-page"], h1, h2').first();
      await expect(applicationsPage).toBeVisible({ timeout: 15_000 });
    });

    test('employer CAN access dashboard', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      
      const dashboard = page.locator('[data-testid="dashboard-page"], h1, h2').first();
      await expect(dashboard).toBeVisible({ timeout: 15_000 });
    });

    test('employer CAN access events', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      const eventsPage = page.locator('[data-testid="events-page"], h1, h2').first();
      await expect(eventsPage).toBeVisible({ timeout: 15_000 });
    });

    test('employer CANNOT access mentorship', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      // Should redirect or show access denied
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/mentorship');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });

    test('employer CANNOT access groups', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/groups');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });

    test('employer CANNOT access admin panel', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/admin');
      const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
      const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isRedirected || hasAccessDenied).toBe(true);
    });
  });

  test.describe('Admin Permissions', () => {
    test('admin CAN access admin users page', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      const adminPage = page.locator('[data-testid="admin-users-page"], h1, h2').first();
      await expect(adminPage).toBeVisible({ timeout: 15_000 });
    });

    test('admin CAN access admin analytics', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      await page.goto(ROUTES.adminAnalytics);
      await page.waitForLoadState('networkidle');
      
      const analyticsPage = page.locator('[data-testid="admin-analytics-page"], h1, h2').first();
      await expect(analyticsPage).toBeVisible({ timeout: 15_000 });
    });

    test('admin CAN approve/reject users', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      // Look for approve/reject buttons
      const approveButton = page.locator('button', { hasText: /approve/i }).first();
      const rejectButton = page.locator('button', { hasText: /reject/i }).first();
      
      const hasApprove = await approveButton.isVisible({ timeout: 5_000 }).catch(() => false);
      const hasReject = await rejectButton.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(hasApprove || hasReject).toBe(true);
    });

    test('admin CAN view all pages', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      
      // Test access to all major pages
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="dashboard-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="jobs-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="events-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="groups-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="mentorship-page"], h1').first()).toBeVisible();
    });

    test('admin CAN delete content', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      // Look for delete action buttons
      const deleteButton = page.locator('button', { hasText: /delete/i }).first();
      const isVisible = await deleteButton.isVisible({ timeout: 5_000 }).catch(() => false);
      
      // Admin should have delete capabilities
      expect(isVisible).toBe(true);
    });
  });

  test.describe('Super Admin Permissions', () => {
    test('super_admin CAN access all admin pages', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="admin-users-page"], h1').first()).toBeVisible();
      
      await page.goto(ROUTES.adminAnalytics);
      await page.waitForLoadState('networkidle');
      await expect(page.locator('[data-testid="admin-analytics-page"], h1').first()).toBeVisible();
    });

    test('super_admin CAN view feedback reports', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      await page.goto(ROUTES.adminAnalytics);
      await page.waitForLoadState('networkidle');
      
      // Should have access to feedback reports
      const feedbackSection = page.locator('text=/feedback/i').first();
      const isVisible = await feedbackSection.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isVisible).toBe(true);
    });

    test('super_admin has full system access', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);
      
      // Test all major routes
      const routes = [ROUTES.dashboard, ROUTES.jobs, ROUTES.events, ROUTES.groups, ROUTES.mentorship, ROUTES.adminUsers, ROUTES.adminAnalytics];
      
      for (const route of routes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 10_000 });
      }
    });
  });

  test.describe('Pending User Permissions', () => {
    test('pending user has limited access', async ({ page }) => {
      const { pending } = getTestUsers();
      await loginAs(page, pending);
      
      // Should be able to access dashboard and profile settings
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      const dashboard = page.locator('[data-testid="dashboard-page"], h1, h2').first();
      await expect(dashboard).toBeVisible({ timeout: 15_000 });
      
      // Should be redirected to pending approval page
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      const currentUrl = page.url();
      const isPendingPage = currentUrl.includes('/pending-approval');
      
      expect(isPendingPage).toBe(true);
    });
  });

  test.describe('Rejected User Permissions', () => {
    test('rejected user is redirected to rejection page', async ({ page }) => {
      const { rejected } = getTestUsers();
      await loginAs(page, rejected);
      
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRejectionPage = currentUrl.includes('/rejection');
      
      expect(isRejectionPage).toBe(true);
    });
  });

  test.describe('Action Permission Tests', () => {
    test('student CAN apply to jobs', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      
      const jobCard = page.locator('[data-testid="job-card"]').first();
      const hasJobs = await jobCard.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (hasJobs) {
        await jobCard.click();
        await page.waitForLoadState('networkidle');
        
        const applyButton = page.locator('[data-testid="apply-job-button"], button', { hasText: /apply/i }).first();
        const isVisible = await applyButton.isVisible({ timeout: 5_000 }).catch(() => false);
        
        expect(isVisible).toBe(true);
      }
    });

    test('alumni CAN offer mentorship', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const mentorCard = page.locator('[data-testid="mentor-card"]').first();
      const hasMentors = await mentorCard.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (hasMentors) {
        // Alumni should see mentorship options
        const mentorshipTab = page.locator('text=/mentor/i').first();
        const isVisible = await mentorshipTab.isVisible({ timeout: 5_000 }).catch(() => false);
        
        expect(isVisible).toBe(true);
      }
    });

    test('employer CAN manage company profile', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      
      // Look for company profile management option
      const companyProfile = page.locator('text=/company profile|manage company/i').first();
      const isVisible = await companyProfile.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(isVisible).toBe(true);
    });
  });
});
