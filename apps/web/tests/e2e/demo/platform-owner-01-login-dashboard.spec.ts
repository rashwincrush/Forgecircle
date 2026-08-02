import { test, expect } from '@playwright/test';
import { DemoCapture } from './po-helpers';

/**
 * Platform Owner Demo — Part 1: Login + Dashboard + Platform Dashboard
 *
 * Tests:
 *   - Login flow against production Supabase
 *   - /super-admin-dashboard (role home)
 *   - /dashboard (generic dashboard)
 *   - /platform (Platform Dashboard)
 *   - /platform/health (Platform Health Dashboard)
 *   - /founder-cockpit (Founder QA Cockpit)
 */

const EMAIL = 'platform.owner@forgecircle.in';
const PASSWORD = 'ForgeCircle2026!';
const SHOT_DIR = 'tests/e2e/demo/screenshots/po-part1';

test.describe('Platform Owner — Part 1: Login & Dashboards', () => {
  test('Login and dashboard routes', async ({ page }) => {
    const capture = new DemoCapture(page);

    // ── Login ──
    await capture.login(EMAIL, PASSWORD);

    // ── Route 1: Super Admin Dashboard (role home) ──
    await capture.visit('/super-admin-dashboard', 'Super Admin Dashboard (role home)', SHOT_DIR);

    // ── Route 2: Generic dashboard ──
    await capture.visit('/dashboard', 'Generic Dashboard', SHOT_DIR);

    // ── Route 3: Platform Dashboard ──
    await capture.visit('/platform', 'Platform Dashboard', SHOT_DIR);

    // ── Route 4: Platform Health Dashboard ──
    await capture.visit('/platform/health', 'Platform Health Dashboard', SHOT_DIR);

    // ── Route 5: Founder Cockpit ──
    await capture.visit('/founder-cockpit', 'Founder QA Cockpit', SHOT_DIR);

    // ── Summary ──
    capture.printSummary();

    // Write results to JSON for the final report
    const fs = require('fs');
    fs.writeFileSync(
      'tests/e2e/demo/screenshots/po-part1-results.json',
      JSON.stringify(capture.results, null, 2)
    );
  });
});
