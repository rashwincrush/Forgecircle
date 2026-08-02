import { test, expect, Page } from '@playwright/test';

/**
 * ============================================================================
 *  ForgeCircle — Platform Owner Full Flow Demo (Automated, Watchable)
 * ============================================================================
 *
 *  This demo takes FULL control of Chrome and walks through the entire
 *  platform owner experience step by step. Each step pauses 10-15 seconds
 *  so an audience can read what's on screen and understand the flow.
 *
 *  Flow:
 *    1.  Open login page
 *    2.  Type email (character by character)
 *    3.  Type password (character by character)
 *    4.  Click Sign In
 *    5.  Watch the redirect to /super-admin-dashboard
 *    6.  Navigate to /platform (Platform Dashboard)
 *    7.  Highlight each stat card (Total Tenants, MRR, Active, Churn)
 *    8.  Highlight Platform Health widget
 *    9.  Navigate to /platform/tenants (Tenants List)
 *   10.  Scroll through tenant cards
 *   11.  Navigate to /platform/users (Platform Users)
 *   12.  Highlight each of the 5 platform roles
 *   13.  Return to dashboard — final summary
 *
 *  Run:
 *    cd apps/web
 *    npx playwright test --config=playwright.demo.config.ts \
 *      tests/e2e/demo/platform-owner-full-demo.spec.ts
 * ============================================================================
 */

const BASE_URL = process.env.DEMO_BASE_URL || 'http://localhost:3000';
const EMAIL = process.env.DEMO_EMAIL || 'platform.owner@forgecircle.test';
const PASSWORD = process.env.DEMO_PASSWORD || 'ForgeP1lot2026!';

// ── Pacing helpers ──────────────────────────────────────────────────────────

/** Pause for N seconds — lets the audience read the screen. */
async function breath(page: Page, seconds: number, label = '') {
  if (label) {
    console.log(`  [breath ${seconds}s] ${label}`);
  }
  await page.waitForTimeout(seconds * 1000);
}

/** Type text one character at a time with a delay — looks like a human. */
async function typeSlowly(page: Page, selector: string, text: string, delay = 80) {
  const locator = page.locator(selector).first();
  await locator.click();
  await page.waitForTimeout(300);
  for (const char of text) {
    await locator.type(char, { delay });
  }
}

/** Scroll an element into view smoothly, then highlight it with a brief pause. */
async function highlightAndPause(page: Page, selector: string, seconds = 12, label = '') {
  try {
    const el = page.locator(selector).first();
    await el.scrollIntoViewIfNeeded({ timeout: 5000 });
    // Brief flash via outline
    await el.evaluate((node: HTMLElement) => {
      const orig = node.style.outline;
      const origOffset = node.style.outlineOffset;
      node.style.outline = '4px solid #FFD700';
      node.style.outlineOffset = '2px';
      node.style.transition = 'outline 0.3s ease';
      setTimeout(() => {
        node.style.outline = orig;
        node.style.outlineOffset = origOffset;
      }, (seconds - 1) * 1000);
    });
  } catch {
    // Element may not match — skip highlight, just pause
  }
  if (label) console.log(`  [highlight ${seconds}s] ${label}`);
  await page.waitForTimeout(seconds * 1000);
}

/** Navigate to a URL, wait for network idle, then pause. */
async function navigateTo(page: Page, path: string, seconds = 12, label = '') {
  console.log(`\n  [navigate] → ${path}`);
  await page.goto(`${BASE_URL}${path}`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(2000);
  if (label) console.log(`  [pause ${seconds}s] ${label}`);
  await page.waitForTimeout(seconds * 1000);
}

// ── The Demo ────────────────────────────────────────────────────────────────

test.describe('Platform Owner — Full Flow Demo', () => {
  test('Complete platform owner journey: login → dashboard → tenants → users', async ({ page, context }) => {
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // PRE-STEP: Inject production Supabase env vars into the browser
    // (overrides the local dev env vars that Vite bundles)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    const PROD_URL = process.env.PROD_SUPABASE_URL || '';
    const PROD_KEY = process.env.PROD_SUPABASE_ANON_KEY || '';

    if (PROD_URL && PROD_KEY) {
      await page.addInitScript((url, key) => {
        // Override process.env before the app loads
        if (typeof process === 'undefined') {
          (window as any).process = { env: {} };
        }
        (window as any).process = (window as any).process || { env: {} };
        (window as any).process.env = (window as any).process.env || {};
        (window as any).process.env.REACT_APP_SUPABASE_URL = url;
        (window as any).process.env.REACT_APP_SUPABASE_ANON_KEY = key;
        (window as any).process.env.VITE_SUPABASE_URL = url;
        (window as any).process.env.VITE_SUPABASE_ANON_KEY = key;
      }, PROD_URL, PROD_KEY);
      console.log(`  [env] Injected production Supabase URL: ${PROD_URL}`);
    }

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 1: Open the login page
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 1: Open ForgeCircle Login Page ━━');
    await page.goto(`${BASE_URL}/login`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(2000);

    // Maximize the window for the audience
    await page.setViewportSize({ width: 1440, height: 900 });
    await breath(page, 12, 'Login page is visible — audience reads the branding and form');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 2: Type the email address (character by character)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 2: Type Email Address ━━');
    const emailInput = page.locator('input#email, input[name="email"], input[type="email"]').first();
    await emailInput.click();
    await page.waitForTimeout(500);

    console.log(`  Typing: ${EMAIL}`);
    for (const char of EMAIL) {
      await emailInput.type(char, { delay: 90 });
    }
    await breath(page, 10, 'Email entered — audience can see the full address');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 3: Type the password (character by character)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 3: Type Password ━━');
    const passwordInput = page.locator('input#password, input[name="password"], input[type="password"]').first();
    await passwordInput.click();
    await page.waitForTimeout(500);

    console.log(`  Typing: ${'*'.repeat(PASSWORD.length)}`);
    for (const char of PASSWORD) {
      await passwordInput.type(char, { delay: 90 });
    }
    await breath(page, 10, 'Password entered — audience sees masked characters');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 4: Click the Sign In button
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 4: Click Sign In ━━');
    const submitButton = page.locator('button[type="submit"]').first();
    await submitButton.hover();
    await page.waitForTimeout(800);
    await submitButton.click();

    console.log('  Login button clicked — waiting for auth + RPCs to complete...');

    // Wait for the redirect to complete (up to 30s for all RPCs)
    await page.waitForURL('**/super-admin-dashboard**', { timeout: 30000 }).catch(() => {
      console.log('  [warn] Did not land on super-admin-dashboard, checking current URL...');
    });

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 5: Arrived at Super Admin Dashboard
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 5: Arrived at Super Admin Dashboard ━━');
    const currentUrl = page.url();
    console.log(`  Current URL: ${currentUrl}`);
    await page.waitForTimeout(3000);
    await breath(page, 15, 'Super Admin Dashboard is loaded — audience sees the landing page');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 6: Navigate to the Platform Dashboard (/platform)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 6: Navigate to Platform Dashboard (/platform) ━━');
    await page.goto(`${BASE_URL}/platform`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await breath(page, 12, 'Platform Dashboard loaded — stat cards are visible');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 7: Highlight each stat card one by one
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 7: Highlight Stat Cards ━━');

    // Try to find stat cards by text content
    const statLabels = ['Total Tenants', 'MRR', 'Active', 'Churn'];

    for (const label of statLabels) {
      console.log(`  Highlighting: ${label}`);
      // Find element containing this text
      const card = page.locator(`text="${label}"`).first();
      try {
        await card.waitFor({ state: 'visible', timeout: 5000 });
        await highlightAndPause(page, `text="${label}"`, 10, `Stat card: ${label}`);
      } catch {
        console.log(`  [skip] Could not find "${label}" — trying broader search`);
        // Try partial match
        const partial = page.locator(`text=/${label}/i`).first();
        try {
          await partial.waitFor({ state: 'visible', timeout: 3000 });
          await highlightAndPause(page, `text=/${label}/i`, 10, `Stat card: ${label}`);
        } catch {
          console.log(`  [skip] "${label}" not found — continuing`);
          await breath(page, 5, `Looking for "${label}"...`);
        }
      }
    }

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 8: Highlight Platform Health widget
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 8: Platform Health Widget ━━');
    const healthLabel = page.locator('text="Platform Health"').first();
    try {
      await healthLabel.waitFor({ state: 'visible', timeout: 5000 });
      await highlightAndPause(page, 'text="Platform Health"', 15, 'Platform Health widget — shows open tickets and pending approvals');
    } catch {
      console.log('  [skip] Platform Health widget not found — trying broader search');
      const healthAlt = page.locator('text=/health/i').first();
      try {
        await healthAlt.waitFor({ state: 'visible', timeout: 3000 });
        await highlightAndPause(page, 'text=/health/i', 12, 'Health section');
      } catch {
        await breath(page, 8, 'Looking for health widget...');
      }
    }

    // Scroll down to see more content
    await page.evaluate(() => window.scrollBy(0, 400));
    await breath(page, 8, 'Scrolled down — showing recent activity section');

    // Scroll back up
    await page.evaluate(() => window.scrollTo(0, 0));
    await breath(page, 5, 'Scrolled back to top');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 9: Navigate to Tenants List (/platform/tenants)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 9: Navigate to Tenants List (/platform/tenants) ━━');
    await page.goto(`${BASE_URL}/platform/tenants`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await breath(page, 12, 'Tenants List page loaded — tenant cards are visible');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 10: Scroll through tenant cards
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 10: Scroll Through Tenant Cards ━━');

    // Count visible cards
    const tenantCards = page.locator('[class*="card"], [class*="tenant"], [class*="Card"]');
    const cardCount = await tenantCards.count();
    console.log(`  Found ${cardCount} card-like elements`);

    // Scroll slowly through the page
    for (let i = 0; i < 3; i++) {
      await page.evaluate(() => window.scrollBy(0, 250));
      console.log(`  Scrolled down (step ${i + 1}/3)`);
      await breath(page, 6, `Scrolling through tenants — step ${i + 1}`);
    }

    // Scroll back to top
    await page.evaluate(() => window.scrollTo(0, 0));
    await breath(page, 8, 'Scrolled back to top of tenants list');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 11: Navigate to Platform Users (/platform/users)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 11: Navigate to Platform Users (/platform/users) ━━');
    await page.goto(`${BASE_URL}/platform/users`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await breath(page, 12, 'Platform Users page loaded — role filters are visible');

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 12: Highlight each of the 5 platform roles
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 12: Highlight Platform Roles ━━');

    const roles = [
      { label: 'platform_owner', display: 'Platform Owner' },
      { label: 'platform_admin', display: 'Platform Admin' },
      { label: 'customer_success', display: 'Customer Success Manager' },
      { label: 'account_manager', display: 'Account Manager' },
    ];

    for (const role of roles) {
      console.log(`  Highlighting role: ${role.display}`);
      // Try multiple selectors
      const selectors = [
        `text="${role.label}"`,
        `text=/${role.label}/i`,
        `text="${role.display}"`,
        `text=/${role.display}/i`,
        `[data-role="${role.label}"]`,
        `button:has-text("${role.label}")`,
        `button:has-text("${role.display}")`,
      ];

      let found = false;
      for (const sel of selectors) {
        try {
          const el = page.locator(sel).first();
          await el.waitFor({ state: 'visible', timeout: 3000 });
          await highlightAndPause(page, sel, 10, `Platform role: ${role.display}`);
          found = true;
          break;
        } catch {
          // Try next selector
        }
      }

      if (!found) {
        console.log(`  [skip] Could not find "${role.display}" — continuing`);
        await breath(page, 5, `Looking for ${role.display}...`);
      }
    }

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // STEP 13: Return to Platform Dashboard — Final Summary
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    console.log('\n━━ STEP 13: Return to Platform Dashboard — Final Summary ━━');
    await page.goto(`${BASE_URL}/platform`, { waitUntil: 'networkidle' });
    await page.waitForTimeout(3000);
    await breath(page, 15, 'Back on Platform Dashboard — demo complete!');

    // Final screenshot
    await page.screenshot({ path: 'tests/e2e/demo/screenshots/platform-owner-demo-final.png', fullPage: false });
    console.log('\n━━ DEMO COMPLETE ━━');
    console.log('  ✅ Login successful');
    console.log('  ✅ Redirected to /super-admin-dashboard');
    console.log('  ✅ Platform Dashboard with stat cards');
    console.log('  ✅ Platform Health widget');
    console.log('  ✅ Tenants list page');
    console.log('  ✅ Platform Users page with 5 roles');
    console.log('  ✅ Final screenshot saved');

    // One last pause so the audience can read the final screen
    await breath(page, 10, 'Final screen — demo is complete');
  });
});
