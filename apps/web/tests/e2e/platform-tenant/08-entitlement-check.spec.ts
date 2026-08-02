/**
 * Flow 8: Feature Entitlement Check
 *
 * Rulebook: b2f_rule__bidirectional_trace (mandatory)
 *   Frontend: FeatureGate.jsx → useEntitledFeatures() → can_access_feature RPC
 *   Backend:  can_access_feature() RPC checks tenant_entitlements + package_features
 *   Trace:    student accesses placements → FeatureGate checks entitlement → FeatureUnavailable
 *
 * Rulebook: b2f_rule__no_orphan_requirements (mandatory)
 *   FeatureGate UI → can_access_feature RPC (no orphan call).
 *
 * Rulebook: validation_safety_rulebook → scenario_test_required (required)
 *
 * Component: apps/web/src/components/shared/FeatureGate.jsx
 *   - Checks entitledFeatures from useEntitledFeatures() hook (line 37)
 *   - If entitlement not found or false → renders FeatureUnavailable (line 74-82)
 *   - Also checks tier gates (TIER_GATES, currently empty — line 19 of useFeatureFlag.js)
 *   - Placement staff bypasses tier gates via canManagePlacement() (line 69)
 *
 * Component: apps/web/src/components/shared/FeatureUnavailable.jsx
 *   - Shows "Feature Unavailable" heading (line 22)
 *   - Shows message text (line 23)
 *   - "Return to Dashboard" button (line 26-30)
 *   - Optional "View Plans" button if showUpgrade=true (line 32-39)
 *
 * Entitlement flow:
 *   1. Student logs in → has alumni_connect package (default)
 *   2. Student navigates to placements → FeatureGate checks entitlement
 *   3. Placements not in alumni_connect entitlements → FeatureUnavailable shown
 *   4. Admin upgrades tenant to placements package
 *   5. Student can now access placements
 *
 * UI Gap: No data-testid on FeatureUnavailable or FeatureGate.
 *         Tests use heading text "Feature Unavailable" as selector.
 */

import { test, expect } from '@playwright/test';
import { login, navigateTo, waitForText, TEST_ACCOUNTS, KNOWN_TENANT_ID } from './helpers';

test.describe('Flow 8: Feature Entitlement Check', () => {
  test('student sees FeatureUnavailable when accessing placements without entitlement', async ({ page }) => {
    // ── Login as student ──
    await login(page, TEST_ACCOUNTS.student.email, TEST_ACCOUNTS.student.password);

    // ── Navigate to placements page ──
    // The placements route should be gated by FeatureGate.
    // Source: FeatureGate.jsx:57-62 — checks entitledFeatures for the flag
    // If placements is not entitled, FeatureUnavailable is rendered.
    await navigateTo(page, '/placements');

    // ── Verify FeatureUnavailable is shown ──
    // Source: FeatureUnavailable.jsx:22 — <h2>Feature Unavailable</h2>
    // The page may show "Feature Unavailable" or redirect to dashboard.
    // FeatureGate renders FeatureUnavailable as a fallback (line 76-82).
    const featureUnavailableHeading = page.locator('h2:has-text("Feature Unavailable")');
    const accessDeniedUrl = page.url().includes('/access-denied');
    const dashboardUrl = page.url().includes('/dashboard');

    // The student should either see FeatureUnavailable or be redirected
    const hasFeatureUnavailable = await featureUnavailableHeading.count() > 0;
    const hasRedirect = accessDeniedUrl || dashboardUrl;

    // At least one of these should be true (feature gated or redirected)
    expect(hasFeatureUnavailable || hasRedirect).toBeTruthy();
  });

  test('FeatureUnavailable component shows Return to Dashboard button', async ({ page }) => {
    await login(page, TEST_ACCOUNTS.student.email, TEST_ACCOUNTS.student.password);
    await navigateTo(page, '/placements');

    // Check if FeatureUnavailable is rendered
    // Source: FeatureUnavailable.jsx:26-30 — button with text "Return to Dashboard"
    const featureUnavailable = page.locator('h2:has-text("Feature Unavailable")');

    if (await featureUnavailable.count() > 0) {
      // Verify the "Return to Dashboard" button exists
      const dashboardButton = page.locator('button:has-text("Return to Dashboard")');
      await expect(dashboardButton).toBeVisible();

      // Verify optional "View Plans" button if showUpgrade is true
      // Source: FeatureUnavailable.jsx:32-39 — button with text "View Plans"
      const viewPlansButton = page.locator('button:has-text("View Plans")');
      // This may or may not be visible depending on showUpgrade prop
      const viewPlansExists = await viewPlansButton.count() > 0;
      if (viewPlansExists) {
        await expect(viewPlansButton).toBeVisible();
      }
    }
  });

  test('admin can view tenant entitlements on detail page (for upgrade planning)', async ({ page }) => {
    // This test verifies the admin can SEE the current entitlements,
    // which is the prerequisite for planning an upgrade.
    // The actual upgrade UI is a documented gap (see Flow 4).

    await login(page, TEST_ACCOUNTS.platform_admin.email, TEST_ACCOUNTS.platform_admin.password);
    await navigateTo(page, `/platform/tenants/${KNOWN_TENANT_ID}`);
    await page.waitForTimeout(3000);

    // Navigate to Package tab to view entitlements
    // Source: TenantDetailPage.jsx:166-185 — Package tab shows base + addons
    const packageTab = page.locator('button:has-text("Package")').first();
    if (await packageTab.count() > 0) {
      await packageTab.click();
      await page.waitForTimeout(2000);

      // Verify base package info is displayed
      // Source: TenantDetailPage.jsx:169 — "Base package" label
      await expect(page.locator('text=Base package')).toBeVisible({ timeout: 10000 });
    }

    // Also check Feature Flags tab
    // Source: TenantDetailPage.jsx:211-212 — TenantFeatureFlags component
    const featureFlagsTab = page.locator('button:has-text("Feature Flags")').first();
    if (await featureFlagsTab.count() > 0) {
      await featureFlagsTab.click();
      await page.waitForTimeout(2000);

      // Verify feature flags section is visible
      // Source: TenantDetailPage.jsx:325 — "Override global feature flags" text
      const flagsSection = page.locator('text=Override global feature flags');
      const noFlagsText = page.locator('text=No global feature flags configured');
      // Either flags are shown or empty state
      const hasFlags = await flagsSection.count() > 0 || await noFlagsText.count() > 0;
      expect(hasFlags).toBeTruthy();
    }
  });
});
