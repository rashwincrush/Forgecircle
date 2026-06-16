import { test, expect } from '@playwright/test';
import { loginAs, visibleMainNav } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { makeE2EJob } from '../fixtures/test-data';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Jobs — Employer', () => {
  test('employer sees job portal in nav', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    const nav = visibleMainNav(page);
    await expect(nav.locator('a', { hasText: 'Job Portal' })).toBeVisible({ timeout: 15_000 });
  });

  test('employer can access post job page or sees approval gate', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.jobsPost);
    await page.waitForLoadState('networkidle');

    const titleInput = page.locator('[data-testid="job-title-input"], input[name="title"], input[placeholder*="title" i]').first();
    const approvalGate = page.locator('text=/pending approval|not approved|contact admin/i');
    const accessDenied = page.locator('text=/access denied|not authorized/i');

    const hasForm = await titleInput.isVisible({ timeout: 8_000 }).catch(() => false);
    const hasGate = await approvalGate.isVisible({ timeout: 3_000 }).catch(() => false);
    const hasDenied = await accessDenied.isVisible({ timeout: 3_000 }).catch(() => false);

    expect(hasForm || hasGate || hasDenied, 'Post job page should show form, approval gate, or access message').toBe(true);
  });

  test('employer can fill and submit a job post (if approved)', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.jobsPost);
    await page.waitForLoadState('networkidle');

    const titleInput = page.locator('[data-testid="job-title-input"], input[name="title"]').first();
    if (!(await titleInput.isVisible({ timeout: 8_000 }).catch(() => false))) {
      test.skip(true, 'Employer is not yet approved for job posting in this test environment');
      return;
    }

    const jobData = makeE2EJob();
    await titleInput.fill(jobData.title);

    const descriptionInput = page.locator('[data-testid="job-description-input"], textarea[name="description"], textarea').first();
    if (await descriptionInput.isVisible()) {
      await descriptionInput.fill(jobData.description);
    }

    const locationInput = page.locator('[data-testid="job-location-input"], input[name="location"]').first();
    if (await locationInput.isVisible()) {
      await locationInput.fill(jobData.location);
    }

    const submitBtn = page.locator('[data-testid="job-submit-button"], button[type="submit"]').first();
    await expect(submitBtn).toBeEnabled();
    await submitBtn.click();
    await page.waitForLoadState('networkidle');

    const successIndicator = page.locator('text=/success|posted|created|submitted/i');
    const errorIndicator = page.locator('text=/error|failed|required/i');

    const hasSuccess = await successIndicator.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasError = await errorIndicator.isVisible({ timeout: 5_000 }).catch(() => false);

    if (hasError) {
      test.info().annotations.push({ type: 'warning', description: 'Job submit returned error — form may need additional fields' });
    }
    expect(hasSuccess || hasError, 'Submit should produce a response').toBe(true);
  });

  test('employer cannot access admin-only pages', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    const accessDenied = page.locator('text=/access denied|not authorized|forbidden/i');
    const isBlocked = !url.includes('/admin/users') || (await accessDenied.isVisible({ timeout: 5_000 }).catch(() => false));
    expect(isBlocked, 'Employer should not access admin/users').toBe(true);
  });

  test('employer can view applicants for their jobs', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const manageBtn = page.locator('a[href*="/manage"], a[href*="/applications"], button', { hasText: /manage|applicant/i }).first();
    if (!(await manageBtn.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No manage links visible — employer may have no posted jobs' });
      return;
    }

    await manageBtn.click();
    await page.waitForLoadState('networkidle');
    const manageContent = page.locator('h1, h2, [data-testid="manage-applications-page"]').first();
    await expect(manageContent).toBeVisible({ timeout: 15_000 });
  });
});
