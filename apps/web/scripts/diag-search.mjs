// Quick diagnostic: test search functionality
import { chromium } from 'playwright';

const BASE = 'http://localhost:3001';

async function run() {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await context.newPage();

  // Setup
  await page.goto(BASE, { waitUntil: 'domcontentloaded' });
  await page.evaluate(() => {
    localStorage.setItem('FC_DEV_BYPASS_ROLE', 'super_admin');
    localStorage.setItem('fc_theme_v3', JSON.stringify({ mode: 'light', accent: 'p1' }));
  });
  await page.goto(`${BASE}/super-admin-dashboard`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(4000);

  const switchBtn = page.locator('[data-testid="dev-role-switch-super_admin"]');
  if (await switchBtn.count() > 0) {
    await switchBtn.click();
    await page.waitForTimeout(2000);
  }

  // Check search input
  const searchInput = page.locator('.v3-search-input');
  console.log(`Search input count: ${await searchInput.count()}`);

  if (await searchInput.count() > 0) {
    const queries = ['users', 'admin', 'placement', 'events', 'people', 'analytics', 'xyz'];
    for (const q of queries) {
      await searchInput.fill(q);
      await page.waitForTimeout(500);

      const result = await page.evaluate(() => {
        const sb = document.querySelector('.v3-sidebar');
        if (!sb) return { sections: 0, items: 0, details: [] };
        const sections = Array.from(sb.querySelectorAll('.v3-nav-section'));
        let totalItems = 0;
        const details = sections.map((sec) => {
          const label = sec.querySelector('.v3-section-label')?.textContent?.trim();
          const items = Array.from(sec.querySelectorAll('.v3-nav-item')).map((i) =>
            i.querySelector('span')?.textContent?.trim()
          );
          totalItems += items.length;
          return { label, items };
        });
        return { sections: sections.length, items: totalItems, details };
      });

      console.log(`\n"${q}": ${result.sections} sections, ${result.items} items`);
      for (const d of result.details) {
        console.log(`  ${d.label}: ${d.items.join(', ')}`);
      }
    }
    await searchInput.fill('');
  }

  await browser.close();
}

run().catch(console.error);
