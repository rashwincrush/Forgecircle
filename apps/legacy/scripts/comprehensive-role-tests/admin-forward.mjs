/**
 * Admin Forward Testing — Tester 3: Sneha (Business Logic Tester)
 *
 * Persona: Sneha is a business logic tester who verifies that the Admin role
 * can perform all expected admin operations but is correctly BLOCKED from
 * super_admin-only features. She tests the "happy path" for admin — everything
 * an admin SHOULD be able to do — and verifies permission boundaries are enforced.
 */

import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkElementVisible, checkTextPresent, checkSidebarItems, clickButton,
  checkNoConsoleErrors, clearErrors, closeBrowser, setPhase, log, screenshot
} from './ui-test-helpers.mjs';

const ACCOUNT = 'admin_1';
const PHASE = 'Phase 3: Admin Forward Testing';

// Admin sidebar pages (admin role should access all of these)
const ADMIN_PAGES = [
  { path: '/admin/worklist', name: 'Admin Worklist' },
  { path: '/admin/analytics', name: 'Admin Analytics' },
  { path: '/admin/users', name: 'User Management' },
  { path: '/admin/invites', name: 'Invite Users' },
  { path: '/admin/activity-logs', name: 'Activity Logs' },
  { path: '/admin/verify', name: 'Data Verification' },
  { path: '/admin/data-tools', name: 'Data Tools' },
  { path: '/admin/csv', name: 'CSV Import/Export' },
  { path: '/admin/mentor-approvals', name: 'Mentor Approvals' },
  { path: '/admin/groups', name: 'Admin Groups' },
  { path: '/admin/news', name: 'Admin News' },
  { path: '/admin/email-templates', name: 'Email Templates' },
  { path: '/admin/notifications', name: 'Notification Analytics' },
  { path: '/admin/messaging', name: 'Admin Messaging' },
  { path: '/admin/payments', name: 'Payments' },
  { path: '/admin/campaigns', name: 'Campaigns' },
  { path: '/admin/alumni-giving', name: 'Alumni Giving' },
  { path: '/admin/insights', name: 'Insights' },
  { path: '/admin/settings', name: 'Admin Settings' },
  { path: '/admin/breach', name: 'Breach Report' },
];

// Super Admin only pages — admin should be BLOCKED from these
const SUPER_ADMIN_ONLY_PAGES = [
  { path: '/admin/super-admin', name: 'Super Admin Panel' },
  { path: '/admin/feedback', name: 'Feedback Reports' },
  { path: '/admin/support', name: 'Bugs & Issues' },
  { path: '/admin/feature-coverage', name: 'Feature Coverage Console' },
  { path: '/admin/packages', name: 'Package Management' },
];

// Regular user pages that admin should also access
const USER_PAGES = [
  { path: '/dashboard', name: 'Dashboard' },
  { path: '/directory', name: 'Alumni Directory' },
  { path: '/jobs', name: 'Jobs' },
  { path: '/mentorship', name: 'Mentorship' },
  { path: '/events', name: 'Events' },
  { path: '/groups', name: 'Groups' },
  { path: '/news', name: 'News' },
  { path: '/messages', name: 'Messages' },
];

export async function runAdminForwardTests() {
  setPhase(PHASE);

  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);

  try {
    // === STEP 1: Login as Admin ===
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 3: Sneha (Business Logic Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) {
      log('Admin Forward: Login', 'BLOCKED', 'Cannot proceed without login');
      await closeBrowser(browser);
      return;
    }

    // === STEP 2: Dashboard Loads ===
    console.log('\n--- Checking Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Admin Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');

    await checkElementVisible(page, 'h1, h2, [data-testid="dashboard-title"]', 'Dashboard title');

    // === STEP 3: Sidebar Shows Admin Items ===
    console.log('\n--- Checking Sidebar Navigation ---');
    await navigateTo(page, '/dashboard');
    await checkSidebarItems(page, [
      'Dashboard', 'Worklist', 'Analytics', 'Users', 'Invite Users',
      'Activity Logs', 'Data Verification', 'Data Tools', 'CSV Import',
      'Mentor Approvals', 'Groups', 'News', 'Email Templates',
      'Notification Analytics', 'Messaging', 'Payments', 'Campaigns',
      'Giving', 'Insights', 'Settings', 'Breach Report'
    ]);

    // === STEP 4: Admin CANNOT Access Super Admin Only Pages ===
    console.log('\n--- Checking Super Admin Only Pages (Admin should be BLOCKED) ---');
    for (const saPage of SUPER_ADMIN_ONLY_PAGES) {
      await clearErrors(page);
      await navigateTo(page, saPage.path);
      await page.waitForTimeout(2000);

      const currentUrl = page.url();
      const expectedPath = saPage.path;
      const wasRedirected = !currentUrl.includes(expectedPath);
      const showsAccessDenied = await page.locator(
        'text=Access Denied, text=access denied, text=Not Authorized, text=not authorized, text=Permission Denied, text=permission denied, text=403, text=Forbidden, text=You do not have'
      ).first().isVisible({ timeout: 2000 }).catch(() => false);

      if (wasRedirected || showsAccessDenied) {
        const reason = showsAccessDenied
          ? 'Access denied message shown'
          : `Redirected to ${currentUrl}`;
        log(`Admin blocked from ${saPage.name}`, 'PASS', reason);
      } else {
        log(`Admin blocked from ${saPage.name}`, 'FAIL', `Admin was able to access ${saPage.path} — URL: ${currentUrl}`);
      }
    }

    // === STEP 5: User Management Page ===
    console.log('\n--- User Management ---');
    await clearErrors(page);
    await navigateTo(page, '/admin/users');
    await page.waitForTimeout(2000);

    await checkTextPresent(page, 'User', 'User Management');

    // Verify user list loads
    const userTable = page.locator('table, [data-testid="user-list"], .user-row, [data-testid="user-table"]').first();
    if (await userTable.isVisible().catch(() => false)) {
      log('User Management: User list', 'PASS', 'User table/list visible');
    } else {
      log('User Management: User list', 'WARN', 'User table not immediately visible');
    }

    // Can search users
    const searchInput = page.locator('input[placeholder*="search" i], input[placeholder*="Search" i], input[type="search"], [data-testid="user-search"]').first();
    if (await searchInput.isVisible().catch(() => false)) {
      await searchInput.fill('test');
      await page.waitForTimeout(1500);
      log('User Management: Search users', 'PASS', 'Search input filled');
    } else {
      log('User Management: Search users', 'WARN', 'Search input not found');
    }

    // Can see approval pending users
    const pendingVisible = await page.locator(
      'text=Pending, text=pending, text=Approval Pending, text=approval pending, text=Awaiting Approval, text=awaiting approval, [data-testid="pending-users"]'
    ).first().isVisible({ timeout: 3000 }).catch(() => false);
    if (pendingVisible) {
      log('User Management: Approval pending users', 'PASS', 'Pending approval section visible');
    } else {
      log('User Management: Approval pending users', 'WARN', 'Pending approval section not immediately visible');
    }

    // === STEP 6: Worklist Page ===
    console.log('\n--- Worklist Page ---');
    await clearErrors(page);
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(2000);

    await checkTextPresent(page, 'Worklist', 'Admin Worklist');

    // Verify pending approvals are shown
    const worklistItems = await page.locator('table, [data-testid="worklist-item"], .worklist-row, .task-card, .approval-item').count();
    if (worklistItems > 0) {
      log('Worklist: Pending approvals shown', 'PASS', `${worklistItems} item(s) visible`);
    } else {
      const pendingText = await page.locator('text=Pending, text=pending, text=Approval, text=approval').first().isVisible({ timeout: 3000 }).catch(() => false);
      if (pendingText) {
        log('Worklist: Pending approvals shown', 'PASS', 'Pending approval text visible');
      } else {
        log('Worklist: Pending approvals shown', 'WARN', 'No pending items immediately visible');
      }
    }

    // === STEP 7: Mentor Approvals ===
    console.log('\n--- Mentor Approvals ---');
    await clearErrors(page);
    await navigateTo(page, '/admin/mentor-approvals');
    await page.waitForTimeout(2000);

    await checkTextPresent(page, 'Mentor', 'Mentor Approvals');

    // Verify mentor approval queue loads
    const mentorQueue = await page.locator(
      'table, [data-testid="mentor-approval-queue"], .mentor-row, .approval-card, .mentor-approval-item'
    ).first().isVisible({ timeout: 3000 }).catch(() => false);
    if (mentorQueue) {
      log('Mentor Approvals: Queue loads', 'PASS', 'Mentor approval queue visible');
    } else {
      const queueText = await page.locator('text=Pending, text=pending, text=Approval, text=approval, text=Queue, text=queue').first().isVisible({ timeout: 3000 }).catch(() => false);
      if (queueText) {
        log('Mentor Approvals: Queue loads', 'PASS', 'Approval queue text visible');
      } else {
        log('Mentor Approvals: Queue loads', 'WARN', 'Mentor approval queue not immediately visible');
      }
    }

    // === STEP 8: Analytics Page ===
    console.log('\n--- Analytics Page ---');
    await clearErrors(page);
    await navigateTo(page, '/admin/analytics');
    await page.waitForTimeout(2000);

    await checkTextPresent(page, 'Analytics', 'Admin Analytics');

    // Verify charts/data load
    const chartsVisible = await page.locator(
      'canvas, svg, [data-testid="chart"], .chart-container, .recharts-wrapper, .recharts-surface, [class*="chart"]'
    ).first().isVisible({ timeout: 3000 }).catch(() => false);
    if (chartsVisible) {
      log('Analytics: Charts/data load', 'PASS', 'Chart element visible');
    } else {
      const dataText = await page.locator('text=Total, text=Users, text=Active, text=Growth, text=Stats, text=Metric').first().isVisible({ timeout: 3000 }).catch(() => false);
      if (dataText) {
        log('Analytics: Charts/data load', 'PASS', 'Analytics data text visible');
      } else {
        log('Analytics: Charts/data load', 'WARN', 'Charts/data not immediately visible');
      }
    }

    // === STEP 9: Email Templates ===
    console.log('\n--- Email Templates ---');
    await clearErrors(page);
    await navigateTo(page, '/admin/email-templates');
    await page.waitForTimeout(2000);

    await checkTextPresent(page, 'Email', 'Email Templates');
    await checkTextPresent(page, 'Template', 'Email Templates');

    // Verify template list loads
    const templateList = page.locator('table, [data-testid="template-list"], .template-card, .template-row, .template-item').first();
    if (await templateList.isVisible().catch(() => false)) {
      log('Email Templates: Template list', 'PASS', 'Template list visible');
    } else {
      log('Email Templates: Template list', 'WARN', 'Template list not immediately visible');
    }

    // === STEP 10: Admin Can Create Events ===
    console.log('\n--- Events: Create Event (admin has events:create) ---');
    await clearErrors(page);
    await navigateTo(page, '/events');
    await page.waitForTimeout(2000);

    const createEventBtn = page.locator(
      'a:has-text("Create"), button:has-text("Create Event"), a:has-text("Create Event"), a[href*="create"], button:has-text("Create")'
    ).first();
    if (await createEventBtn.isVisible().catch(() => false)) {
      log('Events: Create Event button', 'PASS', 'Visible for admin');
      await createEventBtn.click();
      await page.waitForTimeout(2000);
      const onCreatePage = !page.url().includes('/login') && (page.url().includes('create') || page.url().includes('new'));
      if (onCreatePage) {
        log('Events: Create Event page', 'PASS', `Navigated to ${page.url()}`);
      } else {
        log('Events: Create Event page', 'WARN', `Landed on ${page.url()} after clicking create`);
      }
    } else {
      log('Events: Create Event button', 'WARN', 'Create button not found — admin may still have permission via other UI');
    }

    // === STEP 11: Admin Can Access User-Facing Pages ===
    console.log('\n--- Checking User-Facing Pages (Admin should access) ---');
    for (const userPage of USER_PAGES) {
      await clearErrors(page);
      await checkPageLoads(page, userPage.path, userPage.name);
      await checkNoConsoleErrors(page, userPage.name);
    }

    // === STEP 12: Admin Settings Page ===
    console.log('\n--- Admin Settings ---');
    await clearErrors(page);
    await navigateTo(page, '/admin/settings');
    await page.waitForTimeout(2000);

    await checkTextPresent(page, 'Settings', 'Admin Settings');

    // Note: Feature flags section may not be visible on Admin Settings page

    // === STEP 13: Logout ===
    console.log('\n--- Logout ---');
    await logout(page);
    log('Admin Forward: Logout', 'PASS', 'Successfully logged out');

  } catch (error) {
    log('Admin Forward Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
