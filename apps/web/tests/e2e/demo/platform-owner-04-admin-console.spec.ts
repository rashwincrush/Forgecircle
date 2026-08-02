import { test } from '@playwright/test';
import { DemoCapture } from './po-helpers';

/**
 * Platform Owner Demo — Part 4: Admin Console (all /admin/* routes)
 *
 * Tests every admin console route that platform_owner has access to:
 *   - /admin/worklist
 *   - /admin/analytics
 *   - /admin/users
 *   - /admin/activity-logs
 *   - /admin/settings
 *   - /admin/csv
 *   - /admin/data-tools
 *   - /admin/mentor-approvals
 *   - /admin/verify
 *   - /admin/groups
 *   - /admin/email-templates
 *   - /admin/email-templates/new
 *   - /admin/payments
 *   - /admin/campaigns
 *   - /admin/alumni-giving
 *   - /admin/alumni-giving/verification
 *   - /admin/notifications
 *   - /admin/insights
 *   - /admin/news
 *   - /admin/breach
 *   - /admin/reports
 *   - /admin/messaging (redirect → /admin/reports)
 *   - /admin/feedback (redirect → /admin/reports)
 */

const EMAIL = 'platform.owner@forgecircle.in';
const PASSWORD = 'ForgeCircle2026!';
const SHOT_DIR = 'tests/e2e/demo/screenshots/po-part4';

test.describe('Platform Owner — Part 4: Admin Console', () => {
  test('All admin console routes', async ({ page }) => {
    const capture = new DemoCapture(page);
    await capture.login(EMAIL, PASSWORD);

    // ── Admin Worklist ──
    await capture.visit('/admin/worklist', 'Admin Worklist', SHOT_DIR);

    // ── Analytics ──
    await capture.visit('/admin/analytics', 'Analytics', SHOT_DIR);

    // ── Admin Users (tenant member management) ──
    await capture.visit('/admin/users', 'Admin Users', SHOT_DIR);

    // ── Activity Logs ──
    await capture.visit('/admin/activity-logs', 'Activity Logs', SHOT_DIR);

    // ── Admin Settings ──
    await capture.visit('/admin/settings', 'Admin Settings', SHOT_DIR);

    // ── CSV Import/Export ──
    await capture.visit('/admin/csv', 'CSV Import/Export', SHOT_DIR);

    // ── Data Tools ──
    await capture.visit('/admin/data-tools', 'Data Tools', SHOT_DIR);

    // ── Mentor Approvals ──
    await capture.visit('/admin/mentor-approvals', 'Mentor Approvals', SHOT_DIR);

    // ── Data Verification Dashboard ──
    await capture.visit('/admin/verify', 'Data Verification Dashboard', SHOT_DIR);

    // ── Admin Groups ──
    await capture.visit('/admin/groups', 'Admin Groups', SHOT_DIR);

    // ── Email Template Manager ──
    await capture.visit('/admin/email-templates', 'Email Template Manager', SHOT_DIR);

    // ── Email Template Editor (new) ──
    await capture.visit('/admin/email-templates/new', 'Email Template Editor (new)', SHOT_DIR);

    // ── Payment Verification Queue ──
    await capture.visit('/admin/payments', 'Payment Verification Queue', SHOT_DIR);

    // ── Campaign Review Queue ──
    await capture.visit('/admin/campaigns', 'Campaign Review Queue', SHOT_DIR);

    // ── Admin Alumni Giving ──
    await capture.visit('/admin/alumni-giving', 'Admin Alumni Giving', SHOT_DIR);

    // ── Alumni Giving Verification ──
    await capture.visit('/admin/alumni-giving/verification', 'Alumni Giving Verification', SHOT_DIR);

    // ── Notification Analytics ──
    await capture.visit('/admin/notifications', 'Notification Analytics', SHOT_DIR);

    // ── Institutional Insights ──
    await capture.visit('/admin/insights', 'Institutional Insights', SHOT_DIR);

    // ── Admin News ──
    await capture.visit('/admin/news', 'Admin News', SHOT_DIR);

    // ── Breach Workflow ──
    await capture.visit('/admin/breach', 'Breach Workflow', SHOT_DIR);

    // ── Support Reports Dashboard ──
    await capture.visit('/admin/reports', 'Support Reports Dashboard', SHOT_DIR);

    // ── Messaging redirect ──
    await capture.visit('/admin/messaging', 'Messaging (redirect to reports)', SHOT_DIR);

    // ── Feedback redirect ──
    await capture.visit('/admin/feedback', 'Feedback (redirect to reports)', SHOT_DIR);

    capture.printSummary();

    const fs = require('fs');
    fs.writeFileSync(
      'tests/e2e/demo/screenshots/po-part4-results.json',
      JSON.stringify(capture.results, null, 2)
    );
  });
});
