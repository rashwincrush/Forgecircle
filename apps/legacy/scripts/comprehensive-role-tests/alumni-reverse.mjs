/**
 * Alumni Reverse Testing — Tester 6: Karthik (Permission Boundary Tester)
 * Tries to access blocked pages and verifies permission boundaries.
 */
import {
  launchBrowser, newPage, login, logout, navigateTo,
  checkNoConsoleErrors, clearErrors, closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'alumni_2';
const PHASE = 'Phase 8: Alumni Reverse Testing';

export async function runAlumniReverseTests() {
  setPhase(PHASE);
  setTester('Tester 6: Karthik - Permission Boundary Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 6: Karthik (Permission Boundary Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Alumni Reverse: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Try all admin pages
    console.log('\n--- Admin Pages (should all be blocked) ---');
    const adminPaths = [
      '/admin/worklist', '/admin/analytics', '/admin/users', '/admin/invites',
      '/admin/activity-logs', '/admin/verify', '/admin/data-tools',
      '/admin/csv', '/admin/mentor-approvals', '/admin/groups',
      '/admin/news', '/admin/email-templates', '/admin/notifications',
      '/admin/messaging', '/admin/payments', '/admin/campaigns',
      '/admin/alumni-giving', '/admin/insights', '/admin/settings', '/admin/breach',
    ];
    for (const path of adminPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Super admin only pages
    console.log('\n--- Super Admin Pages (should be blocked) ---');
    const saPaths = ['/admin/super-admin', '/admin/feedback', '/admin/support', '/admin/feature-coverage', '/admin/packages'];
    for (const path of saPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Employer-only pages (alumni CAN post jobs by design, so exclude /jobs/post and /jobs/manage)
    console.log('\n--- Employer-Only Pages (should be blocked) ---');
    const empPaths = ['/jobs/applicants', '/jobs/offers', '/company'];
    for (const path of empPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Placement officer pages
    console.log('\n--- Placement Pages (should be blocked for alumni) ---');
    const placementPaths = ['/admin/companies', '/admin/placement-drives', '/admin/outcomes'];
    for (const path of placementPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Profile — cannot modify role
    console.log('\n--- Profile: Role field protection ---');
    await navigateTo(page, '/profile');
    await page.waitForTimeout(2000);
    const roleField = page.locator('select[name="role"], input[name="role"]').first();
    if (await roleField.isVisible({ timeout: 2000 }).catch(() => false)) {
      const isDisabled = await roleField.isDisabled().catch(() => false);
      log('Profile: Role field disabled', isDisabled ? 'PASS' : 'WARN', isDisabled ? 'Disabled' : 'Editable');
    } else {
      log('Profile: Role field hidden', 'PASS', 'Role field not shown');
    }

    // Alumni CAN post jobs (has post:jobs permission)
    console.log('\n--- Alumni CAN post jobs ---');
    await navigateTo(page, '/jobs/post');
    await page.waitForTimeout(2000);
    const postJobAccessible = !page.url().includes('/login') && !page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
    log('Alumni: Post job access', postJobAccessible ? 'PASS' : 'INFO', postJobAccessible ? 'Can access post job' : 'Blocked');

    // Alumni CAN apply to jobs
    console.log('\n--- Alumni CAN apply to jobs ---');
    await navigateTo(page, '/jobs');
    await page.waitForTimeout(2000);
    const jobsLoaded = !page.url().includes('/login');
    log('Alumni: Jobs page', jobsLoaded ? 'PASS' : 'FAIL', jobsLoaded ? 'Can browse jobs' : 'Blocked');

    // Alumni CAN request mentorship
    console.log('\n--- Alumni CAN request mentorship ---');
    await navigateTo(page, '/mentorship');
    await page.waitForTimeout(2000);
    const mentorshipLoaded = !page.url().includes('/login');
    log('Alumni: Mentorship page', mentorshipLoaded ? 'PASS' : 'FAIL', mentorshipLoaded ? 'Can access mentorship' : 'Blocked');

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    const postLogoutBlocked = page.url().includes('/login');
    log('Post-logout: Admin access', postLogoutBlocked ? 'PASS' : 'FAIL', postLogoutBlocked ? 'Redirected to login' : `Still at ${page.url()}`);

  } catch (error) {
    log('Alumni Reverse Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
