#!/usr/bin/env node
/**
 * Local-only seed helper for canonical E2E accounts needed by backend bypass tests.
 * Creates alumniAdmin and student accounts in the local Supabase stack.
 * Dry-run by default; --apply requires E2E_TEST_MODE=true.
 */

const { validateE2EOperation, exitWithStatus } = require('./lib/e2e-guards');

const result = validateE2EOperation({
  scriptName: 'seed-local-canonical-accounts',
  argv: process.argv,
  requireSupabaseUrl: true,
  actionDescription: 'seed local canonical accounts',
});

if (!result.apply) {
  exitWithStatus(result, true);
}
if (!result.ok) {
  exitWithStatus(result, false);
}

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY || process.env.SUPABASE_SERVICE_ROLE_KEY;
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD;

const ACCOUNTS = [
  {
    email: 'rashwin.kumar0120@gmail.com',
    role: 'admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Admin',
    last_name: 'User',
    full_name: 'Admin User',
    batch: '2020',
    department: 'Engineering',
  },
  {
    email: 'forgeashtech@gmail.com',
    role: 'student',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Student',
    last_name: 'User',
    full_name: 'Student User',
    batch: '2024',
    department: 'Engineering',
  },
  {
    email: 'forgeash320@gmail.com',
    role: 'alumni',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Alumni',
    last_name: 'User',
    full_name: 'Alumni User',
    batch: '2020',
    department: 'Engineering',
  },
  {
    email: 'placement.officer@forgecircle.in',
    role: 'placement_officer',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Placement',
    last_name: 'Officer',
    full_name: 'Placement Officer',
    batch: '2020',
    department: 'Engineering',
  },
  {
    email: 'alumni.pending@forgecircle.in',
    role: 'alumni',
    approval_status: 'pending',
    is_active: true,
    is_approved: false,
    first_name: 'Pending',
    last_name: 'Alumni',
    full_name: 'Pending Alumni',
    batch: '2020',
    department: 'Engineering',
  },
  {
    email: 'alumni.rejected@forgecircle.in',
    role: 'alumni',
    approval_status: 'rejected',
    is_active: true,
    is_approved: false,
    first_name: 'Rejected',
    last_name: 'Alumni',
    full_name: 'Rejected Alumni',
    batch: '2020',
    department: 'Engineering',
  },
];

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

async function createAuthUser(email) {
  const { ok, data, status } = await adminApi('/users', 'POST', {
    email,
    password: TEST_PASSWORD,
    email_confirm: true,
    user_metadata: { run_id: result.runId, source: 'seed-local-canonical-accounts' },
  });
  if (ok && data?.id) return data.id;
  if (status === 422) {
    const { data: listData } = await adminApi('/users', 'GET');
    const existing = listData?.users?.find((u) => u.email === email);
    if (existing) return existing.id;
  }
  console.error(`Failed to create ${email}:`, data?.msg || data?.message || status);
  return null;
}

async function ensureProfile(userId, fields) {
  const existing = await dbQuery('profiles', 'select', { eq: { col: 'id', val: userId }, limit: 1 });
  if (existing.data?.length) {
    const { ok, data } = await dbQuery('profiles', 'update', {
      eq: { col: 'id', val: userId },
      body: { ...fields, updated_at: new Date().toISOString() },
    });
    if (!ok) console.error(`Failed to update profile ${userId}:`, JSON.stringify(data));
    return ok;
  }
  const { ok, data } = await dbQuery('profiles', 'insert', {
    body: { id: userId, ...fields, created_at: new Date().toISOString(), updated_at: new Date().toISOString() },
  });
  if (!ok) console.error(`Failed to insert profile ${userId}:`, JSON.stringify(data));
  return ok;
}

async function main() {
  console.log(`[seed-local-canonical-accounts] RUN_ID=${result.runId}. Creating ${ACCOUNTS.length} accounts...`);
  for (const account of ACCOUNTS) {
    const userId = await createAuthUser(account.email);
    if (!userId) {
      console.error(`[seed-local-canonical-accounts] Skipping profile for ${account.email} due to auth user creation failure.`);
      continue;
    }
    const profileFields = {
      email: account.email,
      role: account.role,
      approval_status: account.approval_status,
      is_active: account.is_active,
      is_approved: account.is_approved,
      first_name: account.first_name,
      last_name: account.last_name,
      full_name: account.full_name,
      batch: account.batch,
      department: account.department,
    };
    const ok = await ensureProfile(userId, profileFields);
    if (ok) {
      console.log(`[seed-local-canonical-accounts] Ensured ${account.email} (role=${account.role}, approval_status=${account.approval_status}).`);
    }
  }
  console.log('[seed-local-canonical-accounts] Done.');
}

main().catch((err) => {
  console.error('[seed-local-canonical-accounts] Unexpected error:', err);
  process.exit(1);
});
