import { test, expect } from '@playwright/test';
import { createClient } from '@supabase/supabase-js';
import { loginAs, BASE_URL } from './_lifecycle-helpers';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Placement ↔ Job Portal Boundary E2E
 *
 * Goal: Verify that jobs created from or linked to a placement drive do not
 * leak into the public Job Portal unless explicitly marked public.
 *
 * Notes:
 * - This test uses the app-facing Supabase JS client (not direct SQL) to create
 *   fixture data, then uses the UI to assert visibility.
 * - Full runtime validation requires the forward migration
 *   `20260627_000000_fix_placement_job_portal_boundary.sql` to be applied to
 *   the active test database so that `get_jobs_public_v5`,
 *   `search_jobs_with_education`, `v_jobs_feed_inr`, and the direct `jobs`
 *   queries filter on `placement_drive_id` / `placement_visibility`.
 * - If the migration is NOT applied, the negative assertion (drive job not in
 *   `/jobs`) will fail. This is expected and indicates the DB layer is still
 *   pending.
 */

function getEnv() {
  return {
    url: process.env.REACT_APP_SUPABASE_URL || '',
    key: process.env.REACT_APP_SUPABASE_ANON_KEY || '',
    password: process.env.CANONICAL_TEST_PASSWORD || '',
  };
}

async function signIn(email: string, password: string, url: string, key: string) {
  const client = createClient(url, key, {
    auth: { autoRefreshToken: true, persistSession: false },
  });
  const { data, error } = await client.auth.signInWithPassword({ email, password });
  if (error) throw new Error(`Sign-in failed for ${email}: ${error.message}`);
  return client;
}

const sharedTimestamp = `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
const COMPANY_NAME = `E2E Boundary Co ${sharedTimestamp}`.slice(0, 23);
const DRIVE_TITLE = `E2E Boundary Drive ${sharedTimestamp}`;
const DRIVE_JOB_TITLE = `E2E Boundary Drive Job ${sharedTimestamp}`;
const PUBLIC_JOB_TITLE = `E2E Boundary Public Job ${sharedTimestamp}`;
const APPLICATION_DEADLINE = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000).toISOString();

test.describe('Placement → Job Portal boundary', () => {
  test.setTimeout(120000);

  test.beforeAll(() => {
    const env = getEnv();
    test.skip(!env.url || !env.key || !env.password, 'Missing Supabase URL, anon key, or canonical password');
  });

  test('drive-created job is hidden from /jobs by default, visible only when marked public', async ({ page }) => {
    const env = getEnv();
    const officerClient = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);

    // Cleanup any leftover fixtures from previous interrupted runs
    const { data: oldCompanies } = await officerClient
      .from('companies')
      .select('id')
      .ilike('name', 'E2E Boundary Co%');
    const oldCompanyIds = (oldCompanies || []).map((c) => c.id).filter(Boolean);
    if (oldCompanyIds.length > 0) {
      await officerClient.from('jobs').delete().in('company_id', oldCompanyIds);
      await officerClient.from('placement_drives').delete().in('company_id', oldCompanyIds);
      await officerClient.from('companies').delete().in('id', oldCompanyIds);
    }

    // 1. Create a verified company via the app-facing API
    const { data: company, error: companyError } = await officerClient
      .from('companies')
      .insert({ name: COMPANY_NAME, industry: 'Technology', location: 'Bangalore', verification_status: 'verified' })
      .select()
      .single();
    expect(companyError).toBeNull();
    expect(company).toBeTruthy();

    // 2. Create a placement drive
    const { data: drive, error: driveError } = await officerClient
      .from('placement_drives')
      .insert({
        title: DRIVE_TITLE,
        academic_year: '2026-27',
        season: 'autumn',
        drive_type: 'campus',
        company_id: company?.id,
        status: 'open',
      })
      .select()
      .single();
    expect(driveError).toBeNull();
    expect(drive).toBeTruthy();

    // 3. Create a job from the drive
    const { data: driveJob, error: jobError } = await officerClient
      .from('jobs')
      .insert({
        title: DRIVE_JOB_TITLE,
        company_id: company?.id,
        company_name: COMPANY_NAME,
        location: 'Bangalore',
        job_type: 'full-time',
        experience_level: 'entry',
        description: 'E2E boundary drive job description',
        application_url: 'https://example.com/apply',
        application_deadline: APPLICATION_DEADLINE,
        status: 'active',
        is_active: true,
        is_approved: true,
        approval_status: 'approved',
        placement_drive_id: drive?.id,
        placement_visibility: 'drive_only',
        placement_status: 'drive_open',
      })
      .select()
      .single();
    expect(jobError).toBeNull();
    expect(driveJob).toBeTruthy();

    // 4. Log in as a student and search /jobs — the drive job should NOT appear
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Initializing...').first()).not.toBeVisible({ timeout: 20000 });
    await expect(page.locator('text=Loading feature...').first()).not.toBeVisible({ timeout: 20000 });

    const searchInput = page.locator('input[placeholder*="Search"], input[placeholder*="search"]').first();
    await expect(searchInput).toBeVisible({ timeout: 10000 });
    await searchInput.fill(DRIVE_JOB_TITLE);
    await page.keyboard.press('Enter');
    await page.waitForTimeout(1500);

    await expect(page.locator(`text=${DRIVE_JOB_TITLE}`).first()).not.toBeVisible({ timeout: 10000 });

    // 5. Mark the drive job as public and verify it now appears with attribution
    const { error: updateError } = await officerClient
      .from('jobs')
      .update({ placement_visibility: 'all' })
      .eq('id', driveJob?.id);
    expect(updateError).toBeNull();

    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Initializing...').first()).not.toBeVisible({ timeout: 20000 });
    await expect(page.locator('text=Loading feature...').first()).not.toBeVisible({ timeout: 20000 });
    await searchInput.fill(DRIVE_JOB_TITLE);
    await page.keyboard.press('Enter');
    await page.waitForTimeout(1500);

    await expect(page.locator(`text=${DRIVE_JOB_TITLE}`).first()).toBeVisible({ timeout: 10000 });
    // JobCard attribution badge text is either "Drive: {title}" or "Placement Drive"
    await expect(page.locator(`text=Drive: ${DRIVE_TITLE}`).first().or(page.locator('text=Placement Drive').first())).toBeVisible({ timeout: 10000 });

    // Cleanup: delete the fixture job, drive, and company to avoid cross-run conflicts
    await officerClient.from('jobs').delete().eq('id', driveJob?.id);
    await officerClient.from('placement_drives').delete().eq('id', drive?.id);
    await officerClient.from('companies').delete().eq('id', company?.id);
  });

  test('regular public job appears in public job portal', async ({ page }) => {
    const env = getEnv();
    const adminClient = await signIn(CANONICAL_ACCOUNTS.alumniAdmin.email, env.password, env.url, env.key);

    // 1. Create a regular public job via the app-facing API as admin
    const { data: publicJob, error: jobError } = await adminClient
      .from('jobs')
      .insert({
        title: PUBLIC_JOB_TITLE,
        company_name: 'E2E Public Co',
        location: 'Remote',
        job_type: 'full-time',
        experience_level: 'entry',
        description: 'E2E public job description',
        application_url: 'https://example.com/apply',
        application_deadline: APPLICATION_DEADLINE,
        status: 'active',
        is_active: true,
        is_approved: true,
        approval_status: 'approved',
      })
      .select()
      .single();
    expect(jobError).toBeNull();
    expect(publicJob).toBeTruthy();

    // 2. Log in as a student and search /jobs — the public job should appear
    await loginAs(page, 'student');
    await page.goto(`${BASE_URL}/jobs`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('text=Initializing...').first()).not.toBeVisible({ timeout: 20000 });
    await expect(page.locator('text=Loading feature...').first()).not.toBeVisible({ timeout: 20000 });

    const searchInput = page.locator('input[placeholder*="Search"], input[placeholder*="search"]').first();
    await expect(searchInput).toBeVisible({ timeout: 10000 });
    await searchInput.fill(PUBLIC_JOB_TITLE);
    await page.keyboard.press('Enter');
    await page.waitForTimeout(1500);

    await expect(page.locator(`text=${PUBLIC_JOB_TITLE}`).first()).toBeVisible({ timeout: 10000 });
    await expect(page.locator('text=Placement Drive').first()).not.toBeVisible({ timeout: 10000 });

    // Cleanup: delete the fixture job
    await adminClient.from('jobs').delete().eq('id', publicJob?.id);
  });
});
