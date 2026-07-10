/**
 * Alumni Forward Testing — Tester 5: Anita (UX-Focused Tester)
 * Tests the complete alumni user journey through the UI.
 */
import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkElementVisible, checkTextPresent, checkSidebarItems, clickButton,
  checkNoConsoleErrors, clearErrors, closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'alumni_1';
const PHASE = 'Phase 7: Alumni Forward Testing';

export async function runAlumniForwardTests() {
  setPhase(PHASE);
  setTester('Tester 5: Anita - UX-Focused Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 5: Anita (UX-Focused Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Alumni Forward: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Dashboard
    console.log('\n--- Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Alumni Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');

    // Sidebar items
    console.log('\n--- Sidebar ---');
    await navigateTo(page, '/dashboard');
    await checkSidebarItems(page, ['Dashboard', 'Jobs', 'Events', 'Groups', 'News', 'Messages', 'Profile']);

    // Directory
    console.log('\n--- Directory ---');
    await clearErrors(page);
    await checkPageLoads(page, '/directory', 'Alumni Directory');
    await checkTextPresent(page, 'People', 'Directory');
    await checkNoConsoleErrors(page, 'directory');

    // Jobs
    console.log('\n--- Jobs ---');
    await clearErrors(page);
    await checkPageLoads(page, '/jobs', 'Jobs');
    await checkNoConsoleErrors(page, 'jobs');

    // Job Alerts
    await checkPageLoads(page, '/jobs/alerts', 'Job Alerts');

    // Mentorship
    console.log('\n--- Mentorship ---');
    await clearErrors(page);
    await checkPageLoads(page, '/mentorship', 'Mentorship');
    await checkNoConsoleErrors(page, 'mentorship');

    // Events
    console.log('\n--- Events ---');
    await clearErrors(page);
    await checkPageLoads(page, '/events', 'Events');
    await checkNoConsoleErrors(page, 'events');

    // Groups
    console.log('\n--- Groups ---');
    await clearErrors(page);
    await checkPageLoads(page, '/groups', 'Groups');
    await checkNoConsoleErrors(page, 'groups');

    // News
    console.log('\n--- News ---');
    await clearErrors(page);
    await checkPageLoads(page, '/news', 'News');
    await checkNoConsoleErrors(page, 'news');

    // Messages
    console.log('\n--- Messages ---');
    await clearErrors(page);
    await checkPageLoads(page, '/messages', 'Messages');
    await checkNoConsoleErrors(page, 'messages');

    // Alumni Giving
    console.log('\n--- Alumni Giving ---');
    await clearErrors(page);
    await checkPageLoads(page, '/alumni-giving', 'Alumni Giving');

    // Profile
    console.log('\n--- Profile ---');
    await clearErrors(page);
    await checkPageLoads(page, '/profile', 'My Profile');
    await checkNoConsoleErrors(page, 'profile');

    // Settings
    console.log('\n--- Settings ---');
    await checkPageLoads(page, '/profile/security', 'Security & Privacy');
    await checkPageLoads(page, '/settings/notifications', 'Notification Settings');
    await checkPageLoads(page, '/profile/security', 'Privacy Center');

    // Help
    await checkPageLoads(page, '/help', 'Help Center');
    await checkPageLoads(page, '/contact', 'Contact Us');

    // Admin pages — should be BLOCKED
    console.log('\n--- Admin Pages (should be blocked) ---');
    const adminPaths = ['/admin/worklist', '/admin/analytics', '/admin/users', '/admin/settings'];
    for (const path of adminPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1500);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Admin page blocked: ${path}`, blocked ? 'PASS' : 'FAIL',
        blocked ? 'Properly blocked' : `Accessible at ${page.url()}`);
    }

    // Employer-only pages — should be BLOCKED
    // NOTE: /jobs/post and /jobs/manage allow alumni (by design), so only /company is employer-only
    console.log('\n--- Employer-Only Pages (should be blocked) ---');
    const employerPaths = ['/company'];
    for (const path of employerPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1500);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Employer page blocked: ${path}`, blocked ? 'PASS' : 'FAIL',
        blocked ? 'Properly blocked' : `Accessible at ${page.url()}`);
    }

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    log('Alumni Forward: Logout', 'PASS', 'Logged out');

  } catch (error) {
    log('Alumni Forward Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
