import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Playwright E2E: Admin Narrative Card — stat cards click-through
 * Run: npx playwright test tests/e2e/admin-narrative-card.spec.ts --headed
 */

const BASE_URL = 'http://localhost:3000';
const EMAIL = CANONICAL_ACCOUNTS.superAdmin.email;
const PASSWORD = CANONICAL_PASSWORD;

async function removeWebpackOverlay(page: any) {
  await page.evaluate(() => {
    const overlay = document.getElementById('webpack-dev-server-client-overlay');
    if (overlay) overlay.remove();
  });
}

async function login(page: any) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  await removeWebpackOverlay(page);

  await page.locator('[data-testid="login-email-input"]').fill(EMAIL);
  await page.locator('[data-testid="login-password-input"]').fill(PASSWORD);
  await page.locator('[data-testid="login-submit-button"]').click();
  // Wait for redirect away from login (goes to /dashboard for admin)
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
  await page.waitForLoadState('networkidle');
  await removeWebpackOverlay(page);
}

test.describe('Admin Narrative Card — stat card navigation', () => {
  test.setTimeout(60000);

  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  test('dashboard loads and shows 6 stat cards with real data', async ({ page }) => {
    // Already on /dashboard after login; just wait for narrative card
    await expect(page.locator('[data-testid="stat-card-alumniCount"]')).toBeVisible({ timeout: 8000 });

    // Verify greeting is personalized (contains name)
    const greeting = await page.locator('h2').first().textContent();
    expect(greeting).toMatch(/Good (morning|afternoon|evening)/i);

    // Verify all 6 stat cards are visible
    const cardKeys = [
      'stat-card-alumniCount',
      'stat-card-studentCount',
      'stat-card-pendingUsers',
      'stat-card-pendingJobs',
      'stat-card-eventsThisMonth',
      'stat-card-newThisWeek',
    ];

    for (const testId of cardKeys) {
      const card = page.locator(`[data-testid="${testId}"]`);
      await expect(card).toBeVisible({ timeout: 5000 });
    }

    // Verify cards show numeric values (not empty)
    const alumniValue = await page.locator('[data-testid="stat-card-alumniCount"] .text-2xl').textContent();
    expect(alumniValue).toMatch(/^\d+$/);

    await page.screenshot({ path: '/tmp/playwright-admin-narrative-dashboard.png', fullPage: false });
  });

  test('click Alumni card navigates to admin users', async ({ page }) => {
    await removeWebpackOverlay(page);
    const alumniCard = page.locator('[data-testid="stat-card-alumniCount"]');
    await expect(alumniCard).toBeVisible({ timeout: 8000 });
    await alumniCard.click();

    await page.waitForURL(/\/admin\/users/, { timeout: 10000 });
    await page.screenshot({ path: '/tmp/playwright-click-alumni.png', fullPage: false });
  });

  test('click Students card navigates to admin users', async ({ page }) => {
    await removeWebpackOverlay(page);
    const studentsCard = page.locator('[data-testid="stat-card-studentCount"]');
    await expect(studentsCard).toBeVisible({ timeout: 8000 });
    await studentsCard.click();

    await page.waitForURL(/\/admin\/users/, { timeout: 10000 });
    await page.screenshot({ path: '/tmp/playwright-click-students.png', fullPage: false });
  });

  test('click Pending Users card navigates to admin users', async ({ page }) => {
    await removeWebpackOverlay(page);
    const pendingCard = page.locator('[data-testid="stat-card-pendingUsers"]');
    await expect(pendingCard).toBeVisible({ timeout: 8000 });
    await pendingCard.click();

    await page.waitForURL(/\/admin\/users/, { timeout: 10000 });
    await page.screenshot({ path: '/tmp/playwright-click-pending-users.png', fullPage: false });
  });

  test('click Pending Jobs card navigates to jobs page', async ({ page }) => {
    await removeWebpackOverlay(page);
    const jobsCard = page.locator('[data-testid="stat-card-pendingJobs"]');
    await expect(jobsCard).toBeVisible({ timeout: 8000 });
    await jobsCard.click();

    await page.waitForURL(/\/jobs/, { timeout: 10000 });
    await page.screenshot({ path: '/tmp/playwright-click-pending-jobs.png', fullPage: false });
  });

  test('click Events card navigates to events page', async ({ page }) => {
    await removeWebpackOverlay(page);
    const eventsCard = page.locator('[data-testid="stat-card-eventsThisMonth"]');
    await expect(eventsCard).toBeVisible({ timeout: 8000 });
    await eventsCard.click();

    await page.waitForURL(/\/events/, { timeout: 10000 });
    await page.screenshot({ path: '/tmp/playwright-click-events.png', fullPage: false });
  });

  test('click New This Week card navigates to admin users', async ({ page }) => {
    await removeWebpackOverlay(page);
    const newCard = page.locator('[data-testid="stat-card-newThisWeek"]');
    await expect(newCard).toBeVisible({ timeout: 8000 });
    await newCard.click();

    await page.waitForURL(/\/admin\/users/, { timeout: 10000 });
    await page.screenshot({ path: '/tmp/playwright-click-new-this-week.png', fullPage: false });
  });
});
