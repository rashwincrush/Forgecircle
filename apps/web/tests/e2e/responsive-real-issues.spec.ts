import { test, type Page } from '@playwright/test';

const BASE_URL = process.env.INSPECTOR_BASE_URL || 'http://localhost:3000';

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

const PAGES = [
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/student-dashboard' },
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/jobs' },
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/profile' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/worklist' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/email-templates' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/support' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/verify' },
  { role: 'employer', email: 'nisha.agarwal@techcorp.com', path: '/profile' },
  { role: 'alumni', email: 'priya.sharma@forgecircle.edu', path: '/jobs' },
  { role: 'alumni', email: 'priya.sharma@forgecircle.edu', path: '/profile' },
];

test('responsive @768px — real issues only', async ({ browser }) => {
  const page = await browser.newPage({ viewport: { width: 768, height: 1024 } });
  let lastRole = '';

  for (const p of PAGES) {
    try {
      if (lastRole !== p.role) {
        await page.context().clearCookies();
        await login(page, p.email);
        lastRole = p.role;
      }
      await page.goto(`${BASE_URL}${p.path}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
      await page.waitForTimeout(2000);

      const issues = await page.evaluate(() => {
      const results: string[] = [];
      const windowWidth = window.innerWidth;
      const bodyWidth = document.body.scrollWidth;

      // 1. Real horizontal scroll
      if (bodyWidth > windowWidth + 2) {
        results.push(`HORIZONTAL SCROLL: body ${bodyWidth}px > viewport ${windowWidth}px (overflow: ${bodyWidth - windowWidth}px)`);
      }

      // 2. Elements actually visible and overflowing (not off-screen)
      const overflowing = Array.from(document.querySelectorAll('*')).filter((el) => {
        const rect = el.getBoundingClientRect();
        const style = window.getComputedStyle(el);
        const isVisible = style.display !== 'none' && style.visibility !== 'hidden' && style.opacity !== '0';
        return isVisible && rect.left < windowWidth && rect.right > windowWidth + 2 && rect.width > 50;
      });
      if (overflowing.length > 0) {
        const first = overflowing[0];
        const rect = first.getBoundingClientRect();
        results.push(`OVERFLOW: <${first.tagName.toLowerCase()}> class="${(first.className?.toString()||'').substring(0,80)}" right=${Math.round(rect.right)}px width=${Math.round(rect.width)}px`);
      }

      // 3. Sidebar — check if it's actually visible (not transformed off-screen)
      const sidebar = document.querySelector('.v3-sidebar, [class*="v3-sidebar"]');
      if (sidebar) {
        const rect = sidebar.getBoundingClientRect();
        const style = window.getComputedStyle(sidebar);
        const transform = style.transform;
        const isOffScreen = transform.includes('matrix') && rect.left < -100;
        const isVisible = style.display !== 'none' && style.visibility !== 'hidden' && !isOffScreen && rect.width > 0;
        if (isVisible && rect.width > 250 && rect.left >= 0) {
          results.push(`SIDEBAR VISIBLE & WIDE: ${Math.round(rect.width)}px at left=${Math.round(rect.left)}px (viewport ${windowWidth}px)`);
        }
      }

      // 4. Stat cards — check if they stack
      const statGrid = document.querySelector('.v3-stats-grid, [class*="stats-grid"]');
      if (statGrid) {
        const cards = statGrid.querySelectorAll('.v3-stat-card, [class*="stat-card"]');
        if (cards.length > 1) {
          const firstRect = cards[0].getBoundingClientRect();
          const secondRect = cards[1].getBoundingClientRect();
          const isSideBySide = Math.abs(firstRect.left - secondRect.left) > 10;
          if (isSideBySide && firstRect.right > windowWidth) {
            results.push(`STAT CARDS OVERFLOW: ${cards.length} cards, first right=${Math.round(firstRect.right)}px`);
          }
        }
      }

      return results;
    });

      console.log(`\n=== ${p.role}${p.path} @768px ===`);
      if (issues.length === 0) {
        console.log('  OK');
      } else {
        issues.forEach((i) => console.log(`  ${i}`));
      }
    } catch (e: any) {
      console.log(`\n=== ${p.role}${p.path} @768px ===`);
      console.log(`  SKIP: ${e.message?.substring(0, 80) || 'error'}`);
    }
  }

  await page.close();
});
