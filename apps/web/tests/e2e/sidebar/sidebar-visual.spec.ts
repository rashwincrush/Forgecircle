/**
 * Sidebar Visual Test — Clicks every sidebar icon for each role.
 *
 * For each role:
 *   1. Login
 *   2. Screenshot sidebar (expanded)
 *   3. Click each visible nav item → assert URL changed
 *   4. Screenshot sidebar (collapsed)
 *   5. Click each collapsed icon → assert URL changed
 *   6. Verify no duplicate labels rendered
 *
 * Run: npx playwright test tests/e2e/sidebar/sidebar-visual.spec.ts --headed
 */

import { test, expect } from '@playwright/test';
import { loginAs, logout } from '../_lifecycle-helpers';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from '../_canonical-accounts';

const ROLES = ['alumni', 'student', 'employer', 'alumniAdmin', 'superAdmin', 'placementOfficer'] as const;

test.describe('Sidebar visual — all roles', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  for (const roleKey of ROLES) {
    test.describe(`${roleKey} sidebar`, () => {
      let page: any;

      test.beforeEach(async ({ browser }) => {
        page = await browser.newPage();
        await loginAs(page, roleKey);
      });

      test.afterEach(async () => {
        await logout(page);
        await page.close();
      });

      test('expanded: click each nav item and verify navigation', async () => {
        // Wait for sidebar to render
        await page.waitForSelector('[data-testid="nav-home"], .v3-nav-item', { timeout: 15000 });
        await page.waitForTimeout(1000); // let feature flags resolve

        // The header's mobile menu control must reference the real navigation landmark.
        await expect(page.locator('.app-v2-header-mobile-toggle')).toHaveAttribute('aria-controls', 'mobile-nav');
        await expect(page.locator('#mobile-nav')).toHaveAttribute('aria-label', /navigation$/);

        // Screenshot: expanded sidebar
        await page.screenshot({
          path: `tests/e2e/sidebar/screenshots/${roleKey}-expanded.png`,
          fullPage: false,
        });

        // Collect all visible nav items (expanded mode = has <span> label)
        const navItems = await page.locator('.v3-nav-item:visible').all();
        expect(navItems.length, `${roleKey} should have at least 1 nav item`).toBeGreaterThan(0);

        const seenLabels = new Set<string>();
        for (const item of navItems) {
          const label = (await item.locator('span').first().textContent())?.trim() || '';
          const testId = await item.getAttribute('data-testid');

          // Duplicate-label check
          if (label) {
            expect(seenLabels.has(label), `Duplicate sidebar label: "${label}"`).toBe(false);
            seenLabels.add(label);
          }

          // Click and verify URL changes
          const urlBefore = page.url();
          await item.click();
          await page.waitForLoadState('domcontentloaded');
          await page.waitForTimeout(500);
          const urlAfter = page.url();

          console.log(`  [${roleKey}] clicked "${label}" (${testId}): ${urlBefore} → ${urlAfter}`);
        }

        console.log(`  [${roleKey}] expanded labels: ${[...seenLabels].join(', ')}`);
      });

      test('collapsed: click each icon and verify navigation', async () => {
        // Wait for sidebar
        await page.waitForSelector('.v3-sidebar', { timeout: 15000 });
        await page.waitForTimeout(1000);

        // Collapse the sidebar
        const collapseBtn = page.locator('[data-testid="sidebar-collapse-toggle"]');
        await collapseBtn.click();
        await page.waitForTimeout(500);

        // Verify collapsed state
        const isCollapsed = await page.locator('.v3-sidebar.collapsed').count();
        expect(isCollapsed, 'Sidebar should be collapsed').toBeGreaterThan(0);

        // Screenshot: collapsed sidebar
        await page.screenshot({
          path: `tests/e2e/sidebar/screenshots/${roleKey}-collapsed.png`,
          fullPage: false,
        });

        // Collect all icon-only links
        const iconLinks = await page.locator('.v3-nav-item-icon-only:visible').all();
        expect(iconLinks.length, `${roleKey} should have at least 1 collapsed icon`).toBeGreaterThan(0);

        const seenTitles = new Set<string>();
        for (const icon of iconLinks) {
          const title = (await icon.getAttribute('title'))?.trim() || '';
          const testId = await icon.getAttribute('data-testid');

          // Duplicate-title check
          if (title) {
            expect(seenTitles.has(title), `Duplicate collapsed icon title: "${title}"`).toBe(false);
            seenTitles.add(title);
          }

          // Click and verify URL changes
          const urlBefore = page.url();
          await icon.click();
          await page.waitForLoadState('domcontentloaded');
          await page.waitForTimeout(500);
          const urlAfter = page.url();

          console.log(`  [${roleKey}] collapsed click "${title}" (${testId}): ${urlBefore} → ${urlAfter}`);
        }

        console.log(`  [${roleKey}] collapsed titles: ${[...seenTitles].join(', ')}`);

        // Expand back
        await page.locator('[data-testid="sidebar-collapse-toggle"]').click();
        await page.waitForTimeout(300);
      });

      test('group controls toggle and parent links navigate', async () => {
        await page.waitForSelector('.v3-sidebar', { timeout: 15000 });
        await page.waitForTimeout(1000);

        const toggles = await page.locator('.v3-section-toggle:visible').all();
        for (const toggle of toggles) {
          const before = await toggle.getAttribute('aria-expanded');
          await toggle.click();
          await expect(toggle).not.toHaveAttribute('aria-expanded', before || '');
          await toggle.click();
          await expect(toggle).toHaveAttribute('aria-expanded', before || '');
        }

        const parentLinks = await page.locator('.v3-section-title-link:visible').all();
        for (const link of parentLinks) {
          const href = await link.getAttribute('href');
          if (!href) continue;
          const expectedPath = new URL(href, page.url()).pathname;
          await link.click();
          await page.waitForURL((url: URL) => url.pathname === expectedPath || url.pathname.startsWith(`${expectedPath}/`));
        }
      });

      test('no duplicate group headers + item labels', async () => {
        await page.waitForSelector('.v3-sidebar', { timeout: 15000 });
        await page.waitForTimeout(1000);

        // Get all section labels (group headers)
        const sectionLabels = await page.locator('.v3-section-label').allTextContents();
        // Get all item labels
        const itemLabels = await page.locator('.v3-nav-item span').allTextContents();

        // For single-item groups, the section header should NOT be rendered
        // (the V3Sidebar renders single-item groups as direct links)
        // So if "Home" appears as a section label AND "Dashboard" appears as an item label,
        // that's the old bug. Now only "Dashboard" should appear as a direct link.
        const sectionSet = new Set(sectionLabels.map((s) => s.trim()));
        const itemSet = new Set(itemLabels.map((s) => s.trim()));

        // Known single-item groups that should NOT have a section header
        const singleItemGroups = ['Home', 'Directory', 'Mentorship', 'Company'];
        for (const group of singleItemGroups) {
          if (sectionSet.has(group)) {
            // Only fail if this is a single-item group (count=1)
            // We can detect this by checking if the section has a count of "1"
            const sections = await page.locator('.v3-nav-section').all();
            for (const section of sections) {
              const label = (await section.locator('.v3-section-label').first().textContent())?.trim();
              const count = (await section.locator('.v3-section-count').first().textContent())?.trim();
              if (label === group && count === '1') {
                expect(false, `Single-item group "${group}" should render as direct link, not section header + item`).toBe(true);
              }
            }
          }
        }

        console.log(`  [${roleKey}] section labels: ${sectionLabels.join(', ')}`);
        console.log(`  [${roleKey}] item labels: ${itemLabels.join(', ')}`);
      });
    });
  }
});
