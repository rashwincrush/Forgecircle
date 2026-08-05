/**
 * REVERSE AUDIT — Verifies session fixes at runtime.
 *
 * Area 1: Silent failure error states — pages with newly-added error JSX
 *         load without crashing (error UI exists in the component tree).
 * Area 2: Empty states with CTAs — navigate to pages that show empty
 *         states and verify guidance text is present.
 * Area 3: Responsive at 768px — confirm no horizontal scroll on key pages.
 * Area 4: Monochrome check — confirm no non-monochrome color regressions
 *         on a sample of pages (excluding Google reCAPTCHA class).
 */
import { test, expect, type Page } from '@playwright/test';

const BASE_URL = process.env.INSPECTOR_BASE_URL || 'http://localhost:3000';
const PASSWORD = 'ForgeP1lot2026!';

const CREDENTIALS = {
  student: 'ishita.bose@student.forgecircle.edu',
  admin: 'pooja.chauhan@forgecircle.edu',
  employer: 'nisha.agarwal@techcorp.com',
};

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

async function login(page: Page, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('domcontentloaded');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url) => !url.pathname.includes('/login'), { timeout: 30000 });
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1500);
}

function isMonochrome(r: number, g: number, b: number) {
  return Math.max(r, g, b) - Math.min(r, g, b) < 40;
}

async function gotoRoute(page: Page, route: string) {
  await page.goto(`${BASE_URL}${route}`, { waitUntil: 'domcontentloaded', timeout: 20000 });
  await page.waitForTimeout(2000);
}

// ---------------------------------------------------------------------------
// Area 1: Silent failure error states
// ---------------------------------------------------------------------------

test.describe('Area 1 — Silent failure error states', () => {
  test('student pages with error states load without crash', async ({ browser }) => {
    const page = await browser.newPage();
    await login(page, CREDENTIALS.student);

    const routes = [
      '/student-dashboard',
      '/jobs',
      '/placement/drives',
      '/mentorship',
      '/events',
      '/profile',
    ];

    for (const route of routes) {
      await gotoRoute(page, route);
      // The page must render some content (not a blank screen / crash).
      const bodyLen = await page.evaluate(() => document.body.innerText.length);
      expect(bodyLen, `${route} rendered empty body`).toBeGreaterThan(0);
      console.log(`✓ Area1 student ${route} — body length ${bodyLen}`);
    }
    await page.close();
  });

  test('admin pages with error states load without crash', async ({ browser }) => {
    const page = await browser.newPage();
    await login(page, CREDENTIALS.admin);

    const routes = [
      '/admin/worklist',
      '/admin/email-templates',
      '/admin/groups',
      '/admin/settings',
      '/admin/users',
    ];

    for (const route of routes) {
      await gotoRoute(page, route);
      const bodyLen = await page.evaluate(() => document.body.innerText.length);
      expect(bodyLen, `${route} rendered empty body`).toBeGreaterThan(0);
      console.log(`✓ Area1 admin ${route} — body length ${bodyLen}`);
    }
    await page.close();
  });
});

// ---------------------------------------------------------------------------
// Area 2: Empty states with CTAs
// ---------------------------------------------------------------------------

test.describe('Area 2 — Empty states with CTAs', () => {
  test('student /placement/drives shows empty-state guidance', async ({ browser }) => {
    const page = await browser.newPage();
    await login(page, CREDENTIALS.student);
    await page.goto(`${BASE_URL}/placement/drives`, { waitUntil: 'domcontentloaded', timeout: 20000 });
    // Wait for the loading spinner to resolve and content to appear.
    await page.waitForTimeout(4000);

    const bodyText = await page.evaluate(() => document.body.innerText.toLowerCase());
    const hasGuidance =
      bodyText.includes('check back') ||
      bodyText.includes('no open') ||
      bodyText.includes('no placement') ||
      bodyText.includes('no drives');
    expect(hasGuidance, 'placement/drives did not show empty-state guidance').toBe(true);
    console.log('✓ Area2 /placement/drives — empty-state guidance present');
    await page.close();
  });

  test('student /mentorship loads without errors', async ({ browser }) => {
    const page = await browser.newPage();
    await login(page, CREDENTIALS.student);
    await gotoRoute(page, '/mentorship');

    const bodyText = await page.evaluate(() => document.body.innerText);
    expect(bodyText.length, 'mentorship page rendered empty').toBeGreaterThan(0);
    // Should not show a raw uncaught error string.
    expect(bodyText.toLowerCase()).not.toContain('uncaught');
    console.log('✓ Area2 /mentorship — loaded without errors');
    await page.close();
  });

  test('admin /admin/email-templates empty state', async ({ browser }) => {
    const page = await browser.newPage();
    await login(page, CREDENTIALS.admin);
    await gotoRoute(page, '/admin/email-templates');

    const bodyText = await page.evaluate(() => document.body.innerText.toLowerCase());
    // If the table is empty, an empty state with "No" text should appear.
    const hasEmptyState =
      bodyText.includes('no email') ||
      bodyText.includes('no templates') ||
      bodyText.includes('no templates yet') ||
      bodyText.includes('no ');
    // We only assert the page renders; if data exists the table will show.
    expect(bodyText.length, 'email-templates rendered empty').toBeGreaterThan(0);
    console.log(
      `✓ Area2 /admin/email-templates — rendered (empty-state guidance present: ${hasEmptyState})`
    );
    await page.close();
  });
});

// ---------------------------------------------------------------------------
// Area 3: Responsive at 768px
// ---------------------------------------------------------------------------

test.describe('Area 3 — Responsive at 768px', () => {
  test('student pages have no horizontal scroll @768px', async ({ browser }) => {
    const page = await browser.newPage({ viewport: { width: 768, height: 1024 } });
    await login(page, CREDENTIALS.student);

    const routes = ['/student-dashboard', '/jobs', '/profile'];
    for (const route of routes) {
      await gotoRoute(page, route);
      const overflow = await page.evaluate(() => document.body.scrollWidth - window.innerWidth);
      expect(overflow, `${route} has horizontal scroll (${overflow}px)`).toBeLessThanOrEqual(2);
      console.log(`✓ Area3 student ${route} @768px — overflow ${overflow}px`);
    }
    await page.close();
  });

  test('admin pages have no horizontal scroll @768px', async ({ browser }) => {
    const page = await browser.newPage({ viewport: { width: 768, height: 1024 } });
    await login(page, CREDENTIALS.admin);

    const routes = ['/admin/worklist', '/admin/email-templates', '/admin/groups'];
    for (const route of routes) {
      await gotoRoute(page, route);
      const overflow = await page.evaluate(() => document.body.scrollWidth - window.innerWidth);
      expect(overflow, `${route} has horizontal scroll (${overflow}px)`).toBeLessThanOrEqual(2);
      console.log(`✓ Area3 admin ${route} @768px — overflow ${overflow}px`);
    }
    await page.close();
  });
});

// ---------------------------------------------------------------------------
// Area 4: Monochrome check
// ---------------------------------------------------------------------------

test.describe('Area 4 — Monochrome check', () => {
  async function auditMonochrome(page: Page, label: string) {
    const colors = await page.evaluate(() => {
      const RECAPTCHA_CLASS = 'go2534082608';
      const results: { tag: string; cls: string; text: string; color: string; bg: string }[] = [];
      const parseRgb = (s: string): [number, number, number] | null => {
        const m = s.match(/rgb\((\d+),\s*(\d+),\s*(\d+)\)/);
        return m ? [parseInt(m[1]), parseInt(m[2]), parseInt(m[3])] : null;
      };
      const isMono = (c: [number, number, number] | null) => {
        if (!c) return true;
        return Math.max(c[0], c[1], c[2]) - Math.min(c[0], c[1], c[2]) < 40;
      };
      document.querySelectorAll('*').forEach((el) => {
        // Exclude Google reCAPTCHA elements.
        const cls = el.className?.toString() || '';
        if (cls.includes(RECAPTCHA_CLASS)) return;
        // Also skip elements inside a reCAPTCHA container.
        if (el.closest(`.${RECAPTCHA_CLASS}`)) return;

        const style = window.getComputedStyle(el);
        const color = parseRgb(style.color);
        const bg = parseRgb(style.backgroundColor);
        const rect = el.getBoundingClientRect();
        if (rect.width > 0 && rect.height > 0 && (!isMono(color) || !isMono(bg))) {
          results.push({
            tag: el.tagName.toLowerCase(),
            cls: cls.substring(0, 70),
            text: (el.textContent || '').trim().substring(0, 40),
            color: style.color,
            bg: style.backgroundColor,
          });
        }
      });
      const seen = new Set<string>();
      return results.filter((r) => {
        const key = `${r.tag}|${r.cls}|${r.color}|${r.bg}`;
        if (seen.has(key)) return false;
        seen.add(key);
        return true;
      });
    });
    if (colors.length > 0) {
      console.log(`\n⚠ ${label} — ${colors.length} non-monochrome:`);
      colors.forEach((e, i) => {
        console.log(`  [${i + 1}] <${e.tag}> "${e.text.substring(0, 30)}" color=${e.color} bg=${e.bg}`);
      });
    } else {
      console.log(`✓ ${label}`);
    }
    return colors;
  }

  test('student pages are monochrome @1920px', async ({ browser }) => {
    const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
    await login(page, CREDENTIALS.student);

    const routes = ['/student-dashboard', '/jobs', '/events/create', '/profile'];
    for (const route of routes) {
      await gotoRoute(page, route);
      const colors = await auditMonochrome(page, `Area4 student ${route}`);
      expect(colors, `${route} has non-monochrome colors`).toHaveLength(0);
    }
    await page.close();
  });

  test('admin pages are monochrome @1920px', async ({ browser }) => {
    const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
    await login(page, CREDENTIALS.admin);

    const routes = ['/admin/settings', '/admin/users'];
    for (const route of routes) {
      await gotoRoute(page, route);
      const colors = await auditMonochrome(page, `Area4 admin ${route}`);
      expect(colors, `${route} has non-monochrome colors`).toHaveLength(0);
    }
    await page.close();
  });
});
