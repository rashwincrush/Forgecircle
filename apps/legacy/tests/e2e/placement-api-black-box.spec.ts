import { test, expect } from '@playwright/test';
import { createClient } from '@supabase/supabase-js';
import { CANONICAL_ACCOUNTS } from './_canonical-accounts';

/**
 * Black-box API validation for placement functionality.
 *
 * Rules:
 * - Uses only app-facing Supabase APIs (auth + RPC) with anon/authenticated sessions.
 * - No direct SQL or MCP assertions.
 * - Validates role-based access to placement RPCs.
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

test.describe('Placement API black-box validation', () => {
  test.setTimeout(30000);

  test.beforeAll(() => {
    const env = getEnv();
    test.skip(!env.url || !env.key || !env.password, 'Missing Supabase URL, anon key, or canonical password');
  });

  test('placement_officer login/session works through app auth client', async () => {
    const env = getEnv();
    const { session } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);
    expect(session).toBeTruthy();
    expect(session?.user?.email).toBe(CANONICAL_ACCOUNTS.placementOfficer.email);
  });

  test('student login/session works through app auth client', async () => {
    const env = getEnv();
    const { session } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    expect(session).toBeTruthy();
    expect(session?.user?.email).toBe(CANONICAL_ACCOUNTS.student.email);
  });

  test('placement_officer can invoke role-check RPCs', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);

    const isPlacementOfficer = await rpc(client, 'fc_is_placement_officer');
    expect(isPlacementOfficer.error).toBeNull();
    expect(isPlacementOfficer.data).toBe(true);

    const isPlacementAdmin = await rpc(client, 'fc_is_placement_admin');
    expect(isPlacementAdmin.error).toBeNull();
    expect(isPlacementAdmin.data).toBe(true);

    const isPlacementStaff = await rpc(client, 'fc_is_placement_staff');
    expect(isPlacementStaff.error).toBeNull();
    expect(isPlacementStaff.data).toBe(true);
  });

  test('student cannot invoke placement admin role-check RPCs as true', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);

    const isPlacementOfficer = await rpc(client, 'fc_is_placement_officer');
    expect(isPlacementOfficer.error).toBeNull();
    expect(isPlacementOfficer.data).toBe(false);

    const isPlacementAdmin = await rpc(client, 'fc_is_placement_admin');
    expect(isPlacementAdmin.error).toBeNull();
    expect(isPlacementAdmin.data).toBe(false);
  });

  test('placement_officer can call get_placement_drive_summary', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);
    const { data, error } = await rpc(client, 'get_placement_drive_summary', { p_placement_drive_id: '00000000-0000-0000-0000-000000000000' });
    // Expect either a successful empty summary or a not-found error, but NOT an auth error.
    if (error) {
      expect(error.message).not.toMatch(/admin access required|not authorized|permission denied/i);
    } else {
      expect(data).toBeDefined();
    }
  });

  test('student cannot call get_placement_drive_summary', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.student.email, env.password, env.url, env.key);
    const { error } = await rpc(client, 'get_placement_drive_summary', { p_placement_drive_id: '00000000-0000-0000-0000-000000000000' });
    expect(error).toBeTruthy();
    expect(error?.message).toMatch(/admin access required|not authorized|permission denied/i);
  });

  test('placements_enabled feature flag is true through app-facing table API', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);
    const { data, error } = await client.from('feature_flags').select('key, enabled').eq('key', 'placements_enabled').single();
    expect(error).toBeNull();
    expect(data).toBeDefined();
    expect(data?.enabled).toBe(true);
  });

  test('placements_enabled feature flag is respected through app RPC', async () => {
    const env = getEnv();
    const { client } = await signIn(CANONICAL_ACCOUNTS.placementOfficer.email, env.password, env.url, env.key);
    const { error } = await rpc(client, 'create_placement_offer', {
      p_application_id: '00000000-0000-0000-0000-000000000000',
    });
    // With placements_enabled true, the RPC should not fail due to a feature flag error.
    // It may fail for other reasons (e.g., application not found), but not because the feature is disabled.
    if (error?.message) {
      expect(error.message).not.toMatch(/feature flag|placements disabled/i);
    }
  });
});
