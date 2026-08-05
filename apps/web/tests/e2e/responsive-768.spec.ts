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

async function checkPage(page: Page, label: string) {
  const issues = await page.evaluate(() => {
    const results: string[] = [];
    const ww = window.innerWidth;
    const bw = document.body.scrollWidth;
    if (bw > ww + 2) results.push(`HORIZONTAL SCROLL: body ${bw}px > viewport ${ww}px (${bw-ww}px overflow)`);

    const overflowing = Array.from(document.querySelectorAll('*')).filter((el) => {
      const rect = el.getBoundingClientRect();
      const style = window.getComputedStyle(el);
      return style.display !== 'none' && style.visibility !== 'hidden' && style.opacity !== '0'
        && rect.left < ww && rect.right > ww + 2 && rect.width > 50;
    });
    if (overflowing.length > 0) {
      const f = overflowing[0];
      const r = f.getBoundingClientRect();
      results.push(`OVERFLOW: <${f.tagName.toLowerCase()}> class="${(f.className?.toString()||'').substring(0,80)}" right=${Math.round(r.right)}px width=${Math.round(r.width)}px`);
    }
    return results;
  });

  if (issues.length > 0) {
    console.log(`⚠ ${label}: ${issues.join('; ')}`);
  } else {
    console.log(`✓ ${label}`);
  }
  return issues.length;
}

const ROLES = {
  'student': { email: 'ishita.bose@student.forgecircle.edu', routes: ['/student-dashboard','/jobs','/profile','/events','/directory','/mentorship','/placement/drives','/groups','/notifications','/privacy-center','/help','/pricing'] },
  'alumni': { email: 'priya.sharma@forgecircle.edu', routes: ['/alumni-dashboard','/jobs','/profile','/events','/mentorship','/alumni-giving','/groups','/notifications','/privacy-center','/help'] },
  'employer': { email: 'nisha.agarwal@techcorp.com', routes: ['/employer-dashboard','/jobs','/jobs/manage','/company','/events','/profile','/billing','/notifications','/privacy-center','/help'] },
  'admin': { email: 'pooja.chauhan@forgecircle.edu', routes: ['/platform','/admin/worklist','/admin/analytics','/admin/users','/admin/settings','/admin/support','/admin/csv','/admin/email-templates','/admin/payments','/admin/campaigns','/admin/news','/admin/groups','/admin/reports','/profile','/notifications','/help'] },
};

for (const [roleName, roleData] of Object.entries(ROLES)) {
  test(`${roleName} @768px`, async ({ browser }) => {
    const page = await browser.newPage({ viewport: { width: 768, height: 1024 } });
    await login(page, roleData.email);
    for (const route of roleData.routes) {
      try {
        await page.goto(`${BASE_URL}${route}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
        await page.waitForTimeout(2000);
        await checkPage(page, `${roleName}${route} @768px`);
      } catch (e: any) {
        console.log(`⊘ ${roleName}${route} @768px — ${e.message?.substring(0, 60)}`);
      }
    }
    await page.close();
  });
}
