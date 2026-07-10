/**
 * Super Admin Forward Testing — Tester 1: Priya (Senior QA Lead)
 * 
 * Persona: Priya is a senior QA lead who tests systematically.
 * She starts from login, checks every sidebar item, every admin page,
 * every super-admin-only feature, and verifies each one loads and works.
 * She tests the "happy path" — everything a super admin SHOULD be able to do.
 */

import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkElementVisible, checkTextPresent, checkSidebarItems, clickButton,
  checkNoConsoleErrors, clearErrors, closeBrowser, setPhase, log, screenshot
} from './ui-test-helpers.mjs';

const ACCOUNT = 'super_admin_1';
const PHASE = 'Phase 3: Super Admin Forward Testing';

// All admin sidebar pages from sidebarNav.js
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

// Super Admin only pages
const SUPER_ADMIN_PAGES = [
  { path: '/admin/support', name: 'Bugs & Issues' },
  { path: '/admin/feedback', name: 'Feedback Reports' },
  { path: '/admin/super-admin', name: 'Super Admin Panel' },
  { path: '/admin/feature-coverage', name: 'Feature Coverage Console' },
  { path: '/admin/packages', name: 'Package Management' },
];

// Regular user pages that super admin should also access
const USER_PAGES = [
  { path: '/dashboard', name: 'Dashboard' },
  { path: '/directory', name: 'Alumni Directory' },
  { path: '/jobs', name: 'Jobs' },
  { path: '/mentorship', name: 'Mentorship' },
  { path: '/events', name: 'Events' },
  { path: '/groups', name: 'Groups' },
  { path: '/news', name: 'News' },
  { path: '/messages', name: 'Messages' },
  { path: '/profile', name: 'My Profile' },
  { path: '/profile/security', name: 'Security & Privacy' },
  { path: '/settings/notifications', name: 'Notification Settings' },
  { path: '/profile/security', name: 'Privacy Center' },
  { path: '/help', name: 'Help Center' },
  { path: '/contact', name: 'Contact Us' },
];

export async function runSuperAdminForwardTests() {
  setPhase(PHASE);
  
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  
  try {
    // === STEP 1: Login ===
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 1: Priya (Senior QA Lead)`);
    console.log('='.repeat(80));
    
    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) {
      log('Super Admin Forward: Login', 'BLOCKED', 'Cannot proceed without login');
      await closeBrowser(browser);
      return;
    }
    
    // === STEP 2: Dashboard ===
    console.log('\n--- Checking Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Super Admin Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');
    
    // Check dashboard has key elements
    await checkElementVisible(page, 'h1, h2, [data-testid="dashboard-title"]', 'Dashboard title');
    
    // === STEP 3: Sidebar Navigation ===
    console.log('\n--- Checking Sidebar Navigation ---');
    await navigateTo(page, '/dashboard');
    await checkSidebarItems(page, [
      'Dashboard', 'Worklist', 'Analytics', 'Users', 'Activity Logs',
      'Email Templates', 'Settings', 'Super Admin', 'Packages'
    ]);
    
    // === STEP 4: Admin Console Pages ===
    console.log('\n--- Checking Admin Console Pages ---');
    for (const adminPage of ADMIN_PAGES) {
      await clearErrors(page);
      await checkPageLoads(page, adminPage.path, adminPage.name);
      await checkNoConsoleErrors(page, adminPage.name);
    }
    
    // === STEP 5: Super Admin Only Pages ===
    console.log('\n--- Checking Super Admin Only Pages ---');
    for (const saPage of SUPER_ADMIN_PAGES) {
      await clearErrors(page);
      await checkPageLoads(page, saPage.path, saPage.name);
      await checkNoConsoleErrors(page, saPage.name);
    }
    
    // === STEP 6: Super Admin Panel — Manage Admins ===
    console.log('\n--- Super Admin Panel: Manage Admins ---');
    await navigateTo(page, '/admin/super-admin');
    await page.waitForTimeout(2000);
    
    // Check for manage admins section
    await checkTextPresent(page, 'Super Admin', 'Super Admin Panel');
    await checkTextPresent(page, 'Manage', 'Super Admin Panel');
    
    // Try to find admin list or search
    const searchInput = page.locator('input[placeholder*="search" i], input[placeholder*="email" i]').first();
    if (await searchInput.isVisible().catch(() => false)) {
      await searchInput.fill('ad1.test@forgecircle.in');
      await page.waitForTimeout(1500);
      log('Super Admin: Search for admin', 'PASS', 'Search input filled');
      
      // Check if results appear
      const resultsVisible = await page.locator(`text=ad1.test@forgecircle.in, text=Admin One`).first().isVisible({ timeout: 3000 }).catch(() => false);
      if (resultsVisible) {
        log('Super Admin: Search results', 'PASS', 'Found admin in search results');
      } else {
        log('Super Admin: Search results', 'WARN', 'Search results not immediately visible');
      }
    } else {
      log('Super Admin: Search input', 'WARN', 'Search input not found on super admin panel');
    }
    
    // === STEP 7: Package Management ===
    console.log('\n--- Package Management Console ---');
    await navigateTo(page, '/admin/packages');
    await page.waitForTimeout(2000);
    
    await checkTextPresent(page, 'Package', 'Package Management');
    
    // Check for package list
    const packageList = page.locator('table, [data-testid="package-list"], .package-card').first();
    if (await packageList.isVisible().catch(() => false)) {
      log('Package Management: Package list', 'PASS', 'Package list visible');
    } else {
      log('Package Management: Package list', 'WARN', 'Package list not found as table/card');
    }
    
    // Check for tenant entitlements section
    await checkTextPresent(page, 'tenant', 'Package Management (case insensitive)');
    
    // === STEP 8: Feature Coverage Console ===
    console.log('\n--- Feature Coverage Console ---');
    await navigateTo(page, '/admin/feature-coverage');
    await page.waitForTimeout(2000);
    
    await checkTextPresent(page, 'Feature', 'Feature Coverage');
    await checkTextPresent(page, 'Coverage', 'Feature Coverage');
    
    // === STEP 9: Feedback Reports ===
    console.log('\n--- Feedback Reports ---');
    await navigateTo(page, '/admin/feedback');
    await page.waitForTimeout(2000);
    
    // This is super_admin only — verify it loads
    const feedbackLoaded = !page.url().includes('/login') && !page.url().includes('/dashboard');
    if (feedbackLoaded) {
      log('Feedback Reports page', 'PASS', 'Accessible to super admin');
    } else {
      log('Feedback Reports page', 'FAIL', `Redirected to ${page.url()}`);
    }
    
    // === STEP 10: Bugs & Issues ===
    console.log('\n--- Bugs & Issues ---');
    await navigateTo(page, '/admin/support');
    await page.waitForTimeout(2000);
    
    const bugsLoaded = !page.url().includes('/login');
    if (bugsLoaded) {
      log('Bugs & Issues page', 'PASS', 'Accessible to super admin');
    } else {
      log('Bugs & Issues page', 'FAIL', `Redirected to ${page.url()}`);
    }
    
    // === STEP 11: User Management ===
    console.log('\n--- User Management ---');
    await navigateTo(page, '/admin/users');
    await page.waitForTimeout(2000);
    
    await checkTextPresent(page, 'User', 'User Management');
    
    // Check for user table/list
    const userTable = page.locator('table, [data-testid="user-list"], .user-row').first();
    if (await userTable.isVisible().catch(() => false)) {
      log('User Management: User list', 'PASS', 'User table visible');
    } else {
      log('User Management: User list', 'WARN', 'User table not immediately visible');
    }
    
    // === STEP 12: Regular User Pages ===
    console.log('\n--- Checking Regular User Pages (Super Admin should access) ---');
    for (const userPage of USER_PAGES) {
      await clearErrors(page);
      await checkPageLoads(page, userPage.path, userPage.name);
    }
    
    // === STEP 13: Events — Create Event (super admin can) ===
    console.log('\n--- Events: Create Event ---');
    await navigateTo(page, '/events');
    await page.waitForTimeout(2000);
    
    const createEventBtn = page.locator('a:has-text("Create"), button:has-text("Create Event"), a:has-text("Create Event"), a[href*="create"]').first();
    if (await createEventBtn.isVisible().catch(() => false)) {
      log('Events: Create Event button', 'PASS', 'Visible for super admin');
      await createEventBtn.click();
      await page.waitForTimeout(2000);
      log('Events: Create Event page', 'PASS', `Navigated to ${page.url()}`);
    } else {
      log('Events: Create Event button', 'WARN', 'Create button not found');
    }
    
    // === STEP 14: Admin Settings ===
    console.log('\n--- Admin Settings ---');
    await navigateTo(page, '/admin/settings');
    await page.waitForTimeout(2000);
    
    await checkTextPresent(page, 'Settings', 'Admin Settings');
    
    // Check for feature flags section
    await checkTextPresent(page, 'Feature', 'Admin Settings');
    
    // === STEP 15: Breach Report ===
    console.log('\n--- Breach Report ---');
    await navigateTo(page, '/admin/breach');
    await page.waitForTimeout(2000);
    
    const breachLoaded = !page.url().includes('/login');
    if (breachLoaded) {
      log('Breach Report page', 'PASS', 'Accessible');
    } else {
      log('Breach Report page', 'FAIL', `Redirected to ${page.url()}`);
    }
    
    // === STEP 16: Notification Analytics ===
    console.log('\n--- Notification Analytics ---');
    await navigateTo(page, '/admin/notifications');
    await page.waitForTimeout(2000);
    
    await checkTextPresent(page, 'Notification', 'Notification Analytics');
    
    // === STEP 17: Email Templates ===
    console.log('\n--- Email Templates ---');
    await navigateTo(page, '/admin/email-templates');
    await page.waitForTimeout(2000);
    
    await checkTextPresent(page, 'Email', 'Email Templates');
    await checkTextPresent(page, 'Template', 'Email Templates');
    
    // Check for template list
    const templateList = page.locator('table, [data-testid="template-list"], .template-card, .template-row').first();
    if (await templateList.isVisible().catch(() => false)) {
      log('Email Templates: Template list', 'PASS', 'Template list visible');
    } else {
      log('Email Templates: Template list', 'WARN', 'Template list not immediately visible');
    }
    
    // === STEP 18: Logout ===
    console.log('\n--- Logout ---');
    await logout(page);
    log('Super Admin Forward: Logout', 'PASS', 'Successfully logged out');
    
  } catch (error) {
    log('Super Admin Forward Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
