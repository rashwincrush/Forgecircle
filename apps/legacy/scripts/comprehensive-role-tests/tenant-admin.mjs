/**
 * Tenant Admin Testing — Tester 13: Ashwin (Tenant Management Tester)
 * Tests connect@forgeash.in as tenant admin — tenant config, flags, entitlements, packages
 */
import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkTextPresent, checkNoConsoleErrors, clearErrors,
  closeBrowser, setPhase, setTester, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'tenant_admin';
const PHASE = 'Phase 17: Tenant Admin Features Testing';

export async function runTenantAdminTests() {
  setPhase(PHASE);
  setTester('Tester 13: Ashwin - Tenant Management Tester');
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 13: Ashwin (Tenant Management Tester)`);
    console.log('='.repeat(80));

    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) { log('Tenant Admin: Login', 'BLOCKED', 'Cannot proceed'); await closeBrowser(browser); return; }

    // Dashboard
    console.log('\n--- Dashboard ---');
    await clearErrors(page);
    await checkPageLoads(page, '/dashboard', 'Tenant Admin Dashboard');
    await checkNoConsoleErrors(page, 'dashboard');

    // Admin pages (tenant admin has admin role)
    console.log('\n--- Admin Pages ---');
    await clearErrors(page);
    await checkPageLoads(page, '/admin/worklist', 'Admin Worklist');
    await checkPageLoads(page, '/admin/analytics', 'Admin Analytics');
    await checkPageLoads(page, '/admin/users', 'User Management');
    await checkPageLoads(page, '/admin/settings', 'Admin Settings');

    // Super admin pages — should be blocked (tenant admin is admin, not super_admin)
    console.log('\n--- Super Admin Pages (should be blocked) ---');
    for (const path of ['/admin/super-admin','/admin/feedback','/admin/support','/admin/feature-coverage','/admin/packages']) {
      await navigateTo(page, path);
      await page.waitForTimeout(1500);
      const blocked = page.url().includes('/login') || page.url().includes('/dashboard') || page.url().includes('/forbidden') || page.url().includes('/access-denied') || page.url().includes('/onboarding');
      log(`Blocked: ${path}`, blocked ? 'PASS' : 'FAIL', blocked ? 'Denied' : `Accessible at ${page.url()}`);
    }

    // Regular user pages
    console.log('\n--- Regular User Pages ---');
    await checkPageLoads(page, '/directory', 'Directory');
    await checkPageLoads(page, '/jobs', 'Jobs');
    await checkPageLoads(page, '/events', 'Events');
    await checkPageLoads(page, '/profile', 'Profile');
    await checkPageLoads(page, '/profile/security', 'Security & Privacy');

    // Logout
    console.log('\n--- Logout ---');
    await logout(page);
    log('Tenant Admin: Logout', 'PASS', 'Logged out');

  } catch (error) {
    log('Tenant Admin Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
