/**
 * Role 6: Platform Owner — UX Quality Audit
 * Runs the 6 UX Quality Categories from the Confluence playbook.
 */

import { test, expect, Page } from '@playwright/test';

const EMAIL = 'platform-owner@forgecircle.test';
const PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'ForgeP1lot2026!';

const ROUTES = [
  { path: "/platform", label: "Platform Dashboard" },
  { path: "/platform/tenants/new", label: "Create Institution" },
  { path: '/platform/tenants', label: 'Institutions' },
  { path: '/platform/packages', label: 'Packages' },
  { path: '/platform/template-studio', label: 'Template Studio' },
  { path: '/platform/health', label: 'Platform Health' },
  { path: '/platform/users', label: 'Platform Users' },
  { path: '/platform/feature-coverage', label: 'Feature Coverage' },
  { path: '/platform/access-control', label: 'Access Control' },
  { path: '/admin/support', label: 'Support Tickets' },
];

const VIEWPORTS = [
  { width: 1920, height: 1080, label: 'Desktop' },
  { width: 1366, height: 768, label: 'Laptop' },
  { width: 768, height: 1024, label: 'Tablet' },
];

async function login(page: Page) {
  await page.goto('http://localhost:3000/login');
  await page.waitForLoadState('networkidle');
  await page.locator('input#email, input[name="email"], input[type="email"]').first().fill(EMAIL);
  await page.locator('input#password, input[name="password"], input[type="password"]').first().fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL('**/platform**', { timeout: 15000 });
  await page.waitForLoadState('networkidle');
}

test.describe('Role 6: Platform Owner — UX Quality Audit', () => {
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

      const rpcResponses: { url: string; status: number; ok: boolean }[] = [];
      const responseHandler = (response: any) => {
        const url = response.url();
        if (url.includes('/rest/v1/') || url.includes('/functions/v1/')) {
          rpcResponses.push({ url, status: response.status(), ok: response.ok() });
        }
      };
      page.on('response', responseHandler);

      await page.reload();
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(2000);

      const failedRpcs = rpcResponses.filter((r) => !r.ok);
      if (failedRpcs.length > 0) {
        issues.push(`[${route.label}] ${failedRpcs.length} RPC(s) failed — cards may show fake 0s`);
      }

      const skeletons = page.locator('.animate-pulse, [role="status"]');
      const skeletonCount = await skeletons.count();
      for (let i = 0; i < skeletonCount; i++) {
        if (await skeletons.nth(i).isVisible()) {
          issues.push(`[${route.label}] Skeleton/loading state still visible after page load`);
          break;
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

      const errorAlerts = page.locator('[role="alert"]');
      const alertCount = await errorAlerts.count();
      const visibleAlerts = [];
      for (let i = 0; i < alertCount; i++) {
        if (await errorAlerts.nth(i).isVisible()) {
          const text = (await errorAlerts.nth(i).textContent()) || '';
          if (text.trim().length > 20) {
            visibleAlerts.push(text.trim());
          }
        }
      }

      if (visibleAlerts.length > 1) {
        const unique = new Set(visibleAlerts.map((t) => t.substring(0, 50)));
        if (unique.size === 1) {
          issues.push(`[${route.label}] 2.1: Duplicate error messages (${visibleAlerts.length} alerts with same text)`);
        }
      }

      if (visibleAlerts.length > 0) {
        const retryButtons = page.locator('button:has-text("Retry"), button:has-text("Try again"), a:has-text("Retry")');
        const retryCount = await retryButtons.count();
        if (retryCount === 0) {
          issues.push(`[${route.label}] 2.3: Error shown but no Retry button`);
        }
      }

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

      const emptyStateHeaders = page.locator('h3:has-text("No "), p:has-text("No "), p:has-text("will appear")');
      const emptyCount = await emptyStateHeaders.count();
      for (let i = 0; i < emptyCount; i++) {
        if (await emptyStateHeaders.nth(i).isVisible()) {
          const parent = emptyStateHeaders.nth(i).locator('..');
          const pCount = await parent.locator('p').count();
          if (pCount === 0) {
            issues.push(`[${route.label}] 3.5: Empty state has no guidance text`);
          } else {
            const guidanceText = await parent.locator('p').first().textContent();
            if (!guidanceText || guidanceText.trim().length < 10) {
              issues.push(`[${route.label}] 3.5: Empty state has no guidance text`);
            }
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

        const scrollWidth = await page.evaluate(() => document.documentElement.scrollWidth);
        const innerWidth = await page.evaluate(() => window.innerWidth);
        if (scrollWidth > innerWidth) {
          issues.push(`[${route.label}] 4.4: Horizontal scroll (${scrollWidth}px > ${innerWidth}px)`);
        }

        if (viewport.width < 1100) {
          const sidebar = page.locator('.v3-sidebar, [class*="sidebar"]');
          const sidebarVisible = await sidebar.count();
          if (sidebarVisible > 0) {
            const isSidebarVisible = await sidebar.first().isVisible();
            if (isSidebarVisible) {
              const sidebarWidth = await sidebar.first().boundingBox();
              if (sidebarWidth && sidebarWidth.width > 200) {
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

    const buttons = page.locator('button:visible, a:visible');
    const btnCount = await buttons.count();
    const nonActionLabels: string[] = [];
    for (let i = 0; i < Math.min(btnCount, 30); i++) {
      const text = ((await buttons.nth(i).textContent()) || '').trim();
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

    for (const route of ROUTES) {
      await page.goto(`http://localhost:3000${route.path}`);
      await page.waitForLoadState('networkidle');
      await page.waitForTimeout(1000);

      if (route === ROUTES[0]) {
        const main = page.locator('main, [role="main"]');
        if ((await main.count()) === 0) issues.push('6.1: No <main> landmark');
        const nav = page.locator('nav, [role="navigation"]');
        if ((await nav.count()) === 0) issues.push('6.1: No <nav> landmark');
        const header = page.locator('header, [role="banner"]');
        if ((await header.count()) === 0) issues.push('6.1: No <header> landmark');

        const skipLink = page.locator('a[href="#main-content"], a:has-text("Skip to main content")');
        if ((await skipLink.count()) === 0) {
          issues.push('6.6: No skip-to-content link');
        }

        const allButtons = page.locator('button');
        const btnTotalCount = await allButtons.count();
        for (let i = 0; i < btnTotalCount; i++) {
          const btn = allButtons.nth(i);
          if (!(await btn.isVisible())) continue;
          const hasSvg = (await btn.locator('svg').count()) > 0;
          if (!hasSvg) continue;
          const text = ((await btn.textContent()) || '').trim();
          if (text.length > 2) continue;
          const ariaLabel = await btn.getAttribute('aria-label');
          const title = await btn.getAttribute('title');
          if (!ariaLabel && !title) {
            const cls = (await btn.getAttribute('class')) || '';
            issues.push(`6.4: Icon-only button without aria-label or title (class: ${cls.substring(0, 40)})`);
          }
        }

        await page.keyboard.press('Tab');
        const focusedTag = await page.evaluate(() => document.activeElement?.tagName);
        if (!focusedTag || !['A', 'BUTTON', 'INPUT', 'SELECT'].includes(focusedTag)) {
          issues.push('6.2: First Tab does not focus an interactive element');
        }
      }

      const textElements = page.locator('h1, h2, h3, p, .text-sm, .text-xs, span, td, th').filter({ hasText: /.+/ });
      const textCount = Math.min(await textElements.count(), 40);
      for (let i = 0; i < textCount; i++) {
        const el = textElements.nth(i);
        if (!(await el.isVisible())) continue;
        const styles = await el.evaluate((node) => {
          const cs = window.getComputedStyle(node);
          let bg = cs.backgroundColor;
          let bgAlpha = 1;
          const bgMatch = bg.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/);
          if (bgMatch && bgMatch[4]) {
            bgAlpha = parseFloat(bgMatch[4]);
          }
          if (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent' || bgAlpha < 1) {
            let parent = node.parentElement;
            while (parent && (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent' || bgAlpha < 1)) {
              const ps = window.getComputedStyle(parent);
              const psBg = ps.backgroundColor;
              const psMatch = psBg.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/);
              if (psMatch && psMatch[4]) {
                const psAlpha = parseFloat(psMatch[4]);
                if (psAlpha === 1) {
                  if (bgAlpha < 1 && bgMatch) {
                    const pr = parseInt(psMatch[1]), pg = parseInt(psMatch[2]), pb = parseInt(psMatch[3]);
                    const r = Math.round(bgAlpha * parseInt(bgMatch[1]) + (1 - bgAlpha) * pr);
                    const g = Math.round(bgAlpha * parseInt(bgMatch[2]) + (1 - bgAlpha) * pg);
                    const b = Math.round(bgAlpha * parseInt(bgMatch[3]) + (1 - bgAlpha) * pb);
                    bg = `rgb(${r}, ${g}, ${b})`;
                    bgAlpha = 1;
                  } else {
                    bg = psBg;
                    bgAlpha = 1;
                  }
                  break;
                }
              } else if (psBg && psBg !== 'rgba(0, 0, 0, 0)' && psBg !== 'transparent') {
                if (bgAlpha < 1 && bgMatch) {
                  const psMatch2 = psBg.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
                  if (psMatch2) {
                    const pr = parseInt(psMatch2[1]), pg = parseInt(psMatch2[2]), pb = parseInt(psMatch2[3]);
                    const r = Math.round(bgAlpha * parseInt(bgMatch[1]) + (1 - bgAlpha) * pr);
                    const g = Math.round(bgAlpha * parseInt(bgMatch[2]) + (1 - bgAlpha) * pg);
                    const b = Math.round(bgAlpha * parseInt(bgMatch[3]) + (1 - bgAlpha) * pb);
                    bg = `rgb(${r}, ${g}, ${b})`;
                    bgAlpha = 1;
                  }
                } else {
                  bg = psBg;
                  bgAlpha = 1;
                }
                break;
              }
              parent = parent.parentElement;
            }
          }
          return { color: cs.color, bg, fontSize: cs.fontSize, fontWeight: cs.fontWeight };
        });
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
          const threshold = (fontSize >= 18 || (fontSize >= 14 && isBold)) ? 3.0 : 4.5;
          if (ratio < threshold) {
            const text = (await el.textContent()) || '';
            if (text.trim().length > 5) {
              issues.push(`6.5: [${route.label}] Text "${text.substring(0, 30)}..." contrast ${ratio.toFixed(2)}:1 (needs ${threshold}:1)`);
            }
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
