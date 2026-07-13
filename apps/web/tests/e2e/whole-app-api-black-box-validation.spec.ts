import { test, expect } from '@playwright/test';
import { createClient } from '@supabase/supabase-js';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Whole-app API black-box validation.
 *
 * Rules:
 * - Uses only app-facing Supabase APIs (auth + RPC + table reads) with anon/authenticated sessions.
 * - No direct SQL or MCP assertions for product behavior.
 * - Validates role-based access to key RPCs across modules.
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
  return { client, session: data.session };
}

async function rpc(client: any, name: string, args: any = {}) {
  const { data, error } = await client.rpc(name, args);
  return { data, error };
}

function isAuthError(error: any) {
  if (!error) return false;
  const msg = error.message || '';
  return /admin access required|not authorized|permission denied|not allowed|must be|forbidden|admin only|only alumni and students|employers cannot access|cannot access groups/i.test(msg);
}

test.describe('Whole-App API Black-Box Validation', () => {
  test.setTimeout(30000);

  test.beforeAll(() => {
    const env = getEnv();
    test.skip(!env.url || !env.key || !env.password, 'Missing Supabase URL, anon key, or canonical password');
  });

  // --- Auth / Role Checks ---

  test('super_admin role-check RPCs are true and session works', async () => {
    const env = getEnv();
    const { client, session } = await signIn(CANONICAL_ACCOUNTS.superAdmin.email, env.password, env.url, env.key);
    expect(session).toBeTruthy();
    expect(session?.user?.email).toBe(CANONICAL_ACCOUNTS.superAdmin.email);
    expect((await rpc(client, 'fc_is_admin')).data).toBe(true);
    expect((await rpc(client, 'fc_is_super_admin')).data).toBe(true);
    expect((await rpc(client, 'fc_is_placement_staff')).data).toBe(true);
  });

  test('admin role-check RPCs are true and placement staff is true', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumniAdmin.email, env.password, env.url, env.key);
    expect((await rpc(client, 'fc_is_admin')).data).toBe(true);
    // After P1 fix, fc_is_super_admin() should be true only for super_admin, not admin.
    expect((await rpc(client, 'fc_is_super_admin')).data).toBe(false);
    expect((await rpc(client, 'fc_is_placement_staff')).data).toBe(true);
  });

  test('placement_officer role-check RPCs are true and non-placement roles false', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);
    expect((await rpc(client, 'fc_is_placement_officer')).data).toBe(true);
    expect((await rpc(client, 'fc_is_placement_staff')).data).toBe(true);
    expect((await rpc(client, 'fc_is_admin')).data).toBe(false);
    expect((await rpc(client, 'fc_is_super_admin')).data).toBe(false);
  });

  test('student/alumni/employer role-check RPCs are false for admin/placement staff', async () => {
    const env = getEnv();
    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { client: alumni } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const { client: employer } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);

    for (const roleClient of [student, alumni, employer]) {
      expect((await rpc(roleClient, 'fc_is_admin')).data).toBe(false);
      expect((await rpc(roleClient, 'fc_is_super_admin')).data).toBe(false);
      expect((await rpc(roleClient, 'fc_is_placement_officer')).data).toBe(false);
      expect((await rpc(roleClient, 'fc_is_placement_staff')).data).toBe(false);
    }
  });

  // --- Placement RPCs ---

  test('placement_officer can call placement summary/reporting RPCs', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);

    const summary = await rpc(client, 'get_placement_drive_summary', { p_placement_drive_id: '00000000-0000-0000-0000-000000000000' });
    expect(isAuthError(summary.error)).toBe(false);

    const applicants = await rpc(client, 'get_drive_applicants', { p_placement_drive_id: '00000000-0000-0000-0000-000000000000' });
    expect(isAuthError(applicants.error)).toBe(false);

    const report = await rpc(client, 'get_department_placement_report', { p_department: 'CSE' });
    expect(isAuthError(report.error)).toBe(false);
  });

  test('student/alumni/employer are blocked from placement admin RPCs', async () => {
    const env = getEnv();
    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { client: alumni } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const { client: employer } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);

    for (const roleClient of [student, alumni, employer]) {
      const { error } = await rpc(roleClient, 'get_placement_drive_summary', { p_placement_drive_id: '00000000-0000-0000-0000-000000000000' });
      expect(error).toBeTruthy();
      expect(isAuthError(error)).toBe(true);
    }
  });

  // --- Jobs / Public RPCs ---

  test('anonymous and authenticated users can call public job RPCs', async () => {
    const env = getEnv();
    const anon = createClient(env.url, env.key, { auth: { autoRefreshToken: true, persistSession: false } });

    const publicJobs = await rpc(anon, 'get_jobs_public_v5', { p_limit: 5, p_offset: 0 });
    expect(publicJobs.error).toBeNull();
    expect(Array.isArray(publicJobs.data)).toBe(true);

    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const publicJobsAuth = await rpc(student, 'get_jobs_public_v5', { p_limit: 5, p_offset: 0 });
    expect(publicJobsAuth.error).toBeNull();
    expect(Array.isArray(publicJobsAuth.data)).toBe(true);
  });

  // --- Mentorship RPCs ---

  test('student/alumni can call mentorship request create', async () => {
    const env = getEnv();
    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const req = await rpc(student, 'mentorship_request_create', { p_mentor_id: '00000000-0000-0000-0000-000000000000', p_message: 'test', p_goals: 'test' });
    // Should not be blocked by role; may fail because mentor is invalid.
    expect(isAuthError(req.error)).toBe(false);
  });

  test('employer is blocked from mentorship_request_create', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);
    const { error } = await rpc(client, 'mentorship_request_create', { p_mentor_id: '00000000-0000-0000-0000-000000000000', p_message: 'test', p_goals: 'test' });
    expect(error).toBeTruthy();
    expect(isAuthError(error)).toBe(true);
  });

  test('admin can call mentor management RPCs', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumniAdmin.email, env.password, env.url, env.key);
    const res = await rpc(client, 'admin_force_mentor_unavailable', { p_mentor_id: '00000000-0000-0000-0000-000000000000', p_reason: 'audit' });
    expect(isAuthError(res.error)).toBe(false);
  });

  // --- Groups RPCs ---

  test('alumni can list groups and create group', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const list = await rpc(client, 'list_groups_for_current_user');
    expect(list.error).toBeNull();
    expect(Array.isArray(list.data)).toBe(true);

    const create = await rpc(client, 'create_group_and_add_admin', {
      group_name: 'API Audit Test Group',
      group_description: 'Temp',
      group_is_private: true,
      group_tags: [],
    });
    expect(isAuthError(create.error)).toBe(false);
  });

  test('student can list groups', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const list = await rpc(client, 'list_groups_for_current_user');
    expect(list.error).toBeNull();
    expect(Array.isArray(list.data)).toBe(true);
  });

  test('employer is blocked from list_groups_for_current_user', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);
    const { data, error } = await rpc(client, 'list_groups_for_current_user');
    expect(error).toBeTruthy();
    expect(isAuthError(error)).toBe(true);
    expect(data).toBeNull();
  });

  // --- Alumni Giving RPCs ---

  test('alumni can list giving items and submit contribution', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const list = await rpc(client, 'list_active_alumni_giving_items_with_stats');
    expect(list.error).toBeNull();
    expect(Array.isArray(list.data)).toBe(true);

    const submit = await rpc(client, 'submit_alumni_giving_contribution', {
      p_giving_item_id: '00000000-0000-0000-0000-000000000000',
      p_amount: 10,
      p_proof_reference: 'audit-reference',
    });
    expect(isAuthError(submit.error)).toBe(false);
  });

  test('admin can access alumni giving admin queue', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumniAdmin.email, env.password, env.url, env.key);
    const queue = await rpc(client, 'get_alumni_giving_admin_queue');
    expect(queue.error).toBeNull();
    expect(Array.isArray(queue.data)).toBe(true);
  });

  test('student and employer only see role-allowed alumni giving items', async () => {
    const env = getEnv();
    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { client: employer } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);

    const cases = [
      { client: student, flag: 'allow_students' },
      { client: employer, flag: 'allow_employers' },
    ];

    for (const { client, flag } of cases) {
      const { data, error } = await rpc(client, 'list_active_alumni_giving_items_with_stats');
      expect(error).toBeNull();
      expect(Array.isArray(data)).toBe(true);
      // If any items are returned, each must explicitly allow the caller's role.
      for (const item of data) {
        expect(item[flag]).toBe(true);
      }
    }
  });

  // --- Support / Admin RPCs ---

  test('authenticated user can create and list support tickets', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const create = await rpc(client, 'create_support_ticket', {
      p_ticket_type: 'question',
      p_subject: 'API audit ticket',
      p_description: 'This is a test ticket created by the whole-app API audit.',
    });
    expect(create.error).toBeNull();
    expect(create.data).toBeDefined();

    const list = await rpc(client, 'list_my_support_tickets', { p_limit: 5 });
    expect(list.error).toBeNull();
    expect(Array.isArray(list.data)).toBe(true);
  });

  test('admin can list support tickets', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumniAdmin.email, env.password, env.url, env.key);
    const list = await rpc(client, 'admin_list_support_tickets', { p_limit: 5 });
    expect(list.error).toBeNull();
    expect(Array.isArray(list.data)).toBe(true);
  });

  test('non-admin support admin RPC is blocked by backend', async () => {
    const env = getEnv();
    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { client: alumni } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const { client: employer } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);

    for (const roleClient of [student, alumni, employer]) {
      const { error } = await rpc(roleClient, 'admin_list_support_tickets', { p_limit: 5 });
      expect(error).toBeTruthy();
      expect(isAuthError(error)).toBe(true);
    }
  });

  // --- Admin User Management ---

  test('admin can list pending approvals and users', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumniAdmin.email, env.password, env.url, env.key);
    const count = await rpc(client, 'admin_count_profiles_for_approval');
    expect(count.error).toBeNull();
    expect(typeof count.data).toBe('number');

    const list = await rpc(client, 'admin_list_users_with_last_login', { p_limit: 5 });
    expect(list.error).toBeNull();
    expect(Array.isArray(list.data)).toBe(true);
  });

  test('student/alumni/employer are blocked from admin user management RPCs', async () => {
    const env = getEnv();
    const { client: student } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { client: alumni } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const { client: employer } = await signIn(CANONICAL_ACCOUNTS.employer.email, env.password, env.url, env.key);

    for (const roleClient of [student, alumni, employer]) {
      const { error } = await rpc(roleClient, 'admin_list_users_with_last_login', { p_limit: 5 });
      expect(error).toBeTruthy();
      expect(isAuthError(error)).toBe(true);
    }
  });

  // --- Feature Flags ---

  test('authenticated users can read feature flags via app-facing table API', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { data, error } = await client.from('feature_flags').select('key, enabled').limit(10);
    expect(error).toBeNull();
    expect(Array.isArray(data)).toBe(true);
    expect(data!.length).toBeGreaterThan(0);
  });

  // --- Pending / Rejected States ---

  test('pending user can still authenticate but feature access is limited', async () => {
    const env = getEnv();
    const { client, session } = await signIn(CANONICAL_ACCOUNTS.alumniPending.email, env.password, env.url, env.key);
    expect(session).toBeTruthy();
    // Public jobs should still work (read-only)
    const jobs = await rpc(client, 'get_jobs_public_v5', { p_limit: 5, p_offset: 0 });
    expect(jobs.error).toBeNull();
    // Admin RPCs should be blocked
    const { error } = await rpc(client, 'admin_list_users_with_last_login', { p_limit: 5 });
    expect(error).toBeTruthy();
    expect(isAuthError(error)).toBe(true);
  });

  test('rejected user can authenticate but admin feature access is blocked', async () => {
    const env = getEnv();
    const { client, session } = await signIn(CANONICAL_ACCOUNTS.alumniRejected.email, env.password, env.url, env.key);
    expect(session).toBeTruthy();
    const { error } = await rpc(client, 'admin_list_users_with_last_login', { p_limit: 5 });
    expect(error).toBeTruthy();
    expect(isAuthError(error)).toBe(true);
  });

  // --- Notifications ---

  test('authenticated user can mark notifications read', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.alumni.email, env.password, env.url, env.key);
    const res = await rpc(client, 'mark_all_notifications_read');
    expect(isAuthError(res.error)).toBe(false);
  });
});
