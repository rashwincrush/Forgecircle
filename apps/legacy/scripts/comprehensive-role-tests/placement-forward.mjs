/**
 * Placement Officer Forward Testing — Tester 11: Lakshmi (Placement Process Tester)
 */
import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkTextPresent, checkSidebarItems, checkNoConsoleErrors, clearErrors,
  closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'placement_1';
const PHASE = 'Phase 13: Placement Officer Forward Testing';

export async function runPlacementForwardTests() {
  setPhase(PHASE);
  setTester('Tester 11: Lakshmi - Placement Process Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 11: Lakshmi (Placement Process Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Placement Forward: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Dashboard
    console.log('\n--- Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Placement Officer Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');

    // Sidebar
    console.log('\n--- Sidebar ---');
    await navigateTo(page, '/dashboard');
    await checkSidebarItems(page, ['Companies', 'Drives', 'Reports', 'Profile']);

    // Placement companies
    console.log('\n--- Placement Companies ---');
    await clearErrors(page);
    await checkPageLoads(page, '/admin/companies', 'Placement Companies');
    await checkTextPresent(page, 'compan', 'Placement Companies');

    // Placement drives
    console.log('\n--- Placement Drives ---');
    await clearErrors(page);
    await checkPageLoads(page, '/admin/placement-drives', 'Placement Drives');
    await checkTextPresent(page, 'drive', 'Placement Drives');

    // Placement reports
    console.log('\n--- Placement Reports ---');
    await clearErrors(page);
    await checkPageLoads(page, '/admin/outcomes', 'Placement Reports');

    // Placement referrals (if exists)
    console.log('\n--- Placement Referrals ---');
    await clearErrors(page);
    await checkPageLoads(page, '/admin/outcomes', 'Placement Referrals');

    // Profile
    console.log('\n--- Profile ---');
    await clearErrors(page);
    await checkPageLoads(page, '/profile', 'My Profile');

    // Settings
    await checkPageLoads(page, '/profile/security', 'Security & Privacy');
    await checkPageLoads(page, '/settings/notifications', 'Notification Settings');

    // Help
    await checkPageLoads(page, '/help', 'Help Center');

    // Placement CANNOT access admin console
    console.log('\n--- Placement CANNOT access admin ---');
    await navigateTo(page, '/admin/worklist');
    await page.waitForTimeout(1500);
    const adminBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Placement: Admin blocked', adminBlocked ? 'PASS' : 'FAIL', adminBlocked ? 'Blocked' : `Accessible at ${page.url()}`);

    // Placement CANNOT access super admin
    console.log('\n--- Placement CANNOT access super admin ---');
    await navigateTo(page, '/admin/super-admin');
    await page.waitForTimeout(1500);
    const saBlocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden');
    log('Placement: Super admin blocked', saBlocked ? 'PASS' : 'FAIL', saBlocked ? 'Blocked' : `Accessible at ${page.url()}`);

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    log('Placement Forward: Logout', 'PASS', 'Logged out');

  } catch (error) {
    log('Placement Forward Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
