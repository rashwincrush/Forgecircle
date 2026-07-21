/**
 * Profile Visual & UX Audit — CIRCLE-27
 *
 * Loads each profile-related route as an alumni user, captures full-page
 * and component-level screenshots, and runs an axe-core accessibility
 * baseline.  Does not fail on a11y violations; they are attached to the
 * test run for the audit report.
 *
 * Run:
 *   cd apps/web && npx playwright test tests/e2e/visual-inconsistency/profile-visual-ux-audit.spec.ts --reporter=line
 */
import { test, expect } from '@playwright/test';
import { AxeBuilder } from '@axe-core/playwright';
import { loginV2, PASSWORD, expectNoFatalError, BASE_URL, adminClient } from '../_v2-pilot-helpers';
import * as fs from 'fs';
import * as path from 'path';

const SCREENSHOT_DIR = 'tests/e2e/visual-inconsistency/profile';

// Canonical alumni account created by scripts/seed-local-canonical-accounts.js
const ALUMNI_EMAIL = 'forgeash320@gmail.com';

const DEFAULT_PUBLIC_PROFILE_ID = '00000000-0000-0000-0000-000000000008';

test.describe('CIRCLE-27 Profile Visual & UX Audit', () => {
  test.setTimeout(120000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  let publicProfileId = DEFAULT_PUBLIC_PROFILE_ID;

  test.beforeAll(async () => {
    fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });

    if (adminClient) {
      // Ensure the canonical alumni auth user exists (create if missing) and has a
      // complete profile so ProtectedRoute lands on the dashboard and the audit can
      // reach /profile, /security, etc. This makes the spec self-seeding.
      const { data: userList } = await adminClient.auth.admin.listUsers({ page: 1, perPage: 1000 });
      let user = userList?.users?.find((u) => u.email === ALUMNI_EMAIL);

      if (!user && PASSWORD) {
        const { data: created, error: createErr } = await adminClient.auth.admin.createUser({
          email: ALUMNI_EMAIL,
          password: PASSWORD,
          email_confirm: true,
        });
        if (createErr) {
          console.warn('[profile-visual-ux-audit] Could not create auth user:', createErr.message);
        } else {
          user = created?.user;
        }
      }

      const profilePayload = {
        email: ALUMNI_EMAIL,
        role: 'alumni',
        approval_status: 'approved',
        is_approved: true,
        is_active: true,
        lifecycle_status: 'active',
        first_name: 'Alumni',
        last_name: 'User',
        full_name: 'Alumni User',
        graduation_year: 2020,
        degree_program: 'B.Tech',
        department: 'Engineering',
        onboarding_completed_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      };

      if (user?.id) {
        const { data: existing } = await adminClient
          .from('profiles')
          .select('id')
          .eq('email', ALUMNI_EMAIL)
          .maybeSingle();

        if (existing?.id) {
          await adminClient.from('profiles').update(profilePayload).eq('id', existing.id);
        } else {
          await adminClient.from('profiles').insert({
            id: user.id,
            ...profilePayload,
            created_at: new Date().toISOString(),
          });
        }

        const { data } = await adminClient
          .from('profiles')
          .select('id')
          .eq('email', ALUMNI_EMAIL)
          .maybeSingle();
        if (data?.id) publicProfileId = data.id;
      }
    }
  });

  const profileScreens = [
    { name: 'profile', path: '/profile', auth: true },
    { name: 'profile-security', path: '/profile/security', auth: true },
    { name: 'profile-resume', path: '/profile/resume', auth: true },
    { name: 'complete-profile', path: '/complete-profile', auth: false },
    { name: 'settings-notifications', path: '/settings/notifications', auth: true },
    { name: 'profile-public-user', path: `/profile/${publicProfileId}`, auth: true },
  ] as const;

  for (const screen of profileScreens) {
    test(`${screen.name}: visual baseline + a11y snapshot`, async ({ page }) => {
      if (screen.auth) {
        await loginV2(page, ALUMNI_EMAIL);
      }

      // Build the route path; publicProfileId may be resolved in beforeAll.
      const routePath = screen.path.replace(DEFAULT_PUBLIC_PROFILE_ID, publicProfileId);

      await page.goto(`${BASE_URL}${routePath}`);
      await page.waitForLoadState('domcontentloaded');
      // Let lazy data, spinners and transitions settle.
      await page.waitForTimeout(2500);

      await expect(page.locator('body')).toBeVisible();
      await expectNoFatalError(page);

      // Full-page screenshot.
      const fullPath = path.join(SCREENSHOT_DIR, `${screen.name}-full.png`);
      await page.screenshot({ path: fullPath, fullPage: true });

      // Component-level screenshots (only if the element exists).
      const componentSelectors = [
        { suffix: 'header', selector: 'header, .v3-dashboard-header, .page-header, h1' },
        { suffix: 'card', selector: '.fc-card, .glass-card, .rounded-lg, .card' },
        { suffix: 'form', selector: 'form, input, textarea, select' },
        { suffix: 'button', selector: 'button, .btn, [role="button"]' },
      ] as const;

      for (const comp of componentSelectors) {
        const locator = page.locator(comp.selector).first();
        if (await locator.count() > 0) {
          try {
            await locator.screenshot({
              path: path.join(SCREENSHOT_DIR, `${screen.name}-${comp.suffix}.png`),
            });
          } catch (_) {
            // Element may have detached; ignore.
          }
        }
      }

      // Accessibility baseline via axe-core.
      const axe = new AxeBuilder({ page });
      const { violations } = await axe.analyze();
      const summary = violations.map((v) => ({
        id: v.id,
        impact: v.impact,
        help: v.help,
        nodes: v.nodes.length,
      }));

      // eslint-disable-next-line no-console
      console.log(`[a11y] ${screen.name}: ${violations.length} violations`);
      for (const v of summary) {
        // eslint-disable-next-line no-console
        console.log(`  - ${v.impact}: ${v.id} (${v.nodes} nodes) ${v.help}`);
      }

      await test.info().attach(
        `${screen.name}-a11y-violations.json`,
        { body: JSON.stringify(summary, null, 2), contentType: 'application/json' }
      );

      // UX assertions: protected routes should not redirect back to /login or /access-denied.
      const url = page.url();
      if (screen.auth) {
        await expect(page).not.toHaveURL(/\/login/, { timeout: 5000 });
        await expect(page).not.toHaveURL(/\/access-denied/, { timeout: 5000 });
      }

      // Attach the final URL to the test for the report.
      await test.info().attach(`${screen.name}-final-url.txt`, {
        body: url,
        contentType: 'text/plain',
      });
    });
  }
});
