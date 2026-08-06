/**
 * ForgeCircle — Live Demo + UI/UX Audit: Tenant Admin role
 * ---------------------------------------------------------------------------
 * VERY SLOW, watchable edition with simultaneous UI/UX metadata capture.
 *
 * Pacing:
 *  - 6-8 second hold on every screen so a live audience can fully read it
 *  - character-by-character typing (~60ms/char)
 *  - slowMo 300ms on every browser action
 *  - on-screen banner describing each step
 *
 * UI/UX capture:
 *  - On every screen, extracts: headings, buttons, links, form fields, empty
 *    states, error messages, sidebar nav, layout metrics, a11y attributes,
 *    contrast flags, loading indicators, images/alt text, text overflow.
 *  - Writes structured JSON to apps/reports/demo-ui-audit/tenant-admin.json
 *    so it can be analyzed post-run by the UI/UX audit personas.
 *
 * Run it LIVE:
 *   cd apps/web
 *   npx playwright test --config=playwright.demo.config.ts \
 *     tests/e2e/demo/tenant-admin-uiux-demo.spec.ts
 *
 * IMPORTANT: do NOT close the browser window yourself — let the run finish
 * so the video file is finalized.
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

const SHOT_DIR = path.resolve(__dirname, '../../../test-results/demo/tenant-admin-uiux');
const REPORT_DIR = path.resolve(__dirname, '../../../reports/demo-ui-audit');
const MANIFEST_PATH = path.join(SHOT_DIR, 'manifest.txt');
const UIUX_JSON_PATH = path.join(REPORT_DIR, 'tenant-admin.json');

// ── Watchable pacing (very slow, for live audience) ────────────────────────
const HOLD_MS = 7000;           // hold on each screen — 7 seconds
const BETWEEN_MODULES_MS = 4000; // pause between modules
const TYPE_DELAY_MS = 60;       // per-character typing delay
const BANNER_INTRO_MS = 3000;   // show banner before acting — 3 seconds
const ACTION_PAUSE_MS = 2000;   // pause after each click/action

const manifestLines: string[] = [];
const uiuxScreens: any[] = [];
let stepNum = 0;

function ensureDirs() {
  if (!fs.existsSync(SHOT_DIR)) fs.mkdirSync(SHOT_DIR, { recursive: true });
  if (!fs.existsSync(REPORT_DIR)) fs.mkdirSync(REPORT_DIR, { recursive: true });
}

async function showBanner(page: Page, title: string, subtitle = '') {
  await page.addStyleTag({
    content: `
      #fc-demo-banner {
        position: fixed; top: 0; left: 0; right: 0; z-index: 2147483647;
        background: #111b2e; color: #fff; font-family: -apple-system, system-ui, sans-serif;
        padding: 12px 20px; display: flex; flex-direction: column; gap: 3px;
        box-shadow: 0 4px 16px rgba(0,0,0,.4); font-size: 16px; line-height: 1.3;
        border-bottom: 3px solid #2dd4bf;
      }
      #fc-demo-banner .fc-title { font-weight: 700; font-size: 17px; }
      #fc-demo-banner .fc-sub { color: #9fb3c8; font-size: 14px; }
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

async function hold(page: Page, ms = HOLD_MS) {
  await page.waitForTimeout(ms);
}

async function typeSlow(page: Page, locator: ReturnType<Page['locator']>, text: string) {
  await locator.click();
  await locator.fill('');
  for (const ch of text) {
    await locator.pressSequentially(ch, { delay: TYPE_DELAY_MS });
  }
}

async function step(page: Page, name: string, status: 'pass' | 'skip' | 'fail' = 'pass') {
  stepNum += 1;
  const file = `${String(stepNum).padStart(2, '0')}_${name}.png`;
  try {
    await page.screenshot({ path: path.join(SHOT_DIR, file), fullPage: true });
  } catch { /* */ }
  manifestLines.push(`${String(stepNum).padStart(2, '0')}\t${status.toUpperCase()}\t${name}\t${file}`);
  console.log(`[demo] step ${stepNum} ${status.toUpperCase()} — ${name}`);
}

/**
 * Extract rich UI/UX metadata from the current page state.
 * This is the "understanding the UI/UX" part — runs on every screen.
 */
async function captureUiUx(page: Page, screenName: string): Promise<any> {
  const data = await page.evaluate(() => {
    const getText = (el: Element | null) => (el?.textContent || '').trim().slice(0, 200);
    const all = (sel: string) => Array.from(document.querySelectorAll(sel));

    // Headings
    const headings = all('h1, h2, h3, h4, h5, h6').map((h) => ({
      tag: h.tagName.toLowerCase(),
      text: getText(h),
    })).filter((h) => h.text.length > 0);

    // Buttons
    const buttons = all('button, [role="button"], a.btn, a[class*="button"], a[class*="btn"]')
      .map((b) => ({ text: getText(b), disabled: (b as HTMLButtonElement).disabled || false }))
      .filter((b) => b.text.length > 0)
      .slice(0, 30);

    // Links in main content (not sidebar)
    const mainLinks = all('main a, [role="main"] a, .main-content a')
      .map((a) => ({ text: getText(a), href: (a as HTMLAnchorElement).href }))
      .filter((a) => a.text.length > 0)
      .slice(0, 20);

    // Form fields
    const formFields = all('input, select, textarea')
      .map((f) => {
        const el = f as HTMLInputElement;
        const labelEl = document.querySelector(`label[for="${el.id}"]`);
        const placeholder = el.placeholder || '';
        const ariaLabel = el.getAttribute('aria-label') || '';
        return {
          type: el.type || el.tagName.toLowerCase(),
          name: el.name || '',
          placeholder,
          ariaLabel,
          label: labelEl ? getText(labelEl) : '',
          required: el.required || el.getAttribute('aria-required') === 'true',
        };
      })
      .slice(0, 20);

    // Empty states
    const emptyStateTexts = all('*')
      .map((el) => getText(el))
      .filter((t) =>
        /no\s+(data|results|items|records|users|groups|news|events|jobs|applications|drives|activity|logs|donations|contributions|messages|notifications|content|posts|comments|pending|approvals|worklist|tasks)/i.test(t)
        && t.length < 200
      )
      .slice(0, 10);

    // Error messages
    const errorTexts = all('[class*="error"], [class*="Error"], [role="alert"], .alert, .text-red, .text-danger')
      .map((e) => getText(e))
      .filter((t) => t.length > 0)
      .slice(0, 10);

    // Access denied / forbidden
    const accessDenied = all('*')
      .map((el) => getText(el))
      .filter((t) => /access\s*denied|forbidden|not\s*authorized|permission\s*denied|you\s*(do\s*not|don'?t)\s*have/i.test(t) && t.length < 300)
      .slice(0, 5);

    // Sidebar nav items
    const sidebarItems = all('nav a, aside a, [class*="sidebar"] a, [class*="Sidebar"] a')
      .map((a) => ({ text: getText(a), href: (a as HTMLAnchorElement).getAttribute('href') || '' }))
      .filter((a) => a.text.length > 0)
      .slice(0, 30);

    // Loading indicators
    const loadingIndicators = all('[class*="loading"], [class*="spinner"], [class*="skeleton"], [class*="Loading"], [class*="Spinner"], [class*="Skeleton"], [aria-busy="true"]')
      .map((l) => ({ tag: l.tagName.toLowerCase(), class: l.className.slice(0, 80) }))
      .slice(0, 10);

    // Images and alt text
    const images = all('img')
      .map((img) => ({
        src: (img as HTMLImageElement).src.slice(-60),
        alt: (img as HTMLImageElement).alt || '',
        width: (img as HTMLImageElement).naturalWidth,
        height: (img as HTMLImageElement).naturalHeight,
      }))
      .slice(0, 15);

    // Tables
    const tables = all('table').map((t) => ({
      rows: t.querySelectorAll('tbody tr').length,
      headers: Array.from(t.querySelectorAll('th')).map((th) => getText(th)).slice(0, 10),
    }));

    // Layout metrics
    const body = document.body;
    const main = document.querySelector('main, [role="main"], .main-content');
    const sidebar = document.querySelector('nav, aside, [class*="sidebar"], [class*="Sidebar"]');
    const bodyBg = window.getComputedStyle(body).backgroundColor;
    const bodyColor = window.getComputedStyle(body).color;
    const bodyFont = window.getComputedStyle(body).fontFamily.slice(0, 60);

    // Text overflow detection (rough)
    const overflowCount = all('*').filter((el) => {
      const r = el.getBoundingClientRect();
      return r.width > 0 && el.scrollWidth > el.clientWidth + 2 && el.textContent && el.textContent.trim().length > 20;
    }).length;

    // A11y basics
    const ariaLabelCount = all('[aria-label]').length;
    const roleCount = all('[role]').length;
    const imgWithoutAlt = all('img').filter((img) => !(img as HTMLImageElement).alt).length;
    const buttonWithoutText = all('button').filter((b) => !getText(b) && !b.getAttribute('aria-label')).length;
    const inputWithoutLabel = all('input').filter((f) => {
      const el = f as HTMLInputElement;
      return !el.placeholder && !el.getAttribute('aria-label') && !document.querySelector(`label[for="${el.id}"]`);
    }).length;

    // Scroll info
    const scrollHeight = document.documentElement.scrollHeight;
    const viewportHeight = window.innerHeight;
    const needsScroll = scrollHeight > viewportHeight + 100;

    // Cards / stat tiles (common in dashboards)
    const cards = all('[class*="card"], [class*="Card"], [class*="stat"], [class*="Stat"], [class*="tile"], [class*="Tile"]')
      .map((c) => getText(c).slice(0, 100))
      .filter((t) => t.length > 0)
      .slice(0, 12);

    return {
      url: window.location.href,
      title: document.title,
      viewport: { w: window.innerWidth, h: window.innerHeight },
      scroll: { height: scrollHeight, viewport: viewportHeight, needsScroll },
      bodyStyle: { bg: bodyBg, color: bodyColor, font: bodyFont },
      layout: {
        hasMain: !!main,
        hasSidebar: !!sidebar,
        mainWidth: main?.getBoundingClientRect().width || 0,
        sidebarWidth: sidebar?.getBoundingClientRect().width || 0,
      },
      headings,
      buttons,
      mainLinks,
      formFields,
      emptyStateTexts,
      errorTexts,
      accessDenied,
      sidebarItems,
      loadingIndicators,
      images,
      tables,
      cards,
      a11y: {
        ariaLabelCount,
        roleCount,
        imgWithoutAlt,
        buttonWithoutText,
        inputWithoutLabel,
      },
      overflowCount,
      totalInteractiveElements: buttons.length + mainLinks.length + formFields.length,
    };
  }).catch((err) => ({ error: (err as Error).message, screenName }));

  data.screenName = screenName;
  data.capturedAt = new Date().toISOString();
  uiuxScreens.push(data);
  return data;
}

test.describe('Live demo + UI/UX audit — Tenant Admin', () => {
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD in .env.e2e.local');

  test('Tenant Admin full walkthrough with UI/UX capture', async ({ page, browserName }) => {
    ensureDirs();
    manifestLines.length = 0;
    uiuxScreens.length = 0;
    stepNum = 0;
    manifestLines.push(`# ForgeCircle live demo + UI/UX audit — Tenant Admin`);
    manifestLines.push(`# base_url=${BASE_URL}`);
    manifestLines.push(`# browser=${browserName}`);
    manifestLines.push(`# started=${new Date().toISOString()}`);
    manifestLines.push(`# ---------------------------------------------------`);

    // ─────────────────────────────────────────────────────────────────
    // 1. Login — very slow, character by character
    // ─────────────────────────────────────────────────────────────────
    await test.step('1. Login as Tenant Admin', async () => {
      await page.goto(`${BASE_URL}/login?test-mode=1`);
      await page.waitForLoadState('networkidle');
      await showBanner(page, 'Step 1 — Login', 'Signing in as the Tenant Admin (institution admin). Watch the form fill in slowly.');
      await hold(page, BANNER_INTRO_MS);

      const emailInput = page.locator('input[type="email"]').first();
      const passInput = page.locator('input[type="password"]').first();
      const submitBtn = page.locator('button[type="submit"]').first();

      await showBanner(page, 'Step 1 — Login', `Typing email: ${ADMIN_EMAIL}`);
      await hold(page, 1500);
      await typeSlow(page, emailInput, ADMIN_EMAIL);
      await hold(page, ACTION_PAUSE_MS);

      await showBanner(page, 'Step 1 — Login', 'Typing password (hidden for security).');
      await hold(page, 1500);
      await typeSlow(page, passInput, PASSWORD);
      await hold(page, ACTION_PAUSE_MS);

      await showBanner(page, 'Step 1 — Login', 'Clicking Sign In. Expect to land on the Admin Dashboard.');
      await hold(page, 2000);
      await submitBtn.click();

      await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 20000 });
      await page.waitForLoadState('networkidle');
      await showBanner(page, 'Step 1 — Login', 'Logged in successfully! Landed on the role home.');
      await hold(page);
      await captureUiUx(page, 'login-landed');
      await step(page, 'login-landed');
    });

    // ─────────────────────────────────────────────────────────────────
    // 2. Admin Dashboard
    // ─────────────────────────────────────────────────────────────────
    await test.step('2. Admin Dashboard', async () => {
      await showBanner(page, 'Step 2 — Admin Dashboard', 'The institution admin home screen. At-a-glance metrics, quick actions, worklist entry.');
      await hold(page, BANNER_INTRO_MS);
      await page.goto(`${BASE_URL}/admin-dashboard`);
      await page.waitForLoadState('networkidle');
      await showBanner(page, 'Step 2 — Admin Dashboard', 'Admin home: metrics, quick actions, worklist entry point.');
      await hold(page);
      await captureUiUx(page, 'admin-dashboard');
      await expect(page).toHaveURL(/admin-dashboard/);
      await step(page, 'admin-dashboard');
    });

    // ─────────────────────────────────────────────────────────────────
    // 3..n. Walk each admin module — very slow with UI/UX capture
    // ─────────────────────────────────────────────────────────────────
    const modules: Array<{ name: string; path: string; title: string; sub: string }> = [
      { name: 'worklist',      path: '/admin/worklist',        title: 'Step 3 — Worklist',        sub: 'Pending approvals & moderation queue. What does the admin need to act on?' },
      { name: 'users',         path: '/admin/users',           title: 'Step 4 — Users',          sub: 'Tenant member management: students, alumni, employers, staff. Search, filter, roles.' },
      { name: 'groups',        path: '/admin/groups',          title: 'Step 5 — Groups',         sub: 'Alumni/community groups the admin oversees. Create, moderate, manage members.' },
      { name: 'news',          path: '/admin/news',            title: 'Step 6 — News',           sub: 'Institution news & announcements publishing. Draft, publish, edit.' },
      { name: 'alumni-giving', path: '/admin/alumni-giving',   title: 'Step 7 — Alumni Giving',  sub: 'Donations & contribution campaigns. Track donations, verify payments.' },
      { name: 'activity-logs', path: '/admin/activity-logs',   title: 'Step 8 — Activity Logs',  sub: 'Audit trail of admin & member actions across the tenant. Who did what, when.' },
      { name: 'settings',      path: '/admin/settings',        title: 'Step 9 — Settings',       sub: 'Tenant settings. NOTE: this role may be denied — watch what happens.' },
    ];

    for (const mod of modules) {
      await test.step(`Module: ${mod.name}`, async () => {
        try {
          await showBanner(page, mod.title, mod.sub);
          await hold(page, BANNER_INTRO_MS);
          await page.goto(`${BASE_URL}${mod.path}`);
          await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
          // Re-show banner after navigation (page reload clears it).
          const actualUrl = page.url();
          await showBanner(page, mod.title, `${mod.sub}  •  url=${actualUrl}`);
          await hold(page, BETWEEN_MODULES_MS + HOLD_MS);
          await captureUiUx(page, `module-${mod.name}`);
          manifestLines.push(`\turl=${actualUrl}`);
          await step(page, `module-${mod.name}`);
        } catch (err) {
          await captureUiUx(page, `module-${mod.name}-error`).catch(() => {});
          await step(page, `module-${mod.name}`, 'fail');
          manifestLines.push(`\terror=${(err as Error).message.slice(0, 160)}`);
        }
      });
    }

    // ─────────────────────────────────────────────────────────────────
    // n+1. Sidebar nav — capture what the admin can see
    // ─────────────────────────────────────────────────────────────────
    await test.step('Sidebar nav', async () => {
      try {
        await showBanner(page, 'Step 10 — Sidebar Navigation', 'The role-aware left nav. Which modules can the Tenant Admin see? Is the IA clear?');
        await hold(page, BANNER_INTRO_MS);
        await page.goto(`${BASE_URL}/admin-dashboard`);
        await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
        await showBanner(page, 'Step 10 — Sidebar Navigation', 'Role-aware left nav for the Tenant Admin. Count the visible modules.');
        await hold(page);
        await captureUiUx(page, 'sidebar-nav');
        await step(page, 'sidebar-nav');
      } catch (err) {
        await step(page, 'sidebar-nav', 'fail');
        manifestLines.push(`\terror=${(err as Error).message.slice(0, 160)}`);
      }
    });

    // ─────────────────────────────────────────────────────────────────
    // n+2. Logout — graceful
    // ─────────────────────────────────────────────────────────────────
    await test.step('Logout', async () => {
      try {
        await showBanner(page, 'Step 11 — Logout', 'Ending the session. Returning to the login screen. Demo complete!');
        await hold(page, BANNER_INTRO_MS);
        if (!page.isClosed()) {
          await page.goto(`${BASE_URL}/login`).catch(() => {});
          await hold(page, 3000);
        }
        await step(page, 'logout');
      } catch (err) {
        await step(page, 'logout', 'fail');
        manifestLines.push(`\terror=${(err as Error).message.slice(0, 160)}`);
      }
    });

    // ─────────────────────────────────────────────────────────────────
    // Write manifest + UI/UX JSON
    // ─────────────────────────────────────────────────────────────────
    manifestLines.push(`# finished=${new Date().toISOString()}`);
    fs.writeFileSync(MANIFEST_PATH, manifestLines.join('\n') + '\n');
    fs.writeFileSync(UIUX_JSON_PATH, JSON.stringify({
      role: 'institute_admin',
      email: ADMIN_EMAIL,
      baseUrl: BASE_URL,
      runAt: new Date().toISOString(),
      screenCount: uiuxScreens.length,
      screens: uiuxScreens,
    }, null, 2));
    console.log(`[demo] manifest → ${MANIFEST_PATH}`);
    console.log(`[demo] UI/UX JSON → ${UIUX_JSON_PATH} (${uiuxScreens.length} screens captured)`);
  });
});
