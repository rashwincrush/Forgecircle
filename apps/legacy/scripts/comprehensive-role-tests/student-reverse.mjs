/**
 * Student Reverse Testing — Tester 8: Arjun (Adversarial Tester)
 */
import {
  launchBrowser, newPage, login, logout, navigateTo,
  clearErrors, closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'student_2';
const PHASE = 'Phase 10: Student Reverse Testing';

export async function runStudentReverseTests() {
  setPhase(PHASE);
  setTester('Tester 8: Arjun - Adversarial Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 8: Arjun (Adversarial Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Student Reverse: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Admin pages — all blocked
    console.log('\n--- Admin Pages (should be blocked) ---');
    const adminPaths = ['/admin/worklist','/admin/analytics','/admin/users','/admin/settings','/admin/super-admin','/admin/feedback','/admin/packages'];
    for (const path of adminPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Post job — blocked (no post:jobs permission)
    console.log('\n--- Post Job (should be blocked) ---');
    await navigateTo(page, '/jobs/post');
    await page.waitForTimeout(1500);
    const postBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
    log('Student: Post job blocked', postBlocked ? 'PASS' : 'FAIL', postBlocked ? 'Denied' : `Accessible at ${page.url()}`);

    // Employer pages — blocked
    console.log('\n--- Employer Pages (should be blocked) ---');
    for (const path of ['/jobs/manage','/jobs/applicants','/jobs/offers','/company']) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Placement officer pages — blocked
    console.log('\n--- Placement Pages (should be blocked) ---');
    for (const path of ['/admin/companies','/admin/placement-drives','/admin/outcomes']) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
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

    // Student CAN apply to jobs
    console.log('\n--- Student CAN browse jobs ---');
    await navigateTo(page, '/jobs');
    await page.waitForTimeout(2000);
    log('Student: Jobs page', !page.url().includes('/login') ? 'PASS' : 'FAIL', 'Can browse');

    // Student CAN request mentorship
    console.log('\n--- Student CAN access mentorship ---');
    await navigateTo(page, '/mentorship');
    await page.waitForTimeout(2000);
    log('Student: Mentorship', !page.url().includes('/login') ? 'PASS' : 'FAIL', 'Can access');

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    log('Post-logout: Admin', page.url().includes('/login') ? 'PASS' : 'FAIL', page.url().includes('/login') ? 'Redirected' : `At ${page.url()}`);

  } catch (error) {
    log('Student Reverse Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
