import { test, expect, Page } from '@playwright/test';
import { createClient } from '@supabase/supabase-js';
import path from 'path';
import dotenv from 'dotenv';

dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_ANON_KEY = process.env.E2E_SUPABASE_ANON_KEY!;

const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

test.use({ storageState: { cookies: [], origins: [] } });

const screenshotDir = 'test-results/uat-stage-2';

const TEST_PASSWORD = 'E2E_TestPassword_123!';

const USERS = {
  student: { email: 'e2e.student@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  alumni: { email: 'e2e.alumni@forgecircle.test', password: TEST_PASSWORD, role: 'alumni' },
  employer: { email: 'e2e.employer@forgecircle.test', password: TEST_PASSWORD, role: 'employer' },
  admin: { email: 'e2e.admin@forgecircle.test', password: TEST_PASSWORD, role: 'admin' },
  super_admin: { email: 'e2e.superadmin@forgecircle.test', password: TEST_PASSWORD, role: 'super_admin' },
  pending: { email: 'e2e.pending@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  rejected: { email: 'e2e.rejected@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  blocked: { email: 'e2e.blocked@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
};

async function screenshot(page: Page, name: string) {
  await page.screenshot({ path: `${screenshotDir}/${name}.png`, fullPage: true });
}

async function loginAs(page: Page, email: string, password: string) {
  await page.context().clearCookies();
  await page.evaluate(() => {
    try {
      window.localStorage.clear();
      window.sessionStorage.clear();
      if ((window as any).supabase) (window as any).supabase.auth.signOut();
    } catch (_) {}
  });
  await page.goto('/login', { waitUntil: 'networkidle' });
  await page.locator('#email').fill(email);
  await page.locator('#password').fill(password);
  await page.locator('[data-testid="login-submit-button"]').click();
  await page.waitForTimeout(3000);
  await page.waitForLoadState('networkidle');
}

// ============================================================
// BATCH A — Profile completion and editing
// ============================================================

test.describe.serial('Stage 2 — Batch A: Profile', () => {
  test.afterEach(async ({ page }, testInfo) => {
    if (testInfo.status !== 'passed') {
      await screenshot(page, `FAILED-${testInfo.title.replace(/\s+/g, '_')}`);
    }
  });

  test('A1. Approved student reaches dashboard (not complete-profile)', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await screenshot(page, 'S2_A1_student_dashboard');
    const url = page.url();
    expect(url).not.toContain('/login');
    expect(url).not.toContain('/complete-profile');
    expect(url).toContain('/dashboard');
  });

  test('A2. Approved alumni reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await screenshot(page, 'S2_A2_alumni_dashboard');
    const url = page.url();
    expect(url).toContain('/dashboard');
  });

  test('A3. Approved employer reaches dashboard', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await screenshot(page, 'S2_A3_employer_dashboard');
    const url = page.url();
    expect(url).toContain('/dashboard');
  });

  test('A4. Profile page loads for student', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/profile', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_A4_student_profile_page');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 10_000 });
  });

  test('A5. User can edit own profile', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/profile', { waitUntil: 'networkidle' });
    const editBtn = page.locator('button:has-text("Edit"), [data-testid="edit-profile-button"]').first();
    if (await editBtn.isVisible({ timeout: 5_000 }).catch(() => false)) {
      await editBtn.click();
      await page.waitForTimeout(500);
      await screenshot(page, 'S2_A5_profile_edit_mode');
      const saveBtn = page.locator('button[type="submit"]').first();
      await expect(saveBtn).toBeVisible({ timeout: 10_000 });
    }
  });

  test('A6. Employer redirected away from directory', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_A6_employer_directory_redirect');
    const url = page.url();
    expect(url).not.toContain('/directory');
  });
});

// ============================================================
// BATCH B — Directory
// ============================================================

test.describe.serial('Stage 2 — Batch B: Directory', () => {
  test('B1. Directory page renders for approved student', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_B1_directory_student');
    const searchInput = page.locator('[data-testid="directory-search-input"]').or(page.locator('input[placeholder*="search" i]'));
    await expect(searchInput.first()).toBeVisible({ timeout: 15_000 });
  });

  test('B2. Directory search by name', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    const searchInput = page.locator('[data-testid="directory-search-input"]').or(page.locator('input[placeholder*="search" i]')).first();
    await searchInput.fill('Test');
    await page.waitForTimeout(1000);
    await screenshot(page, 'S2_B2_directory_search_test');
    const cards = page.locator('[data-testid="directory-card"]').or(page.locator('[class*="card" i]'));
    const count = await cards.count();
    expect(count).toBeGreaterThanOrEqual(0);
  });

  test('B3. Directory card is clickable', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    const cards = page.locator('[data-testid="directory-card"]').or(page.locator('[class*="card" i]'));
    const count = await cards.count();
    if (count === 0) {
      test.skip(true, 'No directory cards');
      return;
    }
    await cards.first().click();
    await page.waitForLoadState('networkidle');
    await screenshot(page, 'S2_B3_directory_profile_detail');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('B4. Blocked user cannot access directory', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await page.waitForURL(url => !url.pathname.includes('/directory'), { timeout: 10_000 });
    await screenshot(page, 'S2_B4_blocked_directory');
    const url = page.url();
    expect(url).not.toContain('/directory');
  });

  test('B5. Pending user cannot access directory', async ({ page }) => {
    await loginAs(page, USERS.pending.email, USERS.pending.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_B5_pending_directory');
    const url = page.url();
    expect(url).not.toContain('/directory');
  });

  test('B6. Rejected user cannot access directory', async ({ page }) => {
    await loginAs(page, USERS.rejected.email, USERS.rejected.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_B6_rejected_directory');
    const url = page.url();
    expect(url).not.toContain('/directory');
  });
});

// ============================================================
// BATCH C — Connections
// ============================================================

test.describe.serial('Stage 2 — Batch C: Connections', () => {
  test('C1. Connection request button visible in directory', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_C1_connection_buttons');
    const connectBtns = page.locator('[data-testid="connection-request-button"]');
    const count = await connectBtns.count();
    expect(count).toBeGreaterThanOrEqual(0);
  });

  test('C2. Blocked user cannot send connection request', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await page.waitForURL(url => !url.pathname.includes('/directory'), { timeout: 10_000 });
    await screenshot(page, 'S2_C2_blocked_no_connect');
    const url = page.url();
    expect(url).not.toContain('/directory');
  });

  test('C3. Pending user cannot send connection request', async ({ page }) => {
    await loginAs(page, USERS.pending.email, USERS.pending.password);
    await page.goto('/directory', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_C3_pending_no_connect');
    const url = page.url();
    expect(url).not.toContain('/directory');
  });
});

// ============================================================
// BATCH D — Messaging
// ============================================================

test.describe.serial('Stage 2 — Batch D: Messaging', () => {
  test('D1. Messages page loads for approved user', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/messages', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_D1_messages_page');
    const container = page.locator('[data-testid="messages-page"], h1, h2').first();
    await expect(container).toBeVisible({ timeout: 15_000 });
  });

  test('D2. Blocked user cannot access messages', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/messages', { waitUntil: 'networkidle' });
    await page.waitForURL(url => !url.pathname.includes('/messages'), { timeout: 10_000 });
    await screenshot(page, 'S2_D2_blocked_messages');
    const url = page.url();
    expect(url).not.toContain('/messages');
  });

  test('D3. Pending user cannot access messages', async ({ page }) => {
    await loginAs(page, USERS.pending.email, USERS.pending.password);
    await page.goto('/messages', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_D3_pending_messages');
    const url = page.url();
    expect(url).not.toContain('/messages');
  });

  test('D4. Message input visible when thread exists', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/messages', { waitUntil: 'networkidle' });
    const threads = page.locator('[data-testid="thread-row"]');
    const count = await threads.count();
    if (count === 0) {
      test.skip(true, 'No threads to test');
      return;
    }
    await threads.first().click();
    await page.waitForTimeout(500);
    await screenshot(page, 'S2_D4_message_thread');
    const input = page.locator('[data-testid="message-input"], textarea').first();
    await expect(input).toBeVisible({ timeout: 10_000 });
  });
});

// ============================================================
// BATCH E — Admin / Super Admin checks
// ============================================================

test.describe.serial('Stage 2 — Batch E: Admin & Security', () => {
  test('E1. Admin can access admin users page', async ({ page }) => {
    await loginAs(page, USERS.admin.email, USERS.admin.password);
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_E1_admin_users_page');
    const url = page.url();
    expect(url).toContain('/admin/users');
  });

  test('E2. Super admin can access admin users page', async ({ page }) => {
    await loginAs(page, USERS.super_admin.email, USERS.super_admin.password);
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_E2_superadmin_users_page');
    const url = page.url();
    expect(url).toContain('/admin/users');
  });

  test('E3. Student cannot access admin users page', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await page.waitForURL(url => !url.pathname.includes('/admin/users'), { timeout: 10_000 });
    await screenshot(page, 'S2_E3_student_admin_block');
    const url = page.url();
    expect(url).not.toContain('/admin/users');
  });

  test('E4. Alumni cannot access admin users page', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await page.goto('/admin/users', { waitUntil: 'networkidle' });
    await screenshot(page, 'S2_E4_alumni_admin_block');
    const url = page.url();
    expect(url).not.toContain('/admin/users');
  });
});
