/**
 * CIRCLE-27 — Profile cross-module integration smoke test
 *
 * Verifies that Profile data flows into Directory, Employer Company,
 * and other modules without fatal errors.
 *
 * Allowed writes:
 *   - apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts
 *   - .forgerouter/runs/2026-07-21-0538/ForgeRouter_PROFILE_05_CROSS_MODULE_AUDIT.md
 *
 * Forbidden: editing source modules, committing/pushing, touching secrets.
 */
import { test, expect } from '@playwright/test';
import {
  BASE_URL,
  PASSWORD,
  adminClient,
  loginV2,
  resolveActors,
  ActorMap,
  expectNoFatalError,
} from '../_v2-pilot-helpers';

test.describe('CIRCLE-27 Profile cross-module integration smoke', () => {
  test.setTimeout(90000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  let actors: ActorMap;

  test.beforeAll(async () => {
    actors = await resolveActors();
  });

  const getAlumniActor = () => {
    return (
      actors?.acmeAlumni || {
        id: '00000000-0000-0000-0000-000000000008',
        email: 'acme.alumni@forgecircle.test',
      }
    );
  };

  test('alumni /profile and /directory/:id show the same profile name', async ({ page }) => {
    const actor = getAlumniActor();

    await loginV2(page, actor.email);

    // 1. Load own profile and capture the displayed name.
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);

    // The profile name is rendered in a smaller h1 than the page title.
    const profileHeader = page.locator('h1.text-2xl').first();
    await expect(profileHeader).toBeVisible({ timeout: 15000 });
    const profileName = (await profileHeader.textContent())?.trim() || '';
    expect(profileName.length).toBeGreaterThan(0);

    // 2. Load the same user in the Directory module.
    await page.goto(`${BASE_URL}/directory/${actor.id}`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);

    // Directory profile should render the same name and not redirect to login.
    await expect(page.locator('h1.text-2xl').first()).toContainText(profileName, { timeout: 15000 });
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('profile company/position changes propagate to /directory/:id', async ({ page }) => {
    test.skip(!adminClient, 'adminClient not available');
    if (!adminClient) return;

    const actor = getAlumniActor();
    const unique = `E2E-${Date.now()}`;
    const newCompany = `Cross-Module Co ${unique}`;
    const newPosition = `Cross-Module Lead ${unique}`;
    let originalCompany = '';
    let originalPosition = '';

    // Capture original values directly so the test can restore them.
    const { data: before } = await adminClient
      .from('profiles')
      .select('company_name,current_job_title')
      .eq('id', actor.id)
      .single();

    originalCompany = before?.company_name || '';
    originalPosition = before?.current_job_title || '';

    await loginV2(page, actor.email);
    await page.goto(`${BASE_URL}/profile`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);

    const profileHeader = page.locator('h1.text-2xl').first();
    await expect(profileHeader).toBeVisible({ timeout: 15000 });
    const profileName = (await profileHeader.textContent())?.trim() || '';

    try {
      // Update the profile via the service-role client (the UI save path is
      // currently blocked by an unloaded degree/department catalog for this
      // seed account; see ForgeRouter_PROFILE_05_CROSS_MODULE_AUDIT.md).
      const { error: updateError } = await adminClient
        .from('profiles')
        .update({ company_name: newCompany, current_job_title: newPosition })
        .eq('id', actor.id);
      expect(updateError).toBeNull();

      // 2. Directory should show the updated company and position.
      await page.goto(`${BASE_URL}/directory/${actor.id}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);

      await expect(page.locator('h1.text-2xl').first()).toContainText(profileName, {
        timeout: 15000,
      });
      await expect(page.locator('body')).toContainText(newCompany, { timeout: 15000 });
      await expect(page.locator('body')).toContainText(newPosition, { timeout: 15000 });
      await expect(page).not.toHaveURL(/\/login/);
    } finally {
      // Always restore the original values so the test stays idempotent.
      if (adminClient && actor.id) {
        await adminClient
          .from('profiles')
          .update({
            company_name: originalCompany,
            current_job_title: originalPosition,
          })
          .eq('id', actor.id);
      }
    }
  });

  test('employer /company profile loads without fatal errors', async ({ page }) => {
    test.skip(!adminClient, 'adminClient not available');

    const { data: membership } = await adminClient!
      .from('tenant_memberships')
      .select('user_id')
      .eq('tenant_role', 'employer')
      .eq('is_active', true)
      .limit(1)
      .single();

    test.skip(!membership, 'No active employer membership found');

    const { data: employer, error } = await adminClient!
      .from('profiles')
      .select('id,email,full_name')
      .eq('id', membership.user_id)
      .eq('is_active', true)
      .limit(1)
      .single();

    test.skip(!employer || !!error, 'No active employer profile found');

    await loginV2(page, employer!.email);
    await page.goto(`${BASE_URL}/company`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);

    const companyHeader = page.locator('h1').first();
    await expect(companyHeader).toBeVisible({ timeout: 15000 });
    const companyName = (await companyHeader.textContent())?.trim() || '';
    expect(companyName.length).toBeGreaterThan(0);
  });

  test('public company profile is reachable at /companies/:id', async () => {
    // BLOCKED: PublicCompanyProfile.js and the companies RLS policy both
    // reference `companies.is_public` and `companies.is_deleted`, but these
    // columns are missing from the target DB. The query therefore fails for
    // all viewers (including admins), rendering /companies/:id unusable.
    // This must be resolved in source/schema before this cross-module route
    // can be validated.
    test.skip(
      true,
      'companies.is_public / is_deleted columns missing from DB; PublicCompanyProfile + RLS fail'
    );
  });

  test('mentorship module loads profiles without fatal errors', async ({ page }) => {
    test.skip(!adminClient, 'adminClient not available');

    const { data: mentor } = await adminClient!
      .from('mentors')
      .select('profile_id')
      .eq('status', 'approved')
      .eq('is_active', true)
      .limit(1)
      .single();

    // If no approved mentor exists, still smoke-test the mentorship hub.
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/mentorship`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();

    if (mentor?.profile_id) {
      // Mentor profile page is another consumer of profile data.
      await page.goto(`${BASE_URL}/mentorship/mentor/${mentor.profile_id}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
      await expect(page).not.toHaveURL(/\/login/);
    }
  });

  test('messages module loads with profile context', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/messages`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });
});
