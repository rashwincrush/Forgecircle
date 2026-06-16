import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { makeE2EMentorshipMessage } from '../fixtures/test-data';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Mentorship', () => {
  test('mentorship hub loads for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.mentorship);
    await page.waitForLoadState('networkidle');

    const content = page.locator('[data-testid="mentorship-page"], h1, h2').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('find mentors tab renders', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto('/mentorship?tab=find');
    await page.waitForLoadState('networkidle');

    const tab = page.locator('[data-testid="find-mentors-tab"], button, a', { hasText: /find mentor/i }).first();
    const mentorCards = page.locator('[data-testid="mentor-card"]');
    const emptyState = page.locator('text=/no mentor|no result/i');

    const hasTab = await tab.isVisible({ timeout: 8_000 }).catch(() => false);
    const hasCards = (await mentorCards.count()) > 0;
    const hasEmpty = await emptyState.isVisible({ timeout: 3_000 }).catch(() => false);

    expect(hasTab || hasCards || hasEmpty, 'Find mentors section should render').toBe(true);
  });

  test('request mentorship button is visible on a mentor profile', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto('/mentorship?tab=find');
    await page.waitForLoadState('networkidle');

    const mentorCards = page.locator('[data-testid="mentor-card"]');
    const count = await mentorCards.count();
    if (count === 0) {
      test.skip(true, 'No mentor cards in test environment');
      return;
    }

    await mentorCards.first().click();
    await page.waitForLoadState('networkidle');

    const requestBtn = page.locator('[data-testid="request-mentorship-button"], button', { hasText: /request|connect|mentorship/i }).first();
    const alreadySent = page.locator('text=/pending|already sent|request sent/i');

    const hasBtn = await requestBtn.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasAlready = await alreadySent.isVisible({ timeout: 3_000 }).catch(() => false);

    expect(hasBtn || hasAlready, 'Request button or pending state should be visible').toBe(true);
  });

  test('my requests tab loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto('/mentorship?tab=requests&sub=sent');
    await page.waitForLoadState('networkidle');

    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('requests-to-me tab loads for alumni', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto('/mentorship?tab=requests&sub=received');
    await page.waitForLoadState('networkidle');

    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('active mentorships tab loads', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto('/mentorship?tab=mentee');
    await page.waitForLoadState('networkidle');

    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });
});
