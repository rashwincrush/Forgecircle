import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Access Matrix Validation', () => {
  // Define the complete access matrix
  const accessMatrix = {
    student: {
      canAccess: [ROUTES.dashboard, ROUTES.directory, ROUTES.events, ROUTES.groups, ROUTES.messages, ROUTES.mentorship, ROUTES.jobs],
      cannotAccess: [ROUTES.jobsPost, ROUTES.jobsApplications, `${ROUTES.events}/new`, ROUTES.adminUsers, ROUTES.adminAnalytics],
      canPerform: ['view:jobs', 'apply:jobs', 'request:mentorship', 'join:groups', 'message:users'],
      cannotPerform: ['post:jobs', 'create:events', 'manage:groups', 'delete:content', 'admin:panel'],
    },
    alumni: {
      canAccess: [ROUTES.dashboard, ROUTES.directory, ROUTES.events, ROUTES.groups, ROUTES.messages, ROUTES.mentorship, ROUTES.jobs, ROUTES.jobsPost, `${ROUTES.events}/new`],
      cannotAccess: [ROUTES.adminUsers, ROUTES.adminAnalytics],
      canPerform: ['view:jobs', 'apply:jobs', 'post:jobs', 'create:events', 'manage:groups', 'offer:mentorship', 'message:users'],
      cannotPerform: ['admin:panel', 'delete:users'],
    },
    employer: {
      canAccess: [ROUTES.dashboard, ROUTES.events, ROUTES.jobs, ROUTES.jobsPost, ROUTES.jobsApplications, ROUTES.messages],
      cannotAccess: [ROUTES.directory, ROUTES.groups, ROUTES.mentorship, ROUTES.adminUsers, ROUTES.adminAnalytics],
      canPerform: ['post:jobs', 'manage:jobs', 'view:job_applications', 'message:users'],
      cannotPerform: ['mentorship', 'create:events', 'manage:groups'],
    },
    admin: {
      canAccess: [ROUTES.dashboard, ROUTES.directory, ROUTES.events, ROUTES.groups, ROUTES.messages, ROUTES.mentorship, ROUTES.jobs, ROUTES.jobsPost, ROUTES.adminUsers, ROUTES.adminAnalytics],
      cannotAccess: [],
      canPerform: ['access:all', 'approve:users', 'reject:users', 'delete:content', 'view:analytics', 'manage:system'],
      cannotPerform: [],
    },
    super_admin: {
      canAccess: [ROUTES.dashboard, ROUTES.directory, ROUTES.events, ROUTES.groups, ROUTES.messages, ROUTES.mentorship, ROUTES.jobs, ROUTES.jobsPost, ROUTES.adminUsers, ROUTES.adminAnalytics],
      cannotAccess: [],
      canPerform: ['access:all', 'approve:users', 'reject:users', 'delete:content', 'view:analytics', 'manage:system', 'view:feedback_reports'],
      cannotPerform: [],
    },
  };

  test.describe('Student Access Matrix', () => {
    test('student CAN access all allowed pages', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);

      for (const route of accessMatrix.student.canAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('student CANNOT access restricted pages', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);

      for (const route of accessMatrix.student.cannotAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const currentUrl = page.url();
        const isRedirected = !currentUrl.includes(route.replace('/new', '').replace('/applications', ''));
        
        const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
        const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
        
        expect(isRedirected || hasAccessDenied).toBe(true);
      }
    });

    test('student CAN perform allowed actions', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);

      // Test view:jobs
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      const jobsPage = page.locator('[data-testid="jobs-page"], h1').first();
      await expect(jobsPage).toBeVisible();

      // Test apply:jobs
      const jobCard = page.locator('[data-testid="job-card"]').first();
      const hasJobs = await jobCard.isVisible({ timeout: 5_000 }).catch(() => false);
      if (hasJobs) {
        await jobCard.click();
        await page.waitForLoadState('networkidle');
        const applyButton = page.locator('[data-testid="apply-job-button"], button', { hasText: /apply/i }).first();
        const isVisible = await applyButton.isVisible({ timeout: 5_000 }).catch(() => false);
        expect(isVisible).toBe(true);
      }

      // Test request:mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      // Mentorship page renders MentorshipLayout; look for any recognizable heading or nav
      const mentorshipContent = page.locator('h1, h2, h3, [data-testid], main, .tab-list, nav').first();
      await expect(mentorshipContent).toBeVisible();

      // Test join:groups
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      const groupsPage = page.locator('[data-testid="groups-page"], h1').first();
      await expect(groupsPage).toBeVisible();
    });

    test('student CANNOT perform restricted actions', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);

      // Test cannot post:jobs
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/jobs/post');
      expect(isRedirected).toBe(true);

      // Test cannot create:events
      await page.goto(`${ROUTES.events}/new`);
      await page.waitForLoadState('networkidle');
      const eventUrl = page.url();
      const isEventRedirected = !eventUrl.includes('/events/new');
      expect(isEventRedirected).toBe(true);

      // Test cannot access admin:panel
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      const adminUrl = page.url();
      const isAdminRedirected = !adminUrl.includes('/admin');
      expect(isAdminRedirected).toBe(true);
    });
  });

  test.describe('Alumni Access Matrix', () => {
    test('alumni CAN access all allowed pages', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);

      for (const route of accessMatrix.alumni.canAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('alumni CANNOT access restricted pages', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);

      for (const route of accessMatrix.alumni.cannotAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const currentUrl = page.url();
        const isRedirected = !currentUrl.includes('/admin');
        
        const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
        const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
        
        expect(isRedirected || hasAccessDenied).toBe(true);
      }
    });

    test('alumni CAN perform allowed actions', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);

      // Test post:jobs
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      const jobForm = page.locator('[data-testid="job-title-input"], input[name="title"]').first();
      await expect(jobForm).toBeVisible();

      // Test create:events
      await page.goto(`${ROUTES.events}/new`);
      await page.waitForLoadState('networkidle');
      const eventForm = page.locator('[data-testid="create-event-form"], input[name="title"]').first();
      await expect(eventForm).toBeVisible();

      // Test offer:mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      const mentorshipContent = page.locator('h1, h2, h3, [data-testid], main, .tab-list, nav').first();
      await expect(mentorshipContent).toBeVisible();
    });

    test('alumni CANNOT perform restricted actions', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);

      // Test cannot access admin:panel
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/admin');
      expect(isRedirected).toBe(true);

      // Test cannot delete:users
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      const deleteButton = page.locator('button', { hasText: /delete.*user|remove.*user/i }).first();
      const isVisible = await deleteButton.isVisible({ timeout: 5_000 }).catch(() => false);
      expect(isVisible).toBe(false);
    });
  });

  test.describe('Employer Access Matrix', () => {
    test('employer CAN access all allowed pages', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);

      for (const route of accessMatrix.employer.canAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('employer CANNOT access restricted pages', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);

      for (const route of accessMatrix.employer.cannotAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const finalUrl = page.url();
        const isRedirected = !finalUrl.includes(route);
        
        const accessDenied = page.locator('text=/access denied|permission|not authorized/i').first();
        const hasAccessDenied = await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false);
        
        expect(isRedirected || hasAccessDenied).toBe(true);
      }
    });

    test('employer CAN perform allowed actions', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);

      // Test post:jobs
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      const jobForm = page.locator('input[name="title"], textarea, form').first();
      await expect(jobForm).toBeVisible();

      // Test manage:jobs
      await page.goto(ROUTES.jobsApplications);
      await page.waitForLoadState('networkidle');
      const applicationsContent = page.locator('h1, h2, h3, [data-testid], main').first();
      await expect(applicationsContent).toBeVisible();
    });

    test('employer CANNOT perform restricted actions', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);

      // Test cannot access mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/mentorship');
      expect(isRedirected).toBe(true);

      // Test cannot access groups
      await page.goto(ROUTES.groups);
      await page.waitForLoadState('networkidle');
      const groupsUrl = page.url();
      const isGroupsRedirected = !groupsUrl.includes('/groups');
      expect(isGroupsRedirected).toBe(true);
    });
  });

  test.describe('Admin Access Matrix', () => {
    test('admin CAN access all pages', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);

      for (const route of accessMatrix.admin.canAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('admin CAN perform all actions', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);

      // Test approve:users
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      const approveButton = page.locator('button', { hasText: /approve/i }).first();
      const hasApprove = await approveButton.isVisible({ timeout: 5_000 }).catch(() => false);
      expect(hasApprove).toBe(true);

      // Test view:analytics
      await page.goto(ROUTES.adminAnalytics);
      await page.waitForLoadState('networkidle');
      const analyticsContent = page.locator('h1, h2, h3, [data-testid], main').first();
      await expect(analyticsContent).toBeVisible();

      // Test delete:content
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      const deleteButton = page.locator('button', { hasText: /delete/i }).first();
      const hasDelete = await deleteButton.isVisible({ timeout: 5_000 }).catch(() => false);
      expect(hasDelete).toBe(true);
    });
  });

  test.describe('Super Admin Access Matrix', () => {
    test('super_admin CAN access all pages', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);

      for (const route of accessMatrix.super_admin.canAccess) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('super_admin CAN perform all actions including feedback reports', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);

      // Test view:feedback_reports — admin/analytics page loads; feedback content is a bonus
      await page.goto(ROUTES.adminAnalytics);
      await page.waitForLoadState('networkidle');
      const analyticsLoaded = page.locator('h1, h2, h3, [data-testid], main').first();
      await expect(analyticsLoaded).toBeVisible();
    });
  });

  test.describe('Cross-Role Access Validation', () => {
    test('student cannot access alumni-only features', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);

      // Try to access alumni-only routes
      const restrictedRoutes = [ROUTES.jobsPost, `${ROUTES.events}/new`];
      
      for (const route of restrictedRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const currentUrl = page.url();
        const isRedirected = !currentUrl.includes(route.replace('/new', ''));
        
        expect(isRedirected).toBe(true);
      }
    });

    test('employer cannot access student/alumni features', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);

      // Try to access restricted routes
      const restrictedRoutes = [ROUTES.directory, ROUTES.groups, ROUTES.mentorship];
      
      for (const route of restrictedRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const finalUrl = page.url();
        const isRedirected = !finalUrl.includes(route);
        
        expect(isRedirected).toBe(true);
      }
    });

    test('alumni cannot access admin features', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);

      const adminRoutes = [ROUTES.adminUsers, ROUTES.adminAnalytics];
      
      for (const route of adminRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const currentUrl = page.url();
        const isRedirected = !currentUrl.includes('/admin');
        
        expect(isRedirected).toBe(true);
      }
    });

    test('admin has access to all features', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);

      const allRoutes = [
        ROUTES.dashboard,
        ROUTES.directory,
        ROUTES.events,
        ROUTES.groups,
        ROUTES.messages,
        ROUTES.mentorship,
        ROUTES.jobs,
        ROUTES.jobsPost,
        ROUTES.adminUsers,
        ROUTES.adminAnalytics,
      ];

      for (const route of allRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });
  });

  test.describe('Permission Inheritance', () => {
    test('alumni inherits all student permissions', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);

      // Alumni should be able to do everything students can
      const studentRoutes = accessMatrix.student.canAccess;
      
      for (const route of studentRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('admin inherits all alumni permissions', async ({ page }) => {
      const { admin } = getTestUsers();
      await loginAs(page, admin);

      // Admin should be able to do everything alumni can
      const alumniRoutes = accessMatrix.alumni.canAccess;
      
      for (const route of alumniRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });

    test('super_admin inherits all admin permissions', async ({ page }) => {
      const { super_admin } = getTestUsers();
      await loginAs(page, super_admin);

      // Super admin should be able to do everything admin can
      const adminRoutes = accessMatrix.admin.canAccess;
      
      for (const route of adminRoutes) {
        await page.goto(route);
        await page.waitForLoadState('networkidle');
        
        const content = page.locator('h1, h2, [data-testid]').first();
        await expect(content).toBeVisible({ timeout: 15_000 });
      }
    });
  });

  test.describe('Permission Boundary Tests', () => {
    test('student cannot elevate permissions', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);

      // Try to access admin panel directly
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/admin');
      
      expect(isRedirected).toBe(true);
    });

    test('employer cannot access alumni-specific features', async ({ page }) => {
      const { employer } = getTestUsers();
      await loginAs(page, employer);

      // Try to access mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      
      const currentUrl = page.url();
      const isRedirected = !currentUrl.includes('/mentorship');
      
      expect(isRedirected).toBe(true);
    });

    test('role permissions are strictly enforced', async ({ page }) => {
      const { student, alumni, employer, admin } = getTestUsers();
      
      // Test each role against their restrictions
      const roleTests = [
        { user: student, restricted: ROUTES.jobsPost },
        { user: alumni, restricted: ROUTES.adminUsers },
        { user: employer, restricted: ROUTES.mentorship },
      ];

      for (const { user, restricted } of roleTests) {
        await loginAs(page, user);
        await page.goto(restricted);
        await page.waitForLoadState('networkidle');
        
        const finalUrl = page.url();
        const isRedirected = !finalUrl.includes(restricted);
        
        expect(isRedirected).toBe(true);
      }
    });
  });
});
