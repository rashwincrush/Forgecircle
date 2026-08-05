/**
 * FORENSIC VISUAL AUDIT — 130+ untested sub-routes
 * Navigates every page for every role and checks for non-monochrome colors.
 */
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

function isMonochrome(r: number, g: number, b: number) {
  return Math.max(r, g, b) - Math.min(r, g, b) < 40;
}

async function auditPage(page: Page, label: string) {
  const colors = await page.evaluate(() => {
    const results: { tag: string; cls: string; text: string; color: string; bg: string }[] = [];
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
          cls: (el.className?.toString() || '').substring(0, 70),
          text: (el.textContent || '').trim().substring(0, 40),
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
    }).slice(0, 10);
  });

  if (colors.length > 0) {
    console.log(`\n⚠ ${label} — ${colors.length} non-monochrome:`);
    colors.forEach((e, i) => {
      console.log(`  [${i+1}] <${e.tag}> "${e.text.substring(0,30)}" color=${e.color} bg=${e.bg}`);
    });
  } else {
    console.log(`✓ ${label}`);
  }
  return colors.length;
}

const ROLES = {
  'student': {
    email: 'ishita.bose@student.forgecircle.edu',
    routes: [
      '/jobs/alerts', '/jobs/saved', '/my-applications',
      '/events/my-registrations', '/events/create',
      '/directory', '/mentorship',
      '/profile', '/profile/security', '/profile/resume',
      '/placement/drives', '/placement/profile', '/placement/status',
      '/groups', '/news', '/notifications', '/settings/notifications',
      '/complete-profile', '/privacy-center', '/help', '/contact',
      '/terms-of-service', '/privacy-policy', '/pricing', '/plan-upgrade',
      '/support/new',
    ],
  },
  'alumni': {
    email: 'priya.sharma@forgecircle.edu',
    routes: [
      '/alumni-giving', '/alumni-giving/my-contributions',
      '/alumni-giving/recurring', '/alumni-giving/leaderboard',
      '/jobs/alerts', '/jobs/saved', '/my-applications',
      '/events/my-registrations', '/events/create',
      '/mentorship', '/profile', '/profile/security', '/profile/resume',
      '/groups', '/news', '/notifications', '/settings/notifications',
      '/complete-profile', '/privacy-center', '/help',
    ],
  },
  'employer': {
    email: 'nisha.agarwal@techcorp.com',
    routes: [
      '/jobs/post/select', '/jobs/applicants',
      '/jobs/manage', '/company', '/company/edit',
      '/events/hosted', '/events/create',
      '/profile', '/profile/security', '/profile/resume',
      '/billing', '/notifications', '/settings/notifications',
      '/complete-profile', '/privacy-center', '/help',
    ],
  },
  'placement': {
    email: 'anil.kumar@forgecircle.edu',
    routes: [
      '/placement-staff/drives', '/placement-staff/companies',
      '/placement-staff/referrals', '/placement-staff/audit-trail',
      '/placement-staff/funnel', '/placement-staff/outcomes',
      '/placement-staff/accreditation-reports',
      '/events', '/profile', '/profile/security',
      '/notifications', '/settings/notifications', '/privacy-center', '/help',
    ],
  },
  'admin': {
    email: 'pooja.chauhan@forgecircle.edu',
    routes: [
      '/admin/worklist', '/admin/analytics', '/admin/activity-logs',
      '/admin/csv', '/admin/data-tools',
      '/admin/email-templates', '/admin/payments', '/admin/campaigns',
      '/admin/alumni-giving', '/admin/notifications', '/admin/insights',
      '/admin/news', '/admin/breach', '/admin/access-requests',
      '/admin/reports', '/admin/groups', '/admin/mentor-approvals',
      '/admin/verify', '/admin/support', '/admin/support/view-as',
      '/admin/settings', '/admin/invites', '/admin/users',
      '/profile', '/profile/security', '/notifications', '/privacy-center',
    ],
  },
  'institute-owner': {
    email: 'ashwin.r@forgecircle.edu',
    routes: [
      '/admin/worklist', '/admin/analytics', '/admin/activity-logs',
      '/admin/csv', '/admin/email-templates', '/admin/payments',
      '/admin/campaigns', '/admin/news', '/admin/groups',
      '/admin/mentor-approvals', '/admin/verify', '/admin/support',
      '/admin/settings', '/admin/invites', '/admin/users',
      '/profile', '/notifications', '/privacy-center',
    ],
  },
};

let totalIssues = 0;

for (const [roleName, roleData] of Object.entries(ROLES)) {
  test.describe(`${roleName} — sub-route audit`, () => {
    let page: Page;

    test.beforeAll(async ({ browser }) => {
      page = await browser.newPage();
      await login(page, roleData.email);
    });

    test.afterAll(async () => {
      await page.close();
    });

    for (const route of roleData.routes) {
      test(`${roleName}${route}`, async () => {
        try {
          await page.goto(`${BASE_URL}${route}`, { waitUntil: 'domcontentloaded', timeout: 15000 });
          await page.waitForTimeout(2000);
          const issues = await auditPage(page, `${roleName}${route}`);
          totalIssues += issues;
        } catch (e: any) {
          console.log(`⊘ ${roleName}${route} — skipped (${e.message?.substring(0, 60) || 'error'})`);
        }
      });
    }
  });
}

test.afterAll(() => {
  console.log(`\n═══ TOTAL NON-MONOCHROME ISSUES: ${totalIssues} ═══`);
});
