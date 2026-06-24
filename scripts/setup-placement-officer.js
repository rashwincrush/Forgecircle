#!/usr/bin/env node
/**
 * Admin-only setup helper for creating an invite-only placement_officer account.
 *
 * This script simulates the Super Admin / authorized Admin invite flow for
 * Placement Officer (TPO) accounts. It is NOT a public registration path.
 *
 * Usage (local/controlled only):
 *   E2E_TEST_MODE=true REACT_APP_SUPABASE_URL=<url> \
 *     E2E_SUPABASE_SERVICE_ROLE_KEY=<key> \
 *     PLACEMENT_OFFICER_EMAIL=placement.officer@forgecircle.in \
 *     PLACEMENT_OFFICER_PASSWORD=<secret> \
 *     node scripts/setup-placement-officer.js --apply
 *
 * Safety:
 * - Requires E2E_TEST_MODE=true and --apply to mutate data.
 * - Dry-run by default.
 * - Never prints the password.
 */

const { validateE2EOperation, exitWithStatus } = require('./lib/e2e-guards');

const result = validateE2EOperation({
  scriptName: 'setup-placement-officer',
  argv: process.argv,
  requireSupabaseUrl: true,
  actionDescription: 'create invite-only placement_officer account',
});

if (!result.apply) {
  exitWithStatus(result, true);
}
if (!result.ok) {
  exitWithStatus(result, false);
}

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY || process.env.SUPABASE_SERVICE_ROLE_KEY;
const EMAIL = process.env.PLACEMENT_OFFICER_EMAIL || 'placement.officer@forgecircle.in';
const PASSWORD = process.env.PLACEMENT_OFFICER_PASSWORD;

if (!PASSWORD) {
  console.error('PLACEMENT_OFFICER_PASSWORD is required but not set.');
  process.exit(1);
}

async function adminApi(path, method, body) {
  const res = await fetch(`${SUPABASE_URL}/auth/v1/admin${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      apikey: SERVICE_ROLE_KEY,
      'Content-Type': 'application/json',
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => null);
  return { ok: res.ok, status: res.status, data };
}

async function dbQuery(table, action, options = {}) {
  let url = `${SUPABASE_URL}/rest/v1/${table}`;
  if (options.eq) url += `?${options.eq.col}=eq.${encodeURIComponent(options.eq.val)}`;
  if (options.limit) url += (url.includes('?') ? '&' : '?') + `limit=${options.limit}`;
  const res = await fetch(url, {
    method: action === 'insert' ? 'POST' : action === 'update' ? 'PATCH' : 'GET',
    headers: {
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      apikey: SERVICE_ROLE_KEY,
      'Content-Type': 'application/json',
      Prefer: action === 'insert' ? 'return=representation' : action === 'update' ? 'return=representation' : '',
    },
    body: action !== 'select' && options.body ? JSON.stringify(options.body) : undefined,
  });
  const data = await res.json().catch(() => null);
  return { ok: res.ok, data };
}

async function createAuthUser() {
  const { ok, data, status } = await adminApi('/users', 'POST', {
    email: EMAIL,
    password: PASSWORD,
    email_confirm: true,
    user_metadata: { run_id: result.runId, source: 'setup-placement-officer' },
  });
  if (ok && data?.id) return data.id;
  if (status === 422) {
    const { data: listData } = await adminApi('/users', 'GET');
    const existing = listData?.users?.find((u) => u.email === EMAIL);
    if (existing) return existing.id;
  }
  console.error(`Failed to create auth user ${EMAIL}:`, data?.msg || data?.message || status);
  return null;
}

async function ensureProfile(userId) {
  const existing = await dbQuery('profiles', 'select', { eq: { col: 'id', val: userId }, limit: 1 });
  if (existing.data?.length) {
    const { ok, data, error } = await dbQuery('profiles', 'update', {
      eq: { col: 'id', val: userId },
      body: {
        role: 'placement_officer',
        approval_status: 'approved',
        is_active: true,
        is_approved: true,
        email: EMAIL,
        full_name: 'Placement Officer',
        first_name: 'Placement',
        last_name: 'Officer',
        updated_at: new Date().toISOString(),
      },
    });
    if (!ok) {
      console.error(`Failed to update profile for ${EMAIL}:`, error || data);
      return false;
    }
    console.log(`Updated existing profile for ${EMAIL} to role=placement_officer`);
    return true;
  }

  const { ok, data, error } = await dbQuery('profiles', 'insert', {
    body: {
      id: userId,
      email: EMAIL,
      role: 'placement_officer',
      approval_status: 'approved',
      is_active: true,
      is_approved: true,
      full_name: 'Placement Officer',
      first_name: 'Placement',
      last_name: 'Officer',
      created_at: new Date().toISOString(),
      updated_at: new Date().toISOString(),
    },
  });
  if (!ok) {
    console.error(`Failed to create profile for ${EMAIL}:`, error || data);
    return false;
  }
  console.log(`Created placement_officer profile for ${EMAIL}`);
  return true;
}

async function main() {
  const userId = await createAuthUser();
  if (!userId) {
    process.exit(1);
  }
  const ok = await ensureProfile(userId);
  process.exit(ok ? 0 : 1);
}

main().catch((err) => {
  console.error('setup-placement-officer failed:', err);
  process.exit(1);
});
