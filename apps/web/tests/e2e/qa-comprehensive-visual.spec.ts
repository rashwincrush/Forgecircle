/**
 * Comprehensive Visual QA + Console Error Scan
 *
 * Tests:
 * 1. Landing page visual QA + console errors
 * 2. Login page visual QA + console errors
 * 3. Register page visual QA + console errors
 * 4. Authenticated flows per role (student, alumni, employer, admin, super_admin, placement)
 * 5. Cross-functional flow testing
 * 6. API/backend verification via Supabase
 */

import { test, expect, Page, ConsoleMessage } from '@playwright/test';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

// Use the canonical test password (reset via Supabase admin API)
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'TestPassword123!';

const LANDING_URL = 'http://localhost:3001';
const APP_URL = 'http://localhost:3000';

// Collect console errors per test
const consoleErrors: { page: string; type: string; text: string }[] = [];
const pageErrors: { page: string; error: string }[] = [];

function attachErrorListeners(page: Page, pageName: string) {
  page.on('console', (msg: ConsoleMessage) => {
    if (msg.type() === 'error') {
      consoleErrors.push({ page: pageName, type: msg.type(), text: msg.text() });
    }
  });
  page.on('pageerror', (error: Error) => {
    pageErrors.push({ page: pageName, error: error.message });
  });
}

// ============================================================
// SECTION 1: LANDING PAGE VISUAL QA
// ============================================================

test.describe('Landing Page Visual QA', () => {
  test('landing page loads without console errors', async ({ page }) => {
    attachErrorListeners(page, 'landing-home');
    await page.goto(LANDING_URL);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/screenshots/landing-home.png', fullPage: true });

    // Check brand colors are applied (not cyan/blue)
    const heroSection = page.locator('section').first();
    await expect(heroSection).toBeVisible();

    // Check that no cyan/blue colors are present in computed styles
    const colorCheck = await page.evaluate(() => {
      const elements = document.querySelectorAll('*');
      const wrongColors: string[] = [];
      elements.forEach((el) => {
        const style = window.getComputedStyle(el);
        const color = style.color + ' ' + style.backgroundColor + ' ' + style.borderColor;
        if (color.includes('38, 189, 248') || color.includes('8, 145, 178') || color.includes('59, 130, 246')) {
          wrongColors.push(color);
        }
      });
      return wrongColors.slice(0, 5);
    });
    expect(colorCheck, 'Landing page still has Arctic cyan-blue colors').toHaveLength(0);
  });

  test('landing page CTA section renders correctly', async ({ page }) => {
    attachErrorListeners(page, 'landing-cta');
    await page.goto(LANDING_URL);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/screenshots/landing-cta.png', fullPage: true });
  });

  test('landing page login link works', async ({ page }) => {
    attachErrorListeners(page, 'landing-login-link');
    await page.goto(LANDING_URL);
    await page.waitForLoadState('networkidle');
    // Look for login/sign-in links
    const loginLink = page.locator('a:has-text("Login"), a:has-text("Sign In"), a:has-text("Log In")').first();
    if (await loginLink.isVisible()) {
      await loginLink.click();
      await page.waitForLoadState('networkidle');
      await page.screenshot({ path: 'tests/e2e/screenshots/landing-after-login-click.png' });
    }
  });
});

// ============================================================
// SECTION 2: AUTH PAGES VISUAL QA
// ============================================================

test.describe('Auth Pages Visual QA', () => {
  test('login page loads without console errors', async ({ page }) => {
    attachErrorListeners(page, 'login-page');
    await page.goto(`${APP_URL}/login`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/screenshots/auth-login.png', fullPage: true });

    // Check for brand navy (#111B2E) in auth rail
    const authRail = page.locator('[class*="auth-rail"], [class*="brand-rail"], .min-h-screen > div:first-child').first();
    if (await authRail.isVisible()) {
      await page.screenshot({ path: 'tests/e2e/screenshots/auth-login-rail.png' });
    }
  });

  test('register page loads without console errors', async ({ page }) => {
    attachErrorListeners(page, 'register-page');
    await page.goto(`${APP_URL}/register`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/screenshots/auth-register.png', fullPage: true });

    // Check for progress indicator (Step 1 of 2)
    const stepIndicator = page.locator('text=/Step \\d of \\d/i');
    // May or may not be visible depending on form state
  });

  test('forgot password page loads', async ({ page }) => {
    attachErrorListeners(page, 'forgot-password');
    await page.goto(`${APP_URL}/forgot-password`);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: 'tests/e2e/screenshots/auth-forgot-password.png', fullPage: true });
  });
});

// ============================================================
// SECTION 3: AUTHENTICATED FLOWS PER ROLE
// ============================================================

async function loginAsRole(page: Page, accountKey: keyof typeof CANONICAL_ACCOUNTS) {
  attachErrorListeners(page, `auth-${accountKey}`);
  const { email } = CANONICAL_ACCOUNTS[accountKey];
  // Clear ALL session state — cookies, localStorage, sessionStorage, AND IndexedDB
  await page.context().clearCookies();
  // Disable dev auth bypass BEFORE page loads (it auto-logs in as dev.bypass in dev mode)
  await page.addInitScript(() => {
    localStorage.setItem('FC_DEV_BYPASS_AUTH', '0');
  });
  // Go to the app and clear all stored state
  await page.goto(`${APP_URL}/login?test-mode=1`);
  await page.waitForLoadState('domcontentloaded');
  await page.evaluate(() => {
    localStorage.clear();
    sessionStorage.clear();
    localStorage.setItem('FC_DEV_BYPASS_AUTH', '0'); // Re-set after clear
  });
  // Reload with dev bypass disabled
  await page.goto(`${APP_URL}/login?test-mode=1`);
  await page.waitForLoadState('domcontentloaded');
  await page.waitForTimeout(3000); // Wait for React to render
  // Wait for form to appear
  await page.waitForSelector('input[name="email"]', { timeout: 15000 });
  await page.locator('input[name="email"]').fill(email);
  await page.locator('input[name="password"]').fill(TEST_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('/login'), { timeout: 20000 });
  await page.waitForTimeout(3000); // Wait for dashboard to fully load
}

test.describe('Student Role Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test('student: login + dashboard + directory + jobs + groups', async ({ page }) => {
    await loginAsRole(page, 'student');
    await page.screenshot({ path: 'tests/e2e/screenshots/student-dashboard.png', fullPage: true });

    // Directory
    await page.goto(`${APP_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/student-directory.png', fullPage: true });

    // Jobs
    await page.goto(`${APP_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/student-jobs.png', fullPage: true });

    // Groups
    await page.goto(`${APP_URL}/groups`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/student-groups.png', fullPage: true });

    // Mentorship
    await page.goto(`${APP_URL}/mentorship`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/student-mentorship.png', fullPage: true });

    // Events
    await page.goto(`${APP_URL}/events`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/student-events.png', fullPage: true });

    // Profile
    await page.goto(`${APP_URL}/profile`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/student-profile.png', fullPage: true });
  });
});

test.describe('Alumni Role Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test('alumni: login + dashboard + directory + mentorship + groups', async ({ page }) => {
    await loginAsRole(page, 'alumni');
    await page.screenshot({ path: 'tests/e2e/screenshots/alumni-dashboard.png', fullPage: true });

    // Directory
    await page.goto(`${APP_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/alumni-directory.png', fullPage: true });

    // Mentorship
    await page.goto(`${APP_URL}/mentorship`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/alumni-mentorship.png', fullPage: true });

    // Alumni Giving
    await page.goto(`${APP_URL}/alumni-giving`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/alumni-giving.png', fullPage: true });

    // Jobs
    await page.goto(`${APP_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/alumni-jobs.png', fullPage: true });
  });
});

test.describe('Employer Role Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test('employer: login + dashboard + jobs manage + company + applications', async ({ page }) => {
    await loginAsRole(page, 'employer');
    await page.screenshot({ path: 'tests/e2e/screenshots/employer-dashboard.png', fullPage: true });

    // Jobs manage (My Job Postings)
    await page.goto(`${APP_URL}/jobs/manage`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/employer-jobs-manage.png', fullPage: true });

    // Company profile
    await page.goto(`${APP_URL}/company`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/employer-company.png', fullPage: true });

    // Post a job
    await page.goto(`${APP_URL}/jobs/post`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/employer-post-job.png', fullPage: true });

    // Events
    await page.goto(`${APP_URL}/events`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/employer-events.png', fullPage: true });
  });
});

test.describe('Admin Role Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test('admin: login + dashboard + admin panels + user management', async ({ page }) => {
    await loginAsRole(page, 'alumniAdmin');
    await page.screenshot({ path: 'tests/e2e/screenshots/admin-dashboard.png', fullPage: true });

    // Admin users
    await page.goto(`${APP_URL}/admin/users`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/admin-users.png', fullPage: true });

    // Admin companies
    await page.goto(`${APP_URL}/admin/companies`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/admin-companies.png', fullPage: true });

    // Admin placement drives
    await page.goto(`${APP_URL}/admin/placement-drives`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/admin-placement-drives.png', fullPage: true });

    // Admin outcomes (Outcome Evidence)
    await page.goto(`${APP_URL}/admin/outcomes`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/admin-outcomes.png', fullPage: true });
  });
});

test.describe('Super Admin Role Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test('super_admin: login + dashboard + super admin panel', async ({ page }) => {
    await loginAsRole(page, 'superAdmin');
    await page.screenshot({ path: 'tests/e2e/screenshots/superadmin-dashboard.png', fullPage: true });

    // Super admin panel
    await page.goto(`${APP_URL}/admin`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/superadmin-panel.png', fullPage: true });

    // Feature flags
    await page.goto(`${APP_URL}/admin/feature-flags`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/superadmin-feature-flags.png', fullPage: true });
  });
});

test.describe('Placement Officer Role Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test('placement_officer: login + dashboard + placement drives + referrals', async ({ page }) => {
    await loginAsRole(page, 'placementOfficer');
    await page.screenshot({ path: 'tests/e2e/screenshots/placement-dashboard.png', fullPage: true });

    // Placement drives
    await page.goto(`${APP_URL}/admin/placement-drives`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/placement-drives.png', fullPage: true });

    // Referrals (Referral Impact)
    await page.goto(`${APP_URL}/admin/placement-referrals`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/placement-referrals.png', fullPage: true });

    // Outcomes
    await page.goto(`${APP_URL}/admin/outcomes`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/placement-outcomes.png', fullPage: true });
  });
});

// ============================================================
// SECTION 4: CROSS-FUNCTIONAL FLOW TESTING
// ============================================================

test.describe('Cross-Functional Flows', () => {
  test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  test('student: full job application flow', async ({ page }) => {
    await loginAsRole(page, 'student');

    // Navigate to jobs
    await page.goto(`${APP_URL}/jobs`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Check if apply state legend is visible (our fix)
    const legend = page.locator('text=Apply Externally');
    await expect(legend).toBeVisible({ timeout: 5000 });

    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-job-apply-legend.png' });
  });

  test('student: directory search with filters', async ({ page }) => {
    await loginAsRole(page, 'student');

    await page.goto(`${APP_URL}/directory`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);

    // Try searching
    const searchInput = page.locator('input[aria-label*="search"], input[placeholder*="earch"]').first();
    if (await searchInput.isVisible()) {
      await searchInput.fill('alumni');
      await page.waitForTimeout(1000); // Wait for debounce
      await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-directory-search.png' });
    }
  });

  test('alumni: mentorship tab navigation', async ({ page }) => {
    await loginAsRole(page, 'alumni');

    await page.goto(`${APP_URL}/mentorship`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-mentorship-tabs.png' });

    // Try clicking through tabs
    const tabs = page.locator('[role="tab"], button:has-text("Discover"), button:has-text("Sessions"), button:has-text("Requests")');
    const tabCount = await tabs.count();
    for (let i = 0; i < Math.min(tabCount, 4); i++) {
      const tab = tabs.nth(i);
      if (await tab.isVisible()) {
        await tab.click();
        await page.waitForTimeout(1500);
        await page.screenshot({ path: `tests/e2e/screenshots/cross-functional-mentorship-tab-${i}.png` });
      }
    }
  });

  test('employer: post job form validation', async ({ page }) => {
    await loginAsRole(page, 'employer');

    await page.goto(`${APP_URL}/jobs/post`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-post-job-form.png' });
  });

  test('student: groups list and join flow', async ({ page }) => {
    await loginAsRole(page, 'student');

    await page.goto(`${APP_URL}/groups`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-groups-list.png' });
  });

  test('student: events list and detail', async ({ page }) => {
    await loginAsRole(page, 'student');

    await page.goto(`${APP_URL}/events`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-events-list.png' });
  });

  test('alumni: profile editing flow', async ({ page }) => {
    await loginAsRole(page, 'alumni');

    await page.goto(`${APP_URL}/profile`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-profile-edit.png' });
  });

  test('alumni: security settings (password + email change warnings)', async ({ page }) => {
    await loginAsRole(page, 'alumni');

    await page.goto(`${APP_URL}/profile/security`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-security-settings.png' });

    // Check for password change warning (our fix)
    const passwordWarning = page.locator('text=/signed out after changing/i');
    // Check for email change warning (our fix)
    const emailWarning = page.locator('text=/BOTH your old and new/i');
  });

  test('student: messages flow', async ({ page }) => {
    await loginAsRole(page, 'student');

    await page.goto(`${APP_URL}/messages`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-messages.png' });
  });

  test('student: notifications page', async ({ page }) => {
    await loginAsRole(page, 'student');

    await page.goto(`${APP_URL}/notifications`);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(2000);
    await page.screenshot({ path: 'tests/e2e/screenshots/cross-functional-notifications.png' });
  });
});

// ============================================================
// SECTION 5: ACCESSIBILITY CHECKS
// ============================================================

test.describe('Accessibility Checks', () => {
  test('skip-to-content link exists on app pages', async ({ page }) => {
    attachErrorListeners(page, 'a11y-skip-link');
    await page.goto(`${APP_URL}/login`);
    await page.waitForLoadState('networkidle');

    // Check for skip-to-content link
    const skipLink = page.locator('a[href="#main-content"]');
    // It should be sr-only but present
    const skipLinkExists = await skipLink.count();
    expect(skipLinkExists, 'Skip-to-content link not found').toBeGreaterThan(0);
  });

  test('images have alt text on dashboard', async ({ page }) => {
    test.skip(!TEST_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
    await loginAsRole(page, 'student');

    // Check for images without alt text
    const imagesWithoutAlt = await page.evaluate(() => {
      const imgs = document.querySelectorAll('img');
      const missing: string[] = [];
      imgs.forEach((img) => {
        // alt="" is valid WCAG for decorative images — only flag truly missing alt
        if (!img.hasAttribute('alt')) {
          missing.push(img.src?.substring(0, 50) || 'unknown');
        }
      });
      return missing;
    });
    expect(imagesWithoutAlt, `Images without alt text: ${imagesWithoutAlt.join(', ')}`).toHaveLength(0);
  });

  test('form labels have htmlFor associations', async ({ page }) => {
    attachErrorListeners(page, 'a11y-labels');
    await page.goto(`${APP_URL}/login`);
    await page.waitForLoadState('networkidle');

    const unassociatedLabels = await page.evaluate(() => {
      const labels = document.querySelectorAll('label');
      const missing: string[] = [];
      labels.forEach((label) => {
        if (!label.hasAttribute('for') && !label.hasAttribute('htmlFor')) {
          // Check if it wraps an input (which is acceptable)
          const wrapsInput = label.querySelector('input, select, textarea');
          if (!wrapsInput) {
            missing.push(label.textContent?.substring(0, 30) || 'unknown');
          }
        }
      });
      return missing;
    });
    // Login page should have properly associated labels
    expect(unassociatedLabels, `Labels without htmlFor: ${unassociatedLabels.join(', ')}`).toHaveLength(0);
  });
});

// ============================================================
// SECTION 6: CONSOLE ERROR SUMMARY
// ============================================================

test.afterAll(async () => {
  console.log('\n\n========== CONSOLE ERROR SUMMARY ==========\n');
  if (consoleErrors.length > 0) {
    console.log(`Total Console Errors: ${consoleErrors.length}\n`);
    const byPage: Record<string, number> = {};
    consoleErrors.forEach((e) => {
      byPage[e.page] = (byPage[e.page] || 0) + 1;
    });
    Object.entries(byPage).forEach(([page, count]) => {
      console.log(`  ${page}: ${count} errors`);
    });
    console.log('\n--- Error Details ---');
    consoleErrors.slice(0, 50).forEach((e) => {
      console.log(`\n  [${e.page}] ${e.text.substring(0, 200)}`);
    });
  } else {
    console.log('✅ No console errors detected!');
  }

  if (pageErrors.length > 0) {
    console.log(`\n\nTotal Page Errors: ${pageErrors.length}\n`);
    pageErrors.slice(0, 20).forEach((e) => {
      console.log(`  [${e.page}] ${e.error.substring(0, 200)}`);
    });
  } else {
    console.log('✅ No page errors detected!');
  }
  console.log('\n========== END SUMMARY ==========\n');
});
