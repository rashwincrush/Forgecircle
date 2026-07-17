/**
 * Visual Consistency Test — Document UI inconsistencies across pages
 *
 * For each major page:
 *   1. Navigate to page
 *   2. Screenshot full page
 *   3. Capture component-level screenshots
 *   4. Audit for visual inconsistencies
 *   5. Document specific issues found
 *
 * Run: npx playwright test tests/e2e/visual-inconsistency/visual-consistency.spec.ts --headed
 */

import { test, expect } from '@playwright/test';
import { loginAs, logout } from '../_lifecycle-helpers';
import { CANONICAL_PASSWORD } from '../_canonical-accounts';

const PAGES = [
  { name: 'Student Dashboard', path: '/student-dashboard', role: 'student' },
  { name: 'Alumni Dashboard', path: '/alumni-dashboard', role: 'alumni' },
  { name: 'Employer Dashboard', path: '/employer-dashboard', role: 'employer' },
  { name: 'Super Admin Dashboard', path: '/super-admin-dashboard', role: 'superAdmin' },
  { name: 'Directory', path: '/directory', role: 'alumni' },
  { name: 'Jobs', path: '/jobs?source=campus', role: 'student' },
  { name: 'Mentorship', path: '/mentorship', role: 'alumni' },
  { name: 'Events', path: '/events', role: 'student' },
] as const;

test.describe('Visual Consistency Audit', () => {
  test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  for (const page of PAGES) {
    test.describe(`${page.name}`, () => {
      let browserPage: any;

      test.beforeEach(async ({ browser }) => {
        browserPage = await browser.newPage();
        await loginAs(browserPage, page.role);
        await browserPage.goto(`http://localhost:3000${page.path}`);
        await browserPage.waitForLoadState('domcontentloaded');
        await browserPage.waitForTimeout(2000); // Let animations settle
      });

      test.afterEach(async () => {
        await logout(browserPage);
        await browserPage.close();
      });

      test('full page screenshot', async () => {
        await browserPage.screenshot({
          path: `tests/e2e/visual-inconsistency/screenshots/${page.name.toLowerCase().replace(/\s+/g, '-')}-full.png`,
          fullPage: true,
        });
      });

      test('component audit - headers and navigation', async () => {
        // Screenshot header area
        const header = browserPage.locator('.v3-dashboard-header, header, .page-header').first();
        if (await header.count() > 0) {
          await header.screenshot({
            path: `tests/e2e/visual-inconsistency/screenshots/${page.name.toLowerCase().replace(/\s+/g, '-')}-header.png`,
          });
        }

        // Screenshot sidebar
        const sidebar = browserPage.locator('.v3-sidebar, .sidebar, nav').first();
        if (await sidebar.count() > 0) {
          await sidebar.screenshot({
            path: `tests/e2e/visual-inconsistency/screenshots/${page.name.toLowerCase().replace(/\s+/g, '-')}-sidebar.png`,
          });
        }
      });

      test('component audit - cards and content areas', async () => {
        // Screenshot cards
        const cards = browserPage.locator('.fc-card, .card, [class*="card"]').first();
        if (await cards.count() > 0) {
          await cards.screenshot({
            path: `tests/e2e/visual-inconsistency/screenshots/${page.name.toLowerCase().replace(/\s+/g, '-')}-card.png`,
          });
        }

        // Screenshot buttons
        const buttons = browserPage.locator('button, .btn, [class*="button"]').first();
        if (await buttons.count() > 0) {
          await buttons.screenshot({
            path: `tests/e2e/visual-inconsistency/screenshots/${page.name.toLowerCase().replace(/\s+/g, '-')}-button.png`,
          });
        }

        // Screenshot forms/inputs
        const forms = browserPage.locator('input, textarea, select, .form-control').first();
        if (await forms.count() > 0) {
          await forms.screenshot({
            path: `tests/e2e/visual-inconsistency/screenshots/${page.name.toLowerCase().replace(/\s+/g, '-')}-form.png`,
          });
        }
      });

      test('visual inconsistency audit', async () => {
        const issues = [];

        // Check for mixed color schemes
        const elements = await browserPage.locator('*').all();
        const colorMap = new Map();

        for (const el of elements.slice(0, 50)) { // Check first 50 elements
          const styles = await el.evaluate((element: Element) => {
            const computed = window.getComputedStyle(element);
            return {
              bg: computed.backgroundColor,
              color: computed.color,
              border: computed.borderColor,
              display: computed.display,
            };
          });

          if (styles.display !== 'none' && styles.display !== 'hidden') {
            const key = `${styles.bg}-${styles.color}`;
            colorMap.set(key, (colorMap.get(key) || 0) + 1);
          }
        }

        // Check for too many color combinations
        if (colorMap.size > 10) {
          issues.push(`Too many color combinations: ${colorMap.size} unique styles`);
        }

        // Check for hardcoded colors
        const hardcodedColors = await browserPage.locator('*').evaluateAll((elements: Element[]) => {
          return elements.filter(el => {
            const style = el.getAttribute('style') || '';
            return style.includes('#') && (style.includes('background') || style.includes('color'));
          }).length;
        });

        if (hardcodedColors > 0) {
          issues.push(`${hardcodedColors} elements with hardcoded colors`);
        }

        // Check for inconsistent spacing
        const inconsistentSpacing = await browserPage.locator('*').evaluateAll((elements: Element[]) => {
          const margins = new Set();
          const paddings = new Set();
          
          elements.slice(0, 30).forEach(el => {
            const style = window.getComputedStyle(el);
            if (style.display !== 'none') {
              margins.add(style.margin);
              paddings.add(style.padding);
            }
          });

          return { margins: margins.size, paddings: paddings.size };
        });

        if (inconsistentSpacing.margins > 15 || inconsistentSpacing.paddings > 15) {
          issues.push(`Inconsistent spacing: ${inconsistentSpacing.margins} margins, ${inconsistentSpacing.paddings} paddings`);
        }

        console.log(`  [${page.name}] Issues found: ${issues.length}`);
        issues.forEach(issue => console.log(`    - ${issue}`));

        // Write issues to file
        await browserPage.evaluate((data: {pageName: string, issuesList: string[]}) => {
          const content = `# ${data.pageName} - Visual Issues\n\n${data.issuesList.map(i => `- ${i}`).join('\n')}`;
          console.log(content); // Log to console instead of download
        }, {pageName: page.name, issuesList: issues});
      });
    });
  }
});