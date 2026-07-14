/**
 * audit-sidebar-visual.mjs
 * Captures sidebar screenshots across all 6 roles in dev-bypass mode.
 * Output: apps/reports/sidebar-audit/<role>.png
 */
import { chromium } from 'playwright';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const OUT_DIR = path.resolve(__dirname, '../../reports/sidebar-audit');

const BASE = 'http://localhost:3001';
const ROLES = [
  { id: 'alumni', label: 'Alumni' },
  { id: 'student', label: 'Student' },
  { id: 'employer', label: 'Employer' },
  { id: 'placement_officer', label: 'Placement Officer' },
  { id: 'admin', label: 'Admin' },
  { id: 'super_admin', label: 'Super Admin' },
];

async function run() {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 2,
  });
  const page = await context.newPage();

  // 1. Navigate to app — dev bypass auto-activates and seeds super_admin
  console.log('→ Loading app (dev bypass should auto-seed super_admin)...');
  await page.goto(BASE, { waitUntil: 'networkidle' });
  // Give the app a moment to seed mock auth + render the shell
  await page.waitForTimeout(2500);

  // Make sure we're on a dashboard route (not login)
  const url = page.url();
  console.log('  Current URL:', url);
  if (url.includes('/login')) {
    // Force-enable dev bypass and reload
    await page.evaluate(() => {
      localStorage.removeItem('FC_DEV_BYPASS_AUTH');
      localStorage.setItem('FC_DEV_BYPASS_ROLE', 'super_admin');
    });
    await page.goto(BASE, { waitUntil: 'networkidle' });
    await page.waitForTimeout(2500);
    console.log('  After re-bypass URL:', page.url());
  }

  // 2. For each role, switch + capture sidebar
  for (const role of ROLES) {
    console.log(`\n→ Switching to role: ${role.label} (${role.id})`);

    // Set role in localStorage then reload (most reliable)
    await page.evaluate((r) => {
      localStorage.setItem('FC_DEV_BYPASS_ROLE', r);
      // Ensure bypass is not disabled
      if (localStorage.getItem('FC_DEV_BYPASS_AUTH') === '0') {
        localStorage.removeItem('FC_DEV_BYPASS_AUTH');
      }
    }, role.id);

    await page.goto(`${BASE}/dashboard`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);

    // Try clicking the DevRoleSwitcher button as a backup
    const switchBtn = await page.locator(`[data-testid="dev-role-switch-${role.id}"]`).count();
    if (switchBtn > 0) {
      await page.locator(`[data-testid="dev-role-switch-${role.id}"]`).click();
      await page.waitForTimeout(1500);
    }

    // Verify sidebar is present
    const sidebarVisible = await page.locator('.v3-sidebar').count();
    if (sidebarVisible === 0) {
      console.log(`  ⚠️  No .v3-sidebar found for ${role.id}. Skipping screenshot.`);
      // Capture full page anyway for debugging
      await page.screenshot({
        path: path.join(OUT_DIR, `${role.id}-full.png`),
        fullPage: false,
      });
      continue;
    }

    // Capture just the sidebar element
    const sidebar = page.locator('.v3-sidebar');
    await sidebar.screenshot({
      path: path.join(OUT_DIR, `${role.id}.png`),
    });
    console.log(`  ✓ Saved ${role.id}.png`);

    // Also capture the full shell for context
    await page.screenshot({
      path: path.join(OUT_DIR, `${role.id}-shell.png`),
      fullPage: false,
    });

    // Log the visible nav groups for evidence
    const groups = await page.locator('.v3-nav-section .v3-section-label').allTextContents();
    const items = await page.locator('.v3-nav-item span').allTextContents();
    console.log(`  Groups: ${JSON.stringify(groups)}`);
    console.log(`  Items (${items.length}): ${JSON.stringify(items)}`);
  }

  // 3. Capture night mode for super_admin
  console.log('\n→ Capturing Night Mode (super_admin)...');
  await page.evaluate(() => {
    localStorage.setItem('FC_DEV_BYPASS_ROLE', 'super_admin');
    if (localStorage.getItem('FC_DEV_BYPASS_AUTH') === '0') {
      localStorage.removeItem('FC_DEV_BYPASS_AUTH');
    }
  });
  await page.goto(`${BASE}/dashboard`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(2000);

  // Toggle night mode via body class
  await page.evaluate(() => {
    document.body.classList.add('night');
  });
  await page.waitForTimeout(500);
  const sidebar = page.locator('.v3-sidebar');
  if (await sidebar.count() > 0) {
    await sidebar.screenshot({ path: path.join(OUT_DIR, 'super_admin-night.png') });
    console.log('  ✓ Saved super_admin-night.png');
  }

  // 4. Capture Linear Blue accent (p3) for super_admin light mode
  console.log('→ Capturing Linear Blue accent (super_admin, light)...');
  await page.evaluate(() => {
    document.body.classList.remove('night');
    document.body.classList.remove('theme-accent-p1', 'theme-accent-p6');
    document.body.classList.add('theme-accent-p3');
  });
  await page.waitForTimeout(500);
  if (await sidebar.count() > 0) {
    await sidebar.screenshot({ path: path.join(OUT_DIR, 'super_admin-accent-p3.png') });
    console.log('  ✓ Saved super_admin-accent-p3.png');
  }

  // 5. Capture Corporate Navy accent (p6)
  console.log('→ Capturing Corporate Navy accent (super_admin, light)...');
  await page.evaluate(() => {
    document.body.classList.remove('theme-accent-p3');
    document.body.classList.add('theme-accent-p6');
  });
  await page.waitForTimeout(500);
  if (await sidebar.count() > 0) {
    await sidebar.screenshot({ path: path.join(OUT_DIR, 'super_admin-accent-p6.png') });
    console.log('  ✓ Saved super_admin-accent-p6.png');
  }

  // 6. Capture search-filtered state for super_admin
  console.log('→ Capturing search-filtered state (super_admin)...');
  await page.evaluate(() => {
    document.body.classList.remove('theme-accent-p6');
    document.body.classList.add('theme-accent-p1');
  });
  await page.waitForTimeout(300);
  const searchInput = page.locator('.v3-search-input');
  if (await searchInput.count() > 0) {
    await searchInput.fill('users');
    await page.waitForTimeout(500);
    await sidebar.screenshot({ path: path.join(OUT_DIR, 'super_admin-search.png') });
    console.log('  ✓ Saved super_admin-search.png');
    await searchInput.fill('');
  }

  // 7. Capture active state — click a nav item
  console.log('→ Capturing active nav item state (super_admin)...');
  const firstNavItem = page.locator('.v3-nav-item').first();
  if (await firstNavItem.count() > 0) {
    await firstNavItem.click();
    await page.waitForTimeout(1000);
    await sidebar.screenshot({ path: path.join(OUT_DIR, 'super_admin-active-item.png') });
    console.log('  ✓ Saved super_admin-active-item.png');
  }

  await browser.close();
  console.log('\n✅ All sidebar screenshots captured to:', OUT_DIR);
}

run().catch((err) => {
  console.error('❌ Audit failed:', err);
  process.exit(1);
});
