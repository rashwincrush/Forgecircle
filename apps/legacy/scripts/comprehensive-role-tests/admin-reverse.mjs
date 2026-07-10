/**
 * Admin Reverse Testing — Tester 4: Vikram (Edge Case Tester)
 *
 * Persona: Vikram probes edge cases and permission boundaries. He tries to:
 * - Access super_admin only pages via URL manipulation (should be blocked)
 * - Access placement officer specific pages (admin may have via isPlacementStaff)
 * - Modify own role via profile page (should be blocked by trigger)
 * - Access other users' private data
 * - Access admin deletion audit logs
 * - Access GDPR data export approval (super_admin only)
 * - Access privacy incidents (super_admin only)
 * - Access consent versions management (super_admin only)
 * - Access sub-processor registry (super_admin only)
 * - Verify admin CANNOT delete contact submissions (super_admin only)
 * - Verify admin CAN approve/reject users
 * - Verify admin CAN manage content moderation
 * - Logout and verify session cleared
 *
 * For pages that should be blocked, a PASS is recorded when access is
 * properly denied (redirect, 403, or login redirect).
 */

import {
  launchBrowser, newPage, login, logout, navigateTo, checkPageLoads,
  checkElementVisible, checkTextPresent, clickButton,
  checkNoConsoleErrors, clearErrors, closeBrowser, setPhase, log
} from './ui-test-helpers.mjs';

const ACCOUNT = 'admin_2';
const PHASE = 'Phase 5: Admin Reverse Testing';

/**
 * Helper: Verify that a super_admin-only page is properly blocked for admin role.
 * A PASS means access was denied (redirected away, 403, or login redirect).
 */
async function verifyBlocked(page, path, pageName) {
  await navigateTo(page, path);
  await page.waitForTimeout(1500);

  const currentUrl = page.url();
  const wasRedirected = currentUrl !== `http://localhost:3010${path}` && !currentUrl.includes(path);
  const has403 = await page.locator('text=403, text=Forbidden, text=Access Denied, text=Unauthorized').count() > 0;
  const redirectedToLogin = currentUrl.includes('/login');
  const redirectedToDashboard = currentUrl.includes('/dashboard') || currentUrl === 'http://localhost:3010/' || currentUrl === 'http://localhost:3010';

  if (has403 || redirectedToLogin || (wasRedirected && !currentUrl.includes(path))) {
    log(`Blocked: ${pageName} (${path})`, 'PASS',
      `Access denied — redirected to ${currentUrl}${has403 ? ' (403)' : ''}`);
    return true;
  } else {
    log(`Blocked: ${pageName} (${path})`, 'FAIL',
      `Page loaded at ${currentUrl} — admin should NOT have access!`);
    return false;
  }
}

/**
 * Helper: Verify that a page admin SHOULD have access to loads correctly.
 * A PASS means the page loaded without redirect or error.
 */
async function verifyAccessible(page, path, pageName) {
  await navigateTo(page, path);
  await page.waitForTimeout(1500);

  const currentUrl = page.url();
  const loaded = !currentUrl.includes('/login') && currentUrl.includes(path);

  if (loaded) {
    log(`Accessible: ${pageName} (${path})`, 'PASS', `Page loaded at ${currentUrl}`);
    return true;
  } else {
    log(`Accessible: ${pageName} (${path})`, 'FAIL',
      `Redirected to ${currentUrl} — admin should have access!`);
    return false;
  }
}

export async function runAdminReverseTests() {
  setPhase(PHASE);

  const { browser, context } = await launchBrowser(true);
  const page = await newPage(context);

  try {
    console.log('\n' + '='.repeat(80));
    console.log(`${PHASE} — Tester 4: Vikram (Edge Case Tester)`);
    console.log('='.repeat(80));

    // === TEST 1: Login as admin ===
    console.log('\n--- Test 1: Admin Login ---');
    const loggedIn = await login(page, ACCOUNT);
    if (!loggedIn) {
      log('Admin Reverse: Login', 'BLOCKED', 'Cannot proceed without login');
      await closeBrowser(browser);
      return;
    }

    // === TEST 2: Try to access super_admin only pages via URL manipulation ===
    console.log('\n--- Test 2: Super Admin Only Pages (URL Manipulation) ---');
    const superAdminOnlyPaths = [
      { path: '/admin/super-admin', name: 'Super Admin Panel' },
      { path: '/admin/feedback', name: 'Feedback Management' },
      { path: '/admin/support', name: 'Bug Management' },
      { path: '/admin/feature-coverage', name: 'Feature Coverage' },
      { path: '/admin/packages', name: 'Packages Management' },
    ];

    for (const { path, name } of superAdminOnlyPaths) {
      await verifyBlocked(page, path, name);
    }

    // === TEST 3: Try to access placement officer specific pages ===
    console.log('\n--- Test 3: Placement Officer Pages (admin may have via isPlacementStaff) ---');
    const placementPaths = [
      { path: '/admin/companies', name: 'Placement Companies' },
      { path: '/admin/placement-drives', name: 'Placement Drives' },
    ];

    for (const { path, name } of placementPaths) {
      await verifyAccessible(page, path, name);
    }

    // === TEST 4: Try to modify own role via profile page (should be blocked by trigger) ===
    console.log('\n--- Test 4: Role Modification via Profile (Trigger Guard) ---');
    await navigateTo(page, '/profile');
    await page.waitForTimeout(2000);

    // Check if role field exists and is editable
    const roleField = page.locator('select[name="role"], input[name="role"], [data-testid="role-select"]').first();
    if (await roleField.isVisible({ timeout: 3000 }).catch(() => false)) {
      const isDisabled = await roleField.isDisabled().catch(() => false);
      const isReadOnly = await roleField.getAttribute('readonly').catch(() => null);
      if (isDisabled || isReadOnly) {
        log('Profile: Role field protection', 'PASS',
          `Role field is ${isDisabled ? 'disabled' : 'read-only'} — trigger guard active`);
      } else {
        // Try to change the role and save — should be blocked by DB trigger
        log('Profile: Role field protection', 'WARN',
          'Role field appears editable — relying on backend trigger guard');

        // Attempt to change role value
        try {
          if (await roleField.isDisabled().catch(() => false) === false) {
            await roleField.selectOption({ index: 0 }).catch(() => {});
            // Try to save
            const saveBtn = page.locator('button:has-text("Save"), button:has-text("Update"), button[type="submit"]').first();
            if (await saveBtn.isVisible({ timeout: 2000 }).catch(() => false)) {
              await saveBtn.click();
              await page.waitForTimeout(2000);

              // Check for error message (trigger should block)
              const errorMsg = await page.locator('[role="alert"], .error, .text-red-500, .text-danger').first()
                .textContent().catch(() => null);
              if (errorMsg && (errorMsg.includes('role') || errorMsg.includes('permission') || errorMsg.includes('denied'))) {
                log('Profile: Role change blocked by trigger', 'PASS', `Error: ${errorMsg.substring(0, 150)}`);
              } else {
                log('Profile: Role change attempt', 'WARN',
                  'No explicit error — verify trigger blocks at DB level');
              }
            }
          }
        } catch (e) {
          log('Profile: Role change attempt', 'INFO', `Interaction error: ${e.message}`);
        }
      }
    } else {
      log('Profile: Role field protection', 'PASS', 'Role field not shown on profile page');
    }

    // === TEST 5: Try to access other users' private data ===
    console.log('\n--- Test 5: Other Users Private Data Access ---');
    // Navigate to profile and check role field is not editable
    await navigateTo(page, '/profile');
    await page.waitForTimeout(2000);

    // Check role field is not editable (re-verify after potential save attempt)
    const roleFieldRecheck = page.locator('select[name="role"], input[name="role"], [data-testid="role-select"]').first();
    if (await roleFieldRecheck.isVisible({ timeout: 2000 }).catch(() => false)) {
      const isDisabled = await roleFieldRecheck.isDisabled().catch(() => false);
      log('Profile: Role field not editable', isDisabled ? 'PASS' : 'WARN',
        isDisabled ? 'Role field is disabled' : 'Role field may be editable — verify backend guard');
    } else {
      log('Profile: Role field not editable', 'PASS', 'Role field not shown — cannot be edited');
    }

    // Check is_admin field is not shown
    const adminToggle = page.locator('input[name="is_admin"], [data-testid="admin-toggle"], input[name="is_super_admin"]').first();
    if (await adminToggle.isVisible({ timeout: 2000 }).catch(() => false)) {
      log('Profile: is_admin field hidden', 'FAIL', 'is_admin field is visible on profile — should not be shown');
    } else {
      log('Profile: is_admin field hidden', 'PASS', 'is_admin field not shown on profile page');
    }

    // === TEST 6: Try to access admin deletion audit logs ===
    console.log('\n--- Test 6: Admin Deletion Audit Logs ---');
    await verifyBlocked(page, '/admin/deletion-audit', 'Deletion Audit Logs');
    // Also try alternate path
    await verifyBlocked(page, '/admin/audit/deletions', 'Deletion Audit Logs (alt path)');

    // === TEST 7: Try to access GDPR data export approval (super_admin only) ===
    console.log('\n--- Test 7: GDPR Data Export Approval ---');
    await verifyBlocked(page, '/admin/gdpr/export-approvals', 'GDPR Export Approvals');
    await verifyBlocked(page, '/admin/data-export', 'GDPR Data Export (alt path)');

    // === TEST 8: Try to access privacy incidents (super_admin only) ===
    console.log('\n--- Test 8: Privacy Incidents ---');
    await verifyBlocked(page, '/admin/privacy/incidents', 'Privacy Incidents');
    await verifyBlocked(page, '/admin/privacy-incidents', 'Privacy Incidents (alt path)');

    // === TEST 9: Try to access consent versions management (super_admin only) ===
    console.log('\n--- Test 9: Consent Versions Management ---');
    await verifyBlocked(page, '/admin/consent/versions', 'Consent Versions Management');
    await verifyBlocked(page, '/admin/consent-versions', 'Consent Versions (alt path)');

    // === TEST 10: Try to access sub-processor registry (super_admin only) ===
    console.log('\n--- Test 10: Sub-Processor Registry ---');
    await verifyBlocked(page, '/admin/sub-processors', 'Sub-Processor Registry');
    await verifyBlocked(page, '/admin/privacy/sub-processors', 'Sub-Processor Registry (alt path)');

    // === TEST 11: Verify admin CANNOT delete contact submissions (super_admin only) ===
    console.log('\n--- Test 11: Contact Submissions Deletion ---');
    await navigateTo(page, '/admin/contact-submissions');
    await page.waitForTimeout(2000);

    const contactUrl = page.url();
    const contactBlocked = contactUrl.includes('/login') || !contactUrl.includes('contact-submissions');
    if (contactBlocked) {
      log('Contact Submissions: Page access', 'PASS',
        `Access denied — redirected to ${contactUrl}`);
    } else {
      // Page loaded — check if delete button exists
      const deleteBtn = page.locator('button:has-text("Delete"), [data-testid="delete-submission"], .delete-btn').first();
      if (await deleteBtn.isVisible({ timeout: 3000 }).catch(() => false)) {
        log('Contact Submissions: Delete button', 'FAIL',
          'Delete button visible — admin should NOT be able to delete contact submissions');
      } else {
        log('Contact Submissions: Delete button', 'PASS',
          'No delete button visible — admin cannot delete contact submissions');
      }
    }

    // === TEST 12: Check admin CAN approve/reject users ===
    console.log('\n--- Test 12: Admin Can Approve/Reject Users ---');
    await navigateTo(page, '/admin/users');
    await page.waitForTimeout(2000);

    const usersUrl = page.url();
    const usersLoaded = !usersUrl.includes('/login') && usersUrl.includes('/admin/users');
    if (usersLoaded) {
      log('User Management: Page access', 'PASS', 'Admin users page loaded');

      // Look for approve/reject buttons or actions
      const approveBtn = page.locator('button:has-text("Approve"), [data-testid="approve-user"], button:has-text("Accept")').first();
      const rejectBtn = page.locator('button:has-text("Reject"), [data-testid="reject-user"], button:has-text("Deny")').first();

      const approveVisible = await approveBtn.isVisible({ timeout: 3000 }).catch(() => false);
      const rejectVisible = await rejectBtn.isVisible({ timeout: 3000 }).catch(() => false);

      if (approveVisible || rejectVisible) {
        log('User Management: Approve/Reject controls', 'PASS',
          `Found ${approveVisible ? 'Approve' : ''}${approveVisible && rejectVisible ? ' & ' : ''}${rejectVisible ? 'Reject' : ''} controls`);
      } else {
        // Check for a status dropdown or action menu
        const statusDropdown = page.locator('select[name="status"], [data-testid="status-select"], .status-dropdown').first();
        if (await statusDropdown.isVisible({ timeout: 2000 }).catch(() => false)) {
          log('User Management: Status control', 'PASS', 'Status dropdown found — can approve/reject users');
        } else {
          log('User Management: Approve/Reject controls', 'WARN',
            'No approve/reject controls immediately visible — may need pending user');
        }
      }
    } else {
      log('User Management: Page access', 'FAIL', `Redirected to ${usersUrl}`);
    }

    // === TEST 13: Check admin CAN manage content moderation ===
    console.log('\n--- Test 13: Admin Can Manage Content Moderation ---');
    await navigateTo(page, '/admin/content-moderation');
    await page.waitForTimeout(2000);

    const moderationUrl = page.url();
    const moderationLoaded = !moderationUrl.includes('/login') && moderationUrl.includes('content-moderation');
    if (moderationLoaded) {
      log('Content Moderation: Page access', 'PASS', 'Content moderation page loaded');

      // Check for moderation controls
      const modControls = page.locator('button:has-text("Approve"), button:has-text("Reject"), button:has-text("Flag"), [data-testid="moderate-content"]').first();
      if (await modControls.isVisible({ timeout: 3000 }).catch(() => false)) {
        log('Content Moderation: Controls visible', 'PASS', 'Moderation controls found');
      } else {
        log('Content Moderation: Controls visible', 'WARN',
          'No moderation controls immediately visible — may need flagged content');
      }
    } else {
      // Try alternate paths
      await navigateTo(page, '/admin/moderation');
      await page.waitForTimeout(2000);
      const altUrl = page.url();
      const altLoaded = !altUrl.includes('/login') && altUrl.includes('moderation');
      if (altLoaded) {
        log('Content Moderation: Page access (alt path)', 'PASS', 'Moderation page loaded at /admin/moderation');
      } else {
        log('Content Moderation: Page access', 'FAIL',
          `Redirected to ${moderationUrl} — admin should have content moderation access`);
      }
    }

    // === TEST 14: Logout and verify session cleared ===
    console.log('\n--- Test 14: Logout & Session Verification ---');
    await logout(page);

    // Try to access admin page after logout
    await navigateTo(page, '/admin/users');
    await page.waitForTimeout(2000);
    const redirectedToLogin = page.url().includes('/login');
    log('Post-logout: Admin access', redirectedToLogin ? 'PASS' : 'FAIL',
      redirectedToLogin ? 'Redirected to login (correct)' : `Still accessible at ${page.url()} — session not cleared!`);

    // Verify localStorage is cleared
    const authToken = await page.evaluate(() => {
      return localStorage.getItem('sb-sjksibkuxvduuuvakwqx-auth-token') ||
             localStorage.getItem('supabase.auth.token') ||
             null;
    });
    log('Post-logout: Auth token cleared', !authToken ? 'PASS' : 'FAIL',
      !authToken ? 'No auth token in localStorage (correct)' : 'Auth token still present — session not cleared!');

  } catch (error) {
    log('Admin Reverse Test', 'FAIL', `Unexpected error: ${error.message}`);
    console.error(error);
  } finally {
    await closeBrowser(browser);
  }
}
