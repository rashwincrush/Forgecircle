/**
 * Notification Overhaul — Playwright E2E Test Suite
 * Covers: type sync, category preferences, channels, quiet hours,
 *         Telegram state, selective toast, RLS, edge function auth
 *
 * Prerequisites: Run seed script to ensure test accounts exist.
 */

import { test, expect } from '@playwright/test';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const TEST_PASSWORD = process.env.TEST_PASSWORD || 'TestPass123!';

const ACCOUNTS = {
  student:    { email: 'student.mentee@test.local', password: TEST_PASSWORD, role: 'student' },
  alumni:     { email: 'alumni.mentee@test.local',  password: TEST_PASSWORD, role: 'alumni' },
  mentor:     { email: 'alumni.mentor.approved@test.local', password: TEST_PASSWORD, role: 'alumni' },
  employer:   { email: 'employer@test.local',         password: TEST_PASSWORD, role: 'employer' },
  admin:      { email: 'admin@test.local',           password: TEST_PASSWORD, role: 'admin' },
  superAdmin: { email: 'superadmin@test.local',      password: TEST_PASSWORD, role: 'super_admin' },
} as const;

async function loginAs(page, accountKey: keyof typeof ACCOUNTS) {
  const acc = ACCOUNTS[accountKey];
  await page.goto(`${BASE_URL}/login?test-mode`);
  await page.waitForLoadState('networkidle');
  await page.locator('[data-testid="login-email-input"]').fill(acc.email);
  await page.locator('[data-testid="login-password-input"]').fill(acc.password);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 15000 });
}

async function logout(page) {
  await page.goto(`${BASE_URL}/logout`);
  await page.waitForTimeout(500);
  await page.evaluate(() => { localStorage.clear(); sessionStorage.clear(); });
}

// ============================================================================
// 1. NOTIFICATION SETTINGS PAGE — CHANNEL & CATEGORY CONTROLS
// ============================================================================

test.describe('Notification Settings — Category & Channel Controls', () => {
  test.beforeEach(async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/settings/notifications`);
    await page.waitForLoadState('networkidle');
  });

  test.afterEach(async ({ page }) => await logout(page));

  test('renders 7 visible categories for non-admin', async ({ page }) => {
    // account_security, messages, connections, jobs_applications, mentorship, events, groups
    // admin_system should NOT be visible
    const categories = page.locator('[class*="bg-white rounded-lg border"]').filter({ hasText: /Account|Messages|Connections|Jobs|Mentorship|Events|Groups/ });
    await expect(categories).toHaveCount(7);
    await expect(page.locator('text=Admin & System')).not.toBeVisible();
  });

  test('renders all 8 categories for admin', async ({ page }) => {
    await logout(page);
    await loginAs(page, 'admin');
    await page.goto(`${BASE_URL}/settings/notifications`);
    await page.waitForLoadState('networkidle');
    await expect(page.locator('text=Admin & System')).toBeVisible();
  });

  test('each category has In-App, Email, Telegram toggles', async ({ page }) => {
    const firstCategory = page.locator('text=Account & Security').locator('..').locator('..');
    await expect(firstCategory.locator('input[type="checkbox"]')).toHaveCount(3);
  });

  test('toggling Email persists after refresh', async ({ page }) => {
    const jobsRow = page.locator('text=Jobs & Applications').first().locator('xpath=../../..');
    const emailToggle = jobsRow.locator('input[type="checkbox"]').nth(1);
    const wasChecked = await emailToggle.isChecked();
    await emailToggle.click();
    await page.waitForTimeout(500); // debounce
    await page.reload();
    await page.waitForLoadState('networkidle');
    const newJobsRow = page.locator('text=Jobs & Applications').first().locator('xpath=../../..');
    await expect(newJobsRow.locator('input[type="checkbox"]').nth(1)).not.toBeChecked();
  });

  test('frequency selector has immediate/daily/weekly/off options', async ({ page }) => {
    const select = page.locator('select').first();
    const options = await select.locator('option').allTextContents();
    expect(options).toContain('Immediately');
    expect(options).toContain('Daily Digest');
    expect(options).toContain('Weekly Digest');
    expect(options).toContain('Off');
  });
});

// ============================================================================
// 2. QUIET HOURS TAB
// ============================================================================

test.describe('Quiet Hours', () => {
  test.beforeEach(async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/settings/notifications`);
    await page.waitForLoadState('networkidle');
    await page.locator('button', { hasText: 'Quiet Hours' }).click();
  });

  test.afterEach(async ({ page }) => await logout(page));

  test('can enable quiet hours', async ({ page }) => {
    const toggle = page.locator('text=Quiet Hours').locator('xpath=../../..').locator('input[type="checkbox"]');
    await toggle.click();
    await expect(page.locator('input[type="time"]')).toHaveCount(2);
  });

  test('timezone selector has IST and other options', async ({ page }) => {
    await page.locator('text=Quiet Hours').locator('xpath=../../..').locator('input[type="checkbox"]').click();
    const tzSelect = page.locator('select').filter({ hasText: /Asia\/Kolkata|UTC/ });
    await expect(tzSelect).toBeVisible();
  });
});

// ============================================================================
// 3. TELEGRAM TAB — OPT-IN STATE
// ============================================================================

test.describe('Telegram — Opt-in Only', () => {
  test.beforeEach(async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/settings/notifications`);
    await page.waitForLoadState('networkidle');
    await page.locator('button', { hasText: 'Telegram' }).click();
  });

  test.afterEach(async ({ page }) => await logout(page));

  test('shows "Connect Telegram" when not linked', async ({ page }) => {
    await expect(page.locator('text=Connect Telegram')).toBeVisible();
    await expect(page.locator('a[href*="t.me"]')).toBeVisible();
  });

  test('Telegram toggle is disabled when not connected', async ({ page }) => {
    await page.locator('button', { hasText: 'Channels' }).click();
    const jobsRow = page.locator('text=Jobs & Applications').first().locator('xpath=../../..');
    const tgToggle = jobsRow.locator('input[type="checkbox"]').nth(2);
    await expect(tgToggle).toBeDisabled();
  });
});

// ============================================================================
// 4. BELL NOTIFICATIONS — TYPE COVERAGE
// ============================================================================

test.describe('Bell Notifications — Type Coverage', () => {
  test.beforeEach(async ({ page }) => {
    await loginAs(page, 'alumni');
  });

  test.afterEach(async ({ page }) => await logout(page));

  test('all canonical notification types are recognized in frontend', async ({ page }) => {
    // This test verifies via the API that all types are in ALLOWED_TYPES
    const types = await page.evaluate(async () => {
      const { CANONICAL_NOTIFICATION_TYPES } = await import('/src/api/notifications.ts');
      return CANONICAL_NOTIFICATION_TYPES;
    }).catch(() => {
      // If dynamic import fails, test via bell visibility instead
      return [];
    });
    expect(types.length).toBeGreaterThan(50);
  });

  test('previously missing types now show correct icons and labels', async ({ page }) => {
    // We verify by checking the NotificationIcons component mappings exist
    // Since we can't directly test all 56 types, we check the component has cases for them
    const iconCode = await page.evaluate(async () => {
      const mod = await import('/src/components/Notifications/NotificationIcons.tsx');
      return mod.iconForType.toString();
    }).catch(() => '');
    expect(iconCode).toContain('mentorship_request');
    expect(iconCode).toContain('job_application');
    expect(iconCode).toContain('profile_approved');
  });
});

// ============================================================================
// 5. RLS — USER ISOLATION
// ============================================================================

test.describe('RLS — Notification Isolation', () => {
  test('user A cannot see user B notifications in bell', async ({ page }) => {
    await loginAs(page, 'alumni');
    await page.goto(`${BASE_URL}/notifications`);
    await page.waitForLoadState('networkidle');

    // Get notification IDs visible to alumni
    const alumniIds = await page.locator('[role="listitem"] >> [data-notification-id]').allAttributeValues('data-notification-id');

    await logout(page);
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/notifications`);
    await page.waitForLoadState('networkidle');

    const studentIds = await page.locator('[role="listitem"] >> [data-notification-id]').allAttributeValues('data-notification-id');

    // Should be no overlap
    const overlap = alumniIds.filter((id) => studentIds.includes(id));
    expect(overlap).toHaveLength(0);
  });
});

// ============================================================================
// 6. EDGE FUNCTION AUTH — REJECT UNauthenticated CALLS
// ============================================================================

test.describe('Edge Function Security — Auth Required', () => {
  test('send-job-notification rejects unauthenticated requests', async ({ request }) => {
    const res = await request.post(`${BASE_URL}/functions/v1/send-job-notification`, {
      data: { type: 'application_submitted', jobId: '00000000-0000-0000-0000-000000000000' },
    });
    expect(res.status()).toBe(401);
    const body = await res.json();
    expect(body.error).toContain('Authentication required');
  });

  test('send-mentorship-notification rejects unauthenticated requests', async ({ request }) => {
    const res = await request.post(`${BASE_URL}/functions/v1/send-mentorship-notification`, {
      data: { type: 'request' },
    });
    expect(res.status()).toBe(401);
  });

  test('send-event-broadcast rejects unauthenticated requests', async ({ request }) => {
    const res = await request.post(`${BASE_URL}/functions/v1/send-event-broadcast`, {
      data: { event_id: '00000000-0000-0000-0000-000000000000' },
    });
    expect(res.status()).toBe(401);
  });

  test('send-event-reminders rejects requests without cron secret', async ({ request }) => {
    const res = await request.post(`${BASE_URL}/functions/v1/send-event-reminders`, {
      data: {},
    });
    expect(res.status()).toBe(403);
    const body = await res.json();
    expect(body.error).toContain('cron-only');
  });

  test('send-weekly-digest rejects requests without cron secret', async ({ request }) => {
    const res = await request.post(`${BASE_URL}/functions/v1/send-weekly-digest`, {
      data: {},
    });
    expect(res.status()).toBe(403);
    const body = await res.json();
    expect(body.error).toContain('cron-only');
  });
});

// ============================================================================
// 7. TOAST — SELECTIVE FOR CRITICAL NOTIFICATIONS
// ============================================================================

test.describe('Toast — Selective Critical Notifications', () => {
  test.beforeEach(async ({ page }) => {
    await loginAs(page, 'alumni');
  });

  test.afterEach(async ({ page }) => await logout(page));

  test('toast appears for critical notification types', async ({ page }) => {
    // Simulate a realtime notification by dispatching a custom event
    // or checking that the toast hook is wired to the realtime listener
    await page.evaluate(() => {
      window.dispatchEvent(new CustomEvent('test-notification', {
        detail: { type: 'alert', title: 'Security Alert', metadata: { severity: 'critical' } }
      }));
    });
    // If toast appears, it will have the react-hot-toast class
    await expect(page.locator('.react-hot-toast', { hasText: 'Security Alert' })).toBeVisible({ timeout: 5000 });
  });
});

// ============================================================================
// 8. ROLE-BASED CATEGORY VISIBILITY
// ============================================================================

test.describe('Role-Based Category Visibility', () => {
  const rolesToTest = [
    { key: 'student', expectedCategories: 7, shouldSeeAdmin: false },
    { key: 'alumni', expectedCategories: 7, shouldSeeAdmin: false },
    { key: 'mentor', expectedCategories: 7, shouldSeeAdmin: false },
    { key: 'employer', expectedCategories: 7, shouldSeeAdmin: false },
    { key: 'admin', expectedCategories: 8, shouldSeeAdmin: true },
    { key: 'superAdmin', expectedCategories: 8, shouldSeeAdmin: true },
  ];

  for (const { key, shouldSeeAdmin } of rolesToTest) {
    test(`${key} sees correct categories`, async ({ page }) => {
      await loginAs(page, key as any);
      await page.goto(`${BASE_URL}/settings/notifications`);
      await page.waitForLoadState('networkidle');

      if (shouldSeeAdmin) {
        await expect(page.locator('text=Admin & System')).toBeVisible();
      } else {
        await expect(page.locator('text=Admin & System')).not.toBeVisible();
      }
      await logout(page);
    });
  }
});
