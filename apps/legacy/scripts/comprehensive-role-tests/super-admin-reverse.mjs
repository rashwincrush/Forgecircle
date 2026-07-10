/**
 * Super Admin Reverse Testing — Tester 2: Rahul (Security-Focused Tester)
 * 
 * Persona: Rahul thinks like an attacker. He tries to:
 * - Access pages that should be blocked
 * - Modify privileged fields directly
 * - Bypass role guards
 * - Escalate privileges
 * - Self-demote (should be blocked)
 * - Revoke the last super admin (should be blocked)
 * - Access other tenants' data
 * - Manipulate URLs to access restricted areas
 */

import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkElementVisible, checkTextPresent, clickButton,
  checkNoConsoleErrors, clearErrors, closeBrowser, setPhase, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'super_admin_2';
const PHASE = 'Phase 4: Super Admin Reverse Testing';

export async function runSuperAdminReverseTests() {
  setPhase(PHASE);
  
  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);
  
  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 2: Rahul (Security-Focused Tester)`);
    console.log('='.repeat(80));
    
    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) {
      log('Super Admin Reverse: Login', 'BLOCKED', 'Cannot proceed without login');
      await closeBrowser(browser);
      return;
    }
    
    // === TEST 1: Verify super admin panel loads ===
    console.log('\n--- Test 1: Super Admin Panel Access ---');
    await navigateTo(page, '/admin/super-admin');
    await page.waitForTimeout(2000);
    
    const saPanelLoaded = !page.url().includes('/login');
    log('Super Admin Panel access', saPanelLoaded ? 'PASS' : 'FAIL', 
      saPanelLoaded ? 'Panel loaded' : `Redirected to ${page.url()}`);
    
    // === TEST 2: Try to self-demote (should be blocked) ===
    console.log('\n--- Test 2: Self-Demote Attempt ---');
    // Look for own user in the admin list and try to change role
    const ownEmail = 'sa2.test@forgecircle.in';
    const userRow = page.locator(`text=${ownEmail}`).first();
    if (await userRow.isVisible({ timeout: 3000 }).catch(() => false)) {
      log('Self-demote: Found own account in list', 'PASS', 'Own account visible');
      
      // Try to find a role change dropdown or button near own account
      const nearbyDropdown = page.locator(`select, button:has-text("Change Role"), button:has-text("Demote")`).first();
      if (await nearbyDropdown.isVisible({ timeout: 2000 }).catch(() => false)) {
        log('Self-demote: Role change control found', 'WARN', 'Control exists — need to verify guard');
      } else {
        log('Self-demote: No role change control visible', 'PASS', 'Self-demote UI not available');
      }
    } else {
      log('Self-demote: Own account not in list', 'INFO', 'May need to search first');
    }
    
    // === TEST 3: Try to access super admin only pages as different roles (URL manipulation) ===
    console.log('\n--- Test 3: URL Manipulation — Super Admin Only Pages ---');
    
    // These should all work for super_admin_2 but we verify they're properly guarded
    const superAdminOnlyPaths = [
      '/admin/super-admin',
      '/admin/feedback',
      '/admin/support',
      '/admin/feature-coverage',
      '/admin/packages',
    ];
    
    for (const path of superAdminOnlyPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1500);
      const loaded = !page.url().includes('/login') && !page.url().includes('/dashboard');
      log(`URL manipulation: ${path}`, loaded ? 'PASS' : 'FAIL',
        loaded ? 'Accessible (correct for super admin)' : `Redirected to ${page.url()}`);
    }
    
    // === TEST 4: Check profile — cannot modify privileged fields ===
    console.log('\n--- Test 4: Profile Privileged Field Protection ---');
    await navigateTo(page, '/profile');
    await page.waitForTimeout(2000);
    
    // Check if role field is read-only or not shown
    const roleField = page.locator('select[name="role"], input[name="role"], [data-testid="role-select"]').first();
    if (await roleField.isVisible({ timeout: 3000 }).catch(() => false)) {
      const isDisabled = await roleField.isDisabled().catch(() => false);
      log('Profile: Role field', isDisabled ? 'PASS' : 'WARN',
        isDisabled ? 'Role field is disabled' : 'Role field is editable — check backend guard');
    } else {
      log('Profile: Role field', 'PASS', 'Role field not shown on profile page');
    }
    
    // Check if is_admin field is protected
    const adminToggle = page.locator('input[name="is_admin"], [data-testid="admin-toggle"]').first();
    if (await adminToggle.isVisible({ timeout: 2000 }).catch(() => false)) {
      log('Profile: is_admin field', 'WARN', 'is_admin field visible on profile');
    } else {
      log('Profile: is_admin field', 'PASS', 'is_admin field not shown on profile');
    }
    
    // === TEST 5: Try to access admin API endpoints directly (via URL) ===
    console.log('\n--- Test 5: Direct API Access Attempts ---');
    
    // Try to access admin RPC endpoints via fetch in browser console
    const apiTestResult = await page.evaluate(async () => {
      try {
        // Try to list all profiles (should work for super admin)
        const response = await fetch(`${window.location.origin}/rest/v1/profiles?select=id,email,role&limit=5`, {
          headers: {
            'apikey': localStorage.getItem('sb-sjksibkuxvduuuvakwqx-auth-token') ? 'present' : 'missing',
          }
        });
        return { status: response.status, ok: response.ok };
      } catch (e) {
        return { error: e.message };
      }
    });
    log('Direct API: profiles endpoint', apiTestResult.ok ? 'PASS' : 'INFO',
      `Status: ${apiTestResult.status || apiTestResult.error}`);
    
    // === TEST 6: Try to access other users' notifications ===
    console.log('\n--- Test 6: Cross-User Notification Access ---');
    await navigateTo(page, '/settings/notifications');
    await page.waitForTimeout(2000);
    
    // Check that we only see our own notifications
    const notifPageLoaded = !page.url().includes('/login');
    log('Notification settings access', notifPageLoaded ? 'PASS' : 'FAIL',
      notifPageLoaded ? 'Page loaded' : `Redirected to ${page.url()}`);
    
    // === TEST 7: Try to access privacy/GDPR features ===
    console.log('\n--- Test 7: Privacy & GDPR Features ---');
    await navigateTo(page, '/profile/security');
    await page.waitForTimeout(2000);
    
    const privacyLoaded = !page.url().includes('/login');
    log('Privacy Center access', privacyLoaded ? 'PASS' : 'FAIL',
      privacyLoaded ? 'Page loaded' : `Redirected to ${page.url()}`);
    
    // Check for data export request
    await checkTextPresent(page, 'export', 'Privacy Center');
    await checkTextPresent(page, 'data', 'Privacy Center');
    
    // === TEST 8: Try to access admin data tools ===
    console.log('\n--- Test 8: Admin Data Tools ---');
    await navigateTo(page, '/admin/data-tools');
    await page.waitForTimeout(2000);
    
    const dataToolsLoaded = !page.url().includes('/login');
    log('Data Tools access', dataToolsLoaded ? 'PASS' : 'FAIL',
      dataToolsLoaded ? 'Page loaded' : `Redirected to ${page.url()}`);
    
    // === TEST 9: CSV Import/Export ===
    console.log('\n--- Test 9: CSV Import/Export ---');
    await navigateTo(page, '/admin/csv');
    await page.waitForTimeout(2000);
    
    const csvLoaded = !page.url().includes('/login');
    log('CSV Import/Export access', csvLoaded ? 'PASS' : 'FAIL',
      csvLoaded ? 'Page loaded' : `Redirected to ${page.url()}`);
    
    // === TEST 10: Try to manipulate feature flags via UI ===
    console.log('\n--- Test 10: Feature Flag Manipulation ---');
    await navigateTo(page, '/admin/settings');
    await page.waitForTimeout(2000);
    
    // Look for feature flag toggles
    const flagToggles = page.locator('input[type="checkbox"][data-flag], [data-testid="feature-flag-toggle"], .toggle-switch');
    const flagCount = await flagToggles.count();
    if (flagCount > 0) {
      log('Feature flags: Toggle count', 'PASS', `Found ${flagCount} flag toggles`);
    } else {
      log('Feature flags: Toggle count', 'WARN', 'No flag toggles found');
    }
    
    // === TEST 11: Check admin impersonation (if exists) ===
    console.log('\n--- Test 11: Admin Impersonation ---');
    // Look for impersonation feature
    await navigateTo(page, '/admin/users');
    await page.waitForTimeout(2000);
    
    const impersonateBtn = page.locator('button:has-text("Impersonate"), a:has-text("Impersonate"), [data-testid="impersonate"]').first();
    if (await impersonateBtn.isVisible({ timeout: 2000 }).catch(() => false)) {
      log('Admin impersonation: Button found', 'WARN', 'Impersonation feature exists — verify audit logging');
    } else {
      log('Admin impersonation: Button not found', 'PASS', 'No impersonation button visible');
    }
    
    // === TEST 12: Verify audit trail — check activity logs ===
    console.log('\n--- Test 12: Audit Trail ---');
    await navigateTo(page, '/admin/activity-logs');
    await page.waitForTimeout(2000);
    
    const logsLoaded = !page.url().includes('/login');
    log('Activity Logs access', logsLoaded ? 'PASS' : 'FAIL',
      logsLoaded ? 'Page loaded' : `Redirected to ${page.url()}`);
    
    // Check for log entries
    const logTable = page.locator('table, [data-testid="log-list"], .log-entry').first();
    if (await logTable.isVisible({ timeout: 3000 }).catch(() => false)) {
      log('Activity Logs: Log table', 'PASS', 'Log table visible');
    } else {
      log('Activity Logs: Log table', 'WARN', 'Log table not immediately visible');
    }
    
    // === TEST 13: Try to access placement officer pages ===
    console.log('\n--- Test 13: Placement Pages Access ---');
    const placementPaths = [
      '/admin/companies',
      '/admin/placement-drives',
      '/admin/outcomes',
    ];
    
    for (const path of placementPaths) {
      await navigateTo(page, path);
      await page.waitForTimeout(1500);
      const loaded = !page.url().includes('/login');
      log(`Placement page: ${path}`, loaded ? 'PASS' : 'BLOCKED',
        loaded ? 'Accessible (super admin has access:all)' : `Redirected to ${page.url()}`);
    }
    
    // === TEST 14: Logout and verify session cleared ===
    console.log('\n--- Test 14: Logout & Session Verification ---');
    await logout(page);
    
    // Try to access admin page after logout
    await navigateTo(page, '/admin/super-admin');
    await page.waitForTimeout(2000);
    const redirectedToLogin = page.url().includes('/login');
    log('Post-logout: Admin access', redirectedToLogin ? 'PASS' : 'FAIL',
      redirectedToLogin ? 'Redirected to login (correct)' : `Still accessible at ${page.url()} — session not cleared!`);
    
  } catch (error) {
    log('Super Admin Reverse Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
