import { test } from '@playwright/test';
import { DemoCapture } from './po-helpers';

/**
 * Platform Owner Demo — Part 3: Platform Operations
 *
 * Tests:
 *   - /platform/packages (Platform Packages)
 *   - /platform/users (Platform Users)
 *   - /platform/feature-coverage (Feature Coverage Console)
 *   - /platform/access-control (Super Admin Panel / Access Control)
 *   - /admin/super-admin (legacy redirect → /platform/access-control)
 *   - /admin/package-builder (legacy redirect → /platform/packages)
 *   - /admin/packages (legacy redirect → /platform/packages)
 *   - /admin/platform-users (legacy redirect → /platform/users)
 *   - /admin/feature-coverage (legacy redirect → /platform/feature-coverage)
 *   - /admin/invites (Invite Users)
 */

const EMAIL = 'platform.owner@forgecircle.in';
const PASSWORD = 'ForgeCircle2026!';
const SHOT_DIR = 'tests/e2e/demo/screenshots/po-part3';

test.describe('Platform Owner — Part 3: Platform Operations', () => {
  test('Platform operations routes', async ({ page }) => {
    const capture = new DemoCapture(page);
    await capture.login(EMAIL, PASSWORD);

    // ── Platform Packages ──
    await capture.visit('/platform/packages', 'Platform Packages', SHOT_DIR);

    // ── Platform Users ──
    await capture.visit('/platform/users', 'Platform Users', SHOT_DIR);

    // ── Feature Coverage Console ──
    await capture.visit('/platform/feature-coverage', 'Feature Coverage Console', SHOT_DIR);

    // ── Access Control / Super Admin Panel ──
    await capture.visit('/platform/access-control', 'Access Control (Super Admin Panel)', SHOT_DIR);

    // ── Legacy redirects ──
    await capture.visit('/admin/super-admin', 'Legacy /admin/super-admin (redirect)', SHOT_DIR);
    await capture.visit('/admin/package-builder', 'Legacy /admin/package-builder (redirect)', SHOT_DIR);
    await capture.visit('/admin/packages', 'Legacy /admin/packages (redirect)', SHOT_DIR);
    await capture.visit('/admin/platform-users', 'Legacy /admin/platform-users (redirect)', SHOT_DIR);
    await capture.visit('/admin/feature-coverage', 'Legacy /admin/feature-coverage (redirect)', SHOT_DIR);

    // ── Invite Users ──
    await capture.visit('/admin/invites', 'Invite Users Page', SHOT_DIR);

    capture.printSummary();

    const fs = require('fs');
    fs.writeFileSync(
      'tests/e2e/demo/screenshots/po-part3-results.json',
      JSON.stringify(capture.results, null, 2)
    );
  });
});
