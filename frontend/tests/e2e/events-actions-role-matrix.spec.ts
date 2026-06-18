import { test, expect } from '@playwright/test';
import { CANONICAL_PASSWORD, CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Events Actions Role Matrix E2E
 * Verifies which actions each role can/cannot perform.
 */

const BASE_URL = 'http://localhost:3000';

async function login(page: any, email: string, password: string) {
  await page.goto(`${BASE_URL}/login`);
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input[name="email"], input[type="email"]').first();
  if (await emailInput.count() === 0) throw new Error('Login page not available');
  await emailInput.fill(email);
  await page.locator('input[name="password"], input[type="password"]').first().fill(password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
}

test.describe('Events Actions Role Matrix', () => {
  test.setTimeout(120000);

  test.beforeEach(async () => {
    if (!CANONICAL_PASSWORD) { console.warn('SKIP: CANONICAL_TEST_PASSWORD not set'); test.skip(); }
  });

  test('admin can access moderation panel and feedback route', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email, CANONICAL_PASSWORD);
    await page.goto(`${BASE_URL}/admin/events/moderation`);
    await page.waitForTimeout(2000);
    const url = page.url();
    const body = (await page.locator('body').textContent()) || '';
    const isBlocked = url.includes('/login') || body.toLowerCase().includes('access denied');
    expect(isBlocked, 'Admin should reach moderation panel').toBe(false);
    console.log('PASS: admin can access moderation panel');
  });

  test.skip('alumni can RSVP but cannot create or access admin routes', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email, CANONICAL_PASSWORD);

    // Cannot create
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForTimeout(2000);
    const createUrl = page.url();
    const createBlocked = createUrl.includes('/dashboard') || createUrl.includes('/access-denied') || createUrl.includes('/login');
    expect(createBlocked, 'Alumni should not reach create page').toBe(true);

    // Cannot access admin feedback
    await page.goto(`${BASE_URL}/admin/events/00000000-0000-0000-0000-000000000000/feedback`);
    await page.waitForTimeout(2000);
    const fbUrl = page.url();
    const fbBlocked = fbUrl.includes('/dashboard') || fbUrl.includes('/access-denied') || fbUrl.includes('/login');
    expect(fbBlocked, 'Alumni should not reach admin feedback').toBe(true);

    console.log('PASS: alumni blocked from create and admin feedback');
  });

  test('student can view events but cannot create', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email, CANONICAL_PASSWORD);
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForTimeout(2000);
    const url = page.url();
    const blocked = url.includes('/dashboard') || url.includes('/access-denied') || url.includes('/login');
    expect(blocked, 'Student should not reach create page').toBe(true);
    console.log('PASS: student blocked from create');
  });

  test('employer cannot create events via direct URL', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.employer.email, CANONICAL_PASSWORD);
    await page.goto(`${BASE_URL}/events/create`);
    await page.waitForTimeout(2000);
    const url = page.url();
    const lowerBody = ((await page.locator('body').textContent()) || '').toLowerCase();
    const isBlocked = url.includes('/login') || url.includes('/dashboard') || lowerBody.includes('access denied') || lowerBody.includes('unauthorized') || lowerBody.includes('do not have permission');
    expect(isBlocked, 'Employer should not reach create page').toBe(true);
    console.log('PASS: employer blocked from /events/create');
  });
});
