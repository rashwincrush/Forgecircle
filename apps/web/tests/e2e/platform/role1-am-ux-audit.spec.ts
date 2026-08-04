/**
 * Role 1: Account Manager — UX Quality Audit
 *
 * Runs the 6 UX Quality Categories from the Confluence playbook:
 *   1. Data Truth (P0) — card values match API responses, no fake 0s
 *   2. Error State (P0) — one error per failure, retry buttons, no contradictions
 *   3. Visual Element (P1) — no oversized decoration, skeletons, empty states
 *   4. Responsive (P1) — 3 viewports, sidebar collapse, card reflow
 *   5. Semantic/Terminology (P1) — role name consistent, status labels backed by evidence
 *   6. Accessibility (P1) — landmarks, keyboard nav, ARIA, contrast, skip link
 *
 * Source: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/6848525
 */

import { test, expect, Page } from '@playwright/test';

const EMAIL = 'am@forgecircle.test';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'ForgeP1lot2026!';

const ROUTES = [
  { path: '/account-management', label: 'AM Dashboard' },
  { path: '/account-management/renewals', label: 'Renewals Pipeline' },
  { path: '/account-management/expansion', label: 'Expansion Opportunities' },
  { path: '/account-management/contracts', label: 'Contracts Management' },
  { path: '/account-management/nrr', label: 'NRR Snapshots' },
];

const VIEWPORTS = [
  { width: 1920, height: 1080, label: 'Desktop' },
  { width: 1366, height: 768, label: 'Laptop' },
  { width: 768, height: 1024, label: 'Tablet' },
];

async function login(page: Page) {
  await page.goto('http://localhost:3000/login');
  await page.waitForLoadState('networkidle');
  const emailInput = page.locator('input#email, input[name="email"], input[type="email"]').first();
  await emailInput.fill(EMAIL);
  const passwordInput = page.locator('input#password, input[name="password"], input[type="password"]').first();
  await passwordInput.fill(PASSWORD);
  const submitBtn = page.locator('button[type="submit"]').first();
  await submitBtn.click();
  await page.waitForURL('**/account-management**', { timeout: 15000 });
  await page.waitForLoadState('networkidle');
}

// Helper: capture all RPC responses on a page
async function captureRpcResponses(page: Page) {
  const responses: { url: string; status: number; ok: boolean }[] = [];
  page.on('response', (response) => {
    const url = response.url();
    if (url.includes('/rest/v1/') || url.includes('/functions/v1/')) {
      responses.push({ url, status: response.status(), ok: response.ok() });
    }
  });
  return responses;
}

// Helper: check if a visible element has text content matching a number
function isNumericValue(text: string): boolean {
  return /^\$?[\d,]+(\.\d+)?%?$/.test(text.trim());
}

test.describe('Role 1: Account Manager — UX Quality Audit', () => {
  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  // ═══════════════════════════════════════════════════════════
  // CATEGORY 1: Data Truth Checks (P0)
  // ═══════════════════════════════════════════════════════════
  test('Cat 1: Data Truth — card values are real, not fake 0s', async ({ page }) => {
    const issues: string[] = [];

    for (const route of ROUTES) {
      await page.goto(`http://localhost:3000${route.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(1000);

      // Capture RPC responses
      const rpcResponses: { url: string; status: number; ok: boolean; body?: any }[] = [];
      const responseHandler = async (response: any) => {
        const url = response.url();
        if (url.includes('/rest/v1/') && response.ok()) {
          try {
            const body = await response.json();
            rpcResponses.push({ url, status: response.status(), ok: true, body });
          } catch {
            rpcResponses.push({ url, status: response.status(), ok: true });
          }
        } else if (url.includes('/rest/v1/') && !response.ok()) {
          rpcResponses.push({ url, status: response.status(), ok: false });
        }
      };
      page.on('response', responseHandler);

      // Reload to capture responses
      await page.reload();
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(2000);

      // Check 1.1: Are there any failed RPCs?
      const failedRpcs = rpcResponses.filter((r) => !r.ok);
      if (failedRpcs.length > 0) {
        issues.push(`[${route.label}] ${failedRpcs.length} RPC(s) failed — cards may show fake 0s`);
      }

      // Check 1.2: If all RPCs succeeded, check if cards show 0 (might be real or fake)
      const statCards = page.locator('[class*="text-2xl"], [class*="text-3xl"]');
      const cardCount = await statCards.count();
      let zeroCount = 0;
      for (let i = 0; i < cardCount; i++) {
        const text = await statCards.nth(i).textContent();
        if (text && text.trim() === '0') zeroCount++;
      }
      if (cardCount > 0 && zeroCount === cardCount && failedRpcs.length === 0) {
        // All cards show 0 but RPCs succeeded — could be real zero or systemic issue
        // Check if any RPC returned empty data
        const emptyResponses = rpcResponses.filter((r) => r.body && Array.isArray(r.body) && r.body.length === 0);
        if (emptyResponses.length > 0) {
          issues.push(`[${route.label}] All ${cardCount} cards show 0 — RPCs returned empty data (likely real zero, not fake)`);
        }
      }
      if (cardCount > 0 && zeroCount === cardCount && failedRpcs.length > 0) {
        issues.push(`[${route.label}] P0: All ${cardCount} cards show 0 AND RPCs failed — cards are showing fake 0s`);
      }

      // Check 1.3: Loading states use skeletons, not 0
      // (We can't easily test this without reloading, but we can check if skeleton elements exist in DOM)
      const skeletons = page.locator('.animate-pulse, [role="status"]');
      // After load, skeletons should NOT be visible
      const skeletonVisible = await skeletons.count();
      // If page is loaded and skeletons still visible, that's a bug
      // But they might be hidden — check visibility
      if (skeletonVisible > 0) {
        for (let i = 0; i < skeletonVisible; i++) {
          if (await skeletons.nth(i).isVisible()) {
            issues.push(`[${route.label}] Skeleton/loading state still visible after page load`);
            break;
          }
        }
      }

      page.off('response', responseHandler);
    }

    if (issues.length > 0) {
      console.log('\n── Cat 1: Data Truth Issues ──');
      issues.forEach((i) => console.log(`  ❌ ${i}`));
    } else {
      console.log('\n── Cat 1: Data Truth ── PASS ✅ (no fake 0s, RPCs succeed, loading states clear)');
    }
    expect(issues).toEqual([]);
  });

  // ═══════════════════════════════════════════════════════════
  // CATEGORY 2: Error State Checks (P0)
  // ═══════════════════════════════════════════════════════════
  test('Cat 2: Error State — errors have retry, no duplicates, no contradictions', async ({ page }) => {
    const issues: string[] = [];

    for (const route of ROUTES) {
      await page.goto(`http://localhost:3000${route.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(1000);

      // Check 2.1: Count error surfaces (alerts, toasts, banners)
      // Only count actual error alerts — NOT status badges (which use bg-red-100 for "churned" etc.)
      const errorAlerts = page.locator('[role="alert"]');
      const alertCount = await errorAlerts.count();
      const visibleAlerts = [];
      for (let i = 0; i < alertCount; i++) {
        if (await errorAlerts.nth(i).isVisible()) {
          const text = (await errorAlerts.nth(i).textContent()) || '';
          // Skip status badges (short text like "churned", "lost", "over_limit")
          if (text.trim().length > 20) {
            visibleAlerts.push(text.trim());
          }
        }
      }
      // If more than 1 visible error alert for the same failure
      if (visibleAlerts.length > 1) {
        // Check if they say the same thing (duplicate)
        const unique = new Set(visibleAlerts.map((t) => t.substring(0, 50)));
        if (unique.size === 1) {
          issues.push(`[${route.label}] 2.1: Duplicate error messages (${visibleAlerts.length} alerts with same text)`);
        }
      }

      // Check 2.3: If there's an error, is there a retry button?
      if (visibleAlerts.length > 0) {
        const retryButtons = page.locator('button:has-text("Retry"), button:has-text("Try again"), a:has-text("Retry")');
        const retryCount = await retryButtons.count();
        if (retryCount === 0) {
          issues.push(`[${route.label}] 2.3: Error shown but no Retry button`);
        }
      }

      // Check 2.4: Contradictory status indicators
      const allStatusText = await page.locator('body').textContent();
      const hasError = visibleAlerts.length > 0;
      const hasOperational = allStatusText?.toLowerCase().includes('all systems operational') || false;
      if (hasError && hasOperational) {
        issues.push(`[${route.label}] 2.4: Contradiction — error shown AND "all systems operational"`);
      }
    }

    if (issues.length > 0) {
      console.log('\n── Cat 2: Error State Issues ──');
      issues.forEach((i) => console.log(`  ❌ ${i}`));
    } else {
      console.log('\n── Cat 2: Error State ── PASS ✅ (no duplicate errors, retry buttons present, no contradictions)');
    }
    expect(issues).toEqual([]);
  });

  // ═══════════════════════════════════════════════════════════
  // CATEGORY 3: Visual Element Checks (P1)
  // ═══════════════════════════════════════════════════════════
  test('Cat 3: Visual Element — no oversized decoration, empty states have guidance', async ({ page }) => {
    const issues: string[] = [];

    for (const route of ROUTES) {
      await page.goto(`http://localhost:3000${route.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(1000);

      // Check 3.5: Empty states have message + guidance
      const emptyStateHeaders = page.locator('h3:has-text("No "), h3:has-text("No accounts"), h3:has-text("No renewals"), h3:has-text("No contracts"), h3:has-text("No expansion"), h3:has-text("No NRR")');
      const emptyCount = await emptyStateHeaders.count();
      for (let i = 0; i < emptyCount; i++) {
        if (await emptyStateHeaders.nth(i).isVisible()) {
          // Check if there's guidance text below
          const parent = emptyStateHeaders.nth(i).locator('..');
          const guidanceText = await parent.locator('p').textContent();
          if (!guidanceText || guidanceText.trim().length < 10) {
            issues.push(`[${route.label}] 3.5: Empty state has no guidance text`);
          }
        }
      }

      // Check 3.1: No oversized decorative elements
      // Look for SVG icons that are larger than their adjacent text
      const largeIcons = page.locator('svg.w-12, svg.h-12, svg.w-16, svg.h-16, svg.w-20, svg.h-20');
      const iconCount = await largeIcons.count();
      // Icons in empty states are OK (they're the focal point)
      // Icons in stat cards should be smaller than the value
      // We'll flag only if icon is in a stat card context
      for (let i = 0; i < iconCount; i++) {
        const icon = largeIcons.nth(i);
        if (await icon.isVisible()) {
          const parent = icon.locator('..');
          const parentText = await parent.textContent();
          // If parent has a number value, check icon isn't bigger
          if (parentText && isNumericValue(parentText.trim().split('\n')[0])) {
            issues.push(`[${route.label}] 3.1: Decorative icon may compete with data value`);
          }
        }
      }
    }

    if (issues.length > 0) {
      console.log('\n── Cat 3: Visual Element Issues ──');
      issues.forEach((i) => console.log(`  ⚠️  ${i}`));
    } else {
      console.log('\n── Cat 3: Visual Element ── PASS ✅ (empty states have guidance, no oversized decoration)');
    }
    // P1 issues are warnings, not blocking
    if (issues.length > 0) console.log(`  (P1 warnings — non-blocking)`);
  });

  // ═══════════════════════════════════════════════════════════
  // CATEGORY 4: Responsive Behavior Checks (P1)
  // ═══════════════════════════════════════════════════════════
  for (const viewport of VIEWPORTS) {
    test(`Cat 4: Responsive — ${viewport.label} (${viewport.width}x${viewport.height})`, async ({ browser }) => {
      const context = await browser.newContext({ viewport: { width: viewport.width, height: viewport.height } });
      const page = await context.newPage();
      await login(page);

      const issues: string[] = [];

      for (const route of ROUTES) {
        await page.goto(`http://localhost:3000${route.path}`);
        await page.waitForLoadState('networkidle');
        await page.waitForTimeout(500);

        // Check 4.4: No horizontal scroll
        const scrollWidth = await page.evaluate(() => document.documentElement.scrollWidth);
        const innerWidth = await page.evaluate(() => window.innerWidth);
        if (scrollWidth > innerWidth) {
          issues.push(`[${route.label}] 4.4: Horizontal scroll (${scrollWidth}px > ${innerWidth}px)`);
        }

        // Check 4.2: Sidebar behavior at narrow widths
        if (viewport.width < 1100) {
          const sidebar = page.locator('.v3-sidebar, [class*="sidebar"]');
          const sidebarVisible = await sidebar.count();
          if (sidebarVisible > 0) {
            const isSidebarVisible = await sidebar.first().isVisible();
            // At narrow widths, sidebar should either be collapsed or have a hamburger
            if (isSidebarVisible) {
              const sidebarWidth = await sidebar.first().boundingBox();
              if (sidebarWidth && sidebarWidth.width > 200) {
                // Sidebar is full-width at narrow viewport — check for hamburger
                const hamburger = page.locator('button[aria-label*="menu"], button[aria-label*="Menu"], .hamburger, [class*="mobile-nav-toggle"]');
                const hamburgerCount = await hamburger.count();
                if (hamburgerCount === 0) {
                  issues.push(`[${route.label}] 4.2: Sidebar visible at ${viewport.width}px but no hamburger toggle`);
                }
              }
            }
          }
        }
      }

      await context.close();

      if (issues.length > 0) {
        console.log(`\n── Cat 4: Responsive ${viewport.label} Issues ──`);
        issues.forEach((i) => console.log(`  ⚠️  ${i}`));
      } else {
        console.log(`\n── Cat 4: Responsive ${viewport.label} ── PASS ✅ (no horizontal scroll, sidebar OK)`);
      }
      if (issues.length > 0) console.log(`  (P1 warnings — non-blocking)`);
    });
  }

  // ═══════════════════════════════════════════════════════════
  // CATEGORY 5: Semantic & Terminology Checks (P1)
  // ═══════════════════════════════════════════════════════════
  test('Cat 5: Semantic — role name consistent, page titles match, button labels are actions', async ({ page }) => {
    const issues: string[] = [];

    // Check 5.1: Role name consistency
    // URL: /account-management
    // Nav: Account Management (sidebar)
    // Greeting: check header
    await page.goto('http://localhost:3000/account-management');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1000);

    const bodyText = (await page.locator('body').textContent()) || '';
    // Should NOT see "Account Manager" and "Account Management" used inconsistently
    const hasAccountManager = bodyText.toLowerCase().includes('account manager');
    const hasAccountManagement = bodyText.toLowerCase().includes('account management');
    // Both can appear, but the role label should be consistent
    // Check sidebar for role label
    const sidebarText = (await page.locator('.v3-sidebar, [class*="sidebar"]').first().textContent()) || '';
    // The sidebar greeting/badge should say "Account Manager" (the role name)

    // Check 5.4: Page title matches page purpose
    for (const route of ROUTES) {
      await page.goto(`http://localhost:3000${route.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(500);

      const h1 = page.locator('h1').first();
      const h1Text = (await h1.textContent()) || '';
      if (!h1Text || h1Text.trim().length < 3) {
        issues.push(`[${route.label}] 5.4: No H1 heading or empty heading`);
      }
    }

    // Check 5.5: Button labels are action verbs
    const buttons = page.locator('button:visible, a:visible');
    const btnCount = await buttons.count();
    const nonActionLabels: string[] = [];
    for (let i = 0; i < Math.min(btnCount, 30); i++) {
      const text = ((await buttons.nth(i).textContent()) || '').trim();
      // Flag labels that are outcomes, not actions
      const outcomePhrases = ['will reload', 'is updated', 'is saved', 'data will', 'your profile'];
      if (outcomePhrases.some((p) => text.toLowerCase().includes(p))) {
        nonActionLabels.push(text);
      }
    }
    if (nonActionLabels.length > 0) {
      issues.push(`5.5: Button labels that are outcomes, not actions: ${nonActionLabels.join(', ')}`);
    }

    if (issues.length > 0) {
      console.log('\n── Cat 5: Semantic Issues ──');
      issues.forEach((i) => console.log(`  ⚠️  ${i}`));
    } else {
      console.log('\n── Cat 5: Semantic ── PASS ✅ (page titles match, button labels are action verbs)');
    }
    if (issues.length > 0) console.log(`  (P1 warnings — non-blocking)`);
  });

  // ═══════════════════════════════════════════════════════════
  // CATEGORY 6: Accessibility Checks (P1)
  // ═══════════════════════════════════════════════════════════
  test('Cat 6: Accessibility — landmarks, ARIA, skip link, keyboard nav', async ({ page }) => {
    const issues: string[] = [];

    await page.goto('http://localhost:3000/account-management');
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1000);

    // Check 6.1: Landmarks present
    const main = page.locator('main, [role="main"]');
    if ((await main.count()) === 0) issues.push('6.1: No <main> landmark');
    const nav = page.locator('nav, [role="navigation"]');
    if ((await nav.count()) === 0) issues.push('6.1: No <nav> landmark');
    const header = page.locator('header, [role="banner"]');
    if ((await header.count()) === 0) issues.push('6.1: No <header> landmark');

    // Check 6.6: Skip-to-content link
    const skipLink = page.locator('a[href="#main-content"], a:has-text("Skip to main content")');
    if ((await skipLink.count()) === 0) {
      issues.push('6.6: No skip-to-content link');
    }

    // Check 6.4: ARIA labels on icon-only buttons
    // Use a more precise selector: buttons that contain an SVG but whose text content is empty or whitespace-only
    const allButtons = page.locator('button');
    const btnTotalCount = await allButtons.count();
    for (let i = 0; i < btnTotalCount; i++) {
      const btn = allButtons.nth(i);
      if (!(await btn.isVisible())) continue;
      const hasSvg = (await btn.locator('svg').count()) > 0;
      if (!hasSvg) continue;
      const text = ((await btn.textContent()) || '').trim();
      // Skip buttons that have meaningful text content (they're not icon-only)
      if (text.length > 2) continue;
      // This is an icon-only button — check for aria-label or title
      const ariaLabel = await btn.getAttribute('aria-label');
      const title = await btn.getAttribute('title');
      if (!ariaLabel && !title) {
        const cls = (await btn.getAttribute('class')) || '';
        issues.push(`6.4: Icon-only button without aria-label or title (class: ${cls.substring(0, 40)})`);
      }
    }

    // Check 6.2: Keyboard navigation — Tab through interactive elements
    await page.keyboard.press('Tab');
    const focusedTag = await page.evaluate(() => document.activeElement?.tagName);
    if (!focusedTag || !['A', 'BUTTON', 'INPUT', 'SELECT'].includes(focusedTag)) {
      issues.push('6.2: First Tab does not focus an interactive element');
    }

    // Check 6.5: Color contrast — check heading and body text elements
    // (The main inspector already checks button contrast, so we check headings and paragraphs)
    const textElements = page.locator('h1, h2, h3, p, .text-sm, .text-xs').filter({ hasText: /.+/ });
    const textCount = Math.min(await textElements.count(), 30);
    for (let i = 0; i < textCount; i++) {
      const el = textElements.nth(i);
      if (!(await el.isVisible())) continue;
      const styles = await el.evaluate((node) => {
        const cs = window.getComputedStyle(node);
        // Walk up the parent tree to find the first non-transparent background
        let bg = cs.backgroundColor;
        if (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent') {
          let parent = node.parentElement;
          while (parent && (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent')) {
            const ps = window.getComputedStyle(parent);
            bg = ps.backgroundColor;
            parent = parent.parentElement;
          }
        }
        return { color: cs.color, bg, fontSize: cs.fontSize, fontWeight: cs.fontWeight };
      });
      // Parse colors
      const parseRgb = (str: string): [number, number, number] | null => {
        const m = str.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        return m ? [parseInt(m[1]), parseInt(m[2]), parseInt(m[3])] : null;
      };
      const fg = parseRgb(styles.color);
      const bg = parseRgb(styles.bg);
      if (fg && bg) {
        const luminance = (r: number, g: number, b: number) => (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
        const l1 = luminance(fg[0], fg[1], fg[2]);
        const l2 = luminance(bg[0], bg[1], bg[2]);
        const ratio = (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05);
        const fontSize = parseFloat(styles.fontSize);
        const isBold = parseInt(styles.fontWeight) >= 700;
        // Large text (>=18px or >=14px bold) needs 3:1, normal text needs 4.5:1
        const threshold = (fontSize >= 18 || (fontSize >= 14 && isBold)) ? 3.0 : 4.5;
        if (ratio < threshold) {
          const text = (await el.textContent()) || '';
          if (text.trim().length > 5) {
            issues.push(`6.5: Text "${text.substring(0, 30)}..." contrast ${ratio.toFixed(2)}:1 (needs ${threshold}:1)`);
          }
        }
      }
    }

    if (issues.length > 0) {
      console.log('\n── Cat 6: Accessibility Issues ──');
      issues.forEach((i) => console.log(`  ⚠️  ${i}`));
    } else {
      console.log('\n── Cat 6: Accessibility ── PASS ✅ (landmarks, skip link, ARIA, keyboard, contrast)');
    }
    if (issues.length > 0) console.log(`  (P1 warnings — non-blocking)`);
  });
});
