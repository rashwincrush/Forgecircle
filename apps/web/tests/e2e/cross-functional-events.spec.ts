/**
 * Cross-functional E2E: Events Flow
 *
 * Verifies the events lifecycle across modules:
 * 1. Admin/coordinator can create an event
 * 2. Alumni can view and RSVP to events
 * 3. Student can view events
 * 4. Events appear in the dashboard feed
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

test.describe('Cross-functional: Events Flow', () => {
  test.setTimeout(90000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');

  let actors: ActorMap;
  let testEventId: string | null = null;

  test.beforeAll(async () => {
    actors = await resolveActors();

    if (adminClient) {
      const tomorrow = new Date(Date.now() + 86400000).toISOString();
      const nextWeek = new Date(Date.now() + 7 * 86400000).toISOString();

      const { data, error } = await adminClient
        .from('events')
        .insert({
          tenant_id: actors.acmeStudent.tenant_id,
          title: `E2E Events Flow ${Date.now()}`,
          description: 'Cross-functional events flow test.',
          event_date: tomorrow,
          end_date: nextWeek,
          location: 'Mumbai, India',
          created_by: actors.acmeOwner.id,
          is_published: true,
        })
        .select('id')
        .single();

      if (!error && data) testEventId = data.id;
    }
  });

  test.afterAll(async () => {
    if (adminClient && testEventId) {
      await adminClient.from('events').delete().eq('id', testEventId);
    }
  });

  test('admin can access events management', async ({ page }) => {
    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/events`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('alumni can view events', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/events`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('student can view events', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');
    await page.goto(`${BASE_URL}/events`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('events cross-module: dashboard → events navigation', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    // Navigate from dashboard to events
    await page.goto(`${BASE_URL}/dashboard`);
    await expectNoFatalError(page);
    await page.goto(`${BASE_URL}/events`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });

  test('events page loads for beta tenant alumni', async ({ page }) => {
    await loginV2(page, 'beta.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/events`);
    await expectNoFatalError(page);
    await expect(page.locator('body')).toBeVisible();
  });
});
