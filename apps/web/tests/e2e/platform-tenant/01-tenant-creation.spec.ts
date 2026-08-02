/**
 * Flow 1: Tenant Creation
 *
 * Rulebook: b2f_rule__bidirectional_trace (mandatory)
 *   Frontend: TenantSetupWizard.jsx → provision_tenant_with_package RPC
 *   Backend:  provision_tenant_with_package() + provision-tenant-owner edge function
 *   Trace:    /platform/tenants/new → wizard 4 steps → RPC → tenant row + invitation row
 *
 * Rulebook: b2f_rule__no_orphan_requirements (mandatory)
 *   Every UI action maps to a backend RPC or edge function call.
 *
 * Rulebook: validation_safety_rulebook → scenario_test_required (required)
 *
 * Component: apps/web/src/components/Platform/TenantSetupWizard.jsx
 *   - Step 1: Institution Details (name, slug, domain, discipline, color, logo)
 *   - Step 2: Package Selection (base package, addons, billing cycle)
 *   - Step 3: Owner Invite (email, first name, last name)
 *   - Step 4: Review & Create → submit → success screen → redirect to /platform/tenants
 *
 * UI Gap: No data-testid attributes on any wizard elements.
 *         Tests use aria-label and text-based selectors.
 */

import { test, expect } from '@playwright/test';
import { login, navigateTo, waitForText, TEST_ACCOUNTS } from './helpers';

test.describe('Flow 1: Tenant Creation', () => {
  test('platform_owner can create a new tenant via the setup wizard', async ({ page }) => {
    // ── Login as platform_owner ──
    await login(page, TEST_ACCOUNTS.platform_owner.email, TEST_ACCOUNTS.platform_owner.password);

    // ── Navigate to Tenant Setup Wizard ──
    await navigateTo(page, '/platform/tenants/new');

    // Verify wizard heading is visible
    // Source: TenantSetupWizard.jsx:477 — <h1>Create New Tenant</h1>
    await waitForText(page, 'Create New Tenant');
    await expect(page.locator('h1')).toContainText('Create New Tenant');

    // Verify step indicator: "Step 1 of 4: Institution Details"
    // Source: TenantSetupWizard.jsx:478 — Step {step} of {STEPS.length}: {STEPS[step - 1]}
    await expect(page.locator('text=Step 1 of 4: Institution Details')).toBeVisible();

    // ── Step 1: Fill Institution Details ──
    // Source: TenantSetupWizard.jsx:67-77 — Input label="Institution Name"
    const nameInput = page.locator('input[aria-label="Institution Name"]');
    await nameInput.fill('E2E Test Institute');

    // Slug auto-fills from name (slugify). Verify it appears.
    // Source: TenantSetupWizard.jsx:79-89 — Input label="Slug"
    const slugInput = page.locator('input[aria-label="Slug"]');
    await expect(slugInput).toHaveValue(/e2e-test-institute/);

    // Click "Next" button to proceed to Step 2
    // Source: TenantSetupWizard.jsx:513-521 — button aria-label="Go to next step"
    await page.locator('button[aria-label="Go to next step"]').click();
    await page.waitForTimeout(1000);

    // ── Step 2: Package Selection ──
    // Verify we're on Step 2
    await expect(page.locator('text=Step 2 of 4: Package Selection')).toBeVisible();

    // Select the first available base package (alumni_connect is default)
    // Source: TenantSetupWizard.jsx:147-170 — package buttons with package_key
    // Default packageKey is 'alumni_connect' (line 325), so it should already be selected.
    // Click the "alumni_connect" package button to ensure selection.
    const packageButton = page.locator('button:has-text("Alumni Connect")').first();
    await packageButton.click();
    await page.waitForTimeout(500);

    // Click "Next" to proceed to Step 3
    await page.locator('button[aria-label="Go to next step"]').click();
    await page.waitForTimeout(1000);

    // ── Step 3: Owner Invite ──
    await expect(page.locator('text=Step 3 of 4: Owner Invite')).toBeVisible();

    // Fill owner email
    // Source: TenantSetupWizard.jsx:244-250 — Input label="Owner Email"
    const ownerEmailInput = page.locator('input[aria-label="Owner Email"]');
    await ownerEmailInput.fill('e2e-test-owner@forgecircle.in');

    // Fill owner first name
    // Source: TenantSetupWizard.jsx:251-256 — Input label="Owner First Name"
    const ownerFirstNameInput = page.locator('input[aria-label="Owner First Name"]');
    await ownerFirstNameInput.fill('E2E');

    // Fill owner last name
    // Source: TenantSetupWizard.jsx:258-263 — Input label="Owner Last Name"
    const ownerLastNameInput = page.locator('input[aria-label="Owner Last Name"]');
    await ownerLastNameInput.fill('Owner');

    // Click "Next" to proceed to Step 4
    await page.locator('button[aria-label="Go to next step"]').click();
    await page.waitForTimeout(1000);

    // ── Step 4: Review & Create ──
    await expect(page.locator('text=Step 4 of 4: Review & Create')).toBeVisible();

    // Verify review screen shows the entered data
    // Source: TenantSetupWizard.jsx:279-304 — Review dl with institution, slug, package, owner
    await expect(page.locator('text=E2E Test Institute')).toBeVisible();
    await expect(page.locator('text=e2e-test-owner@forgecircle.in')).toBeVisible();

    // Click "Create Tenant" button
    // Source: TenantSetupWizard.jsx:523-531 — button aria-label="Create tenant"
    await page.locator('button[aria-label="Create tenant"]').click();

    // ── Verify success state ──
    // Source: TenantSetupWizard.jsx:461-470 — success screen with "Tenant created."
    await waitForText(page, 'Tenant created.', 30000);
    await expect(page.locator('h2')).toContainText('Tenant created.');

    // Verify redirect to /platform/tenants after success
    // Source: TenantSetupWizard.jsx:437 — setTimeout(() => navigate('/platform/tenants'), 1500)
    await page.waitForURL('**/platform/tenants**', { timeout: 10000 });
  });

  test('wizard validates required fields on step 1', async ({ page }) => {
    await login(page, TEST_ACCOUNTS.platform_owner.email, TEST_ACCOUNTS.platform_owner.password);
    await navigateTo(page, '/platform/tenants/new');

    await waitForText(page, 'Create New Tenant');

    // Try to proceed without filling required fields
    await page.locator('button[aria-label="Go to next step"]').click();
    await page.waitForTimeout(500);

    // Should show validation error and stay on Step 1
    // Source: TenantSetupWizard.jsx:365 — nextErrors.name = 'Institution name is required.'
    await expect(page.locator('text=Step 1 of 4: Institution Details')).toBeVisible();
    await expect(page.locator('text=Institution name is required')).toBeVisible();
  });
});
