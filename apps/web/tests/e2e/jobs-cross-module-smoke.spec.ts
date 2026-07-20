/**
 * CIRCLE-240 — CF-4 Cross-module regression smoke test
 *
 * Verifies that Jobs interactions with Directory, Notifications, and
 * News/Admin modules do not break after recent Jobs fixes (CIRCLE-230,
 * CIRCLE-232, CIRCLE-237).
 *
 * Scenarios:
 * 1. Student views a published job, then opens an alumni profile from Directory.
 * 2. Employer can access the post-job form and the Notifications page.
 * 3. Admin can access admin news/worklist modules.
 *
 * Uses the canonical V2 pilot accounts and seeds a minimal job via the
 * service-role client. Skips gracefully when credentials are missing.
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
} from './_v2-pilot-helpers';

test.describe('CIRCLE-240 Jobs cross-module smoke', () => {
  test.setTimeout(60000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  let actors: ActorMap;
  let testJobId: string | null = null;

  test.beforeAll(async () => {
    actors = await resolveActors();

    if (adminClient) {
      // Seed a single published job for the student/alumni tenant.
      const now = new Date();
      const yesterday = new Date(now.getTime() - 86400000).toISOString();
      const tomorrow = new Date(now.getTime() + 86400000).toISOString();

      const { data, error } = await adminClient
        .from('jobs')
        .insert({
          tenant_id: actors.acmeStudent.tenant_id,
          title: `CIRCLE-240 cross-module smoke job ${Date.now()}`,
          description: 'Smoke-test job for CIRCLE-240 cross-module regression.',
          location: 'Bangalore, India',
          job_type: 'Full-time',
          status: 'published',
          is_active: true,
          opens_at: yesterday,
          closes_at: tomorrow,
          created_by: actors.acmeOwner.id,
          posted_by: actors.acmeOwner.id,
        })
        .select('id')
        .single();

      if (!error && data) {
        testJobId = data.id;
      } else {
        console.log('[CIRCLE-240] Could not seed test job:', error?.message);
      }
    }
  });

  test.afterAll(async () => {
    if (adminClient && testJobId) {
      await adminClient.from('jobs').delete().eq('id', testJobId);
    }
  });

  test('student views a job then an alumni directory profile', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');

    // 1. Jobs listing loads without fatal errors
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();

    // 2. If the seeded job is visible, open its detail page
    if (testJobId) {
      const jobLink = page.locator(`a[href="/jobs/${testJobId}"]`).first();
      const visible = await jobLink.isVisible({ timeout: 5000 }).catch(() => false);
      if (visible) {
        await jobLink.click();
        await page.waitForLoadState('domcontentloaded');
        await expectNoFatalError(page);
        await expect(page).toHaveURL(/\/jobs\/[^/]+$/);
      }
    }

    // 3. Cross-module: Directory profile for an alumni in the same tenant
    await page.goto(`${BASE_URL}/directory/${actors.acmeAlumni.id}`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('employer can access post-job form and notifications', async ({ page }) => {
    await loginV2(page, 'acme.owner@forgecircle.test');

    // Employer reaches the post-job form
    await page.goto(`${BASE_URL}/jobs/new`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);

    // Cross-module: Notifications page remains reachable
    await page.goto(`${BASE_URL}/notifications`);
    await page.waitForLoadState('domcontentloaded');
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
    await expect(page).not.toHaveURL(/\/login/);
  });

  test('admin can access news and worklist modules', async ({ page }) => {
    await loginV2(page, 'acme.admin@forgecircle.test');

    for (const path of ['/admin/news', '/admin/worklist']) {
      await page.goto(`${BASE_URL}${path}`);
      await page.waitForLoadState('domcontentloaded');
      await expectNoFatalError(page);
      await expect(page.locator('body')).toBeVisible();
      await expect(page).not.toHaveURL(/\/login/);
    }
  });
});
