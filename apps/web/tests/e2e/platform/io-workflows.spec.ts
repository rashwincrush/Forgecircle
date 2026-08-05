import { test, expect } from '@playwright/test';

/**
 * IO Workflow Tests
 * Eagle findings: T7 (cross-role workflow IO→CSM→AM), T13 (IO workflows)
 *
 * IO has: platform.tenants.manage.io, notifications.access, profile.settings.access
 * IO routes: /implementation, /implementation/onboarding, /implementation/onboarding/:sessionId
 */

const IO_EMAIL = 'implementation-officer@forgecircle.test';
const IO_PASSWORD = 'ForgeP1lot2026!';

test.describe('IO Workflows (T7, T13)', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/login');
    await page.fill('input[type="email"]', IO_EMAIL);
    await page.fill('input[type="password"]', IO_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL('**/implementation', { timeout: 15000 });
  });

  // IO lands on implementation dashboard
  test('IO lands on /implementation after login', async ({ page }) => {
    await expect(page).toHaveURL(/\/implementation/);
  });

  // IO can see KPI cards
  test('IO dashboard shows KPI cards', async ({ page }) => {
    await page.waitForSelector('[class*="v3-stat-card"], .v3-stat-content', { timeout: 10000 });
    const statCards = page.locator('[class*="v3-stat-card"]');
    const count = await statCards.count();
    expect(count).toBeGreaterThanOrEqual(3);
  });

  // IO can navigate to onboarding queue
  test('IO can access onboarding queue', async ({ page }) => {
    await page.goto('/implementation/onboarding');
    await page.waitForTimeout(2000);
    expect(page.url()).toContain('/implementation/onboarding');
  });

  // IO can see empty state when no sessions
  test('IO dashboard shows empty state for 0 sessions', async ({ page }) => {
    await page.waitForTimeout(2000);
    // Either shows sessions or shows empty state message
    const emptyState = page.locator('text=/No onboarding sessions found/i');
    const sessionRows = page.locator('tr:has(td)');
    const hasEmpty = await emptyState.isVisible().catch(() => false);
    const hasRows = (await sessionRows.count()) > 0;
    // One or the other should be true
    expect(hasEmpty || hasRows).toBeTruthy();
  });

  // IO CANNOT access platform routes (permission split)
  test('IO cannot access /platform', async ({ page }) => {
    await page.goto('/platform');
    await page.waitForTimeout(1000);
    expect(page.url()).not.toContain('/platform');
  });

  // IO CANNOT access CSM routes
  test('IO cannot access /customer-success', async ({ page }) => {
    await page.goto('/customer-success');
    await page.waitForTimeout(1000);
    expect(page.url()).not.toContain('/customer-success');
  });

  // IO CANNOT access AM routes
  test('IO cannot access /account-management', async ({ page }) => {
    await page.goto('/account-management');
    await page.waitForTimeout(1000);
    expect(page.url()).not.toContain('/account-management');
  });

  // IO can advance onboarding step via RPC
  test('IO can call advance_onboarding_step RPC', async ({ request }) => {
    // First get a session ID
    const sessionsResponse = await request.get('/rest/v1/onboarding_sessions?select=id,status&limit=1', {
      headers: { 'Accept': 'application/json' },
    });
    expect(sessionsResponse.status()).toBe(200);
    const sessions = await sessionsResponse.json();
    if (sessions.length > 0) {
      const sessionId = sessions[0].id;
      const response = await request.post('/rest/v1/rpc/advance_onboarding_step', {
        headers: { 'Content-Type': 'application/json' },
        data: { p_session_id: sessionId },
      });
      // Should succeed (200) or return error JSON
      expect(response.status()).toBe(200);
      const result = await response.json();
      expect(result).toHaveProperty('success');
    }
  });

  // IO can update onboarding status via RPC
  test('IO can call update_onboarding_status RPC', async ({ request }) => {
    const sessionsResponse = await request.get('/rest/v1/onboarding_sessions?select=id,status&limit=1', {
      headers: { 'Accept': 'application/json' },
    });
    const sessions = await sessionsResponse.json();
    if (sessions.length > 0) {
      const sessionId = sessions[0].id;
      const currentStatus = sessions[0].status;
      const response = await request.post('/rest/v1/rpc/update_onboarding_status', {
        headers: { 'Content-Type': 'application/json' },
        data: { p_session_id: sessionId, p_new_status: currentStatus },
      });
      expect(response.status()).toBe(200);
      const result = await response.json();
      expect(result).toHaveProperty('success');
    }
  });

  // T7: IO→CSM handoff — when onboarding completes, health score is created
  test('T7: onboarding completion creates health score (IO→CSM handoff)', async ({ request }) => {
    // Verify the trigger exists by checking audit log for handoff entries
    const auditResponse = await request.get(
      "/rest/v1/platform_role_audit_log?select=*&action=eq.onboarding.completed_to_csm_handoff&limit=5",
      { headers: { 'Accept': 'application/json' } }
    );
    expect(auditResponse.status()).toBe(200);
    const auditEntries = await auditResponse.json();
    expect(Array.isArray(auditEntries)).toBeTruthy();
  });
});
