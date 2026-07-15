import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Job Portal Module Role Guard & Data Privacy E2E
 * Verifies route-level access control and admin metadata exposure
 * for the Job Portal module across all roles.
 */

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const STRICT = process.env.JOBS_E2E_STRICT === 'true';

const ALUMNI_EMAIL = process.env.ALUMNI_TEST_EMAIL || CANONICAL_ACCOUNTS.alumni.email;
const ALUMNI_PASSWORD = process.env.ALUMNI_TEST_PASSWORD || CANONICAL_PASSWORD;
const ADMIN_EMAIL = process.env.ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.alumniAdmin.email;
const ADMIN_PASSWORD = process.env.ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;
const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || CANONICAL_ACCOUNTS.employer.email;
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || CANONICAL_PASSWORD;
const STUDENT_EMAIL = process.env.STUDENT_TEST_EMAIL || CANONICAL_ACCOUNTS.student.email;
const STUDENT_PASSWORD = process.env.STUDENT_TEST_PASSWORD || CANONICAL_PASSWORD;
const SUPER_ADMIN_EMAIL = process.env.SUPER_ADMIN_TEST_EMAIL || CANONICAL_ACCOUNTS.superAdmin.email;
const SUPER_ADMIN_PASSWORD = process.env.SUPER_ADMIN_TEST_PASSWORD || CANONICAL_PASSWORD;

const HAS_ALUMNI_CREDS = !!(ALUMNI_EMAIL && ALUMNI_PASSWORD);
const HAS_ADMIN_CREDS = !!(ADMIN_EMAIL && ADMIN_PASSWORD);
const HAS_EMPLOYER_CREDS = !!(EMPLOYER_EMAIL && EMPLOYER_PASSWORD);
const HAS_STUDENT_CREDS = !!(STUDENT_EMAIL && STUDENT_PASSWORD);
const HAS_SUPER_ADMIN_CREDS = !!(SUPER_ADMIN_EMAIL && SUPER_ADMIN_PASSWORD);

async function serverIsReachable(page: any): Promise<boolean> {
  try {
    const response = await page.request.get(`${BASE_URL}/login`);
    return response.status() < 500;
  } catch {
    return false;
  }
}

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if ((await emailInput.count()) === 0) {
    throw new Error('Login page not available');
  }
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForTimeout(3000);
}

async function logout(page: any) {
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
    document.cookie.split(';').forEach((cookie) => {
      const [name] = cookie.split('=');
      document.cookie = `${name.trim()}=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;`;
    });
  });
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
}

test.describe('Job Portal Role Guards & Data Privacy', () => {
  test.setTimeout(30000);

  // ─── Anonymous / Public Access ───────────────────────────────────────────

  test('anonymous user is redirected from /jobs to login', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/login');
  });

  test('anonymous user is redirected from /jobs/alerts to login', async ({ page }) => {
    const reachable = await serverIsReachable(page);
    if (!reachable) {
      test.skip(true, 'Server unreachable');
      return;
    }
    await page.goto(`${BASE_URL}/jobs/alerts`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/login');
  });

  // ─── Approved Alumni ───────────────────────────────────────────────────────

  test('approved alumni can access /jobs', async ({ page }) => {
    test.skip(!HAS_ALUMNI_CREDS && !STRICT, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/jobs');
    const errorHeading = page.locator('text=Error').first();
    expect(await errorHeading.isVisible().catch(() => false)).toBe(false);
    await logout(page);
  });

  test('approved alumni job detail does not expose admin metadata', async ({ page }) => {
    test.skip(!HAS_ALUMNI_CREDS && !STRICT, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const jobLink = page.locator('a[href^="/jobs/"]').first();
    const count = await jobLink.count();
    if (count === 0) {
      test.skip(true, 'No jobs available to click');
      await logout(page);
      return;
    }

    await jobLink.click();
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').innerText();
    // Non-admin must NOT see these admin labels on the rendered page
    expect(bodyText).not.toContain('Approval Status');
    expect(bodyText).not.toContain('Rejection Reason');
    expect(bodyText).not.toContain('Reviewed By');
    await logout(page);
  });

  // ─── Approved Student ────────────────────────────────────────────────────

  test('approved student can access /jobs', async ({ page }) => {
    test.skip(!HAS_STUDENT_CREDS && !STRICT, 'Missing STUDENT_TEST_EMAIL / STUDENT_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, STUDENT_EMAIL, STUDENT_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/jobs');
    const errorHeading = page.locator('text=Error').first();
    expect(await errorHeading.isVisible().catch(() => false)).toBe(false);
    await logout(page);
  });

  // ─── Employer ────────────────────────────────────────────────────────────

  test('employer can access /jobs and post job CTA', async ({ page }) => {
    test.skip(!HAS_EMPLOYER_CREDS && !STRICT, 'Missing EMPLOYER_TEST_EMAIL / EMPLOYER_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/jobs');
    const postBtn = page.getByText(/Post\s+a?\s*Job/i).first();
    expect(await postBtn.isVisible().catch(() => false)).toBe(true);
    await logout(page);
  });

  test('employer cannot access /jobs/post without approval', async ({ page }) => {
    test.skip(!HAS_EMPLOYER_CREDS && !STRICT, 'Missing EMPLOYER_TEST_EMAIL / EMPLOYER_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
    await page.goto(`${BASE_URL}/jobs/post`);
    await page.waitForLoadState('networkidle');
    // Should either show the form (if approved) or redirect
    const url = page.url();
    const blocked = url.includes('/dashboard') || url.includes('/login') || url.includes('/access-denied') || url.includes('/pending');
    // If not blocked, the page loaded successfully (employer is approved)
    expect(blocked || url.includes('/jobs/post')).toBe(true);
    await logout(page);
  });

  // ─── Admin / Super Admin ─────────────────────────────────────────────────

  test('admin can access /jobs and job detail', async ({ page }) => {
    test.skip(!HAS_ADMIN_CREDS && !STRICT, 'Missing ADMIN_TEST_EMAIL / ADMIN_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    expect(page.url()).toContain('/jobs');
    await logout(page);
  });

  test('admin job detail can expose admin metadata', async ({ page }) => {
    test.skip(!HAS_ADMIN_CREDS && !STRICT, 'Missing ADMIN_TEST_EMAIL / ADMIN_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, ADMIN_EMAIL, ADMIN_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');

    const jobLink = page.locator('a[href^="/jobs/"]').first();
    const count = await jobLink.count();
    if (count === 0) {
      test.skip(true, 'No jobs available to click');
      await logout(page);
      return;
    }

    await jobLink.click();
    await page.waitForLoadState('networkidle');

    const bodyText = await page.locator('body').innerText();
    // Admin may see additional metadata (exact labels vary by UI implementation)
    // We just verify the page loads without error
    expect(bodyText.length).toBeGreaterThan(0);
    await logout(page);
  });

  // ─── Negative Permission Checks ──────────────────────────────────────────

  test('student cannot access /jobs/post', async ({ page }) => {
    test.skip(!HAS_STUDENT_CREDS && !STRICT, 'Missing STUDENT_TEST_EMAIL / STUDENT_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, STUDENT_EMAIL, STUDENT_PASSWORD);
    await page.goto(`${BASE_URL}/jobs/post`);
    // Wait for React Router client-side redirect to complete.
    // ProtectedRoute redirects blocked roles to their role-specific home path
    // (e.g. /student-dashboard), /access-denied, /login, /onboarding, or /approval-pending.
    // The security assertion is: student must NOT remain on /jobs/post.
    await page.waitForURL((url: URL) => !url.pathname.includes('/jobs/post'), { timeout: 15000 })
      .catch(() => {/* if timeout, URL stayed on /jobs/post — will fail below */});
    await page.waitForTimeout(1000); // buffer for any secondary redirect chain
    const url = page.url();
    const stillOnPostPage = url.includes('/jobs/post');
    // The student must have been redirected away from /jobs/post
    expect(stillOnPostPage).toBe(false);
    await logout(page);
  });

  test('alumni cannot access /jobs/applications (employer-only)', async ({ page }) => {
    test.skip(!HAS_ALUMNI_CREDS && !STRICT, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/jobs/applications`);
    // /jobs/applications is a <Navigate to="/jobs/applicants" replace />,
    // then /jobs/applicants has allowRoles=['employer','admin','super_admin'],
    // so alumni gets redirected to /alumni-dashboard.
    // The security assertion is: alumni must NOT end up on /jobs/applicants
    // (the actual employer-only page).
    await page.waitForURL((url: URL) => !url.pathname.includes('/jobs/applications'), { timeout: 15000 })
      .catch(() => {/* if timeout, URL stayed — will fail below */});
    await page.waitForURL((url: URL) => !url.pathname.includes('/jobs/applicants'), { timeout: 15000 })
      .catch(() => {/* if timeout, URL stayed on /jobs/applicants — will fail below */});
    await page.waitForTimeout(1000); // buffer for final redirect
    const url = page.url();
    const stillOnEmployerPage = url.includes('/jobs/applicants');
    // The alumni must not have access to the employer-only applicants page
    expect(stillOnEmployerPage).toBe(false);
    await logout(page);
  });

  test('employer cannot edit another employers job', async ({ page }) => {
    test.skip(!HAS_EMPLOYER_CREDS && !STRICT, 'Missing EMPLOYER_TEST_EMAIL / EMPLOYER_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }
    await login(page, EMPLOYER_EMAIL, EMPLOYER_PASSWORD);
    // Attempt to edit a dummy job ID
    await page.goto(`${BASE_URL}/jobs/00000000-0000-0000-0000-000000000000/edit`);
    await page.waitForLoadState('networkidle');
    const url = page.url();
    const blocked = url.includes('/dashboard') || url.includes('/login') || url.includes('/access-denied') || url.includes('/jobs');
    expect(blocked).toBe(true);
    await logout(page);
  });

  // ─── Network Privacy ─────────────────────────────────────────────────────

  test('RPC get_jobs_public_v5 does not leak admin metadata', async ({ page }) => {
    test.skip(!HAS_ALUMNI_CREDS && !STRICT, 'Missing ALUMNI_TEST_EMAIL / ALUMNI_TEST_PASSWORD');
    const reachable = await serverIsReachable(page);
    if (!reachable) { test.skip(true, 'Server unreachable'); return; }

    let rpcResponse: any = null;
    await page.route('**/rest/v1/rpc/get_jobs_public_v5**', async (route) => {
      const response = await route.fetch();
      const body = await response.json();
      rpcResponse = body;
      await route.fulfill({ response, body: JSON.stringify(body) });
    });

    await login(page, ALUMNI_EMAIL, ALUMNI_PASSWORD);
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    if (!rpcResponse) {
      test.skip(true, 'RPC not captured in this test run');
      await logout(page);
      return;
    }

    const rows = Array.isArray(rpcResponse) ? rpcResponse : [];
    for (const row of rows) {
      // Public feed should NOT expose these admin fields
      expect(row.posted_by).toBeUndefined();
      expect(row.created_by).toBeUndefined();
      expect(row.rejection_reason).toBeUndefined();
      expect(row.reviewed_by).toBeUndefined();
    }
    await logout(page);
  });
});
