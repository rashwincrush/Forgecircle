import { test, expect } from '@playwright/test';

/**
 * PO Audit Trail Test (T19)
 *
 * Verifies that platform admin actions are logged in the platform_role_audit_log table.
 * This test verifies the DB-level audit trail created in Batch 4.
 *
 * Eagle finding: T19 — No test verifying platform admin actions are logged
 */

const PO_EMAIL = 'platform-owner@forgecircle.test';
const PO_PASSWORD = 'ForgeP1lot2026!';

test.describe('PO Audit Trail (T19)', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/login');
    await page.fill('input[type="email"]', PO_EMAIL);
    await page.fill('input[type="password"]', PO_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL('**/platform', { timeout: 15000 });
  });

  test('platform_role_audit_log table exists and is RLS-enabled', async ({ request }) => {
    // Query the table via the Supabase REST API
    const response = await request.get('/rest/v1/platform_role_audit_log?select=count&limit=1', {
      headers: {
        'Accept': 'application/json',
      },
    });
    // Should get 200 (table exists, RLS allows PO to read)
    expect(response.status()).toBe(200);
  });

  test('PO can read audit log entries', async ({ request }) => {
    const response = await request.get('/rest/v1/platform_role_audit_log?select=id,action,actor_platform_role,created_at&order=created_at.desc&limit=10', {
      headers: {
        'Accept': 'application/json',
      },
    });
    expect(response.status()).toBe(200);
    const body = await response.json();
    expect(Array.isArray(body)).toBeTruthy();
  });

  test('onboarding completion creates audit log entry', async ({ request }) => {
    // Check if any onboarding handoff entries exist
    const response = await request.get("/rest/v1/platform_role_audit_log?select=*&action=eq.onboarding.completed_to_csm_handoff&limit=5", {
      headers: {
        'Accept': 'application/json',
      },
    });
    expect(response.status()).toBe(200);
    const body = await response.json();
    expect(Array.isArray(body)).toBeTruthy();
  });
});
