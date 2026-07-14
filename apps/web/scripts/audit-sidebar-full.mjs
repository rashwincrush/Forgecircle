/**
 * audit-sidebar-full.mjs
 * Full sidebar visual audit with mocked feature flags (all enabled)
 * and proper theme switching via localStorage.
 *
 * Captures DOM structure + computed styles across:
 * - All 6 roles (light mode, Pure Black accent)
 * - Night mode for super_admin
 * - All 3 accents for super_admin
 * - Search filter states
 * - Active nav item state
 */
import { chromium } from 'playwright';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const OUT_DIR = path.resolve(__dirname, '../../reports/sidebar-audit');
const REPORT = path.join(OUT_DIR, 'sidebar-audit-full-report.md');

const BASE = 'http://localhost:3001';
const SUPABASE_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';

// All feature flags used in sidebarNav.js
const ALL_FLAGS = {
  directory_enabled: true,
  jobs_enabled: true,
  placements_enabled: true,
  mentorship_enabled: true,
  events_enabled: true,
  groups_enabled: true,
  alumni_giving_enabled: true,
  admin_console_enabled: true,
  content_reports_enabled: true,
  support_assistant_enabled: true,
};

const ROLES = [
  { id: 'alumni', label: 'Alumni' },
  { id: 'student', label: 'Student' },
  { id: 'employer', label: 'Employer' },
  { id: 'placement_officer', label: 'Placement Officer' },
  { id: 'admin', label: 'Admin' },
  { id: 'super_admin', label: 'Super Admin' },
];

async function extractSidebarState(page) {
  return await page.evaluate(() => {
    const sb = document.querySelector('.v3-sidebar');
    if (!sb) return { present: false };

    const cs = getComputedStyle(sb);
    const header = sb.querySelector('.v3-sidebar-header');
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
    const logoutCs = logoutBtn ? getComputedStyle(logoutBtn) : null;

    // First nav item for detailed style check
    const firstItem = sb.querySelector('.v3-nav-item');
    const firstItemCs = firstItem ? getComputedStyle(firstItem) : null;
    const activeItem = sb.querySelector('.v3-nav-item.active');
    const activeItemCs = activeItem ? getComputedStyle(activeItem) : null;
    const sectionHeader = sb.querySelector('.v3-nav-section-header');
    const sectionHeaderCs = sectionHeader ? getComputedStyle(sectionHeader) : null;
    const sectionLabel = sb.querySelector('.v3-section-label');
    const sectionLabelCs = sectionLabel ? getComputedStyle(sectionLabel) : null;
    const sectionCount = sb.querySelector('.v3-section-count');
    const sectionCountCs = sectionCount ? getComputedStyle(sectionCount) : null;

    // Collect all nav sections + items
    const sections = Array.from(sb.querySelectorAll('.v3-nav-section')).map((sec) => {
      const headerEl = sec.querySelector('.v3-nav-section-header');
      const label = sec.querySelector('.v3-section-label')?.textContent?.trim();
      const count = sec.querySelector('.v3-section-count')?.textContent?.trim();
      const isActive = headerEl?.classList.contains('active');
      const hasShield = !!sec.querySelector('.v3-section-shield');
      const items = Array.from(sec.querySelectorAll('.v3-nav-item')).map((item) => ({
        label: item.querySelector('span')?.textContent?.trim(),
        active: item.classList.contains('active'),
        danger: item.classList.contains('danger'),
        hasShield: !!item.querySelector('.v3-item-shield'),
        href: item.getAttribute('href'),
      }));
      return { label, count, isActive, hasShield, items };
    });

    const navScroll = nav ? {
      scrollHeight: nav.scrollHeight,
      clientHeight: nav.clientHeight,
      scrollable: nav.scrollHeight > nav.clientHeight,
    } : null;

    const brand = {
      name: brandName?.textContent?.trim(),
      subtitle: brandSub?.textContent?.trim(),
    };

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
      visual.brandMarkFontSize = brandMarkCs.fontSize;
      visual.brandMarkFontWeight = brandMarkCs.fontWeight;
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
    if (firstItemCs) {
      visual.navItemBg = firstItemCs.backgroundColor;
      visual.navItemColor = firstItemCs.color;
      visual.navItemFontSize = firstItemCs.fontSize;
      visual.navItemFontWeight = firstItemCs.fontWeight;
      visual.navItemPadding = firstItemCs.padding;
      visual.navItemRadius = firstItemCs.borderRadius;
      visual.navItemGap = firstItemCs.gap;
    }
    if (activeItemCs) {
      visual.activeItemBg = activeItemCs.backgroundColor;
      visual.activeItemColor = activeItemCs.color;
      visual.activeItemFontWeight = activeItemCs.fontWeight;
    }
    if (sectionHeaderCs) {
      visual.sectionHeaderPadding = sectionHeaderCs.padding;
      visual.sectionHeaderRadius = sectionHeaderCs.borderRadius;
    }
    if (sectionLabelCs) {
      visual.sectionLabelFontSize = sectionLabelCs.fontSize;
      visual.sectionLabelFontWeight = sectionLabelCs.fontWeight;
      visual.sectionLabelColor = sectionLabelCs.color;
      visual.sectionLabelTextTransform = sectionLabelCs.textTransform;
      visual.sectionLabelLetterSpacing = sectionLabelCs.letterSpacing;
    }
    if (sectionCountCs) {
      visual.sectionCountBg = sectionCountCs.backgroundColor;
      visual.sectionCountColor = sectionCountCs.color;
      visual.sectionCountFontSize = sectionCountCs.fontSize;
    }
    if (logoutCs) {
      visual.logoutColor = logoutCs.color;
      visual.logoutFontSize = logoutCs.fontSize;
      visual.logoutFontWeight = logoutCs.fontWeight;
    }

    // Theme state — read from sidebar element for accurate cascade
    const sbCs = getComputedStyle(sb);
    const cssVars = {
      '--fc-sidebar': sbCs.getPropertyValue('--fc-sidebar').trim(),
      '--fc-primary': sbCs.getPropertyValue('--fc-primary').trim(),
      '--fc-sidebar-text': sbCs.getPropertyValue('--fc-sidebar-text').trim(),
      '--fc-sidebar-text-active': sbCs.getPropertyValue('--fc-sidebar-text-active').trim(),
      '--fc-divider': sbCs.getPropertyValue('--fc-divider').trim(),
      '--sb-bg': sbCs.getPropertyValue('--sb-bg').trim(),
      '--sb-accent': sbCs.getPropertyValue('--sb-accent').trim(),
      '--sb-text': sbCs.getPropertyValue('--sb-text').trim(),
    };

    const bodyClasses = Array.from(document.body.classList);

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

async function setupPage(page, roleId, theme) {
  // Navigate to the app first (needed for localStorage access)
  await page.goto(BASE, { waitUntil: 'domcontentloaded' });

  // Set role + theme in localStorage, then navigate to dashboard
  await page.evaluate(({ r, t }) => {
    localStorage.setItem('FC_DEV_BYPASS_ROLE', r);
    if (localStorage.getItem('FC_DEV_BYPASS_AUTH') === '0') {
      localStorage.removeItem('FC_DEV_BYPASS_AUTH');
    }
    if (t) {
      localStorage.setItem('fc_theme_v3', JSON.stringify(t));
    }
  }, { r: roleId, t: theme });

  await page.goto(`${BASE}/dashboard`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(2500);

  // Try DevRoleSwitcher as backup
  const switchBtn = page.locator(`[data-testid="dev-role-switch-${roleId}"]`);
  if (await switchBtn.count() > 0) {
    await switchBtn.click();
    await page.waitForTimeout(1500);
  }
}

async function run() {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 2,
  });

  // Intercept Supabase RPC calls to return mock feature flags
  await context.route(`${SUPABASE_URL}/rest/v1/rpc/get_feature_flags`, async (route) => {
    const data = Object.entries(ALL_FLAGS).map(([key, enabled]) => ({ key, enabled }));
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify(data),
    });
  });
  await context.route(`${SUPABASE_URL}/rest/v1/rpc/get_entitled_features`, async (route) => {
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify(ALL_FLAGS),
    });
  });

  const page = await context.newPage();

  const lines = [];
  lines.push('# V3 Sidebar Full Visual Audit Report');
  lines.push(`Generated: ${new Date().toISOString()}`);
  lines.push(`URL: ${BASE}`);
  lines.push(`Feature flags: ALL MOCKED AS ENABLED`);
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── All 6 roles in light mode (Pure Black p1) ───
  for (const role of ROLES) {
    console.log(`→ Role: ${role.label} (${role.id}) — light/p1`);
    lines.push(`## Role: ${role.label} (\`${role.id}\`) — Light + Pure Black`);
    lines.push('');

    await setupPage(page, role.id, { mode: 'light', accent: 'p1' });
    const state = await extractSidebarState(page);

    lines.push(`**URL:** ${state.url || page.url()}`);
    lines.push(`**Sidebar present:** ${state.present}`);
    lines.push('');

    if (!state.present) {
      lines.push('> ⚠️ Sidebar not rendered.');
      lines.push('');
      lines.push('---');
      lines.push('');
      continue;
    }

    lines.push(`### Brand`);
    lines.push(`- Name: \`${state.brand?.name}\``);
    lines.push(`- Subtitle: \`${state.brand?.subtitle}\``);
    lines.push('');

    const totalItems = state.sections.reduce((n, s) => n + s.items.length, 0);
    lines.push(`### Navigation Sections (${state.sections.length}, ${totalItems} items total)`);
    if (state.sections.length === 0) {
      lines.push('> ⚠️ **No nav sections visible** even with mocked flags.');
      lines.push('');
    } else {
      for (const sec of state.sections) {
        const marks = [
          sec.isActive ? 'ACTIVE' : null,
          sec.hasShield ? 'SHIELD' : null,
        ].filter(Boolean).join(', ');
        lines.push(`- **${sec.label}** (${sec.count} items)${marks ? ` _[${marks}]_` : ''}`);
        for (const item of sec.items) {
          const flags = [
            item.active ? 'ACTIVE' : null,
            item.danger ? 'DANGER' : null,
            item.hasShield ? 'SHIELD' : null,
          ].filter(Boolean).join(', ');
          lines.push(`  - ${item.label} → \`${item.href}\`${flags ? ` _[${flags}]_` : ''}`);
        }
      }
      lines.push('');
    }

    if (state.navScroll) {
      lines.push(`### Scroll State`);
      lines.push(`- Nav scrollHeight: ${state.navScroll.scrollHeight}px / clientHeight: ${state.navScroll.clientHeight}px`);
      lines.push(`- Scrollable: ${state.navScroll.scrollable}`);
      lines.push('');
    }

    const v = state.visual;
    lines.push(`### Visual Properties`);
    lines.push(`| Property | Value |`);
    lines.push(`|---|---|`);
    lines.push(`| Sidebar width | ${v.sidebarWidth} |`);
    lines.push(`| Sidebar bg | ${v.sidebarBg} |`);
    lines.push(`| Sidebar color | ${v.sidebarColor} |`);
    lines.push(`| Sidebar font | ${v.sidebarFont} |`);
    lines.push(`| Sidebar radius | ${v.sidebarBorderRadius} |`);
    lines.push(`| Sidebar shadow | ${v.sidebarBoxShadow} |`);
    lines.push(`| Brand mark bg | ${v.brandMarkBg} |`);
    lines.push(`| Brand mark color | ${v.brandMarkColor} |`);
    lines.push(`| Brand mark size | ${v.brandMarkSize} |`);
    lines.push(`| Brand mark radius | ${v.brandMarkRadius} |`);
    lines.push(`| Brand mark font | ${v.brandMarkFontSize} / ${v.brandMarkFontWeight} |`);
    lines.push(`| Search bg | ${v.searchBg} |`);
    lines.push(`| Search border | ${v.searchBorder} |`);
    lines.push(`| Search radius | ${v.searchRadius} |`);
    lines.push(`| Search height | ${v.searchHeight} |`);
    lines.push(`| Nav item bg | ${v.navItemBg} |`);
    lines.push(`| Nav item color | ${v.navItemColor} |`);
    lines.push(`| Nav item font | ${v.navItemFontSize} / ${v.navItemFontWeight} |`);
    lines.push(`| Nav item padding | ${v.navItemPadding} |`);
    lines.push(`| Nav item radius | ${v.navItemRadius} |`);
    lines.push(`| Nav item gap | ${v.navItemGap} |`);
    if (v.activeItemBg) {
      lines.push(`| **Active item bg** | ${v.activeItemBg} |`);
      lines.push(`| **Active item color** | ${v.activeItemColor} |`);
      lines.push(`| **Active item weight** | ${v.activeItemFontWeight} |`);
    }
    lines.push(`| Section label font | ${v.sectionLabelFontSize} / ${v.sectionLabelFontWeight} |`);
    lines.push(`| Section label color | ${v.sectionLabelColor} |`);
    lines.push(`| Section label transform | ${v.sectionLabelTextTransform} |`);
    lines.push(`| Section label tracking | ${v.sectionLabelLetterSpacing} |`);
    lines.push(`| Section count bg | ${v.sectionCountBg} |`);
    lines.push(`| Section count color | ${v.sectionCountColor} |`);
    lines.push(`| Logout color | ${v.logoutColor} |`);
    lines.push('');

    lines.push(`### CSS Variables (from sidebar element)`);
    lines.push(`| Variable | Value |`);
    lines.push(`|---|---|`);
    for (const [k, val] of Object.entries(state.cssVars)) {
      lines.push(`| \`${k}\` | \`${val}\` |`);
    }
    lines.push('');

    lines.push(`### Body Classes`);
    lines.push(`\`${state.bodyClasses.join(' ') || '(none)'}\``);
    lines.push('');

    // Capture screenshot
    const sidebar = page.locator('.v3-sidebar');
    if (await sidebar.count() > 0) {
      await sidebar.screenshot({ path: path.join(OUT_DIR, `full-${role.id}-light.png`) });
      lines.push(`Screenshot: \`full-${role.id}-light.png\``);
      lines.push('');
    }

    lines.push('---');
    lines.push('');
  }

  // ─── Night mode for super_admin ───
  console.log('→ Night mode (super_admin)');
  lines.push(`## Night Mode (Super Admin)`);
  lines.push('');
  await setupPage(page, 'super_admin', { mode: 'night', accent: 'p1' });
  let state = await extractSidebarState(page);
  lines.push(`**Body classes:** \`${state.bodyClasses.join(' ')}\``);
  lines.push('');
  lines.push(`| Property | Value |`);
  lines.push(`|---|---|`);
  lines.push(`| Sidebar bg | ${state.visual.sidebarBg} |`);
  lines.push(`| Brand mark bg | ${state.visual.brandMarkBg} |`);
  lines.push(`| Brand mark color | ${state.visual.brandMarkColor} |`);
  lines.push(`| Search bg | ${state.visual.searchBg} |`);
  lines.push(`| Nav item color | ${state.visual.navItemColor} |`);
  lines.push(`| Section label color | ${state.visual.sectionLabelColor} |`);
  lines.push(`| --fc-sidebar | ${state.cssVars['--fc-sidebar']} |`);
  lines.push(`| --sb-bg | ${state.cssVars['--sb-bg']} |`);
  lines.push(`| --sb-accent | ${state.cssVars['--sb-accent']} |`);
  lines.push(`| --sb-text | ${state.cssVars['--sb-text']} |`);
  lines.push(`| Sections visible | ${state.sections.length} |`);
  lines.push('');
  await page.locator('.v3-sidebar').screenshot({ path: path.join(OUT_DIR, 'full-super_admin-night.png') });
  lines.push(`Screenshot: \`full-super_admin-night.png\``);
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── Accent variants for super_admin (light) ───
  for (const accent of ['p3', 'p6']) {
    const names = { p3: 'Linear Blue', p6: 'Corporate Navy' };
    console.log(`→ Accent ${accent} (super_admin, light)`);
    lines.push(`## Accent: ${names[accent]} (Super Admin, Light)`);
    lines.push('');
    await setupPage(page, 'super_admin', { mode: 'light', accent });
    state = await extractSidebarState(page);
    lines.push(`**Body classes:** \`${state.bodyClasses.join(' ')}\``);
    lines.push('');
    lines.push(`| Property | Value |`);
    lines.push(`|---|---|`);
    lines.push(`| Brand mark bg | ${state.visual.brandMarkBg} |`);
    lines.push(`| --fc-primary | ${state.cssVars['--fc-primary']} |`);
    lines.push(`| --sb-accent | ${state.cssVars['--sb-accent']} |`);
    lines.push(`| Sections visible | ${state.sections.length} |`);
    lines.push('');
    await page.locator('.v3-sidebar').screenshot({ path: path.join(OUT_DIR, `full-super_admin-accent-${accent}.png`) });
    lines.push(`Screenshot: \`full-super_admin-accent-${accent}.png\``);
    lines.push('');
    lines.push('---');
    lines.push('');
  }

  // ─── Night mode + accent variants ───
  for (const accent of ['p3', 'p6']) {
    const names = { p3: 'Linear Blue', p6: 'Corporate Navy' };
    console.log(`→ Night + Accent ${accent} (super_admin)`);
    lines.push(`## Night + Accent: ${names[accent]} (Super Admin)`);
    lines.push('');
    await setupPage(page, 'super_admin', { mode: 'night', accent });
    state = await extractSidebarState(page);
    lines.push(`**Body classes:** \`${state.bodyClasses.join(' ')}\``);
    lines.push('');
    lines.push(`| Property | Value |`);
    lines.push(`|---|---|`);
    lines.push(`| Sidebar bg | ${state.visual.sidebarBg} |`);
    lines.push(`| Brand mark bg | ${state.visual.brandMarkBg} |`);
    lines.push(`| --fc-primary | ${state.cssVars['--fc-primary']} |`);
    lines.push(`| --sb-bg | ${state.cssVars['--sb-bg']} |`);
    lines.push(`| --sb-accent | ${state.cssVars['--sb-accent']} |`);
    lines.push(`| Sections visible | ${state.sections.length} |`);
    lines.push('');
    await page.locator('.v3-sidebar').screenshot({ path: path.join(OUT_DIR, `full-super_admin-night-accent-${accent}.png`) });
    lines.push(`Screenshot: \`full-super_admin-night-accent-${accent}.png\``);
    lines.push('');
    lines.push('---');
    lines.push('');
  }

  // ─── Search filter test (super_admin, light) ───
  console.log('→ Search filter test');
  await setupPage(page, 'super_admin', { mode: 'light', accent: 'p1' });
  lines.push(`## Search Filter Test (Super Admin)`);
  lines.push('');
  const searchInput = page.locator('.v3-search-input');
  if (await searchInput.count() > 0) {
    const queries = ['users', 'admin', 'placement', 'events', 'xyz'];
    for (const q of queries) {
      await searchInput.fill(q);
      await page.waitForTimeout(400);
      state = await extractSidebarState(page);
      const totalItems = state.sections.reduce((n, s) => n + s.items.length, 0);
      lines.push(`### Query: "${q}" → ${state.sections.length} sections, ${totalItems} items`);
      for (const sec of state.sections) {
        lines.push(`  - ${sec.label}: ${sec.items.map((i) => i.label).join(', ')}`);
      }
      lines.push('');
    }
    await searchInput.fill('');
  }
  lines.push('---');
  lines.push('');

  // ─── Active state test ───
  console.log('→ Active state test');
  lines.push(`## Active State Test (Super Admin)`);
  lines.push('');
  const navItems = page.locator('.v3-nav-item');
  const count = await navItems.count();
  if (count > 0) {
    // Click the first item
    const firstItem = navItems.first();
    const label = await firstItem.locator('span').textContent();
    await firstItem.click();
    await page.waitForTimeout(1500);
    state = await extractSidebarState(page);
    const activeItems = state.sections.flatMap((s) =>
      s.items.filter((i) => i.active).map((i) => ({ section: s.label, ...i }))
    );
    const activeSections = state.sections.filter((s) => s.isActive);
    lines.push(`- Clicked: \`${label}\``);
    lines.push(`- Active sections: ${activeSections.map((s) => s.label).join(', ') || 'NONE'}`);
    lines.push(`- Active items: ${activeItems.length}`);
    for (const a of activeItems) {
      lines.push(`  - [${a.section}] ${a.label} → ${a.href}`);
    }
    lines.push('');
    lines.push(`**Active item visual:**`);
    lines.push(`| Property | Value |`);
    lines.push(`|---|---|`);
    lines.push(`| Active item bg | ${state.visual.activeItemBg} |`);
    lines.push(`| Active item color | ${state.visual.activeItemColor} |`);
    lines.push(`| Active item weight | ${state.visual.activeItemFontWeight} |`);
    lines.push('');
    await page.locator('.v3-sidebar').screenshot({ path: path.join(OUT_DIR, 'full-super_admin-active.png') });
    lines.push(`Screenshot: \`full-super_admin-active.png\``);
  } else {
    lines.push('> No nav items available');
  }
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── Summary findings ───
  lines.push(`## Audit Summary`);
  lines.push('');
  lines.push(`### Screenshots captured:`);
  const screenshots = fs.readdirSync(OUT_DIR).filter((f) => f.startsWith('full-') && f.endsWith('.png'));
  for (const s of screenshots.sort()) {
    lines.push(`- \`${s}\``);
  }
  lines.push('');

  fs.writeFileSync(REPORT, lines.join('\n'));
  console.log(`\n✅ Full report: ${REPORT}`);
  console.log(`📸 Screenshots: ${screenshots.length} files in ${OUT_DIR}`);

  await browser.close();
}

run().catch((err) => {
  console.error('❌ Audit failed:', err);
  process.exit(1);
});
