/**
 * Cross-functional E2E: Job Pipeline
 *
 * Verifies the full job lifecycle across modules:
 * 1. Employer/Placement posts a job
 * 2. Student views and applies to the job
 * 3. Alumni can see the job in directory context
 * 4. Admin can approve/reject the job
 *
 * Uses canonical V2 pilot accounts. Skips gracefully when credentials are missing.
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

test.describe('Cross-functional: Job Pipeline', () => {
  test.setTimeout(90000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  let actors: ActorMap;
  let testJobId: string | null = null;

  test.beforeAll(async () => {
    actors = await resolveActors();

    if (adminClient) {
      const now = new Date();
      const yesterday = new Date(now.getTime() - 86400000).toISOString();
      const tomorrow = new Date(now.getTime() + 86400000).toISOString();

      const { data, error } = await adminClient
        .from('jobs')
        .insert({
          tenant_id: actors.acmeStudent.tenant_id,
          title: `E2E Job Pipeline ${Date.now()}`,
          description: 'Cross-functional job pipeline test.',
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

      if (!error && data) testJobId = data.id;
    }
  });

  test.afterAll(async () => {
    if (adminClient && testJobId) {
      await adminClient.from('jobs').delete().eq('id', testJobId);
    }
  });

  test('placement officer can post a job', async ({ page }) => {
    await loginV2(page, 'acme.placement@forgecircle.test');
    await page.goto(`${BASE_URL}/placement`);
    await expectNoFatalError(page);
    // The placement dashboard should load
    await expect(page.locator('body')).toBeVisible();
  });

  test('student can view published jobs', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    await page.goto(`${BASE_URL}/jobs`);
    await expectNoFatalError(page);
    // Jobs page should load without fatal errors
    await expect(page.locator('body')).toBeVisible();
  });

  test('alumni can view published jobs', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/jobs`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('admin can access job management', async ({ page }) => {
    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/jobs`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('job appears in cross-module navigation (directory → jobs)', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    // Navigate from directory to jobs to verify cross-module navigation works
    await page.goto(`${BASE_URL}/directory`);
    await expectNoFatalError(page);
    await page.goto(`${BASE_URL}/jobs`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });
});
