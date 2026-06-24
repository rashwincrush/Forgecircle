/**
 * Backend feature-flag enforcement tests.
 *
 * These tests verify that the RPCs proposed in
 * `supabase/migrations/20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql`
 * and `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql`
 * fail when their corresponding feature flags are disabled.
 *
 * NOTE: This spec is currently SKIPPED because:
 *   1. The proposed migrations have not been applied to any confirmed staging/test DB.
 *   2. The current linked DB has the flags enabled, so the "flag disabled" path
 *      cannot be tested without mutating production data.
 *
 * Enable this spec after:
 *   - Applying the migrations to a confirmed staging/test DB.
 *   - Running a controlled seed that sets the relevant flags to false.
 */

import { test, expect } from '@playwright/test';
import { CANONICAL_ACCOUNTS, CANONICAL_PASSWORD } from './_canonical-accounts';

const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';
const MIGRATION_APPLIED = process.env.LOCAL_MIGRATION_APPLIED === 'true'; // Enable for local Supabase verification

async function login(page: any, email: string) {
  await page.goto(`${BASE_URL}/login?test-mode=1`);
  await page.waitForLoadState('networkidle');
  await page.locator('input[type="email"]').first().fill(email);
  await page.locator('input[type="password"]').first().fill(CANONICAL_PASSWORD);
  await page.locator('button[type="submit"]').first().click();
  await page.waitForURL((url: URL) => !url.pathname.includes('login'), { timeout: 10000 });
}

async function callRpc(page: any, fn: string, params: Record<string, any>): Promise<{ data: any; error: any }> {
  return page.evaluate(async ({ fn, params }) => {
    const sb = (window as any).__sb__;
    const { data, error } = await sb.rpc(fn, params);
    return { data, error };
  }, { fn, params });
}

function expectFeatureDisabled(error: any) {
  const msg = (error?.message || error?.details || JSON.stringify(error)).toLowerCase();
  expect(msg).toMatch(/placements are not enabled|feature .* is not enabled|placements_enabled/);
}

test.describe('Backend feature-flag enforcement', () => {
  test.setTimeout(30000);

  test.beforeEach(() => {
    test.skip(!MIGRATION_APPLIED, 'Migration 20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql not yet applied to confirmed staging/test DB');
    test.skip(!CANONICAL_PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  });

  test('create_placement_offer rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'create_placement_offer', {
      p_application_id: '00000000-0000-0000-0000-000000000000',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('schedule_interview rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'schedule_interview', {
      p_application_id: '00000000-0000-0000-0000-000000000000',
      p_scheduled_at: '2026-12-31T10:00:00Z',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('record_interview_feedback rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'record_interview_feedback', {
      p_application_id: '00000000-0000-0000-0000-000000000000',
      p_feedback: 'Good candidate',
      p_outcome: 'offer',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('respond_to_placement_offer rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'respond_to_placement_offer', {
      p_offer_id: '00000000-0000-0000-0000-000000000000',
      p_response: 'accepted',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('update_application_pipeline_status rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'update_application_pipeline_status', {
      p_application_id: '00000000-0000-0000-0000-000000000000',
      p_new_status: 'shortlisted',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('withdraw_placement_offer rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'withdraw_placement_offer', {
      p_offer_id: '00000000-0000-0000-0000-000000000000',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('get_drive_applicants rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'get_drive_applicants', {
      p_drive_id: '00000000-0000-0000-0000-000000000000',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('get_eligible_students_for_drive rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'get_eligible_students_for_drive', {
      p_drive_id: '00000000-0000-0000-0000-000000000000',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('get_placement_drive_summary rejects when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumniAdmin.email);
    const { data, error } = await callRpc(page, 'get_placement_drive_summary', {
      p_placement_drive_id: '00000000-0000-0000-0000-000000000000',
    });
    expect(data).toBeFalsy();
    expectFeatureDisabled(error);
  });

  test('check_student_eligibility returns false when placements_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'check_student_eligibility', {
      p_placement_drive_id: '00000000-0000-0000-0000-000000000000',
    });
    // check_student_eligibility returns boolean; if feature is disabled it should return false or error.
    expect(data !== true).toBeTruthy();
    if (error) {
      expectFeatureDisabled(error);
    }
  });

  test('schedule_mentorship_video_session rejects when mentorship_scheduling is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'schedule_mentorship_video_session', {
      p_mentorship_request_id: '00000000-0000-0000-0000-000000000000',
      p_scheduled_start_time: '2026-12-31T10:00:00Z',
      p_scheduled_end_time: '2026-12-31T11:00:00Z',
    });
    expect(data).toBeFalsy();
    const msg = (error?.message || error?.details || JSON.stringify(error)).toLowerCase();
    expect(msg).toMatch(/mentorship scheduling is not enabled|feature .* is not enabled/);
  });

  test('create_or_update_mentor_profile rejects when mentorship_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.alumni.email);
    const { data, error } = await callRpc(page, 'create_or_update_mentor_profile', {
      p_expertise: ['engineering'],
    });
    expect(data).toBeFalsy();
    const msg = (error?.message || error?.details || JSON.stringify(error)).toLowerCase();
    expect(msg).toMatch(/mentorship is not enabled|feature .* is not enabled/);
  });

  test('mentorship_request_create rejects when mentorship_enabled is disabled', async ({ page }) => {
    await login(page, CANONICAL_ACCOUNTS.student.email);
    const { data, error } = await callRpc(page, 'mentorship_request_create', {
      p_mentor_id: '00000000-0000-0000-0000-000000000000',
      p_message: 'hello',
      p_goals: 'learn',
    });
    expect(data).toBeFalsy();
    const msg = (error?.message || error?.details || JSON.stringify(error)).toLowerCase();
    expect(msg).toMatch(/mentorship is not enabled|feature .* is not enabled/);
  });
});
