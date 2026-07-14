// Quick diagnostic: check body classes + CSS vars for each theme
import { chromium } from 'playwright';

const BASE = 'http://localhost:3001';

async function run() {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await context.newPage();

  const themes = [
    { name: 'light-p1', mode: 'light', accent: 'p1' },
    { name: 'light-p3', mode: 'light', accent: 'p3' },
    { name: 'light-p6', mode: 'light', accent: 'p6' },
    { name: 'night-p1', mode: 'night', accent: 'p1' },
    { name: 'night-p3', mode: 'night', accent: 'p3' },
    { name: 'night-p6', mode: 'night', accent: 'p6' },
  ];

  for (const t of themes) {
    // Set localStorage BEFORE any navigation
    await page.goto(BASE, { waitUntil: 'domcontentloaded' });
    await page.evaluate(({ m, a }) => {
      localStorage.setItem('FC_DEV_BYPASS_ROLE', 'super_admin');
      localStorage.setItem('fc_theme_v3', JSON.stringify({ mode: m, accent: a }));
    }, { m: t.mode, a: t.accent });

    // Navigate to dashboard — this triggers a fresh page load
    await page.goto(`${BASE}/super-admin-dashboard`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(4000);

    // Click the role switcher if present
    const switchBtn = page.locator('[data-testid="dev-role-switch-super_admin"]');
    if (await switchBtn.count() > 0) {
      await switchBtn.click();
      await page.waitForTimeout(2000);
    }

    const result = await page.evaluate(() => {
      const bodyClasses = Array.from(document.body.classList);
      const sb = document.querySelector('.v3-sidebar');
      const sbCs = sb ? getComputedStyle(sb) : null;
      return {
        bodyClasses,
        fcPrimary: sbCs?.getPropertyValue('--fc-primary').trim(),
        sbAccent: sbCs?.getPropertyValue('--sb-accent').trim(),
        fcSidebar: sbCs?.getPropertyValue('--fc-sidebar').trim(),
        sbBg: sbCs?.getPropertyValue('--sb-bg').trim(),
        brandMarkBg: sb?.querySelector('.v3-brand-mark') ? getComputedStyle(sb.querySelector('.v3-brand-mark')).backgroundColor : null,
      };
    });

    console.log(`\n${t.name}:`);
    console.log(`  body classes: ${result.bodyClasses.join(', ')}`);
    console.log(`  --fc-primary: ${result.fcPrimary}`);
    console.log(`  --sb-accent:  ${result.sbAccent}`);
    console.log(`  --fc-sidebar: ${result.fcSidebar}`);
    console.log(`  --sb-bg:      ${result.sbBg}`);
    console.log(`  brand mark:   ${result.brandMarkBg}`);
  }

  await browser.close();
}

run().catch(console.error);
