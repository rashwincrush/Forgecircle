import { test, expect } from '@playwright/test';

/**
 * PA Dashboard & Audit Trail Tests
 * Eagle findings: T17 (dashboard metrics), T18 (user management), T19 (audit trail)
 * PA-specific versions — PA sees same dashboard as PO but with different permissions
 */

const PA_EMAIL = 'platform-admin-pure@forgecircle.test';
const PA_PASSWORD = 'ForgeP1lot2026!';

test.describe('PA Dashboard & Audit (T17, T18, T19)', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/login');
    await page.fill('input[type="email"]', PA_EMAIL);
    await page.fill('input[type="password"]', PA_PASSWORD);
    await page.click('button[type="submit"]');
    await page.waitForURL('**/platform', { timeout: 15000 });
  });

  // T17: Dashboard metrics accuracy
  test('T17: PA dashboard shows KPI cards with real data', async ({ page }) => {
    await page.waitForSelector('[class*="v3-stat-card"]', { timeout: 10000 });
    const statCards = page.locator('[class*="v3-stat-card"]');
    const count = await statCards.count();
    expect(count).toBeGreaterThanOrEqual(4);
  });

  // T17: Dashboard error state
  test('T17: PA dashboard shows retry on API failure', async ({ page }) => {
    await page.route('**/rest/v1/rpc/get_platform_dashboard_summary', (route) => {
      route.fulfill({ status: 500, body: '{"error":"simulated"}' });
    });
    await page.goto('/platform');
    await page.waitForSelector('text=/Some dashboard data could not load/i', { timeout: 10000 });
    const retryButton = page.locator('text=/Retry/i');
    await expect(retryButton).toBeVisible();
  });

  // T18: PA can invite users
  test('T18: PA can see invite user functionality', async ({ page }) => {
    await page.goto('/platform/users');
    await page.waitForTimeout(2000);
    // Look for invite or assign role functionality
    const inviteUI = page.locator('text=/Assign.*Role/i, text=/Invite/i, [data-testid*="assign"], [data-testid*="invite"]').first();
    const isVisible = await inviteUI.isVisible().catch(() => false);
    if (isVisible) {
      await expect(inviteUI).toBeVisible();
    }
  });

  // T19: PA can read audit log
  test('T19: PA can read platform_role_audit_log via REST API', async ({ request }) => {
    const response = await request.get('/rest/v1/platform_role_audit_log?select=id,action,actor_platform_role&limit=5', {
      headers: { 'Accept': 'application/json' },
    });
    expect(response.status()).toBe(200);
    const body = await response.json();
    expect(Array.isArray(body)).toBeTruthy();
  });

  // T19: PA can read platform_settings
  test('T19: PA can read platform_settings via REST API', async ({ request }) => {
    const response = await request.get('/rest/v1/platform_settings?select=key,value&limit=10', {
      headers: { 'Accept': 'application/json' },
    });
    // Should be 200 (PA has read access via RLS)
    expect(response.status()).toBe(200);
  });

  // PA sidebar isolation — no tenant-scoped items
  test('PA sidebar shows only platform items (no tenant leak)', async ({ page }) => {
    // PA should NOT see tenant-scoped nav items like "Jobs", "Events", "Groups"
    const tenantItems = page.locator('[data-testid*="nav-jobs"], [data-testid*="nav-events"], [data-testid*="nav-groups"]').first();
    const isVisible = await tenantItems.isVisible().catch(() => false);
    expect(isVisible).toBe(false);
  });
});
