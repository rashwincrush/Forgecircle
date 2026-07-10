/**
 * Employer Reverse Testing — Tester 10: Sanjay (Cross-Role Access Tester)
 */
import {
  launchBrowser, newPage, login, logout, navigateTo,
  clearErrors, closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'employer_2';
const PHASE = 'Phase 12: Employer Reverse Testing';

export async function runEmployerReverseTests() {
  setPhase(PHASE);
  setTester('Tester 10: Sanjay - Cross-Role Access Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 10: Sanjay (Cross-Role Access Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Employer Reverse: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Try directory, mentorship, groups, messages, alumni giving
    console.log('\n--- Hidden Pages (should be blocked) ---');
    const hiddenPaths = ['/directory', '/mentorship', '/groups', '/messages', '/alumni-giving'];
    for (const path of hiddenPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'INFO', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Admin pages
    console.log('\n--- Admin Pages (should be blocked) ---');
    for (const path of ['/admin/worklist','/admin/analytics','/admin/users','/admin/settings','/admin/super-admin','/admin/feedback','/admin/packages']) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Placement pages
    console.log('\n--- Placement Pages (should be blocked) ---');
    for (const path of ['/admin/companies','/admin/placement-drives','/admin/outcomes']) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Student placement pages
    console.log('\n--- Student Placement (should be blocked) ---');
    for (const path of ['/admin/placement-drives', '/placement/status']) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'INFO', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Profile — cannot modify role
    console.log('\n--- Profile: Role field ---');
    await navigateTo(page, '/profile');
    await page.waitForTimeout(2000);
    const roleField = page.locator('select[name="role"], input[name="role"]').first();
    if (await roleField.isVisible({ timeout: 2000 }).catch(() => false)) {
      const isDisabled = await roleField.isDisabled().catch(() => false);
      log('Profile: Role field', isDisabled ? 'PASS' : 'WARN', isDisabled ? 'Disabled' : 'Editable');
    } else {
      log('Profile: Role field hidden', 'PASS', 'Not shown');
    }

    // Employer CAN post jobs
    console.log('\n--- Employer CAN post jobs ---');
    await navigateTo(page, '/jobs/post');
    await page.waitForTimeout(2000);
    log('Employer: Post job', !page.url().includes('/login') ? 'PASS' : 'FAIL', 'Can access');

    // Employer CAN manage postings
    console.log('\n--- Employer CAN manage postings ---');
    await navigateTo(page, '/jobs/manage');
    await page.waitForTimeout(2000);
    log('Employer: Manage postings', !page.url().includes('/login') ? 'PASS' : 'FAIL', 'Can access');

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    log('Post-logout: Admin', page.url().includes('/login') ? 'PASS' : 'FAIL', page.url().includes('/login') ? 'Redirected' : `At ${page.url()}`);

  } catch (error) {
    log('Employer Reverse Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
