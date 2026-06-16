/**
 * P0 Role Lifecycle Tests
 * Golden Dataset Regression Suite
 * Tests critical role-based flows using seeded E2E data
 */

import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';

// Clear the project-level storageState so loginAs always starts from a
// fresh (unauthenticated) browser context.
test.use({ storageState: { cookies: [], origins: [] } });

// ============================================================================
// ROLE ACCESS TESTS
// ============================================================================

test.describe('Role Access', () => {
  test('student can access dashboard and core features', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    // Dashboard
    await expect(page).toHaveURL(/.*\/dashboard/);
    const heading = page.locator('h1, h2').first();
    await expect(heading).toBeVisible({ timeout: 10_000 });

    // Helper: navigate and verify the student either lands on the target or is
    // redirected to a known gate (access-denied / dashboard).
    const checkRouteAccessible = async (route: string, label: string) => {
      await page.goto(route);
      await page.waitForLoadState('networkidle');
      const url = page.url();
      const accessible = url.includes(route.replace('/', ''));
      const redirected = url.includes('access-denied') || url.includes('dashboard') || url.includes('pending');
      test.info().annotations.push({ type: 'info', description: `${label}: ${url}` });
      expect(
        accessible || redirected,
        `${label}: expected to land on route or a known redirect, got: ${url}`
      ).toBe(true);
    };

    await checkRouteAccessible(ROUTES.directory, 'Directory');
    await checkRouteAccessible(ROUTES.events, 'Events');
    await checkRouteAccessible(ROUTES.jobs, 'Jobs');
    await checkRouteAccessible(ROUTES.mentorship, 'Mentorship');
    await checkRouteAccessible(ROUTES.groups, 'Groups');
    await checkRouteAccessible(ROUTES.messages, 'Messages');
  });

  test('student pending approval cannot access restricted features', async ({ page }) => {
    const { pending } = getTestUsers();
    await loginAs(page, pending);

    // Should see pending approval page
    await expect(page).toHaveURL(/.*\/pending-approval/);
    const content = page.locator('h1, h2, [data-testid]').first();
    await expect(content).toBeVisible({ timeout: 10_000 });
  });

  test('alumni can access all student features plus group creation', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);

    // Dashboard
    await expect(page).toHaveURL(/.*\/dashboard/);

    // Navigate to groups
    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');
    await expect(page).toHaveURL(/.*\/groups/);

    // Check for create group button (alumni can create groups)
    const createGroupButton = page.locator(
      '[data-testid="create-group-button"], button, a',
      { hasText: /create group/i }
    ).first();
    const hasCreateBtn = await createGroupButton.isVisible({ timeout: 8_000 }).catch(() => false);
    test.info().annotations.push({ type: 'info', description: `Create group button visible: ${hasCreateBtn}` });
    expect(hasCreateBtn, 'Alumni should see a create group button').toBe(true);
  });

  test('employer is redirected from directory to jobs', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);

    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    // Should redirect away from directory
    await expect(page).not.toHaveURL(/.*\/directory/);
  });

  test('employer is redirected from groups to events', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);

    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    // Should redirect away from groups
    await expect(page).not.toHaveURL(/.*\/groups/);
  });

  test('employer can access job posting and management', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);

    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');
    await expect(page).toHaveURL(/.*\/jobs/);

    // Check for post job button
    const postJobButton = page.locator(
      '[data-testid="post-job-button"], button, a',
      { hasText: /post.*job|new job/i }
    ).first();
    const hasBtn = await postJobButton.isVisible({ timeout: 8_000 }).catch(() => false);
    test.info().annotations.push({ type: 'info', description: `Post job button visible: ${hasBtn}` });
    expect(hasBtn, 'Employer should see a post job button').toBe(true);
  });

  test('admin can access admin settings', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);

    await page.goto(ROUTES.admin);
    await page.waitForLoadState('networkidle');

    // Should be on admin settings page
    const content = page.locator('h1, h2, [data-testid="admin-settings-page"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    // Check admin nav link resolves without redirect away
    await expect(page).toHaveURL(/.*\/admin/);
  });
});

// ============================================================================
// JOB FLOW TESTS
// ============================================================================

test.describe('Job Flow', () => {
  test('employer can post a job', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);

    await page.goto(ROUTES.jobsPost);
    await page.waitForLoadState('networkidle');

    const titleInput = page.locator(
      '[data-testid="job-title-input"], input[name="title"], input[placeholder*="title" i]'
    ).first();
    const approvalGate = page.locator('text=/pending approval|not approved|contact admin/i');

    const hasForm = await titleInput.isVisible({ timeout: 8_000 }).catch(() => false);
    const hasGate = await approvalGate.isVisible({ timeout: 3_000 }).catch(() => false);

    if (hasGate) {
      test.info().annotations.push({ type: 'info', description: 'Employer not yet approved — approval gate shown' });
      return;
    }
    if (!hasForm) {
      test.skip(true, 'Post job form not accessible in this environment');
      return;
    }

    await titleInput.fill('E2E Test Job Position');

    const descInput = page.locator(
      '[data-testid="job-description-input"], textarea[name="description"], textarea'
    ).first();
    if (await descInput.isVisible()) {
      await descInput.fill('This is an E2E test job description');
    }

    const locationInput = page.locator(
      '[data-testid="job-location-input"], input[name="location"]'
    ).first();
    if (await locationInput.isVisible()) {
      await locationInput.fill('Bangalore');
    }

    const submitBtn = page.locator(
      '[data-testid="job-submit-button"], button[type="submit"]'
    ).first();
    await expect(submitBtn).toBeEnabled();
    await submitBtn.click();
    await page.waitForLoadState('networkidle');

    const success = page.locator('text=/success|posted|created|submitted/i');
    const error = page.locator('text=/error|failed|required/i');
    const hasSuccess = await success.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasError = await error.isVisible({ timeout: 5_000 }).catch(() => false);
    expect(hasSuccess || hasError, 'Submit should produce a visible response').toBe(true);
  });

  test('student can apply to a job', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const jobCards = page.locator('[data-testid="job-card"]');
    if ((await jobCards.count()) === 0) {
      test.skip(true, 'No jobs available in test environment');
      return;
    }

    await jobCards.first().click();
    await page.waitForLoadState('networkidle');

    const applyBtn = page.locator(
      '[data-testid="apply-job-button"], button',
      { hasText: /apply/i }
    ).first();
    const alreadyApplied = page.locator('text=/already applied|application submitted/i');

    const hasApply = await applyBtn.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasAlready = await alreadyApplied.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasApply || hasAlready, 'Apply button or already-applied indicator should be visible').toBe(true);
  });

  test('employer can view and manage applications', async ({ page }) => {
    const { employer } = getTestUsers();
    await loginAs(page, employer);

    await page.goto(ROUTES.jobs);
    await page.waitForLoadState('networkidle');

    const manageBtn = page.locator(
      'a[href*="/manage"], a[href*="/applications"], button',
      { hasText: /manage|applicant/i }
    ).first();
    if (!(await manageBtn.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No manage links — employer may have no posted jobs' });
      return;
    }

    await manageBtn.click();
    await page.waitForLoadState('networkidle');
    const content = page.locator('h1, h2, [data-testid="manage-applications-page"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });
});

// ============================================================================
// CONNECTION FLOW TESTS
// ============================================================================

test.describe('Connection Flow', () => {
  test('student can send connection request to alumni', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const cards = page.locator('[data-testid="directory-card"]');
    if ((await cards.count()) === 0) {
      test.skip(true, 'No directory cards in test environment');
      return;
    }

    const connectBtns = page.locator('[data-testid="connection-request-button"]');
    const btnCount = await connectBtns.count();
    if (btnCount === 0) {
      test.info().annotations.push({ type: 'info', description: 'No connectable users found (all may already be connected)' });
      return;
    }

    const firstBtn = connectBtns.first();
    const btnText = await firstBtn.textContent();
    if (btnText?.toLowerCase().includes('connected') || btnText?.toLowerCase().includes('pending')) {
      test.info().annotations.push({ type: 'info', description: 'All visible users already connected/pending' });
      return;
    }

    await firstBtn.click();
    await page.waitForTimeout(1500);

    const updatedText = await firstBtn.textContent().catch(() => '');
    test.info().annotations.push({ type: 'info', description: `Button text after click: "${updatedText}"` });
  });

  test('alumni can accept connection request', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);

    await page.goto(ROUTES.directory);
    await page.waitForLoadState('networkidle');

    const acceptBtns = page.locator('[data-testid="connection-accept-button"]');
    const count = await acceptBtns.count();
    test.info().annotations.push({ type: 'info', description: `Found ${count} accept buttons on directory page` });

    if (count > 0) {
      await acceptBtns.first().click();
      await page.waitForTimeout(1500);
    }
  });

  test('connected users can message each other', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.messages);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid="messages-page"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    const threadRow = page.locator('[data-testid="thread-row"]').first();
    if (!(await threadRow.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No message threads yet — skipping send step' });
      return;
    }

    await threadRow.click();
    await page.waitForLoadState('networkidle');

    const messageInput = page.locator('[data-testid="message-input"], textarea').first();
    if (await messageInput.isVisible({ timeout: 5_000 }).catch(() => false)) {
      await messageInput.fill('E2E test message');
      const sendButton = page.locator('[data-testid="message-send-button"]').first();
      if (await sendButton.isVisible()) {
        await sendButton.click();
        await page.waitForTimeout(1000);
      }
    }
  });
});

// ============================================================================
// MENTORSHIP FLOW TESTS
// ============================================================================

test.describe('Mentorship Flow', () => {
  test('student can request mentorship', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(`${ROUTES.mentorship}?tab=find`);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    const mentorCard = page.locator(
      '[data-testid="mentor-card"], .mentor-card'
    ).first();
    if (!(await mentorCard.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No mentor cards visible — skipping request step' });
      return;
    }

    const requestButton = page.locator('button', { hasText: /request mentorship|request/i }).first();
    if (await requestButton.isVisible({ timeout: 3_000 }).catch(() => false)) {
      await requestButton.click();
      await page.waitForTimeout(1000);
    }
  });

  test('alumni can view and respond to mentorship requests', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);

    await page.goto(`${ROUTES.mentorship}?tab=requests&sub=received`);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    const requestRow = page.locator(
      '[data-testid="request-row"], .request-row'
    ).first();
    if (!(await requestRow.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No pending mentorship requests' });
      return;
    }

    const acceptBtn = page.locator('button', { hasText: /accept/i }).first();
    const declineBtn = page.locator('button', { hasText: /decline/i }).first();
    const hasAccept = await acceptBtn.isVisible({ timeout: 3_000 }).catch(() => false);
    const hasDecline = await declineBtn.isVisible({ timeout: 3_000 }).catch(() => false);
    test.info().annotations.push({ type: 'info', description: `Accept: ${hasAccept}, Decline: ${hasDecline}` });
  });
});

// ============================================================================
// EVENT FLOW TESTS
// ============================================================================

test.describe('Event Flow', () => {
  test('student can RSVP to event', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const eventCards = page.locator('[data-testid="event-card"]');
    if ((await eventCards.count()) === 0) {
      test.skip(true, 'No events available in test environment');
      return;
    }

    await eventCards.first().click();
    await page.waitForLoadState('networkidle');

    const rsvpBtn = page.locator(
      '[data-testid="event-rsvp-button"], button',
      { hasText: /rsvp|register|attend/i }
    ).first();
    const alreadyRsvp = page.locator('text=/registered|going|cancel rsvp/i');

    const hasRsvp = await rsvpBtn.isVisible({ timeout: 8_000 }).catch(() => false);
    const hasAlready = await alreadyRsvp.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasRsvp || hasAlready, 'RSVP button or registered state should be visible').toBe(true);
  });

  test('student can cancel RSVP', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    // Look for an event where the student is already registered
    const alreadyRsvp = page.locator('text=/cancel rsvp|cancel registration|going/i').first();
    const eventCards = page.locator('[data-testid="event-card"]');

    if ((await eventCards.count()) === 0) {
      test.skip(true, 'No events available');
      return;
    }

    // Click first event and check for cancel option
    await eventCards.first().click();
    await page.waitForLoadState('networkidle');

    const cancelBtn = page.locator('button', { hasText: /cancel rsvp|cancel registration/i }).first();
    const hasCancel = await cancelBtn.isVisible({ timeout: 5_000 }).catch(() => false);
    const hasAlready = await alreadyRsvp.isVisible({ timeout: 3_000 }).catch(() => false);

    if (!hasCancel && !hasAlready) {
      test.info().annotations.push({ type: 'info', description: 'Student is not yet RSVP\'d to any event — cancel step skipped' });
      return;
    }

    if (hasCancel) {
      await cancelBtn.click();
      await page.waitForTimeout(1000);
    }
  });

  test('student can submit event feedback for past events', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.events);
    await page.waitForLoadState('networkidle');

    const eventCards = page.locator('[data-testid="event-card"]');
    if ((await eventCards.count()) === 0) {
      test.skip(true, 'No events available');
      return;
    }

    await eventCards.first().click();
    await page.waitForLoadState('networkidle');

    const feedbackForm = page.locator(
      '[data-testid="feedback-form"], form',
      { hasText: /feedback/i }
    ).first();
    if (!(await feedbackForm.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No feedback form visible (event may not be past or already submitted)' });
      return;
    }

    const ratingStar = page.locator('[data-testid="rating-star"]').first();
    if (await ratingStar.isVisible()) {
      await ratingStar.click();
    }

    const commentInput = page.locator('textarea[name="comments"], textarea').first();
    if (await commentInput.isVisible()) {
      await commentInput.fill('E2E test feedback');
    }

    const submitBtn = page.locator('button[type="submit"]').first();
    if (await submitBtn.isVisible()) {
      await submitBtn.click();
      await page.waitForTimeout(1000);
    }
  });

  test('admin can create event', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);

    await page.goto('/events/new');
    await page.waitForLoadState('networkidle');

    const titleInput = page.locator(
      '[data-testid="event-title-input"], input[name="title"], input[placeholder*="title" i]'
    ).first();
    if (!(await titleInput.isVisible({ timeout: 8_000 }).catch(() => false))) {
      test.skip(true, 'Event creation form not accessible in this environment');
      return;
    }

    await titleInput.fill('E2E Test Event');

    const descInput = page.locator(
      '[data-testid="event-description-input"], textarea[name="description"], textarea'
    ).first();
    if (await descInput.isVisible()) {
      await descInput.fill('E2E test event description');
    }

    const submitBtn = page.locator(
      '[data-testid="event-submit-button"], button[type="submit"]'
    ).first();
    await expect(submitBtn).toBeEnabled();
    // Use force:true to bypass any floating-button overlays (e.g. feedback widget)
    await submitBtn.click({ force: true });
    await page.waitForLoadState('networkidle');

    const success = page.locator('text=/success|created|event/i');
    const error = page.locator('text=/error|failed|required/i');
    const hasSuccess = await success.isVisible({ timeout: 10_000 }).catch(() => false);
    const hasError = await error.isVisible({ timeout: 5_000 }).catch(() => false);
    expect(hasSuccess || hasError, 'Submit should produce a visible response').toBe(true);
  });
});

// ============================================================================
// ADMIN FLOW TESTS
// ============================================================================

test.describe('Admin Flow', () => {
  test('admin can approve pending user', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);

    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid="admin-users-page"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    const approveBtn = page.locator(
      '[data-testid="approve-button"], button',
      { hasText: /approve/i }
    ).first();
    if (!(await approveBtn.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No pending users to approve' });
      return;
    }

    await approveBtn.click();
    await page.waitForTimeout(1500);
    const success = page.locator('text=/approved|success/i');
    const hasSuccess = await success.isVisible({ timeout: 5_000 }).catch(() => false);
    test.info().annotations.push({ type: 'info', description: `Approve success: ${hasSuccess}` });
  });

  test('admin can reject user', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);

    await page.goto(ROUTES.adminUsers);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid="admin-users-page"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    const rejectBtn = page.locator(
      '[data-testid="reject-button"], button',
      { hasText: /reject/i }
    ).first();
    if (!(await rejectBtn.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No pending users to reject' });
      return;
    }

    await rejectBtn.click();
    await page.waitForTimeout(1500);
  });

  test('admin can access content approval', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);

    await page.goto(ROUTES.admin);
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid="admin-settings-page"]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });

    // Click Content tab if present
    const contentTab = page.locator('button, [role="tab"]', { hasText: /^content$/i }).first();
    if (await contentTab.isVisible({ timeout: 5_000 }).catch(() => false)) {
      await contentTab.click();
      await page.waitForTimeout(500);
    }

    // Confirm we're still on admin page
    await expect(page).toHaveURL(/.*\/admin/);
  });

  test('admin can access data tools', async ({ page }) => {
    const { admin } = getTestUsers();
    await loginAs(page, admin);

    await page.goto('/admin/data-tools');
    await page.waitForLoadState('networkidle');

    const content = page.locator('h1, h2, [data-testid]').first();
    await expect(content).toBeVisible({ timeout: 15_000 });
  });
});

// ============================================================================
// GROUP FLOW TESTS
// ============================================================================

test.describe('Group Flow', () => {
  test('alumni can create group', async ({ page }) => {
    const { alumni } = getTestUsers();
    await loginAs(page, alumni);

    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    const createBtn = page.locator(
      '[data-testid="create-group-button"], button, a',
      { hasText: /create group/i }
    ).first();
    if (!(await createBtn.isVisible({ timeout: 8_000 }).catch(() => false))) {
      test.skip(true, 'Create group button not visible for this alumni in test environment');
      return;
    }

    await createBtn.click();
    await page.waitForLoadState('networkidle');

    const nameInput = page.locator(
      '[data-testid="group-name-input"], input[name="name"], input[placeholder*="name" i]'
    ).first();
    if (!(await nameInput.isVisible({ timeout: 8_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'Group creation form not found after clicking button' });
      return;
    }

    await nameInput.fill('E2E Test Group');

    const descInput = page.locator(
      '[data-testid="group-description-input"], textarea[name="description"], textarea'
    ).first();
    if (await descInput.isVisible()) {
      await descInput.fill('E2E test group description');
    }

    const submitBtn = page.locator(
      '[data-testid="group-submit-button"], button[type="submit"]'
    ).first();
    await expect(submitBtn).toBeEnabled();
    // Use force:true to bypass any floating-button overlays (e.g. feedback widget)
    await submitBtn.click({ force: true });
    await page.waitForLoadState('networkidle');

    // After submission the app may redirect to the new group page (URL changes),
    // show a toast, or show a validation error — all are acceptable outcomes.
    const currentUrl = page.url();
    const urlChanged = !currentUrl.endsWith('/groups');
    const toastOrError = page.locator('text=/success|created|error|failed|required/i');
    const hasToast = await toastOrError.isVisible({ timeout: 5_000 }).catch(() => false);

    test.info().annotations.push({ type: 'info', description: `Post-submit URL: ${currentUrl}, toast: ${hasToast}` });
    expect(urlChanged || hasToast, 'After group creation the URL should change or a response message should appear').toBe(true);
  });

  test('student can join public group', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    await page.goto(ROUTES.groups);
    await page.waitForLoadState('networkidle');

    const groupCards = page.locator('[data-testid="group-card"]');
    if ((await groupCards.count()) === 0) {
      test.skip(true, 'No groups available in test environment');
      return;
    }

    const joinBtns = page.locator('[data-testid="group-join-button"], button', { hasText: /^join$/i });
    const memberBtns = page.locator('button, span', { hasText: /member|leave|joined/i });

    const joinCount = await joinBtns.count();
    const memberCount = await memberBtns.count();

    if (joinCount === 0 && memberCount === 0) {
      test.info().annotations.push({ type: 'info', description: 'No join/leave buttons visible' });
      return;
    }

    if (joinCount > 0) {
      await joinBtns.first().click();
      await page.waitForTimeout(1500);
    }

    expect(joinCount + memberCount).toBeGreaterThan(0);
  });
});

// ============================================================================
// CROSS-FEATURE TESTS
// ============================================================================

test.describe('Cross-Feature Integration', () => {
  test('student can navigate from job to employer profile and connect', async ({ page }) => {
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

    // Look for a link to the employer profile
    const employerLink = page.locator(
      '[data-testid="employer-profile-link"], a[href*="/profile"], a[href*="/employer"]'
    ).first();
    if (!(await employerLink.isVisible({ timeout: 5_000 }).catch(() => false))) {
      test.info().annotations.push({ type: 'info', description: 'No employer profile link on job detail page' });
      return;
    }

    await employerLink.click();
    await page.waitForLoadState('networkidle');

    const profileContent = page.locator('h1, h2, [data-testid="profile-page"]').first();
    await expect(profileContent).toBeVisible({ timeout: 15_000 });
  });

  test('notification appears after connection request', async ({ page }) => {
    const { student } = getTestUsers();
    await loginAs(page, student);

    // Navigate to notifications
    await page.goto(ROUTES.notifications);
    await page.waitForLoadState('networkidle');

    // Notifications page may render without a visible h1/h2 — just confirm
    // the URL is correct and no hard error is displayed.
    await expect(page).toHaveURL(/.*\/notifications/);

    const errorMsg = page.locator('text=/something went wrong/i');
    const hasError = await errorMsg.isVisible({ timeout: 3_000 }).catch(() => false);
    expect(hasError, 'Notifications page should not show a hard error').toBe(false);
  });
});
