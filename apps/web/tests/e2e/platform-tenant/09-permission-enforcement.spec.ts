/**
 * Flow 9: Permission Enforcement
 *
 * Rulebook: b2f_rule__bidirectional_trace (mandatory)
 *   Frontend: ProtectedRoute.js → hasPermission() → redirect to /access-denied
 *   Backend:  get_app_context() → canonical_permissions → RLS policies
 *   Trace:    student → /platform → ProtectedRoute checks permission → redirect
 *
 * Rulebook: b2f_rule__no_orphan_requirements (mandatory)
 *   ProtectedRoute permission check → get_app_context RPC (no orphan call).
 *
 * Rulebook: validation_safety_rulebook → scenario_test_required (required)
 *
 * Component: apps/web/src/components/Auth/ProtectedRoute.js
 *   - Checks isAuthenticated (line 64-66) → redirect to /login
 *   - Checks requiredPermission via hasPermission() (line 90-92) → redirect to /access-denied
 *   - Shows toast: "This page requires permission: {perm}." (line 42-49)
 *   - Approval check: redirects to /approval-pending if not approved (line 98-104)
 *   - Onboarding check: redirects to /onboarding if profile incomplete (line 110-129)
 *
 * Permission model:
 *   - Canonical permissions from get_app_context() (AuthContext.js:1087-1098)
 *   - Platform routes require: 'platform.tenants.manage' or 'admin.console.access'
 *   - Admin routes require: 'admin.console.access' or tenant admin permissions
 *   - Students/employers lack these permissions → redirected to /access-denied
 *
 * UI Gap: No data-testid on redirect pages. Tests verify URL changes.
 */

import { test, expect } from '@playwright/test';
import { login, navigateTo, TEST_ACCOUNTS } from './helpers';

test.describe('Flow 9: Permission Enforcement', () => {
  test('student accessing /platform is redirected away from platform routes', async ({ page }) => {
    // ── Login as student ──
    await login(page, TEST_ACCOUNTS.student.email, TEST_ACCOUNTS.student.password);

    // ── Navigate to /platform (platform owner/admin route) ──
    // Source: ProtectedRoute.js:90-92 — if requiredPermission && !hasPermission → redirect
    await navigateTo(page, '/platform');

    // ── Verify redirect ──
    // Student lacks 'platform.tenants.manage' permission.
    // ProtectedRoute redirects to /access-denied (line 92) or /dashboard.
    const currentUrl = page.url();
    const isRedirected =
      currentUrl.includes('/access-denied') ||
      currentUrl.includes('/dashboard') ||
      currentUrl.includes('/login') ||
      currentUrl.includes('/approval-pending') ||
      currentUrl.includes('/onboarding');

    expect(isRedirected).toBeTruthy();
  });

  test('student accessing /platform/tenants is redirected', async ({ page }) => {
    await login(page, TEST_ACCOUNTS.student.email, TEST_ACCOUNTS.student.password);

    await navigateTo(page, '/platform/tenants');

    // Should not see the tenant list
    // Source: ProtectedRoute.js:92 — <Navigate to="/access-denied" />
    const currentUrl = page.url();
    const isRedirected =
      currentUrl.includes('/access-denied') ||
      currentUrl.includes('/dashboard') ||
      currentUrl.includes('/login');

    expect(isRedirected).toBeTruthy();

    // Verify the tenant management UI is NOT visible
    const tenantListHeading = page.locator('h1:has-text("Tenants")');
    const tenantManagementText = page.locator('text=Tenant Management');
    expect(await tenantListHeading.count()).toBe(0);
    expect(await tenantManagementText.count()).toBe(0);
  });

  test('employer accessing /admin/settings is redirected', async ({ page }) => {
    // ── Login as employer ──
    await login(page, TEST_ACCOUNTS.employer.email, TEST_ACCOUNTS.employer.password);

    // ── Navigate to /admin/settings (admin-only route) ──
    // Source: ProtectedRoute.js:90-92 — requiredPermission check
    // Employer lacks 'admin.console.access' permission.
    await navigateTo(page, '/admin/settings');

    // ── Verify redirect ──
    const currentUrl = page.url();
    const isRedirected =
      currentUrl.includes('/access-denied') ||
      currentUrl.includes('/dashboard') ||
      currentUrl.includes('/login') ||
      currentUrl.includes('/approval-pending') ||
      currentUrl.includes('/onboarding');

    expect(isRedirected).toBeTruthy();

    // Verify settings UI is NOT visible
    const settingsHeading = page.locator('h1:has-text("Settings")');
    expect(await settingsHeading.count()).toBe(0);
  });

  test('employer accessing /platform/users is redirected', async ({ page }) => {
    await login(page, TEST_ACCOUNTS.employer.email, TEST_ACCOUNTS.employer.password);

    await navigateTo(page, '/platform/users');

    // Should be redirected — employer lacks platform management permissions
    // Source: PlatformUsersPage.jsx:220-234 — Access Denied card (if route renders)
    // OR ProtectedRoute.js:92 — redirect to /access-denied (if route is protected)
    const currentUrl = page.url();
    const accessDeniedText = page.locator('text=Access Denied');
    const isRedirected =
      currentUrl.includes('/access-denied') ||
      currentUrl.includes('/dashboard') ||
      currentUrl.includes('/login');
    const hasAccessDenied = await accessDeniedText.count() > 0;

    expect(isRedirected || hasAccessDenied).toBeTruthy();
  });

  test('platform_owner can access /platform routes without redirect', async ({ page }) => {
    // ── Login as platform_owner ──
    await login(page, TEST_ACCOUNTS.platform_owner.email, TEST_ACCOUNTS.platform_owner.password);

    // ── Navigate to /platform ──
    await navigateTo(page, '/platform');

    // ── Verify NO redirect to access-denied ──
    // Platform owner has 'platform.tenants.manage' permission.
    const currentUrl = page.url();
    expect(currentUrl).not.toContain('/access-denied');
    expect(currentUrl).not.toContain('/login');

    // Verify platform content is visible (not an access-denied page)
    const accessDeniedText = page.locator('text=Access Denied');
    expect(await accessDeniedText.count()).toBe(0);
  });

  test('institute_owner can access /admin/users without redirect', async ({ page }) => {
    // ── Login as institute_owner ──
    await login(page, TEST_ACCOUNTS.institute_owner.email, TEST_ACCOUNTS.institute_owner.password);

    // ── Navigate to /admin/users ──
    await navigateTo(page, '/admin/users');

    // ── Verify NO redirect to access-denied ──
    // Institute owner has 'admin.console.access' permission.
    const currentUrl = page.url();
    expect(currentUrl).not.toContain('/access-denied');
    expect(currentUrl).not.toContain('/login');

    // Verify admin users page content is visible
    // Source: AdminUsersPage.jsx:630 — <h1>User Management</h1>
    const userManagementHeading = page.locator('h1:has-text("User Management")');
    await expect(userManagementHeading).toBeVisible({ timeout: 10000 });
  });
});
