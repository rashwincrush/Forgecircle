/**
 * audit-sidebar-verify.mjs
 * Post-fix verification: runs the same audit as audit-sidebar-full.mjs
 * but WITHOUT mocking Supabase routes — the dev bypass flag seeding in
 * usePayments.js should now return all flags natively.
 *
 * Verifies:
 * 1. P0: Night mode + accent picker CSS variables cascade correctly
 * 2. P1: Placement Officer sees Communities (Events + Groups)
 * 3. P1: Dev bypass seeds feature flags (sidebar not empty)
 * 4. P2: Search matches paths + group labels
 */
import { chromium } from 'playwright';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const OUT_DIR = path.resolve(__dirname, '../../reports/sidebar-audit');
const REPORT = path.join(OUT_DIR, 'sidebar-verify-report.md');

const BASE = 'http://localhost:3001';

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

    const sbCs = getComputedStyle(sb);
    const brandMark = sb.querySelector('.v3-brand-mark');
    const brandMarkCs = brandMark ? getComputedStyle(brandMark) : null;
    const brandName = sb.querySelector('.v3-brand-name');
    const brandSub = sb.querySelector('.v3-brand-subtitle');
    const search = sb.querySelector('.v3-sidebar-search');
    const searchCs = search ? getComputedStyle(search) : null;
    const nav = sb.querySelector('.v3-sidebar-nav');
    const activeItem = sb.querySelector('.v3-nav-item.active');
    const activeItemCs = activeItem ? getComputedStyle(activeItem) : null;

    const sections = Array.from(sb.querySelectorAll('.v3-nav-section')).map((sec) => {
      const label = sec.querySelector('.v3-section-label')?.textContent?.trim();
      const count = sec.querySelector('.v3-section-count')?.textContent?.trim();
      const isActive = sec.querySelector('.v3-nav-section-header')?.classList.contains('active');
      const items = Array.from(sec.querySelectorAll('.v3-nav-item')).map((item) => ({
        label: item.querySelector('span')?.textContent?.trim(),
        active: item.classList.contains('active'),
        danger: item.classList.contains('danger'),
        href: item.getAttribute('href'),
      }));
      return { label, count, isActive, items };
    });

    const navScroll = nav ? {
      scrollHeight: nav.scrollHeight,
      clientHeight: nav.clientHeight,
      scrollable: nav.scrollHeight > nav.clientHeight,
    } : null;

    const cssVars = {
      '--fc-sidebar': sbCs.getPropertyValue('--fc-sidebar').trim(),
      '--fc-primary': sbCs.getPropertyValue('--fc-primary').trim(),
      '--fc-sidebar-text': sbCs.getPropertyValue('--fc-sidebar-text').trim(),
      '--fc-sidebar-text-active': sbCs.getPropertyValue('--fc-sidebar-text-active').trim(),
      '--fc-divider': sbCs.getPropertyValue('--fc-divider').trim(),
      '--fc-bg': sbCs.getPropertyValue('--fc-bg').trim(),
      '--fc-surface': sbCs.getPropertyValue('--fc-surface').trim(),
      '--fc-border': sbCs.getPropertyValue('--fc-border').trim(),
      '--fc-text-heading': sbCs.getPropertyValue('--fc-text-heading').trim(),
      '--fc-text-body': sbCs.getPropertyValue('--fc-text-body').trim(),
      '--sb-bg': sbCs.getPropertyValue('--sb-bg').trim(),
      '--sb-accent': sbCs.getPropertyValue('--sb-accent').trim(),
      '--sb-text': sbCs.getPropertyValue('--sb-text').trim(),
      '--app-bg': sbCs.getPropertyValue('--app-bg').trim(),
      '--app-surface': sbCs.getPropertyValue('--app-surface').trim(),
    };

    return {
      present: true,
      brand: {
        name: brandName?.textContent?.trim(),
        subtitle: brandSub?.textContent?.trim(),
      },
      sections,
      navScroll,
      visual: {
        sidebarBg: sbCs.backgroundColor,
        sidebarColor: sbCs.color,
        brandMarkBg: brandMarkCs?.backgroundColor,
        brandMarkColor: brandMarkCs?.color,
        searchBg: searchCs?.backgroundColor,
        activeItemBg: activeItemCs?.backgroundColor,
        activeItemColor: activeItemCs?.color,
      },
      cssVars,
      bodyClasses: Array.from(document.body.classList),
      url: window.location.href,
    };
  });
}

async function setupPage(page, roleId, theme) {
  await page.goto(BASE, { waitUntil: 'domcontentloaded' });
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
  await page.waitForTimeout(3000);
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
  const page = await context.newPage();

  const lines = [];
  lines.push('# V3 Sidebar Post-Fix Verification Report');
  lines.push(`Generated: ${new Date().toISOString()}`);
  lines.push(`URL: ${BASE}`);
  lines.push(`Note: NO Supabase route mocking — dev bypass flag seeding should work natively`);
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── Verification 1: All 6 roles render sidebar with nav items ───
  lines.push(`## Verification 1: All Roles Render Nav Items (Dev Bypass Flags)`);
  lines.push('');
  lines.push(`| Role | Sections | Items | Status |`);
  lines.push(`|------|----------|-------|--------|`);

  const roleResults = {};
  for (const role of ROLES) {
    console.log(`→ ${role.label}`);
    await setupPage(page, role.id, { mode: 'light', accent: 'p1' });
    const state = await extractSidebarState(page);
    const totalItems = state.present ? state.sections.reduce((n, s) => n + s.items.length, 0) : 0;
    const status = totalItems > 0 ? 'PASS' : 'FAIL';
    roleResults[role.id] = { state, totalItems, sections: state.sections?.length || 0 };
    lines.push(`| ${role.label} | ${state.sections?.length || 0} | ${totalItems} | ${status} |`);

    if (state.present && state.sections.length > 0) {
      await page.locator('.v3-sidebar').screenshot({
        path: path.join(OUT_DIR, `verify-${role.id}-light.png`),
      });
    }
  }
  lines.push('');

  // ─── Verification 2: Placement Officer sees Communities ───
  lines.push(`## Verification 2: Placement Officer Sees Communities`);
  lines.push('');
  const poState = roleResults['placement_officer'].state;
  const poCommunities = poState.sections?.find((s) => s.label === 'Communities');
  if (poCommunities) {
    const hasEvents = poCommunities.items.some((i) => i.label === 'Events');
    const hasGroups = poCommunities.items.some((i) => i.label === 'Groups');
    lines.push(`- Communities section: **FOUND** (${poCommunities.items.length} items)`);
    lines.push(`- Events: ${hasEvents ? 'PASS' : 'FAIL'}`);
    lines.push(`- Groups: ${hasGroups ? 'PASS' : 'FAIL'}`);
    lines.push(`- Items: ${poCommunities.items.map((i) => i.label).join(', ')}`);
  } else {
    lines.push(`- Communities section: **NOT FOUND** — FAIL`);
    lines.push(`- PO sections: ${poState.sections?.map((s) => s.label).join(', ') || 'none'}`);
  }
  lines.push('');

  // Full PO section listing
  lines.push(`### Placement Officer Full Nav`);
  if (poState.sections) {
    for (const sec of poState.sections) {
      lines.push(`- **${sec.label}** (${sec.items.length}): ${sec.items.map((i) => i.label).join(', ')}`);
    }
  }
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── Verification 3: Night mode CSS variables cascade ───
  lines.push(`## Verification 3: Night Mode CSS Variable Cascade`);
  lines.push('');
  const themes = [
    { name: 'Light + Pure Black (p1)', mode: 'light', accent: 'p1' },
    { name: 'Night + Pure Black (p1)', mode: 'night', accent: 'p1' },
    { name: 'Light + Linear Blue (p3)', mode: 'light', accent: 'p3' },
    { name: 'Night + Linear Blue (p3)', mode: 'night', accent: 'p3' },
    { name: 'Light + Corporate Navy (p6)', mode: 'light', accent: 'p6' },
    { name: 'Night + Corporate Navy (p6)', mode: 'night', accent: 'p6' },
  ];

  lines.push(`| Theme | --fc-sidebar | --fc-primary | --sb-bg | --sb-accent | Sidebar bg | Brand mark bg | Status |`);
  lines.push(`|-------|-------------|-------------|---------|-----------|------------|---------------|--------|`);

  for (const theme of themes) {
    console.log(`→ ${theme.name}`);
    await setupPage(page, 'super_admin', { mode: theme.mode, accent: theme.accent });
    const state = await extractSidebarState(page);
    const v = state.cssVars;
    const isNight = theme.mode === 'night';

    // P0 verification: --fc-sidebar should match --sb-bg (not stay at #f8fafc in night)
    const fcSidebarMatchesSbBg = v['--fc-sidebar'] === v['--sb-bg'];
    // --fc-primary should match --sb-accent
    const fcPrimaryMatchesSbAccent = v['--fc-primary'] === v['--sb-accent'];
    // In night, sidebar bg should be dark (#0f172a)
    const nightSidebarDark = !isNight || v['--fc-sidebar'] === '#0f172a';
    // Accent should change brand mark
    const accentCorrect = v['--fc-primary'] === v['--sb-accent'];

    const allPass = fcSidebarMatchesSbBg && fcPrimaryMatchesSbAccent && nightSidebarDark && accentCorrect;
    const status = allPass ? 'PASS' : 'FAIL';

    lines.push(`| ${theme.name} | ${v['--fc-sidebar']} | ${v['--fc-primary']} | ${v['--sb-bg']} | ${v['--sb-accent']} | ${state.visual.sidebarBg} | ${state.visual.brandMarkBg} | ${status} |`);

    await page.locator('.v3-sidebar').screenshot({
      path: path.join(OUT_DIR, `verify-super_admin-${theme.mode}-${theme.accent}.png`),
    });
  }
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── Verification 4: Search matches paths + group labels ───
  lines.push(`## Verification 4: Search Matches Paths + Group Labels`);
  lines.push('');
  await setupPage(page, 'super_admin', { mode: 'light', accent: 'p1' });
  const searchInput = page.locator('.v3-search-input');
  if (await searchInput.count() > 0) {
    const queries = [
      { q: 'users', expectMatch: true, desc: 'label match' },
      { q: 'admin', expectMatch: true, desc: 'path match (new)' },
      { q: 'placement', expectMatch: true, desc: 'group label + item label' },
      { q: 'events', expectMatch: true, desc: 'label match' },
      { q: 'people', expectMatch: true, desc: 'group label match (new)' },
      { q: 'analytics', expectMatch: true, desc: 'group label match' },
      { q: 'xyz', expectMatch: false, desc: 'no match' },
    ];

    lines.push(`| Query | Expected | Sections | Items | Status | Description |`);
    lines.push(`|-------|----------|----------|-------|--------|-------------|`);

    for (const { q, expectMatch, desc } of queries) {
      await searchInput.fill(q);
      await page.waitForTimeout(400);
      const state = await extractSidebarState(page);
      const totalItems = state.sections.reduce((n, s) => n + s.items.length, 0);
      const hasResults = totalItems > 0;
      const pass = hasResults === expectMatch;
      lines.push(`| "${q}" | ${expectMatch ? 'results' : 'empty'} | ${state.sections.length} | ${totalItems} | ${pass ? 'PASS' : 'FAIL'} | ${desc} |`);

      if (hasResults) {
        for (const sec of state.sections) {
          lines.push(`  → ${sec.label}: ${sec.items.map((i) => i.label).join(', ')}`);
        }
      }
    }
    await searchInput.fill('');
  }
  lines.push('');
  lines.push('---');
  lines.push('');

  // ─── Verification 5: Full role nav comparison ───
  lines.push(`## Verification 5: Full Role Navigation Comparison`);
  lines.push('');
  for (const role of ROLES) {
    const r = roleResults[role.id];
    lines.push(`### ${role.label} (\`${role.id}\`) — ${r.sections} sections, ${r.totalItems} items`);
    if (r.state.sections) {
      for (const sec of r.state.sections) {
        lines.push(`- **${sec.label}** (${sec.items.length}): ${sec.items.map((i) => `${i.label}${i.danger ? ' [DANGER]' : ''}`).join(', ')}`);
      }
    }
    lines.push('');
  }
  lines.push('---');
  lines.push('');

  // ─── Summary ───
  lines.push(`## Summary`);
  lines.push('');
  const allRolesPass = Object.values(roleResults).every((r) => r.totalItems > 0);
  const poPass = !!poCommunities && poCommunities.items.some((i) => i.label === 'Events') && poCommunities.items.some((i) => i.label === 'Groups');
  lines.push(`| Fix | Status |`);
  lines.push(`|-----|--------|`);
  lines.push(`| P0: Night mode + accent CSS cascade | ${'See theme table above'} |`);
  lines.push(`| P1: Placement Officer sees Communities | ${poPass ? 'PASS' : 'FAIL'} |`);
  lines.push(`| P1: Dev bypass seeds feature flags | ${allRolesPass ? 'PASS' : 'FAIL'} |`);
  lines.push(`| P2: Search matches paths + group labels | ${'See search table above'} |`);
  lines.push('');

  const screenshots = fs.readdirSync(OUT_DIR).filter((f) => f.startsWith('verify-') && f.endsWith('.png'));
  lines.push(`### Verification Screenshots (${screenshots.length})`);
  for (const s of screenshots.sort()) {
    lines.push(`- \`${s}\``);
  }
  lines.push('');

  fs.writeFileSync(REPORT, lines.join('\n'));
  console.log(`\n✅ Report: ${REPORT}`);
  console.log(`📸 Screenshots: ${screenshots.length}`);

  await browser.close();
}

run().catch((err) => {
  console.error('❌ Verification failed:', err);
  process.exit(1);
});
