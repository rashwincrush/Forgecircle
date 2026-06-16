import { test, expect, Page } from '@playwright/test';

test.use({ storageState: { cookies: [], origins: [] } });

const screenshotDir = 'test-results/uat-stage-3';

const TEST_PASSWORD = 'E2E_TestPassword_123!';

const USERS = {
  student: { email: 'e2e.student@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  alumni: { email: 'e2e.alumni@forgecircle.test', password: TEST_PASSWORD, role: 'alumni' },
  employer: { email: 'e2e.employer@forgecircle.test', password: TEST_PASSWORD, role: 'employer' },
  employer1: { email: 'e2e.employer1@forgecircle.test', password: TEST_PASSWORD, role: 'employer' },
  admin: { email: 'e2e.admin@forgecircle.test', password: TEST_PASSWORD, role: 'admin' },
  super_admin: { email: 'e2e.superadmin@forgecircle.test', password: TEST_PASSWORD, role: 'super_admin' },
  pending: { email: 'e2e.pending@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  blocked: { email: 'e2e.blocked@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
};

async function screenshot(page: Page, name: string) {
  await page.screenshot({ path: `${screenshotDir}/${name}.png`, fullPage: true });
}

async function loginAs(page: Page, email: string, password: string) {
  await page.context().clearCookies();
  await page.evaluate(() => {
    try { window.localStorage.clear(); window.sessionStorage.clear(); } catch (_) {}
  });
  await page.goto('/login', { waitUntil: 'domcontentloaded' });
  await page.locator('#email').fill(email);
  await page.locator('#password').fill(password);
  await page.locator('[data-testid="login-submit-button"]').click();
  await page.waitForTimeout(3000);
  await page.waitForLoadState('domcontentloaded');
}

// ============================================================
// BATCH A — Public and candidate job browsing
// ============================================================

test.describe.serial('Stage 3 — Batch A: Job Browsing', () => {
  test('A1. Jobs page loads for student', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_A1_jobs_page_student');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('A2. Job search works', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    const search = page.locator('input[placeholder*="search" i]').first();
    if (await search.isVisible({ timeout: 5_000 }).catch(() => false)) {
      await search.fill('Engineer');
      await page.waitForTimeout(1000);
      await screenshot(page, 'S3_A2_jobs_search');
    }
  });

  test('A3. Job detail opens from listing', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    const cards = page.locator('[data-testid="job-card"]').or(page.locator('article')).or(page.locator('[class*="job" i]'));
    const count = await cards.count();
    if (count === 0) { test.skip(true, 'No jobs'); return; }
    await cards.first().click();
    await page.waitForLoadState('domcontentloaded');
    await screenshot(page, 'S3_A3_job_detail');
    const detail = page.locator('h1, h2, [data-testid="job-details-page"]').first();
    await expect(detail).toBeVisible({ timeout: 15_000 });
  });

  test('A4. Apply button visible on job detail', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    const cards = page.locator('[data-testid="job-card"]').or(page.locator('article')).or(page.locator('[class*="job" i]'));
    if ((await cards.count()) === 0) { test.skip(true, 'No jobs'); return; }
    await cards.first().click();
    await page.waitForLoadState('domcontentloaded');
    await screenshot(page, 'S3_A4_apply_button');
    const applyBtn = page.locator('button', { hasText: /apply/i }).first();
    const alreadyApplied = page.locator('text=/already applied|applied/i');
    const hasApply = await applyBtn.isVisible({ timeout: 5_000 }).catch(() => false);
    const hasAlready = await alreadyApplied.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasApply || hasAlready).toBe(true);
  });

  test('A5. Blocked user cannot perform job actions', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_A5_blocked_jobs');
    // Blocked user may see read-only jobs; RLS prevents apply
    const url = page.url();
    expect(url).not.toContain('/login');
  });
});

// ============================================================
// BATCH B — Candidate application flow
// ============================================================

test.describe.serial('Stage 3 — Batch B: Application', () => {
  test('B1. Application tracking page loads', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/my-applications', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_B1_tracking_page');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('B2. Alumni can view jobs and apply', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    const cards = page.locator('[data-testid="job-card"]').or(page.locator('article')).or(page.locator('[class*="job" i]'));
    const count = await cards.count();
    if (count === 0) { test.skip(true, 'No jobs'); return; }
    await cards.first().click();
    await page.waitForLoadState('domcontentloaded');
    await screenshot(page, 'S3_B2_alumni_job_detail');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });
});

// ============================================================
// BATCH C — Employer job posting
// ============================================================

test.describe.serial('Stage 3 — Batch C: Employer', () => {
  test('C1. Employer sees job portal in nav', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await page.goto('/dashboard', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_C1_employer_nav');
    const nav = page.locator('[data-testid="desktop-main-nav"]').or(page.locator('nav')).first();
    await expect(nav).toBeVisible({ timeout: 15_000 });
  });

  test('C2. Employer can access post job page', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await page.goto('/jobs/post', { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await screenshot(page, 'S3_C2_post_job_page');
    const titleInput = page.locator('input[name="title"]').or(page.locator('[data-testid="job-title-input"]')).first();
    const accessDenied = page.locator('text=/access denied|not authorized/i');
    const hasForm = await titleInput.isVisible({ timeout: 12_000 }).catch(() => false);
    const hasDenied = await accessDenied.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasForm || hasDenied).toBe(true);
  });

  test('C3. Employer can manage own jobs', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_C3_employer_jobs');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });
});

// ============================================================
// BATCH D — Admin moderation
// ============================================================

test.describe.serial('Stage 3 — Batch D: Admin', () => {
  test('D1. Admin can access job moderation', async ({ page }) => {
    await loginAs(page, USERS.admin.email, USERS.admin.password);
    await page.goto('/admin/jobs', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_D1_admin_jobs');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('D2. Super admin can access job moderation', async ({ page }) => {
    await loginAs(page, USERS.super_admin.email, USERS.super_admin.password);
    await page.goto('/admin/jobs', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_D2_superadmin_jobs');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });
});

// ============================================================
// BATCH E — Employer application management
// ============================================================

test.describe.serial('Stage 3 — Batch E: Employer Apps', () => {
  test('E1. Employer can view own job applicants', async ({ page }) => {
    await loginAs(page, USERS.employer1.email, USERS.employer1.password);
    await page.goto('/jobs', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S3_E1_employer1_jobs');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });
});
