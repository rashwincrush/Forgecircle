/**
 * ForgeCircle — Live Demo: Tenant Admin role  (SLOW + narrated edition)
 * ---------------------------------------------------------------------------
 * Pilot for the per-role live browser demo harness.
 *
 * This edition is built to be WATCHED live in front of an audience:
 *  - character-by-character typing
 *  - ~4s hold on every screen so people can read it
 *  - an on-screen banner overlay describing each step as it happens
 *  - slowMo on every action
 *
 * Run it LIVE:
 *   cd apps/web
 *   npx playwright test --config=playwright.demo.config.ts \
 *     tests/e2e/demo/tenant-admin-live-demo.spec.ts
 *
 * Evidence → test-results/demo/tenant-admin/ (screenshots + manifest.txt)
 * + Playwright video (.webm) once the run closes cleanly.
 *
 * IMPORTANT for a live audience: do NOT close the browser window yourself.
 * Let the run finish and close the window on its own — otherwise the video
 * file is not finalized.
 */
import { test, expect, type Page } from '@playwright/test';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';
const ADMIN_EMAIL =
  process.env.V2_TENANT_A_ADMIN_EMAIL ||
  process.env.V2_TENANT_A_OWNER_EMAIL ||
  'acme.admin@forgecircle.test';

const SHOT_DIR = path.resolve(__dirname, '../../../test-results/demo/tenant-admin');
const MANIFEST_PATH = path.join(SHOT_DIR, 'manifest.txt');

// ── Watchable pacing (tuned for a live audience) ──────────────────────────
const HOLD_MS = 4000;          // hold on each screen so people can read
const BETWEEN_MODULES_MS = 2500;
const TYPE_DELAY_MS = 55;      // per-character typing delay
const BANNER_INTRO_MS = 1800;  // show the step banner before acting

const manifestLines: string[] = [];
let stepNum = 0;

function ensureShotDir() {
  if (!fs.existsSync(SHOT_DIR)) fs.mkdirSync(SHOT_DIR, { recursive: true });
}

/**
 * Inject a fixed, high-z-index banner at the top of the page describing the
 * current step. Removes any previous banner first. This is purely visual —
 * it helps a live audience follow along.
 */
async function showBanner(page: Page, title: string, subtitle = '') {
  await page.addStyleTag({
    content: `
      #fc-demo-banner {
        position: fixed; top: 0; left: 0; right: 0; z-index: 2147483647;
        background: #111b2e; color: #fff; font-family: -apple-system, system-ui, sans-serif;
        padding: 10px 18px; display: flex; flex-direction: column; gap: 2px;
        box-shadow: 0 4px 14px rgba(0,0,0,.35); font-size: 15px; line-height: 1.25;
        border-bottom: 2px solid #2dd4bf;
      }
      #fc-demo-banner .fc-title { font-weight: 700; font-size: 16px; }
      #fc-demo-banner .fc-sub { color: #9fb3c8; font-size: 13px; }
    `,
  });
  await page.evaluate(
    ({ title, subtitle }) => {
      const old = document.getElementById('fc-demo-banner');
      if (old) old.remove();
      const el = document.createElement('div');
      el.id = 'fc-demo-banner';
      el.innerHTML = `<div class="fc-title">${title}</div>${subtitle ? `<div class="fc-sub">${subtitle}</div>` : ''}`;
      document.body.appendChild(el);
    },
    { title, subtitle },
  );
}

/** Hold the screen so the audience can read it. */
async function hold(page: Page, ms = HOLD_MS) {
  await page.waitForTimeout(ms);
}

/** Type into a locator one character at a time (human pace). */
async function typeSlow(page: Page, locator: ReturnType<Page['locator']>, text: string) {
  await locator.click();
  await locator.fill('');
  for (const ch of text) {
    await locator.pressSequentially(ch, { delay: TYPE_DELAY_MS });
  }
}

/** Capture a numbered screenshot + manifest line. */
async function step(page: Page, name: string, status: 'pass' | 'skip' | 'fail' = 'pass') {
  stepNum += 1;
  const file = `${String(stepNum).padStart(2, '0')}_${name}.png`;
  try {
    await page.screenshot({ path: path.join(SHOT_DIR, file), fullPage: true });
  } catch {
    /* screenshot failure shouldn't kill the demo */
  }
  manifestLines.push(`${String(stepNum).padStart(2, '0')}\t${status.toUpperCase()}\t${name}\t${file}`);
  console.log(`[demo] step ${stepNum} ${status.toUpperCase()} — ${name}`);
}

test.describe('Live demo — Tenant Admin (slow + narrated)', () => {
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD in .env.e2e.local');

  test('Tenant Admin full module walkthrough', async ({ page, browserName }) => {
    ensureShotDir();
    manifestLines.length = 0;
    stepNum = 0;
    manifestLines.push(`# ForgeCircle live demo — Tenant Admin (slow edition)`);
    manifestLines.push(`# base_url=${BASE_URL}`);
    manifestLines.push(`# browser=${browserName}`);
    manifestLines.push(`# started=${new Date().toISOString()}`);
    manifestLines.push(`# ---------------------------------------------------`);

    // ─────────────────────────────────────────────────────────────────
    // 1. Login — typed character by character
    // ─────────────────────────────────────────────────────────────────
    await test.step('Login as Tenant Admin', async () => {
      await page.goto(`${BASE_URL}/login?test-mode=1`);
      await page.waitForLoadState('networkidle');
      await showBanner(page, 'Step 1 — Login', 'Signing in as the Tenant Admin (institution admin).');
      await hold(page, BANNER_INTRO_MS);

      const emailInput = page.locator('input[type="email"]').first();
      const passInput = page.locator('input[type="password"]').first();
      const submitBtn = page.locator('button[type="submit"]').first();

      await showBanner(page, 'Step 1 — Login', `Typing email: ${ADMIN_EMAIL}`);
      await hold(page, 800);
      await typeSlow(page, emailInput, ADMIN_EMAIL);

      await showBanner(page, 'Step 1 — Login', 'Typing password (hidden).');
      await hold(page, 600);
      await typeSlow(page, passInput, PASSWORD);

      await showBanner(page, 'Step 1 — Login', 'Clicking Sign In → expect to land on the Admin Dashboard.');
      await hold(page, 900);
      await submitBtn.click();

      await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 20000 });
      await page.waitForLoadState('networkidle');
      await showBanner(page, 'Step 1 — Login', 'Logged in. Landed on the role home.');
      await hold(page);
      await step(page, 'login-landed');
    });

    // ─────────────────────────────────────────────────────────────────
    // 2. Admin Dashboard (role home)
    // ─────────────────────────────────────────────────────────────────
    await test.step('Admin Dashboard', async () => {
      await page.goto(`${BASE_URL}/admin-dashboard`);
      await page.waitForLoadState('networkidle');
      await showBanner(page, 'Step 2 — Admin Dashboard', 'The institution admin home: at-a-glance metrics & worklist entry.');
      await hold(page);
      await expect(page).toHaveURL(/admin-dashboard/);
      await step(page, 'admin-dashboard');
    });

    // ─────────────────────────────────────────────────────────────────
    // 3..n. Walk each admin module — slow, with a banner per module
    // ─────────────────────────────────────────────────────────────────
    const modules: Array<{ name: string; path: string; title: string; sub: string }> = [
      { name: 'worklist',      path: '/admin/worklist',        title: 'Step 3 — Worklist',        sub: 'Pending approvals & moderation queue the admin needs to act on.' },
      { name: 'users',         path: '/admin/users',           title: 'Step 4 — Users',          sub: 'Tenant member management: students, alumni, employers, staff.' },
      { name: 'groups',        path: '/admin/groups',          title: 'Step 5 — Groups',         sub: 'Alumni/community groups the admin oversees.' },
      { name: 'news',          path: '/admin/news',            title: 'Step 6 — News',           sub: 'Institution news & announcements publishing.' },
      { name: 'alumni-giving', path: '/admin/alumni-giving',   title: 'Step 7 — Alumni Giving',  sub: 'Donations & contribution campaigns management.' },
      { name: 'activity-logs', path: '/admin/activity-logs',   title: 'Step 8 — Activity Logs',  sub: 'Audit trail of admin & member actions across the tenant.' },
      { name: 'settings',      path: '/admin/settings',        title: 'Step 9 — Settings',       sub: 'Tenant settings (note: this role may be denied — watch the redirect).' },
    ];

    for (const mod of modules) {
      await test.step(`Module: ${mod.name}`, async () => {
        try {
          await showBanner(page, mod.title, mod.sub);
          await hold(page, BANNER_INTRO_MS);
          await page.goto(`${BASE_URL}${mod.path}`);
          await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
          // Re-show banner after navigation (page reload clears it).
          await showBanner(page, mod.title, `${mod.sub}  •  url=${page.url()}`);
          await hold(page, BETWEEN_MODULES_MS + HOLD_MS);
          manifestLines.push(`\turl=${page.url()}`);
          await step(page, `module-${mod.name}`);
        } catch (err) {
          await step(page, `module-${mod.name}`, 'fail');
          manifestLines.push(`\terror=${(err as Error).message.slice(0, 160)}`);
        }
      });
    }

    // ─────────────────────────────────────────────────────────────────
    // n+1. Sidebar nav
    // ─────────────────────────────────────────────────────────────────
    await test.step('Sidebar nav', async () => {
      try {
        await showBanner(page, 'Step 10 — Sidebar Navigation', 'The role-aware left nav. Notice which modules the Tenant Admin can see.');
        await hold(page, BANNER_INTRO_MS);
        await page.goto(`${BASE_URL}/admin-dashboard`);
        await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
        await showBanner(page, 'Step 10 — Sidebar Navigation', 'Role-aware left nav for the Tenant Admin.');
        await hold(page);
        await step(page, 'sidebar-nav');
      } catch (err) {
        await step(page, 'sidebar-nav', 'fail');
        manifestLines.push(`\terror=${(err as Error).message.slice(0, 160)}`);
      }
    });

    // ─────────────────────────────────────────────────────────────────
    // n+2. Logout — graceful, never throws
    // ─────────────────────────────────────────────────────────────────
    await test.step('Logout', async () => {
      try {
        await showBanner(page, 'Step 11 — Logout', 'Ending the session. Returning to the login screen.');
        await hold(page, BANNER_INTRO_MS);
        if (!page.isClosed()) {
          await page.goto(`${BASE_URL}/login`).catch(() => {});
          await hold(page, 1500);
        }
        await step(page, 'logout');
      } catch (err) {
        await step(page, 'logout', 'fail');
        manifestLines.push(`\terror=${(err as Error).message.slice(0, 160)}`);
      }
    });

    manifestLines.push(`# finished=${new Date().toISOString()}`);
    fs.writeFileSync(MANIFEST_PATH, manifestLines.join('\n') + '\n');
    console.log(`[demo] manifest written → ${MANIFEST_PATH}`);
  });
});
