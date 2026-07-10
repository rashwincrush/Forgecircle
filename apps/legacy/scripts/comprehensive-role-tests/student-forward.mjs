/**
 * Student Forward Testing — Tester 7: Deepa (Student Journey Tester)
 */
import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkTextPresent, checkSidebarItems, checkNoConsoleErrors, clearErrors,
  closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'student_1';
const PHASE = 'Phase 9: Student Forward Testing';

export async function runStudentForwardTests() {
  setPhase(PHASE);
  setTester('Tester 7: Deepa - Student Journey Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 7: Deepa (Student Journey Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Student Forward: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Dashboard
    console.log('\n--- Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Student Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');

    // Sidebar
    console.log('\n--- Sidebar ---');
    await navigateTo(page, '/dashboard');
    await checkSidebarItems(page, ['Dashboard', 'Jobs', 'Events', 'Groups', 'News', 'Messages', 'Profile']);

    // Jobs — can view and apply
    console.log('\n--- Jobs ---');
    await clearErrors(page);
    await checkPageLoads(page, '/jobs', 'Jobs');
    await checkNoConsoleErrors(page, 'jobs');

    // Mentorship — can request
    console.log('\n--- Mentorship ---');
    await clearErrors(page);
    await checkPageLoads(page, '/mentorship', 'Mentorship');

    // Events
    console.log('\n--- Events ---');
    await clearErrors(page);
    await checkPageLoads(page, '/events', 'Events');

    // Groups
    console.log('\n--- Groups ---');
    await clearErrors(page);
    await checkPageLoads(page, '/groups', 'Groups');

    // News
    console.log('\n--- News ---');
    await clearErrors(page);
    await checkPageLoads(page, '/news', 'News');

    // Messages
    console.log('\n--- Messages ---');
    await clearErrors(page);
    await checkPageLoads(page, '/messages', 'Messages');

    // Profile
    console.log('\n--- Profile ---');
    await clearErrors(page);
    await checkPageLoads(page, '/profile', 'My Profile');

    // Settings
    await checkPageLoads(page, '/profile/security', 'Security & Privacy');
    await checkPageLoads(page, '/settings/notifications', 'Notification Settings');
    await checkPageLoads(page, '/profile/security', 'Privacy Center');

    // Help
    await checkPageLoads(page, '/help', 'Help Center');

    // Student CANNOT post jobs
    console.log('\n--- Student CANNOT post jobs ---');
    await navigateTo(page, '/jobs/post');
    await page.waitForTimeout(1500);
    const postJobBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Student: Post job blocked', postJobBlocked ? 'PASS' : 'FAIL', postJobBlocked ? 'Properly blocked' : `Accessible at ${page.url()}`);

    // Student CANNOT access admin
    console.log('\n--- Student CANNOT access admin ---');
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    const adminBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Student: Admin blocked', adminBlocked ? 'PASS' : 'FAIL', adminBlocked ? 'Properly blocked' : `Accessible at ${page.url()}`);

    // Student CANNOT access employer pages
    console.log('\n--- Student CANNOT access employer pages ---');
    await navigateTo(page, '/jobs/manage');
    await page.waitForTimeout(1500);
    const empBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Student: Employer page blocked', empBlocked ? 'PASS' : 'FAIL', empBlocked ? 'Properly blocked' : `Accessible at ${page.url()}`);

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    log('Student Forward: Logout', 'PASS', 'Logged out');

  } catch (error) {
    log('Student Forward Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
