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

test('check real horizontal scroll @768px', async ({ browser }) => {
  const page = await browser.newPage({ viewport: { width: 768, height: 1024 } });

  const pages = [
    { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', routes: [
      '/admin/worklist', '/admin/support', '/admin/email-templates', '/admin/news', '/admin/groups'
    ]},
  ];

  for (const p of pages) {
    await login(page, p.email);
    for (const route of p.routes) {
      try {
        await page.goto(`${BASE_URL}${route}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
        await page.waitForTimeout(2000);

        const result = await page.evaluate(() => {
          const ww = window.innerWidth;
          const bw = document.body.scrollWidth;
          const htmlw = document.documentElement.scrollWidth;
          const hasHScroll = bw > ww + 2 || htmlw > ww + 2;

          // Check if the overflow-x-auto container is working
          const scrollContainers = Array.from(document.querySelectorAll('.overflow-x-auto'));
          const containerInfo = scrollContainers.map(c => {
            const rect = c.getBoundingClientRect();
            const style = window.getComputedStyle(c);
            return {
              width: Math.round(rect.width),
              right: Math.round(rect.right),
              overflowX: style.overflowX,
              scrollWidth: c.scrollWidth,
            };
          });

          return { ww, bw, htmlw, hasHScroll, containerInfo };
        });

        const status = result.hasHScroll ? '⚠ HSCROLL' : '✓ OK';
        console.log(`${status} ${p.role}${route} — body=${result.bw}px html=${result.htmlw}px viewport=${result.ww}px`);
        if (result.containerInfo.length > 0) {
          result.containerInfo.forEach((c, i) => {
            console.log(`  container[${i}]: width=${c.width}px right=${c.right}px overflowX=${c.overflowX} scrollWidth=${c.scrollWidth}px`);
          });
        }
      } catch (e: any) {
        console.log(`⊘ ${p.role}${route} — ${e.message?.substring(0, 60)}`);
      }
    }
  }

  await page.close();
});
