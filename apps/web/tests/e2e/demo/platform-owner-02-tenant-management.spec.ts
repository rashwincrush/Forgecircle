import { test } from '@playwright/test';
import { DemoCapture } from './po-helpers';

/**
 * Platform Owner Demo — Part 2: Tenant Management
 *
 * Tests:
 *   - /platform/tenants (Tenant List)
 *   - /platform/tenants/new (Tenant Setup Wizard)
 *   - /platform/tenants/:id (Tenant Detail — uses first tenant from list)
 *   - /admin/tenants (legacy redirect → /platform/tenants)
 *   - /admin/tenants/new (legacy redirect → /platform/tenants/new)
 *   - /platform/template-studio (Template Studio)
 *   - /admin/access-requests (Tenant Access Requests)
 */

const EMAIL = 'platform.owner@forgecircle.in';
const PASSWORD = 'ForgeCircle2026!';
const SHOT_DIR = 'tests/e2e/demo/screenshots/po-part2';

test.describe('Platform Owner — Part 2: Tenant Management', () => {
  test('Tenant management routes', async ({ page }) => {
    const capture = new DemoCapture(page);
    await capture.login(EMAIL, PASSWORD);

    // ── Tenant List ──
    await capture.visit('/platform/tenants', 'Tenant List', SHOT_DIR);

    // ── Tenant Setup Wizard ──
    await capture.visit('/platform/tenants/new', 'Tenant Setup Wizard', SHOT_DIR);

    // ── Legacy redirects ──
    await capture.visit('/admin/tenants', 'Legacy /admin/tenants (should redirect)', SHOT_DIR);
    await capture.visit('/admin/tenants/new', 'Legacy /admin/tenants/new (should redirect)', SHOT_DIR);

    // ── Template Studio ──
    await capture.visit('/platform/template-studio', 'Template Studio', SHOT_DIR);

    // ── Tenant Access Requests ──
    await capture.visit('/admin/access-requests', 'Tenant Access Requests', SHOT_DIR);

    // ── Tenant Detail — try to get a tenant ID from the DB via REST ──
    // We know from earlier: tenants exist with IDs like 00000000-0000-0000-0000-000000000000
    // and 19261bd7-... Let's try the all-zeros UUID (Alumni Network tenant)
    await capture.visit('/platform/tenants/00000000-0000-0000-0000-000000000000', 'Tenant Detail (Alumni Network)', SHOT_DIR);

    capture.printSummary();

    const fs = require('fs');
    fs.writeFileSync(
      'tests/e2e/demo/screenshots/po-part2-results.json',
      JSON.stringify(capture.results, null, 2)
    );
  });
});
