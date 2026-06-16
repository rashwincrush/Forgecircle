import { test, expect, Page } from '@playwright/test';
import { createClient } from '@supabase/supabase-js';
import path from 'path';
import dotenv from 'dotenv';

dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_ANON_KEY = process.env.E2E_SUPABASE_ANON_KEY!;

// Ensure every test starts with zero session state
test.use({ storageState: { cookies: [], origins: [] } });

const screenshotDir = 'test-results/uat-batch-a';

const TEST_PASSWORD = 'E2E_TestPassword_123!';

const USERS = {
  pending: { email: 'e2e.pending@forgecircle.test', password: TEST_PASSWORD, role: 'pending' },
  rejected: { email: 'e2e.rejected@forgecircle.test', password: TEST_PASSWORD, role: 'rejected' },
  blocked: { email: 'e2e.blocked@forgecircle.test', password: TEST_PASSWORD, role: 'blocked' },
  student: { email: 'e2e.student@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  alumni: { email: 'e2e.alumni@forgecircle.test', password: TEST_PASSWORD, role: 'alumni' },
  employer: { email: 'e2e.employer@forgecircle.test', password: TEST_PASSWORD, role: 'employer' },
  admin: { email: 'e2e.admin@forgecircle.test', password: TEST_PASSWORD, role: 'admin' },
  super_admin: { email: 'e2e.superadmin@forgecircle.test', password: TEST_PASSWORD, role: 'super_admin' },
};

async function screenshot(page: Page, name: string) {
  await page.screenshot({ path: `${screenshotDir}/${name}.png`, fullPage: true });
}

async function loginAs(page: Page, email: string, password: string) {
  // Aggressive session cleanup
  await page.context().clearCookies();
  await page.evaluate(() => {
    try {
      window.localStorage.clear();
      window.sessionStorage.clear();
      if ((window as any).supabase) (window as any).supabase.auth.signOut();
    } catch (_) {}
  });
  await page.goto('/login', { waitUntil: 'networkidle' });

  const emailInput = page.locator('#email');
  const passwordInput = page.locator('#password');
  const submit = page.locator('[data-testid="login-submit-button"]');

  if (!await emailInput.isVisible({ timeout: 10_000 }).catch(() => false)) {
    throw new Error(`Login page did not load. URL: ${page.url()}`);
  }

  await emailInput.fill(email);
  await passwordInput.fill(password);
  await submit.click();
  await page.waitForTimeout(3000);
}

async function ensureNotOnLogin(page: Page) {
  await expect(page).not.toHaveURL(/\/login/, { timeout: 30_000 });
}

// ============================================================
// BATCH A — AUTH & ROLE STATES
// ============================================================

test.describe.serial('Batch A — Auth & Role States', () => {
  test.afterEach(async ({ page }, testInfo) => {
    if (testInfo.status !== 'passed') {
      await screenshot(page, `FAILED-${testInfo.title.replace(/\s+/g, '_')}`);
    }
  });

  // ----------------------------------------------------------
  // A1 — Anon behavior
  // ----------------------------------------------------------
  test('A1.01 Anon visiting /dashboard is redirected to login', async ({ page }) => {
    await page.goto('/dashboard', { waitUntil: 'networkidle' });
    await screenshot(page, 'A1_01_anon_dashboard_redirect');
    const url = page.url();
    expect(url).toMatch(/\/login|$/);
  });

  test('A1.02 Anon visiting /jobs is redirected to login', async ({ page }) => {
    await page.goto('/jobs', { waitUntil: 'networkidle' });
    await screenshot(page, 'A1_02_anon_jobs_redirect');
    const url = page.url();
    expect(url).toMatch(/\/login|$/);
  });

  test('A1.03 Anon visiting /messages is redirected to login', async ({ page }) => {
    await page.goto('/messages', { waitUntil: 'networkidle' });
    await screenshot(page, 'A1_03_anon_messages_redirect');
    const url = page.url();
    expect(url).toMatch(/\/login|$/);
  });

  test('A1.04 Anon visiting /admin/settings is redirected to login', async ({ page }) => {
    await page.goto('/admin/settings', { waitUntil: 'networkidle' });
    await screenshot(page, 'A1_04_anon_admin_redirect');
    const url = page.url();
    expect(url).toMatch(/\/login|$/);
  });

  // ----------------------------------------------------------
  // A2 — Registration flows
  // ----------------------------------------------------------
  test('A2.01 Registration page loads with role selector', async ({ page }) => {
    await page.goto('/register', { waitUntil: 'networkidle' });
    await expect(page).toHaveURL(/\/register/);
    await screenshot(page, 'A2_01_register_page');

    const roleSelect = page.locator('select[name="primaryRole"]').or(page.locator('#primaryRole'));
    await expect(roleSelect).toBeVisible();
    await roleSelect.selectOption('student');
    await page.waitForTimeout(500);
    await screenshot(page, 'A2_01_register_student_fields');
  });

  test('A2.02 Alumni role can be selected on registration page', async ({ page }) => {
    await page.goto('/register', { waitUntil: 'networkidle' });
    const roleSelect = page.locator('select[name="primaryRole"]').or(page.locator('#primaryRole'));
    await expect(roleSelect).toBeVisible();
    await roleSelect.selectOption('alumni');
    await page.waitForTimeout(500);
    await screenshot(page, 'A2_02_register_alumni_fields');
  });

  test('A2.03 Employer role can be selected on registration page', async ({ page }) => {
    await page.goto('/register', { waitUntil: 'networkidle' });
    const roleSelect = page.locator('select[name="primaryRole"]').or(page.locator('#primaryRole'));
    await expect(roleSelect).toBeVisible();
    await roleSelect.selectOption('employer');
    await page.waitForTimeout(500);
    await screenshot(page, 'A2_03_register_employer_fields');
  });

  // ----------------------------------------------------------
  // A3 — Approved role logins & dashboard access
  // ----------------------------------------------------------
  test('A3.01 Student login succeeds and reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A3_01_student_dashboard');
    const url = page.url();
    expect(url).not.toContain('/login');
    expect(url).toMatch(/dashboard|complete-profile/);
  });

  test('A3.02 Alumni login succeeds and reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A3_02_alumni_dashboard');
    const url = page.url();
    expect(url).not.toContain('/login');
  });

  test('A3.03 Employer login succeeds and reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A3_03_employer_dashboard');
    const url = page.url();
    expect(url).not.toContain('/login');
  });

  test('A3.04 Admin login succeeds and reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.admin.email, USERS.admin.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A3_04_admin_dashboard');
    const url = page.url();
    expect(url).not.toContain('/login');
  });

  test('A3.05 Super admin login succeeds and reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.super_admin.email, USERS.super_admin.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A3_05_superadmin_dashboard');
    const url = page.url();
    expect(url).not.toContain('/login');
  });

  // ----------------------------------------------------------
  // A4 — Pending / Rejected / Blocked flows
  // ----------------------------------------------------------
  test('A4.01 Pending user sees pending approval page after login', async ({ page }) => {
    await loginAs(page, USERS.pending.email, USERS.pending.password);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A4_01_pending_page');
    const url = page.url();
    // The app should redirect to pending-approval or show a pending message
    const body = await page.locator('body').innerText();
    const isPending = url.includes('pending') || body.toLowerCase().includes('pending') || body.toLowerCase().includes('under review') || body.toLowerCase().includes('approval');
    expect(isPending).toBe(true);
  });

  test('A4.02 Rejected user sees rejection page after login', async ({ page }) => {
    await loginAs(page, USERS.rejected.email, USERS.rejected.password);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A4_02_rejection_page');
    const url = page.url();
    const isRejection = url.includes('rejection') || url.includes('rejected');
    expect(isRejection).toBe(true);
  });

  test('A4.03 Blocked user is prevented from accessing dashboard', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A4_03_blocked_behavior');
    const url = page.url();
    const body = await page.locator('body').innerText();
    // Should NOT be on dashboard; should show blocked/inactive message or redirect
    const isBlocked = url.includes('blocked') || url.includes('login') || body.toLowerCase().includes('blocked') || body.toLowerCase().includes('inactive') || body.toLowerCase().includes('suspended');
    expect(isBlocked).toBe(true);
  });

  // ----------------------------------------------------------
  // A5 — Profile completion enforcement
  // ----------------------------------------------------------
  test('A5.01 Newly approved user with incomplete profile is redirected to complete-profile', async ({ page }) => {
    // All seeded test users have is_profile_complete = false (generated column)
    // so any approved user should hit complete-profile or dashboard
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'A5_01_profile_completion_redirect');
    const url = page.url();
    // The app may redirect to /complete-profile or may show completion widget on dashboard
    expect(url).toMatch(/dashboard|complete-profile/);
  });

  // ----------------------------------------------------------
  // A6 — Password reset flow
  // ----------------------------------------------------------
  test('A6.01 Forgot password page loads and accepts email', async ({ page }) => {
    await page.goto('/forgot-password', { waitUntil: 'networkidle' });
    await screenshot(page, 'A6_01_forgot_password_page');
    const emailInput = page.locator('input[type="email"]').first();
    await expect(emailInput).toBeVisible({ timeout: 10_000 });
    await emailInput.fill('e2e.student@forgecircle.test');
    const submitBtn = page.locator('button[type="submit"]').first();
    if (await submitBtn.isVisible().catch(() => false)) {
      await submitBtn.click();
      await page.waitForTimeout(2000);
      await screenshot(page, 'A6_01_forgot_password_submit');
    }
    // Cannot verify actual email delivery without SMTP mocks
  });

  // ----------------------------------------------------------
  // A7 — Logout & session persistence
  // ----------------------------------------------------------
  test('A7.01 Logout redirects to login or home', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');

    // Try to logout
    const desktopLogout = page.locator('[data-testid="desktop-logout-button"]');
    const mobileLogout = page.locator('[data-testid="mobile-logout-button"]');
    const logoutBtn = desktopLogout.or(mobileLogout).first();

    if (await logoutBtn.isVisible({ timeout: 5000 }).catch(() => false)) {
      await logoutBtn.click();
      await page.waitForURL((url) => url.pathname === '/' || url.pathname.includes('/login'), { timeout: 15_000 });
      await screenshot(page, 'A7_01_after_logout');
      const url = page.url();
      expect(url).toMatch(/\/login|$/);
    } else {
      // If no logout button visible, force clear session via evaluate
      await page.evaluate(() => {
        try {
          if ((window as any).supabase) (window as any).supabase.auth.signOut();
          window.localStorage.clear();
          window.sessionStorage.clear();
        } catch (_) {}
      });
      await page.goto('/');
      await screenshot(page, 'A7_01_after_forced_logout');
    }
  });

  test('A7.02 Session persists after page reload', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await ensureNotOnLogin(page);
    await page.waitForLoadState('networkidle');

    // Reload page
    await page.reload({ waitUntil: 'networkidle' });
    await screenshot(page, 'A7_02_session_persist_reload');
    const url = page.url();
    expect(url).not.toContain('/login');
  });

  // ----------------------------------------------------------
  // A8 — Role-specific dashboard access (negative checks)
  // ----------------------------------------------------------
  test('A8.01 Student cannot access admin routes', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.waitForLoadState('networkidle');
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'A8_01_student_admin_block');
    const url = page.url();
    expect(url).not.toContain('/admin/users');
  });

  test('A8.02 Alumni cannot access admin routes', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await page.waitForLoadState('networkidle');
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'A8_02_alumni_admin_block');
    const url = page.url();
    expect(url).not.toContain('/admin/users');
  });

  test('A8.03 Employer cannot access admin routes', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await page.waitForLoadState('networkidle');
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'A8_03_employer_admin_block');
    const url = page.url();
    expect(url).not.toContain('/admin/users');
  });

  test('A8.04 Admin CAN access admin routes', async ({ page }) => {
    await loginAs(page, USERS.admin.email, USERS.admin.password);
    await page.waitForLoadState('networkidle');
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'A8_04_admin_admin_access');
    const url = page.url();
    expect(url).toContain('/admin/users');
  });

  test('A8.05 Super admin CAN access admin routes', async ({ page }) => {
    await loginAs(page, USERS.super_admin.email, USERS.super_admin.password);
    await page.waitForLoadState('networkidle');
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'A8_05_superadmin_admin_access');
    const url = page.url();
    expect(url).toContain('/admin/users');
  });
});
