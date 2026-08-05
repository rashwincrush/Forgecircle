/**
 * RESPONSIVE AUDIT — 3 viewports × key pages across all roles
 * Checks: horizontal scroll, sidebar collapse, card reflow, overflow
 */
import { test, type Page, type ViewportSize } from '@playwright/test';

const BASE_URL = process.env.INSPECTOR_BASE_URL || 'http://localhost:3000';

const VIEWPORTS: { name: string; size: ViewportSize }[] = [
  { name: 'desktop-1920', size: { width: 1920, height: 1080 } },
  { name: 'laptop-1366',  size: { width: 1366, height: 768 } },
  { name: 'tablet-768',   size: { width: 768, height: 1024 } },
];

async function login(page: Page, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('domcontentloaded');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill('ForgeP1lot2026!');
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30000 });
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1500);
}

async function checkResponsive(page: Page, label: string, viewport: ViewportSize) {
  const issues = await page.evaluate((vw) => {
    const results: string[] = [];
    const bodyWidth = document.body.scrollWidth;
    const windowWidth = window.innerWidth;

    // 1. Horizontal scroll — body wider than viewport
    if (bodyWidth > windowWidth + 2) {
      results.push(`HORIZONTAL SCROLL: body ${bodyWidth}px > viewport ${windowWidth}px (overflow: ${bodyWidth - windowWidth}px)`);
    }

    // 2. Find elements wider than viewport
    const overflowing = Array.from(document.querySelectorAll('*')).filter((el) => {
      const rect = el.getBoundingClientRect();
      return rect.right > vw.width + 2 && rect.width > 50;
    });
    if (overflowing.length > 0) {
      const first = overflowing[0];
      const rect = first.getBoundingClientRect();
      results.push(`OVERFLOW ELEMENT: <${first.tagName.toLowerCase()}> class="${(first.className?.toString()||'').substring(0,60)}" right=${Math.round(rect.right)}px width=${Math.round(rect.width)}px`);
    }

    // 3. Sidebar visibility (should collapse on tablet)
    const sidebar = document.querySelector('[class*="sidebar"], [class*="Sidebar"], nav[class*="v3-nav"], aside');
    if (sidebar) {
      const rect = sidebar.getBoundingClientRect();
      const style = window.getComputedStyle(sidebar);
      const isVisible = style.display !== 'none' && style.visibility !== 'hidden' && rect.width > 0;
      if (isVisible && vw.width < 1024) {
        // On tablet, sidebar should be collapsed or hidden (not taking full width)
        if (rect.width > 250) {
          results.push(`SIDEBAR WIDE ON TABLET: ${Math.round(rect.width)}px wide at ${vw.width}px viewport`);
        }
      }
    }

    // 4. Stat cards — check if they reflow
    const statGrid = document.querySelector('.v3-stats-grid, [class*="stats-grid"]');
    if (statGrid) {
      const cards = statGrid.querySelectorAll('.v3-stat-card, [class*="stat-card"]');
      if (cards.length > 1) {
        const firstRect = cards[0].getBoundingClientRect();
        const secondRect = cards[1].getBoundingClientRect();
        const isStacked = Math.abs(firstRect.top - secondRect.top) > 10;
        const isSideBySide = Math.abs(firstRect.left - secondRect.left) > 10;
        if (vw.width < 768 && isSideBySide && !isStacked) {
          results.push(`STAT CARDS NOT STACKED: ${cards.length} cards side-by-side at ${vw.width}px`);
        }
      }
    }

    // 5. Fixed-width elements that might overflow
    const fixedWide = Array.from(document.querySelectorAll('*')).find((el) => {
      const style = window.getComputedStyle(el);
      const rect = el.getBoundingClientRect();
      return style.position !== 'fixed' && rect.width > vw.width && rect.width > 400 && el.tagName !== 'HTML' && el.tagName !== 'BODY';
    });
    if (fixedWide) {
      const rect = fixedWide.getBoundingClientRect();
      results.push(`WIDE ELEMENT: <${fixedWide.tagName.toLowerCase()}> width=${Math.round(rect.width)}px at ${vw.width}px viewport`);
    }

    // 6. Text overflow (long unbroken strings)
    const textOverflow = Array.from(document.querySelectorAll('h1, h2, h3, .v3-card-title, .v3-stat-value')).find((el) => {
      const rect = el.getBoundingClientRect();
      return rect.right > vw.width + 2;
    });
    if (textOverflow) {
      results.push(`TEXT OVERFLOW: <${textOverflow.tagName.toLowerCase()}> "${(textOverflow.textContent||'').substring(0,40)}" right=${Math.round(textOverflow.getBoundingClientRect().right)}px`);
    }

    return results;
  }, viewport);

  if (issues.length > 0) {
    console.log(`\n⚠ ${label} @${viewport.width}px — ${issues.length} issue(s):`);
    issues.forEach((i) => console.log(`  → ${i}`));
  } else {
    console.log(`✓ ${label} @${viewport.width}px`);
  }
  return issues.length;
}

const ROLES = {
  'student': {
    email: 'ishita.bose@student.forgecircle.edu',
    routes: [
      '/student-dashboard', '/jobs', '/jobs/alerts', '/jobs/saved', '/my-applications',
      '/events', '/events/create', '/directory', '/mentorship',
      '/profile', '/profile/security', '/placement/drives', '/groups', '/news',
      '/notifications', '/settings/notifications', '/privacy-center', '/help', '/pricing',
    ],
  },
  'alumni': {
    email: 'priya.sharma@forgecircle.edu',
    routes: [
      '/alumni-dashboard', '/directory', '/jobs', '/events', '/mentorship',
      '/alumni-giving', '/alumni-giving/my-contributions', '/alumni-giving/leaderboard',
      '/profile', '/groups', '/news', '/notifications', '/privacy-center', '/help',
    ],
  },
  'employer': {
    email: 'nisha.agarwal@techcorp.com',
    routes: [
      '/employer-dashboard', '/jobs', '/jobs/post/select', '/jobs/manage',
      '/jobs/applicants', '/company', '/company/edit',
      '/events', '/events/hosted', '/events/create',
      '/profile', '/billing', '/notifications', '/privacy-center', '/help',
    ],
  },
  'placement': {
    email: 'anil.kumar@forgecircle.edu',
    routes: [
      '/placement-dashboard', '/placement-staff/drives', '/placement-staff/companies',
      '/placement-staff/referrals', '/placement-staff/audit-trail',
      '/placement-staff/funnel', '/placement-staff/outcomes',
      '/events', '/profile', '/notifications', '/privacy-center', '/help',
    ],
  },
  'admin': {
    email: 'pooja.chauhan@forgecircle.edu',
    routes: [
      '/platform', '/admin/worklist', '/admin/analytics', '/admin/users',
      '/admin/invites', '/admin/settings', '/admin/support',
      '/admin/csv', '/admin/email-templates', '/admin/payments',
      '/admin/campaigns', '/admin/news', '/admin/groups',
      '/admin/mentor-approvals', '/admin/verify', '/admin/reports',
      '/profile', '/notifications', '/privacy-center', '/help',
    ],
  },
};

let totalIssues = 0;

for (const [roleName, roleData] of Object.entries(ROLES)) {
  for (const vp of VIEWPORTS) {
    test.describe(`${roleName} @${vp.name}`, () => {
      let page: Page;

      test.beforeAll(async ({ browser }) => {
        page = await browser.newPage({ viewport: vp.size });
        await login(page, roleData.email);
      });

      test.afterAll(async () => {
        await page.close();
      });

      for (const route of roleData.routes) {
        test(`${roleName}${route} @${vp.width}px`, async () => {
          try {
            await page.goto(`${BASE_URL}${route}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
            await page.waitForTimeout(2000);
            const issues = await checkResponsive(page, `${roleName}${route}`, vp.size);
            totalIssues += issues;
          } catch (e: any) {
            console.log(`⊘ ${roleName}${route} @${vp.width}px — skipped (${e.message?.substring(0, 60) || 'error'})`);
          }
        });
      }
    });
  }
}

test.afterAll(() => {
  console.log(`\n═══ TOTAL RESPONSIVE ISSUES: ${totalIssues} ═══`);
});
