import { test } from '@playwright/test';
import { DemoCapture } from './po-helpers';

/**
 * Platform Owner Demo — Part 5: Support Console, View-As, and Misc Routes
 *
 * Tests:
 *   - /admin/support (Admin Support Queue)
 *   - /admin/support/view-as (Support View-As / Impersonation landing)
 *   - /notifications (Notifications page)
 *   - /news (News page)
 *   - /pricing (Pricing page)
 *   - /plan-upgrade (Plan Upgrade page)
 *   - /support/new (Create Support Ticket)
 *   - /profile (Profile — may be access-denied due to known gap)
 *   - /privacy-center (Privacy Center — may be access-denied due to known gap)
 *   - /messages (Messages — may be access-denied)
 *   - /directory (Directory — may be access-denied)
 *   - /jobs (Jobs — may be access-denied)
 *   - /events (Events — may be access-denied)
 *   - /groups (Groups — may be access-denied)
 *   - /mentorship (Mentorship — may be access-denied)
 *   - /alumni-giving (Alumni Giving — may be access-denied)
 *
 * These last routes are expected to fail for platform_owner (no tenant membership)
 * but we test them to verify the access-denied flow works correctly.
 */

const EMAIL = 'platform.owner@forgecircle.in';
const PASSWORD = 'ForgeCircle2026!';
const SHOT_DIR = 'tests/e2e/demo/screenshots/po-part5';

test.describe('Platform Owner — Part 5: Support, View-As & Misc', () => {
  test('Support, view-as, and tenant-only routes', async ({ page }) => {
    const capture = new DemoCapture(page);
    await capture.login(EMAIL, PASSWORD);

    // ── Support Queue ──
    await capture.visit('/admin/support', 'Admin Support Queue', SHOT_DIR);

    // ── View-As / Impersonation ──
    await capture.visit('/admin/support/view-as', 'Support View-As (Impersonation)', SHOT_DIR);

    // ── Notifications ──
    await capture.visit('/notifications', 'Notifications', SHOT_DIR);

    // ── News ──
    await capture.visit('/news', 'News Page', SHOT_DIR);

    // ── Pricing ──
    await capture.visit('/pricing', 'Pricing Page', SHOT_DIR);

    // ── Plan Upgrade ──
    await capture.visit('/plan-upgrade', 'Plan Upgrade Page', SHOT_DIR);

    // ── Create Support Ticket ──
    await capture.visit('/support/new', 'Create Support Ticket', SHOT_DIR);

    // ── Profile (known gap: platform_owner lacks profile.settings.access) ──
    await capture.visit('/profile', 'Profile (expected: access-denied)', SHOT_DIR);

    // ── Privacy Center (known gap) ──
    await capture.visit('/privacy-center', 'Privacy Center (expected: access-denied)', SHOT_DIR);

    // ── Messages (no tenant membership) ──
    await capture.visit('/messages', 'Messages (expected: access-denied)', SHOT_DIR);

    // ── Directory (no tenant membership) ──
    await capture.visit('/directory', 'Directory (expected: access-denied)', SHOT_DIR);

    // ── Jobs (no tenant membership) ──
    await capture.visit('/jobs', 'Jobs (expected: access-denied)', SHOT_DIR);

    // ── Events (no tenant membership) ──
    await capture.visit('/events', 'Events (expected: access-denied)', SHOT_DIR);

    // ── Groups (no tenant membership) ──
    await capture.visit('/groups', 'Groups (expected: access-denied)', SHOT_DIR);

    // ── Mentorship (no tenant membership) ──
    await capture.visit('/mentorship', 'Mentorship (expected: access-denied)', SHOT_DIR);

    // ── Alumni Giving (no tenant membership) ──
    await capture.visit('/alumni-giving', 'Alumni Giving (expected: access-denied)', SHOT_DIR);

    capture.printSummary();

    const fs = require('fs');
    fs.writeFileSync(
      'tests/e2e/demo/screenshots/po-part5-results.json',
      JSON.stringify(capture.results, null, 2)
    );
  });
});
