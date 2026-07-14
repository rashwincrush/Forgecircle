/**
 * audit-sidebar-dom.mjs
 * Extracts rendered DOM structure + computed styles of the V3 sidebar
 * across all 6 roles, plus theme variants. Produces a text report for
 * visual audit when image viewing isn't available.
 */
import { chromium } from 'playwright';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const OUT_DIR = path.resolve(__dirname, '../../reports/sidebar-audit');
const REPORT = path.join(OUT_DIR, 'sidebar-audit-report.md');

const BASE = 'http://localhost:3001';
const ROLES = [
  { id: 'alumni', label: 'Alumni' },
  { id: 'student', label: 'Student' },
  { id: 'employer', label: 'Employer' },
  { id: 'placement_officer', label: 'Placement Officer' },
  { id: 'admin', label: 'Admin' },
  { id: 'super_admin', label: 'Super Admin' },
];

function fmtPx(v) {
  if (!v) return '—';
  return v;
}

async function extractSidebarState(page) {
  return await page.evaluate(() => {
    const sb = document.querySelector('.v3-sidebar');
    if (!sb) return { present: false };

    const cs = getComputedStyle(sb);
    const header = sb.querySelector('.v3-sidebar-header');
    const headerCs = header ? getComputedStyle(header) : null;
    const brandMark = sb.querySelector('.v3-brand-mark');
    const brandMarkCs = brandMark ? getComputedStyle(brandMark) : null;
    const brandName = sb.querySelector('.v3-brand-name');
    const brandSub = sb.querySelector('.v3-brand-subtitle');
    const search = sb.querySelector('.v3-sidebar-search');
    const searchCs = search ? getComputedStyle(search) : null;
    const searchInput = sb.querySelector('.v3-search-input');
    const nav = sb.querySelector('.v3-sidebar-nav');
    const navCs = nav ? getComputedStyle(nav) : null;
    const footer = sb.querySelector('.v3-sidebar-footer');
    const logoutBtn = sb.querySelector('.v3-logout-btn');

    // Collect all nav sections + items
    const sections = Array.from(sb.querySelectorAll('.v3-nav-section')).map((sec) => {
      const headerEl = sec.querySelector('.v3-nav-section-header');
      const label = sec.querySelector('.v3-section-label')?.textContent?.trim();
      const count = sec.querySelector('.v3-section-count')?.textContent?.trim();
      const isActive = headerEl?.classList.contains('active');
      const items = Array.from(sec.querySelectorAll('.v3-nav-item')).map((item) => ({
        label: item.querySelector('span')?.textContent?.trim(),
        active: item.classList.contains('active'),
        danger: item.classList.contains('danger'),
        href: item.getAttribute('href'),
      }));
      return { label, count, isActive, items };
    });

    // Scroll state
    const navScroll = nav ? { scrollHeight: nav.scrollHeight, clientHeight: nav.clientHeight, scrollable: nav.scrollHeight > nav.clientHeight } : null;

    // Brand text
    const brand = {
      name: brandName?.textContent?.trim(),
      subtitle: brandSub?.textContent?.trim(),
    };

    // Computed key visual properties
    const visual = {
      sidebarWidth: cs.width,
      sidebarBg: cs.backgroundColor,
      sidebarColor: cs.color,
      sidebarFont: cs.fontFamily,
      sidebarBorderRadius: cs.borderRadius,
      sidebarBorder: cs.border,
      sidebarBoxShadow: cs.boxShadow,
      sidebarHeight: cs.height,
    };
    if (brandMarkCs) {
      visual.brandMarkBg = brandMarkCs.backgroundColor;
      visual.brandMarkColor = brandMarkCs.color;
      visual.brandMarkSize = `${brandMarkCs.width}x${brandMarkCs.height}`;
      visual.brandMarkRadius = brandMarkCs.borderRadius;
    }
    if (searchCs) {
      visual.searchBg = searchCs.backgroundColor;
      visual.searchBorder = searchCs.border;
      visual.searchRadius = searchCs.borderRadius;
      visual.searchHeight = searchCs.height;
    }
    if (navCs) {
      visual.navPadding = navCs.padding;
    }

    // Theme state
    const bodyClasses = Array.from(document.body.classList);
    const cssVars = {
      '--fc-sidebar': getComputedStyle(document.documentElement).getPropertyValue('--fc-sidebar').trim(),
      '--fc-primary': getComputedStyle(document.documentElement).getPropertyValue('--fc-primary').trim(),
      '--fc-sidebar-text': getComputedStyle(document.documentElement).getPropertyValue('--fc-sidebar-text').trim(),
      '--fc-divider': getComputedStyle(document.documentElement).getPropertyValue('--fc-divider').trim(),
      '--sb-bg': getComputedStyle(document.documentElement).getPropertyValue('--sb-bg').trim(),
      '--sb-accent': getComputedStyle(document.documentElement).getPropertyValue('--sb-accent').trim(),
    };

    // Feature flags from window
    const featureFlags = window.__FEATURE_FLAGS__ || null;

    return {
      present: true,
      brand,
      sections,
      navScroll,
      visual,
      bodyClasses,
      cssVars,
      searchPlaceholder: searchInput?.getAttribute('placeholder'),
      logoutText: logoutBtn?.textContent?.trim(),
      url: window.location.href,
    };
  });
}

async function run() {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 2,
  });
  const page = await context.newPage();

  const lines = [];
  lines.push('# V3 Sidebar Visual Audit Report');
  lines.push(`Generated: ${new Date().toISOString()}`);
  lines.push(`URL: ${BASE}`);
  lines.push('');
  lines.push('---');
  lines.push('');

  // Initial load
  console.log('→ Loading app...');
  await page.goto(BASE, { waitUntil: 'networkidle' });
  await page.waitForTimeout(2500);
  lines.push(`## Initial Load`);
  lines.push(`URL after load: ${page.url()}`);
  lines.push('');

  for (const role of ROLES) {
    console.log(`\n→ Role: ${role.label} (${role.id})`);
    lines.push(`## Role: ${role.label} (\`${role.id}\`)`);
    lines.push('');

    await page.evaluate((r) => {
      localStorage.setItem('FC_DEV_BYPASS_ROLE', r);
      if (localStorage.getItem('FC_DEV_BYPASS_AUTH') === '0') {
        localStorage.removeItem('FC_DEV_BYPASS_AUTH');
      }
    }, role.id);
    await page.goto(`${BASE}/dashboard`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);

    const switchBtn = page.locator(`[data-testid="dev-role-switch-${role.id}"]`);
    if (await switchBtn.count() > 0) {
      await switchBtn.click();
      await page.waitForTimeout(1500);
    }

    const state = await extractSidebarState(page);
    lines.push(`**URL:** ${state.url || page.url()}`);
    lines.push(`**Sidebar present:** ${state.present}`);
    lines.push('');

    if (!state.present) {
      lines.push('> ⚠️ Sidebar not rendered. Likely on login screen or non-shell route.');
      lines.push('');
      continue;
    }

    lines.push(`### Brand`);
    lines.push(`- Name: \`${state.brand?.name}\``);
    lines.push(`- Subtitle: \`${state.brand?.subtitle}\``);
    lines.push('');

    lines.push(`### Navigation Sections (${state.sections.length})`);
    if (state.sections.length === 0) {
      lines.push('> ⚠️ **No nav sections visible.** Feature flags or permissions are blocking all items.');
      lines.push('');
    } else {
      for (const sec of state.sections) {
        const activeMark = sec.isActive ? ' 🔵 ACTIVE' : '';
        lines.push(`- **${sec.label}** (${sec.count} items)${activeMark}`);
        for (const item of sec.items) {
          const flags = [
            item.active ? 'ACTIVE' : null,
            item.danger ? 'DANGER' : null,
          ].filter(Boolean).join(', ');
          lines.push(`  - ${item.label} → \`${item.href}\`${flags ? ` _[${flags}]_` : ''}`);
        }
      }
      lines.push('');
    }

    if (state.navScroll) {
      lines.push(`### Scroll State`);
      lines.push(`- Nav scrollHeight: ${state.navScroll.scrollHeight}px`);
      lines.push(`- Nav clientHeight: ${state.navScroll.clientHeight}px`);
      lines.push(`- Scrollable: ${state.navScroll.scrollable}`);
      lines.push('');
    }

    lines.push(`### Visual Properties`);
    const v = state.visual;
    lines.push(`| Property | Value |`);
    lines.push(`|---|---|`);
    lines.push(`| Sidebar width | ${v.sidebarWidth} |`);
    lines.push(`| Sidebar bg | ${v.sidebarBg} |`);
    lines.push(`| Sidebar color | ${v.sidebarColor} |`);
    lines.push(`| Sidebar font | ${v.sidebarFont} |`);
    lines.push(`| Sidebar radius | ${v.sidebarBorderRadius} |`);
    lines.push(`| Sidebar border | ${v.sidebarBorder} |`);
    lines.push(`| Sidebar shadow | ${v.sidebarBoxShadow} |`);
    lines.push(`| Sidebar height | ${v.sidebarHeight} |`);
    lines.push(`| Brand mark bg | ${v.brandMarkBg} |`);
    lines.push(`| Brand mark color | ${v.brandMarkColor} |`);
    lines.push(`| Brand mark size | ${v.brandMarkSize} |`);
    lines.push(`| Brand mark radius | ${v.brandMarkRadius} |`);
    lines.push(`| Search bg | ${v.searchBg} |`);
    lines.push(`| Search border | ${v.searchBorder} |`);
    lines.push(`| Search radius | ${v.searchRadius} |`);
    lines.push(`| Search height | ${v.searchHeight} |`);
    lines.push(`| Nav padding | ${v.navPadding} |`);
    lines.push('');

    lines.push(`### CSS Variables (resolved)`);
    lines.push(`| Variable | Value |`);
    lines.push(`|---|---|`);
    for (const [k, val] of Object.entries(state.cssVars)) {
      lines.push(`| \`${k}\` | \`${val}\` |`);
    }
    lines.push('');

    lines.push(`### Body Classes`);
    lines.push(`\`${state.bodyClasses.join(' ') || '(none)'}\``);
    lines.push('');

    lines.push(`### Search & Logout`);
    lines.push(`- Search placeholder: \`${state.searchPlaceholder}\``);
    lines.push(`- Logout text: \`${state.logoutText}\``);
    lines.push('');

    lines.push('---');
    lines.push('');
  }

  // Theme variants for super_admin
  console.log('\n→ Theme variants (super_admin)...');
  await page.evaluate(() => {
    localStorage.setItem('FC_DEV_BYPASS_ROLE', 'super_admin');
    if (localStorage.getItem('FC_DEV_BYPASS_AUTH') === '0') localStorage.removeItem('FC_DEV_BYPASS_AUTH');
  });
  await page.goto(`${BASE}/dashboard`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(2000);

  const themes = [
    { name: 'Light + Pure Black (p1)', setup: () => document.body.className = 'theme-accent-p1' },
    { name: 'Light + Linear Blue (p3)', setup: () => document.body.className = 'theme-accent-p3' },
    { name: 'Light + Corporate Navy (p6)', setup: () => document.body.className = 'theme-accent-p6' },
    { name: 'Night + Pure Black (p1)', setup: () => document.body.className = 'night theme-accent-p1' },
    { name: 'Night + Linear Blue (p3)', setup: () => document.body.className = 'night theme-accent-p3' },
    { name: 'Night + Corporate Navy (p6)', setup: () => document.body.className = 'night theme-accent-p6' },
  ];

  lines.push(`## Theme Variants (Super Admin)`);
  lines.push('');

  for (const theme of themes) {
    console.log(`  → ${theme.name}`);
    await page.evaluate(theme.setup);
    await page.waitForTimeout(500);
    const state = await extractSidebarState(page);
    lines.push(`### ${theme.name}`);
    if (!state.present) {
      lines.push('> Sidebar not present');
      lines.push('');
      continue;
    }
    const v = state.visual;
    lines.push(`| Property | Value |`);
    lines.push(`|---|---|`);
    lines.push(`| Sidebar bg | ${v.sidebarBg} |`);
    lines.push(`| Brand mark bg | ${v.brandMarkBg} |`);
    lines.push(`| Brand mark color | ${v.brandMarkColor} |`);
    lines.push(`| Search bg | ${v.searchBg} |`);
    lines.push(`| --fc-sidebar | ${state.cssVars['--fc-sidebar']} |`);
    lines.push(`| --fc-primary | ${state.cssVars['--fc-primary']} |`);
    lines.push(`| --sb-bg | ${state.cssVars['--sb-bg']} |`);
    lines.push(`| --sb-accent | ${state.cssVars['--sb-accent']} |`);
    lines.push(`| Sections visible | ${state.sections.length} |`);
    lines.push('');
  }

  // Search filter test
  console.log('\n→ Search filter test...');
  await page.evaluate(() => { document.body.className = 'theme-accent-p1'; });
  await page.waitForTimeout(300);
  const searchInput = page.locator('.v3-search-input');
  if (await searchInput.count() > 0) {
    lines.push(`## Search Filter Test`);
    lines.push('');
    const queries = ['users', 'admin', 'placement', 'xyz'];
    for (const q of queries) {
      await searchInput.fill(q);
      await page.waitForTimeout(400);
      const state = await extractSidebarState(page);
      const totalItems = state.sections.reduce((n, s) => n + s.items.length, 0);
      lines.push(`### Query: "${q}"`);
      lines.push(`- Sections visible: ${state.sections.length}`);
      lines.push(`- Total items visible: ${totalItems}`);
      for (const sec of state.sections) {
        lines.push(`  - ${sec.label}: ${sec.items.map((i) => i.label).join(', ')}`);
      }
      lines.push('');
    }
    await searchInput.fill('');
  }

  // Active state test
  console.log('→ Active state test...');
  lines.push(`## Active State Test`);
  lines.push('');
  const firstItem = page.locator('.v3-nav-item').first();
  if (await firstItem.count() > 0) {
    const labelBefore = await firstItem.locator('span').textContent();
    await firstItem.click();
    await page.waitForTimeout(1500);
    const state = await extractSidebarState(page);
    const activeItems = state.sections.flatMap((s) => s.items.filter((i) => i.active).map((i) => ({ section: s.label, ...i })));
    lines.push(`- Clicked: ${labelBefore}`);
    lines.push(`- Active items after click: ${activeItems.length}`);
    for (const a of activeItems) {
      lines.push(`  - [${a.section}] ${a.label} → ${a.href}`);
    }
    lines.push('');
  } else {
    lines.push('> No nav items to test active state (all blocked by feature flags)');
    lines.push('');
  }

  // Feature flag investigation
  console.log('→ Feature flag investigation...');
  lines.push(`## Feature Flag Investigation`);
  lines.push('');
  const flagInfo = await page.evaluate(() => {
    // Check what the useFeatureFlags hook returns via window
    const result = {
      windowFlags: window.__FEATURE_FLAGS__ || null,
      localStorageFlags: {},
      devBypass: localStorage.getItem('FC_DEV_BYPASS_AUTH'),
      devRole: localStorage.getItem('FC_DEV_BYPASS_ROLE'),
    };
    for (const key in localStorage) {
      if (key.includes('flag') || key.includes('feature') || key.includes('entitle')) {
        result.localStorageFlags[key] = localStorage.getItem(key);
      }
    }
    return result;
  });
  lines.push(`- Dev bypass: \`${flagInfo.devBypass}\``);
  lines.push(`- Dev role: \`${flagInfo.devRole}\``);
  lines.push(`- Window flags: \`${JSON.stringify(flagInfo.windowFlags)}\``);
  lines.push(`- LocalStorage flag keys: \`${JSON.stringify(flagInfo.localStorageFlags)}\``);
  lines.push('');

  fs.writeFileSync(REPORT, lines.join('\n'));
  console.log(`\n✅ Report written to: ${REPORT}`);

  await browser.close();
}

run().catch((err) => {
  console.error('❌ Audit failed:', err);
  process.exit(1);
});
