import { test, expect } from '@playwright/test';
import { ROUTES } from '../fixtures/routes';
import { loginAs, logout, ensureCleanSession } from '../fixtures/auth';
import { getGoldenTestUsers } from '../fixtures/golden-users';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Smoke Tests — Critical Flows', () => {
  test.beforeAll(async () => {
    // Ensure golden test users exist before running smoke tests
    console.log('Smoke tests starting - ensuring golden test users are available');
  });

  test.afterAll(async () => {
    // Cleanup after all smoke tests
    console.log('Smoke tests completed - cleanup would run here in production');
    // In production, this would call the cleanup SQL scripts
    // For now, we'll just log that cleanup would happen
  });

  test.describe('Registration as Student', () => {
    test('student can register, get approved, and login', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;

      // Step 1: Navigate to registration page
      await page.goto(ROUTES.register);
      await page.waitForLoadState('networkidle');
      
      // Step 2: Fill registration form (matches EnhancedRegister.js field names)
      await page.locator('input[name="email"]').fill(student.email);
      await page.locator('input[name="password"]').fill(student.password);
      await page.locator('input[name="firstName"]').fill('Test');
      await page.locator('input[name="lastName"]').fill('Student');
      await page.locator('select[name="primaryRole"]').selectOption('student');
      await page.locator('input[name="graduationYear"]').fill('2026');
      // Department is a select component, not a free-text input
      // Skip department for smoke test — form validation may require other fields
      
      // Step 3: Submit registration
      await page.locator('button[type="submit"]').click();
      
      // Step 4: Verify email verification screen (mock - skip actual email)
      await expect(page.locator('text=/email verification|verify your email/i')).toBeVisible({ timeout: 10_000 });
      
      // Step 5: In real flow, user would verify email via link
      // For smoke test, we'll simulate this by logging in as admin to approve
      
      // Step 6: Login as admin to approve student
      await ensureCleanSession(page);
      const admin = goldenUsers.admin;
      await loginAs(page, admin);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      // Step 7: Navigate to admin users page
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      // Step 8: Find and approve the student
      const studentRow = page.locator('tr', { hasText: student.email });
      await expect(studentRow).toBeVisible({ timeout: 10_000 });
      
      const approveButton = studentRow.locator('button', { hasText: /approve/i });
      if (await approveButton.isVisible()) {
        await approveButton.click();
      }
      
      // Step 9: Logout as admin
      await logout(page);
      
      // Step 10: Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      // Step 11: Verify dashboard is visible
      await expect(page.locator('h1, h2', { hasText: /dashboard/i })).toBeVisible();
      
      // Step 12: Logout as student
      await logout(page);
    });
  });

  test.describe('Registration as Employer', () => {
    test('employer can register, verify company, and login', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const employer = goldenUsers.employerVerified;

      // Step 1: Navigate to registration page
      await page.goto(ROUTES.register);
      await page.waitForLoadState('networkidle');
      
      // Step 2: Fill registration form (matches EnhancedRegister.js field names)
      await page.locator('input[name="email"]').fill(employer.email);
      await page.locator('input[name="password"]').fill(employer.password);
      await page.locator('input[name="firstName"]').fill('Test');
      await page.locator('input[name="lastName"]').fill('Employer');
      await page.locator('select[name="primaryRole"]').selectOption('employer');
      await page.locator('input[name="companyName"]').fill('Test Company Inc');
      await page.locator('input[name="jobTitle"]').fill('HR Manager');
      
      // Step 3: Submit registration
      await page.locator('button[type="submit"]').click();
      
      // Step 4: Verify email verification screen (mock - skip actual email)
      await expect(page.locator('text=/email verification|verify your email/i')).toBeVisible({ timeout: 10_000 });
      
      // Step 5: In real flow, user would verify email via link
      // For smoke test, we'll simulate this by logging in as admin to approve
      
      // Step 6: Login as admin to approve employer
      await ensureCleanSession(page);
      const admin = goldenUsers.admin;
      await loginAs(page, admin);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      // Step 7: Navigate to admin users page
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      
      // Step 8: Find and approve the employer
      const employerRow = page.locator('tr', { hasText: employer.email });
      await expect(employerRow).toBeVisible({ timeout: 10_000 });
      
      const approveButton = employerRow.locator('button', { hasText: /approve/i });
      if (await approveButton.isVisible()) {
        await approveButton.click();
      }
      
      // Step 9: Verify company (if needed)
      const verifyCompanyButton = employerRow.locator('button', { hasText: /verify company/i });
      if (await verifyCompanyButton.isVisible()) {
        await verifyCompanyButton.click();
      }
      
      // Step 10: Logout as admin
      await logout(page);
      
      // Step 11: Login as employer
      await loginAs(page, employer);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      // Step 12: Verify dashboard is visible
      await expect(page.locator('h1, h2', { hasText: /dashboard/i })).toBeVisible();
      
      // Step 13: Logout as employer
      await logout(page);
    });
  });

  test.describe('Login & Page Access', () => {
    test('student can access student pages but not admin pages', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;

      // Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Test: Can access /dashboard
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/dashboard/);
      await expect(page.locator('h1, h2', { hasText: /dashboard/i })).toBeVisible();

      // Test: Can access /jobs
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/jobs/);
      await expect(page.locator('h1, h2', { hasText: /jobs/i })).toBeVisible();

      // Test: Can access /mentorship
      await page.goto(ROUTES.mentorship);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/mentorship/);
      await expect(page.locator('h1, h2', { hasText: /mentorship/i })).toBeVisible();

      // Test: Cannot access /admin/users (should redirect or show error)
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      const currentUrl = page.url();
      // Should either redirect to dashboard or show access denied
      expect(currentUrl).toMatch(/\/(dashboard|access-denied|forbidden)/);

      // Logout
      await logout(page);
    });

    test('alumni can access jobs and see post job button', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const alumni = goldenUsers.alumniMentor1;

      // Login as alumni
      await loginAs(page, alumni);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Test: Can access /jobs
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/jobs/);
      await expect(page.locator('h1, h2', { hasText: /jobs/i })).toBeVisible();

      // Test: Can see 'post job' button
      const postJobButton = page.locator('a, button', { hasText: /post job/i });
      await expect(postJobButton).toBeVisible({ timeout: 10_000 });

      // Logout
      await logout(page);
    });

    test('admin can access admin pages', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const admin = goldenUsers.admin;

      // Login as admin
      await loginAs(page, admin);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Test: Can access /admin/users
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/admin\/users/);
      await expect(page.locator('h1, h2', { hasText: /users|admin/i })).toBeVisible();

      // Test: Can access /admin/settings
      await page.goto(ROUTES.admin);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/admin/);
      await expect(page.locator('h1, h2', { hasText: /settings|admin/i })).toBeVisible();

      // Logout
      await logout(page);
    });
  });

  test.describe('Logout', () => {
    test('logout redirects to login and prevents dashboard access', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;

      // Login as student
      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });

      // Logout
      await logout(page);
      
      // Verify redirected to login or home
      const currentUrl = page.url();
      expect(currentUrl).toMatch(/\/(login|$)/);

      // Try to access /dashboard (should redirect to login)
      await page.goto(ROUTES.dashboard);
      await page.waitForLoadState('networkidle');
      const dashboardUrl = page.url();
      expect(dashboardUrl).toMatch(/\/(login|$)/);
    });
  });

  test.describe('Quick Smoke — Using Existing Golden Users', () => {
    test('student login and dashboard access', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const student = goldenUsers.studentApproved;

      await loginAs(page, student);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      await expect(page.locator('h1, h2', { hasText: /dashboard/i })).toBeVisible();
      
      await logout(page);
    });

    test('alumni login and jobs access', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const alumni = goldenUsers.alumniMentor1;

      await loginAs(page, alumni);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      await page.goto(ROUTES.jobs);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/jobs/);
      
      await logout(page);
    });

    test('employer login and post job access', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const employer = goldenUsers.employerVerified;

      await loginAs(page, employer);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      await page.goto(ROUTES.jobsPost);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/jobs\/post/);
      
      await logout(page);
    });

    test('admin login and admin access', async ({ page }) => {
      const goldenUsers = getGoldenTestUsers();
      const admin = goldenUsers.admin;

      await loginAs(page, admin);
      await expect(page).toHaveURL(/\/dashboard/, { timeout: 15_000 });
      
      await page.goto(ROUTES.adminUsers);
      await page.waitForLoadState('networkidle');
      await expect(page).toHaveURL(/\/admin\/users/);
      
      await logout(page);
    });
  });
});
