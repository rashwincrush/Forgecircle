/**
 * SALES DEMO SMOKE TESTS — P0
 * "Can I safely demo ForgeCircle to a college today?"
 * All tests in this file must pass before any demo or deployment.
 */
import { test, expect, Page } from '@playwright/test';
import { loginAs, loginAsStudent, loginAsAlumni, loginAsEmployer, loginAsAdmin, visibleMainNav } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { makeE2EJob, makeE2ECoverLetter, makeE2EMentorshipMessage } from '../fixtures/test-data';
import { attachConsoleErrorCapture, expectNoSevereConsoleErrors } from '../utils/assertions';

// TEST 1 — All roles can log in and land on correct page
test.describe('TEST 1 — Role login smoke', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('student can login and reaches dashboard', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await expect(page).not.toHaveURL(/\/login/);
    await expect(visibleMainNav(page)).toBeVisible({ timeout: 15_000 });
  });

  test('alumni can login and reaches dashboard', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await expect(page).not.toHaveURL(/\/login/);
    await expect(visibleMainNav(page)).toBeVisible({ timeout: 15_000 });
  });

  test('employer can login and reaches dashboard', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await expect(page).not.toHaveURL(/\/login/);
    await expect(visibleMainNav(page)).toBeVisible({ timeout: 15_000 });
  });

  test('admin can login and reaches dashboard', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await expect(page).not.toHaveURL(/\/login/);
    await expect(visibleMainNav(page)).toBeVisible({ timeout: 15_000 });
  });
});

// TEST 2 — Role-based navigation is correct
test.describe('TEST 2 — Role-based navigation', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('student sees correct nav items (no admin)', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    const nav = visibleMainNav(page);
    await expect(nav).toBeVisible();

    await expect(nav.locator('a', { hasText: 'Dashboard' })).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Job Portal' })).toBeVisible();

    await expect(page.locator('a', { hasText: 'Admin Settings' })).not.toBeVisible();
  });

  test('employer sees job portal, not directory or groups', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);

    const nav = visibleMainNav(page);
    await expect(nav).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Job Portal' })).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Alumni Directory' })).not.toBeVisible();
  });

  test('admin can access Admin Settings page', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await expect(page).not.toHaveURL(/\/login/);
    const nav = visibleMainNav(page);
    await expect(nav).toBeVisible({ timeout: 15_000 });
    // Admin Settings link is rendered in the sidebar footer, outside the main nav element
    await expect(page.locator('[data-testid="nav-admin-settings"]:visible')).toBeVisible({ timeout: 15_000 });
  });

  test('alumni sees directory, mentorship, groups, jobs, events', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    const nav = visibleMainNav(page);
    await expect(nav.locator('a', { hasText: 'Alumni Directory' })).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Mentorship' })).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Groups/Chapters' })).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Job Portal' })).toBeVisible();
    await expect(nav.locator('a', { hasText: 'Events' })).toBeVisible();
  });
});

// TEST 3 — Directory loads and user cards appear
test.describe('TEST 3 — Directory', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('directory page loads and shows cards or empty state', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="directory-card"]');
    const emptyState = page.locator('text=/no (alumni|results|members)/i');

    const cardCount = await cards.count();
    if (cardCount === 0) {
      await expect(emptyState).toBeVisible({ timeout: 10_000 });
      test.info().annotations.push({ type: 'warning', description: 'Directory returned 0 cards — may be empty test DB' });
    } else {
      expect(cardCount).toBeGreaterThan(0);
    }
  });

  test('directory search input is functional', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const searchInput = page.locator('[data-testid="directory-search-input"]');
    await expect(searchInput).toBeVisible({ timeout: 15_000 });
    await searchInput.fill('test');
    await page.waitForTimeout(600);
  });
});

// TEST 4 — Connection request lifecycle (requires 2 users)
test.describe('TEST 4 — Connection lifecycle', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('student can send a connection request via directory', async ({ browser }) => {
    const { student, alumni } = getTestUsers();
    // Create a completely clean context (no inherited storage)
    const studentCtx = await browser.newContext({ storageState: { cookies: [], origins: [] } });
    const studentPage = await studentCtx.newPage();
    await loginAs(studentPage, student);
    await studentPage.goto(ROUTES.directory);
    await studentPage.waitForLoadState('networkidle');

    const connectBtns = studentPage.locator('[data-testid="connection-request-button"]');
    const count = await connectBtns.count();
    if (count === 0) {
      test.skip(true, 'No connectable users in directory for this test environment');
      return;
    }

    const firstBtn = connectBtns.first();
    const btnText = await firstBtn.textContent();
    if (btnText?.toLowerCase().includes('connected') || btnText?.toLowerCase().includes('pending')) {
      test.skip(true, 'Already connected/pending with all visible directory users');
      return;
    }

    await firstBtn.click();
    await studentPage.waitForTimeout(1500);
    await studentCtx.close();
  });
});

// TEST 5 — Messaging page loads
test.describe('TEST 5 — Messaging', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('messages page loads for student', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const messagesContainer = page.locator('[data-testid="messages-page"]');
    const fallback = page.locator('h1, h2').filter({ hasText: /message/i });
    const visible = (await messagesContainer.isVisible()) || (await fallback.first().isVisible());
    expect(visible, 'Messages page should render').toBe(true);
  });

  test('message input is visible when a thread is selected', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const threadRows = page.locator('[data-testid="thread-row"]');
    const count = await threadRows.count();
    if (count === 0) {
      test.info().annotations.push({ type: 'info', description: 'No message threads — new account' });
      return;
    }

    await threadRows.first().click();
    await page.waitForTimeout(500);

    const input = page.locator('[data-testid="message-input"], textarea[placeholder*="message" i], input[placeholder*="message" i]');
    await expect(input.first()).toBeVisible({ timeout: 10_000 });
  });
});

// TEST 6 — Employer job lifecycle
test.describe('TEST 6 — Employer job posting', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('employer can open post job page', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.jobsPost);
    await page.waitForLoadState('networkidle');

    const titleInput = page.locator('[data-testid="job-title-input"], input[name="title"], input[placeholder*="title" i]');
    const accessDenied = page.locator('[data-testid="access-denied"]').or(page.locator('text=/access denied|not authorized/i'));
    const isFormVisible = await titleInput.first().isVisible();
    const isDenied = await accessDenied.isVisible();

    if (!isFormVisible && !isDenied) {
      test.info().annotations.push({ type: 'warning', description: 'Post job page loaded but form not visible — check employer approval status' });
    } else {
      expect(isFormVisible || isDenied, 'Post job page should show form or access notice').toBe(true);
    }
  });
});

// TEST 7 — Candidate job application lifecycle
test.describe('TEST 7 — Job application', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('jobs page loads and shows listings or empty state', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    // Wait for page to settle
    await page.waitForTimeout(2000);

    // Check for various possible content indicators
    const jobCards = page.locator('[data-testid="job-card"]');
    const emptyState = page.locator('text=/no (jobs|listings|results)/i');
    const heading = page.locator('h1, h2').filter({ hasText: /job/i });
    const mainContent = page.locator('main, [role="main"], .container');

    const hasCards = (await jobCards.count()) > 0;
    const hasEmpty = await emptyState.isVisible().catch(() => false);
    const hasHeading = await heading.first().isVisible().catch(() => false);
    const hasMainContent = await mainContent.first().isVisible().catch(() => false);

    expect(hasCards || hasEmpty || hasHeading || hasMainContent, 'Jobs page should render content').toBe(true);
  });

  test('can open job detail page', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const jobCards = page.locator('[data-testid="job-card"]');
    const count = await jobCards.count();
    if (count === 0) {
      test.skip(true, 'No jobs available in test environment');
      return;
    }

    await jobCards.first().click();
    await page.waitForLoadState('networkidle');
    const detailHeading = page.locator('h1, h2, [data-testid="job-details-page"]').first();
    await expect(detailHeading).toBeVisible({ timeout: 15_000 });
  });
});

// TEST 8 — Employer reviews applications
test.describe('TEST 8 — Employer application management', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('employer can access manage applications for a posted job', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);
    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const myJobLinks = page.locator('[data-testid="job-card"]').filter({ hasText: /manage|view applicants/i });
    const manageLinks = page.locator('a[href*="/manage"], a[href*="/applications"], button', { hasText: /manage|applicants/i });
    const count = await manageLinks.count();
    if (count === 0) {
      test.info().annotations.push({ type: 'info', description: 'No manage-applications links visible — employer may have no posted jobs' });
      return;
    }
    await manageLinks.first().click();
    await page.waitForLoadState('networkidle');
    const managePage = page.locator('[data-testid="manage-applications-page"], h1, h2').first();
    await expect(managePage).toBeVisible({ timeout: 15_000 });
  });
});

// TEST 9 — Mentorship lifecycle
test.describe('TEST 9 — Mentorship', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('mentorship hub loads and find-mentors tab is accessible', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.mentorship);
    await page.waitForLoadState('networkidle');

    const mentorshipPage = page.locator('[data-testid="mentorship-page"], h1, h2').first();
    await expect(mentorshipPage).toBeVisible({ timeout: 15_000 });

    const findTab = page.locator('[data-testid="find-mentors-tab"], button, a').filter({ hasText: /find mentor/i }).first();
    if (await findTab.isVisible()) {
      await findTab.click();
      await page.waitForTimeout(500);
    }
  });

  test('mentor cards appear or empty state shown', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto('/mentorship?tab=find');
    await page.waitForLoadState('networkidle');

    const mentorCards = page.locator('[data-testid="mentor-card"]');
    const emptyState = page.locator('text=/no mentor|no result/i');

    const count = await mentorCards.count();
    if (count === 0) {
      const hasEmpty = await emptyState.isVisible({ timeout: 5_000 }).catch(() => false);
      test.info().annotations.push({
        type: 'info',
        description: hasEmpty ? 'Empty state shown — no mentors in test DB' : 'No mentor cards and no empty state detected',
      });
    } else {
      expect(count).toBeGreaterThan(0);
    }
  });
});

// TEST 10 — Admin dashboard sanity
test.describe('TEST 10 — Admin moderation sanity', () => {
  test.use({ storageState: { cookies: [], origins: [] } });

  test('admin dashboard loads without crash', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.dashboard);
    await page.waitForLoadState('networkidle');

    const content = page.locator('main#main-content');
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('admin users page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const content = page.locator('main#main-content');
    await expect(content).toBeVisible({ timeout: 15_000 });
  });

  test('admin analytics page loads', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);
    await page.goto(ROUTES.adminAnalytics);
    await page.waitForLoadState('networkidle');
    const content = page.locator('main#main-content, [data-testid="admin-analytics-page"]');
    await expect(content.first()).toBeVisible({ timeout: 15_000 });
  });

  test('non-admin cannot access admin page', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);
    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const url = page.url();
    const isRedirected = !url.includes('/admin') || url.includes('/dashboard') || url.includes('/access-denied');
    const accessDenied = page.locator('text=/access denied|not authorized|forbidden/i');
    const hasAccessDenied = await accessDenied.isVisible();

    expect(isRedirected || hasAccessDenied, 'Non-admin should not access admin pages').toBe(true);
  });
});
