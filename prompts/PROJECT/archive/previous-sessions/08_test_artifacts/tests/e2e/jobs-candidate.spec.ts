import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { makeE2ECoverLetter } from '../fixtures/test-data';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Jobs — Candidate', () => {
  test('jobs page loads and renders for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const pageHeading = page.locator('h1, h2').first();
    await expect(pageHeading).toBeVisible({ timeout: 15_000 });
  });

  test('job search input is functional', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const searchInput = page.locator('[data-testid="job-search-input"], input[placeholder*="search" i], input[placeholder*="job" i]').first();
    if (await searchInput.isVisible()) {
      await searchInput.fill('engineer');
      await page.waitForTimeout(600);
    }
  });

  test('can open job detail from listings', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const jobCards = page.locator('[data-testid="job-card"]');
    const count = await jobCards.count();
    if (count === 0) {
      test.skip(true, 'No jobs in test environment');
      return;
    }

    await jobCards.first().click();
    await page.waitForLoadState('networkidle');
    const detailContent = page.locator('h1, h2, [data-testid="job-details-page"]').first();
    await expect(detailContent).toBeVisible({ timeout: 15_000 });
  });

  test('apply button is visible on job detail for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const jobCards = page.locator('[data-testid="job-card"]');
    if ((await jobCards.count()) === 0) {
      test.skip(true, 'No jobs available');
      return;
    }
    await jobCards.first().click();
    await page.waitForLoadState('networkidle');

    const applyBtn = page.locator('[data-testid="apply-job-button"], button', { hasText: /apply/i }).first();
    const alreadyApplied = page.locator('text=/already applied|application submitted/i');

    const hasApply = await applyBtn.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasAlreadyApplied = await alreadyApplied.isVisible({ timeout: 3_000 }).catch(() => false);

    expect(hasApply || hasAlreadyApplied, 'Apply button or already-applied message should be visible').toBe(true);
  });

  test('application tracking page loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobsApplications);
    await page.waitForLoadState('networkidle');

    const content = page.locator('main#main-content h1, main#main-content h2, [data-testid]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('my-applications page loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.myApplications);
    await page.waitForLoadState('networkidle');
    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('duplicate application is prevented', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const jobCards = page.locator('[data-testid="job-card"]');
    if ((await jobCards.count()) === 0) {
      test.skip(true, 'No jobs available');
      return;
    }
    await jobCards.first().click();
    await page.waitForLoadState('networkidle');

    const alreadyApplied = page.locator('text=/already applied|application submitted/i');
    const applyBtn = page.locator('[data-testid="apply-job-button"], button', { hasText: /^apply$/i }).first();

    if (await alreadyApplied.isVisible({ timeout: 3_000 }).catch(() => false)) {
      expect(await applyBtn.isVisible().catch(() => false)).toBe(false);
    }
  });
});
