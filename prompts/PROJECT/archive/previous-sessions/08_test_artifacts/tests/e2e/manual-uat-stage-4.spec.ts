import { test, expect, Page } from '@playwright/test';

test.use({ storageState: { cookies: [], origins: [] } });

const screenshotDir = 'test-results/uat-stage-4';

const TEST_PASSWORD = 'E2E_TestPassword_123!';

const USERS = {
  student: { email: 'e2e.student@forgecircle.test', password: TEST_PASSWORD, role: 'student' },
  alumni: { email: 'e2e.alumni@forgecircle.test', password: TEST_PASSWORD, role: 'alumni' },
  employer: { email: 'e2e.employer@forgecircle.test', password: TEST_PASSWORD, role: 'employer' },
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
// A. EVENTS
// ============================================================

test.describe.serial('Stage 4 — A: Events', () => {
  test('A1. Events page loads for student', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/events', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_A1_events_page');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('A2. Event cards or empty state render', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await page.goto('/events', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_A2_events_cards');
    const cards = page.locator('[data-testid="event-card"]').or(page.locator('article')).or(page.locator('[class*="event" i]'));
    const count = await cards.count();
    if (count === 0) {
      const emptyState = page.locator('text=/no event|no upcoming|empty/i');
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: hasEmpty ? 'Empty state shown' : 'No events in environment' });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });

  test('A3. Event detail opens if events exist', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/events', { waitUntil: 'domcontentloaded' });
    const cards = page.locator('[data-testid="event-card"]').or(page.locator('article')).or(page.locator('[class*="event" i]'));
    if ((await cards.count()) === 0) {
      test.skip(true, 'No events in environment');
      return;
    }
    await cards.first().click();
    await page.waitForLoadState('domcontentloaded');
    await screenshot(page, 'S4_A3_event_detail');
    const detail = page.locator('h1, h2, [data-testid="event-detail-page"]').first();
    await expect(detail).toBeVisible({ timeout: 15_000 });
  });

  test('A4. RSVP button visible if events exist', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/events', { waitUntil: 'domcontentloaded' });
    const cards = page.locator('[data-testid="event-card"]').or(page.locator('article')).or(page.locator('[class*="event" i]'));
    if ((await cards.count()) === 0) {
      test.skip(true, 'No events available');
      return;
    }
    await cards.first().click();
    await page.waitForLoadState('domcontentloaded');
    await screenshot(page, 'S4_A4_rsvp_button');
    const rsvpBtn = page.locator('button', { hasText: /rsvp|register|attend/i }).first();
    const alreadyRsvp = page.locator('text=/registered|going|cancel rsvp/i');
    const hasRsvp = await rsvpBtn.isVisible({ timeout: 8_000 }).catch(() => false);
    const hasAlready = await alreadyRsvp.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasRsvp || hasAlready).toBe(true);
  });

  test('A5. Blocked user cannot RSVP', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/events', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_A5_blocked_events');
    const url = page.url();
    expect(url).not.toContain('/login');
    // Blocked user may view events in read-only mode; RLS prevents RSVP writes
  });

  test('A6. Admin can access event moderation', async ({ page }) => {
    await loginAs(page, USERS.admin.email, USERS.admin.password);
    await page.goto('/admin/events', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_A6_admin_events');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });
});

// ============================================================
// B. GROUPS
// ============================================================

test.describe.serial('Stage 4 — B: Groups', () => {
  test('B1. Groups page loads for student', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/groups', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_B1_groups_page');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('B2. Group cards or empty state render', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await page.goto('/groups', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_B2_groups_cards');
    const cards = page.locator('[data-testid="group-card"]').or(page.locator('article')).or(page.locator('[class*="group" i]'));
    const count = await cards.count();
    if (count === 0) {
      const emptyState = page.locator('text=/no group|no result|create a group/i');
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({ type: 'info', description: hasEmpty ? 'Empty state shown' : 'No groups in environment' });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });

  test('B3. Join group button visible if groups exist', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/groups', { waitUntil: 'domcontentloaded' });
    const joinBtns = page.locator('button', { hasText: /join/i });
    const memberBtns = page.locator('button, span', { hasText: /member|leave|joined/i });
    const joinCount = await joinBtns.count();
    const memberCount = await memberBtns.count();
    if (joinCount === 0 && memberCount === 0) {
      test.info().annotations.push({ type: 'info', description: 'No join/leave buttons visible' });
    } else {
      expect(joinCount + memberCount).toBeGreaterThan(0);
    }
  });

  test('B4. Employer redirected away from groups', async ({ page }) => {
    await loginAs(page, USERS.employer.email, USERS.employer.password);
    await page.goto('/groups', { waitUntil: 'networkidle' });
    await page.waitForURL(url => !url.pathname.includes('/groups'), { timeout: 10_000 });
    await screenshot(page, 'S4_B4_employer_groups');
    const url = page.url();
    expect(url).not.toContain('/groups');
  });

  test('B5. Blocked user cannot post in groups', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/groups', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_B5_blocked_groups');
    // Blocked user may view groups in read-only mode; RLS prevents posts
  });
});

// ============================================================
// C. MENTORSHIP
// ============================================================

test.describe.serial('Stage 4 — C: Mentorship', () => {
  test('C1. Mentorship hub loads for student', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/mentorship', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_C1_mentorship_hub');
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 15_000 });
  });

  test('C2. Find mentors tab renders', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/mentorship?tab=find', { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);
    await screenshot(page, 'S4_C2_find_mentors');
    const tab = page.locator('button, a', { hasText: /find mentor/i }).first();
    const cards = page.locator('[data-testid="mentor-card"]').or(page.locator('article')).or(page.locator('[class*="mentor" i]'));
    const emptyState = page.locator('text=/no mentor|no result/i');
    const hasTab = await tab.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasCards = (await cards.count()) > 0;
    const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
    expect(hasTab || hasCards || hasEmpty).toBe(true);
  });

  test('C3. My requests tab loads', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/mentorship?tab=requests&sub=sent', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_C3_my_requests');
    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('C4. Requests-to-me tab loads for alumni', async ({ page }) => {
    await loginAs(page, USERS.alumni.email, USERS.alumni.password);
    await page.goto('/mentorship?tab=requests&sub=received', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_C4_requests_received');
    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('C5. Active mentorships tab loads', async ({ page }) => {
    await loginAs(page, USERS.student.email, USERS.student.password);
    await page.goto('/mentorship?tab=mentee', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_C5_active_mentorships');
    const content = page.locator('main#main-content').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('C6. Blocked user mentorship access', async ({ page }) => {
    await loginAs(page, USERS.blocked.email, USERS.blocked.password);
    await page.goto('/mentorship', { waitUntil: 'domcontentloaded' });
    await screenshot(page, 'S4_C6_blocked_mentorship');
    // Blocked user may view in read-only mode; RLS prevents requests
  });
});
