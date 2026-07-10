/**
 * Placement Officer Reverse Testing — Tester 12: Vivek (Isolation Boundary Tester)
 */
import {
  launchBrowser, newPage, login, logout, navigateTo,
  clearErrors, closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'placement_2';
const PHASE = 'Phase 14: Placement Officer Reverse Testing';

export async function runPlacementReverseTests() {
  setPhase(PHASE);
  setTester('Tester 12: Vivek - Isolation Boundary Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 12: Vivek (Isolation Boundary Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Placement Reverse: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Admin console — blocked
    console.log('\n--- Admin Console (should be blocked) ---');
    const adminPaths = ['/admin/worklist','/admin/analytics','/admin/users','/admin/settings','/admin/super-admin','/admin/feedback','/admin/packages','/admin/email-templates','/admin/notifications','/admin/payments'];
    for (const path of adminPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1000);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Employer pages — blocked
    console.log('\n--- Employer Pages (should be blocked) ---');
    for (const path of ['/jobs/post','/jobs/manage','/jobs/applicants','/jobs/offers','/company']) {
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

    // Placement CAN access companies
    console.log('\n--- Placement CAN access companies ---');
    await navigateTo(page, '/admin/companies');
    await page.waitForTimeout(2000);
    log('Placement: Companies', !page.url().includes('/login') ? 'PASS' : 'FAIL', 'Can access');

    // Placement CAN access drives
    console.log('\n--- Placement CAN access drives ---');
    await navigateTo(page, '/admin/placement-drives');
    await page.waitForTimeout(2000);
    log('Placement: Drives', !page.url().includes('/login') ? 'PASS' : 'FAIL', 'Can access');

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    log('Post-logout: Admin', page.url().includes('/login') ? 'PASS' : 'FAIL', page.url().includes('/login') ? 'Redirected' : `At ${page.url()}`);

  } catch (error) {
    log('Placement Reverse Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
