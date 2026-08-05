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

const PROBLEMS = [
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/events/create' },
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/directory' },
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/profile/resume' },
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/notifications' },
  { role: 'student', email: 'ishita.bose@student.forgecircle.edu', path: '/settings/notifications' },
  { role: 'employer', email: 'nisha.agarwal@techcorp.com', path: '/events/create' },
  { role: 'placement', email: 'anil.kumar@forgecircle.edu', path: '/settings/notifications' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/support/view-as' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/settings' },
  { role: 'admin', email: 'pooja.chauhan@forgecircle.edu', path: '/admin/users' },
];

for (const p of PROBLEMS) {
  test(`${p.role}${p.path}`, async ({ page }) => {
    await login(page, p.email);
    await page.goto(`${BASE_URL}${p.path}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
    await page.waitForTimeout(2000);

    const colors = await page.evaluate(() => {
      const results: any[] = [];
      document.querySelectorAll('*').forEach((el) => {
        const style = window.getComputedStyle(el);
        const parseRgb = (s: string): [number, number, number] | null => {
          const m = s.match(/rgb\((\d+),\s*(\d+),\s*(\d+)\)/);
          return m ? [parseInt(m[1]), parseInt(m[2]), parseInt(m[3])] : null;
        };
        const isMono = (c: [number, number, number] | null) => {
          if (!c) return true;
          return Math.max(c[0], c[1], c[2]) - Math.min(c[0], c[1], c[2]) < 40;
        };
        const color = parseRgb(style.color);
        const bg = parseRgb(style.backgroundColor);
        const rect = el.getBoundingClientRect();
        if (rect.width > 0 && rect.height > 0 && (!isMono(color) || !isMono(bg))) {
          results.push({
            tag: el.tagName.toLowerCase(),
            cls: (el.className?.toString() || '').substring(0, 80),
            text: (el.textContent || '').trim().substring(0, 50),
            color: style.color,
            bg: style.backgroundColor,
          });
        }
      });
      const seen = new Set<string>();
      return results.filter(r => {
        const key = `${r.tag}|${r.cls}|${r.color}|${r.bg}`;
        if (seen.has(key)) return false;
        seen.add(key);
        return true;
      });
    });

    console.log(`\n=== ${p.role}${p.path} ===`);
    colors.forEach((e, i) => {
      console.log(`[${i + 1}] <${e.tag}> class="${e.cls}"`);
      console.log(`    text="${e.text}" color=${e.color} bg=${e.bg}`);
    });
  });
}
