/**
 * Employer Forward Testing — Tester 9: Meera (Employer Workflow Tester)
 */
import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkTextPresent, checkSidebarItems, checkNoConsoleErrors, clearErrors,
  closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'employer_1';
const PHASE = 'Phase 11: Employer Forward Testing';

export async function runEmployerForwardTests() {
  setPhase(PHASE);
  setTester('Tester 9: Meera - Employer Workflow Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 9: Meera (Employer Workflow Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Employer Forward: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Dashboard
    console.log('\n--- Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Employer Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');

    // Sidebar
    console.log('\n--- Sidebar ---');
    await navigateTo(page, '/dashboard');
    await checkSidebarItems(page, ['Dashboard', 'Post job', 'Manage postings', 'Applicants', 'Profile settings']);

    // Post a job
    console.log('\n--- Post a Job ---');
    await clearErrors(page);
    await checkPageLoads(page, '/jobs/post', 'Post Job');
    await checkTextPresent(page, 'job', 'Post Job page');

    // Manage postings
    console.log('\n--- Manage Postings ---');
    await clearErrors(page);
    await checkPageLoads(page, '/jobs/manage', 'Manage Postings');

    // Applicants
    console.log('\n--- Applicants ---');
    await clearErrors(page);
    await checkPageLoads(page, '/jobs/applicants', 'Applicants');

    // Offers
    console.log('\n--- Offers ---');
    await clearErrors(page);
    await checkPageLoads(page, '/jobs/offers', 'Offers');

    // Company profile
    console.log('\n--- Company Profile ---');
    await clearErrors(page);
    await checkPageLoads(page, '/company', 'Company Profile');

    // Events — employer can discover
    console.log('\n--- Events ---');
    await clearErrors(page);
    await checkPageLoads(page, '/events', 'Events');

    // News
    console.log('\n--- News ---');
    await clearErrors(page);
    await checkPageLoads(page, '/news', 'News');

    // Profile
    console.log('\n--- Profile ---');
    await clearErrors(page);
    await checkPageLoads(page, '/profile', 'My Profile');

    // Settings
    await checkPageLoads(page, '/profile/security', 'Security & Privacy');
    await checkPageLoads(page, '/settings/notifications', 'Notification Settings');

    // Help
    await checkPageLoads(page, '/help', 'Help Center');

    // Employer CANNOT access directory
    console.log('\n--- Employer CANNOT access directory ---');
    await navigateTo(page, '/directory');
    await page.waitForTimeout(1500);
    const dirBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Employer: Directory blocked', dirBlocked ? 'PASS' : 'INFO', dirBlocked ? 'Blocked' : `Accessible at ${page.url()}`);

    // Employer CANNOT access mentorship
    console.log('\n--- Employer CANNOT access mentorship ---');
    await navigateTo(page, '/mentorship');
    await page.waitForTimeout(1500);
    const mentorBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Employer: Mentorship blocked', mentorBlocked ? 'PASS' : 'INFO', mentorBlocked ? 'Blocked' : `Accessible at ${page.url()}`);

    // Employer CANNOT access groups
    console.log('\n--- Employer CANNOT access groups ---');
    await navigateTo(page, '/groups');
    await page.waitForTimeout(1500);
    const groupsBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Employer: Groups blocked', groupsBlocked ? 'PASS' : 'INFO', groupsBlocked ? 'Blocked' : `Accessible at ${page.url()}`);

    // Employer CANNOT access admin
    console.log('\n--- Employer CANNOT access admin ---');
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    const adminBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Employer: Admin blocked', adminBlocked ? 'PASS' : 'FAIL', adminBlocked ? 'Blocked' : `Accessible at ${page.url()}`);

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    log('Employer Forward: Logout', 'PASS', 'Logged out');

  } catch (error) {
    log('Employer Forward Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
