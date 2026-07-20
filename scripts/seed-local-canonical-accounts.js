#!/usr/bin/env node
/**
 * Local-only seed helper for canonical E2E accounts needed by backend bypass tests.
 * Creates alumniAdmin and student accounts in the local Supabase stack.
 * Dry-run by default; --apply requires E2E_TEST_MODE=true.
 */

const { validateE2EOperation, exitWithStatus } = require('./lib/e2e-guards');
const { createClient } = require('@supabase/supabase-js');

// Polyfill WebSocket for Node 20 (Supabase realtime-js requires native WebSocket, only in Node 22+)
if (typeof global.WebSocket === 'undefined') {
  try { global.WebSocket = require('ws'); } catch (_) {}
}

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
const ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY || process.env.SUPABASE_ANON_KEY;
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD;
const adminClient = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

const ACCOUNTS = [
  {
    email: 'ashwinproject2024@gmail.com',
    role: 'super_admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Super',
    last_name: 'Admin',
    full_name: 'Super Admin',
    batch: '2020',
    department: 'Engineering',
  },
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
  {
    email: 'forgeash83@gmail.com',
    role: 'employer',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Employer',
    last_name: 'User',
    full_name: 'Employer User',
    batch: '2020',
    department: 'Engineering',
    company_name: 'Test Employer Company',
  },
  {
    email: 'forgeashtech924@gmail.com',
    role: 'alumni',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Alumni',
    last_name: 'Two',
    full_name: 'Alumni Two',
    batch: '2020',
    department: 'Engineering',
  },
  {
    email: 'forgeashtechnologies@gmail.com',
    role: 'student',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Student',
    last_name: 'Two',
    full_name: 'Student Two',
    batch: '2024',
    department: 'Engineering',
  },
];

async function adminApi(path, method, body) {
  const res = await fetch(`${SUPABASE_URL}/auth/v1/admin${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      apikey: ANON_KEY || SERVICE_ROLE_KEY,
      'Content-Type': 'application/json',
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => null);
  return { ok: res.ok, status: res.status, data };
}

async function dbQuery(table, action, options = {}) {
  let url = `${SUPABASE_URL}/rest/v1/${table}`;
  const params = new URLSearchParams();
  if (options.eq) params.set(options.eq.col, `eq.${options.eq.val}`);
  if (options.select) params.set('select', options.select);
  if (options.limit) params.set('limit', String(options.limit));
  const query = params.toString();
  if (query) url += `?${query}`;
  const prefer = [];
  if (action === 'insert' || action === 'update') prefer.push('return=representation');
  if (options.prefer) prefer.push(options.prefer);
  const res = await fetch(url, {
    method: action === 'insert' ? 'POST' : action === 'update' ? 'PATCH' : 'GET',
    headers: {
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      apikey: SERVICE_ROLE_KEY,
      'Content-Type': 'application/json',
      Prefer: prefer.join(',') || undefined,
    },
    body: action !== 'select' && options.body ? JSON.stringify(options.body) : undefined,
  });
  const data = await res.json().catch(() => null);
  return { ok: res.ok, data };
}

async function createAuthUser(email) {
  const metadata = { run_id: result.runId, source: 'seed-local-canonical-accounts' };
  const { data: createData, error: createError } = await adminClient.auth.admin.createUser({
    email,
    password: TEST_PASSWORD,
    email_confirm: true,
    user_metadata: metadata,
  });
  if (!createError && createData?.user?.id) {
    return createData.user.id;
  }

  const { data: listData, error: listError } = await adminClient.auth.admin.listUsers({
    page: 1,
    perPage: 1000,
  });
  if (listError) {
    console.error(`[seed-local-canonical-accounts] Failed to list users for ${email}:`, listError.message);
    return null;
  }

  const existing = (listData?.users || []).find((user) => user.email === email);
  if (!existing) {
    console.error(`Failed to create ${email}:`, createError?.message || 'User not found after create failure');
    return null;
  }

  const { error: updateError } = await adminClient.auth.admin.updateUserById(existing.id, {
    password: TEST_PASSWORD,
    email_confirm: true,
    user_metadata: metadata,
  });
  if (updateError) {
    console.error(`[seed-local-canonical-accounts] Failed to update password for ${email}:`, updateError.message);
    return null;
  }

  console.log(`[seed-local-canonical-accounts] Updated password for ${email}.`);
  return existing.id;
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

async function isV2ProfilesSchema() {
  // Probe for a legacy-only column. If `batch` does not exist, assume V2 schema.
  const { ok, data } = await dbQuery('profiles', 'select', {
    select: 'batch',
    limit: 1,
  });
  if (!ok) {
    const msg = JSON.stringify(data) || '';
    if (/batch/i.test(msg)) return true;
    console.warn('[seed-local-canonical-accounts] profiles schema probe failed, assuming V2:', msg);
    return true;
  }
  return false;
}

function buildLegacyProfileFields(account) {
  return {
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
    onboarding_completed_at: account.is_approved ? new Date().toISOString() : null,
  };
}

async function ensureFeatureFlags() {
  const flags = [
    { key: 'admin_console_enabled', enabled: true },
    { key: 'placements_enabled', enabled: true },
    { key: 'jobs_enabled', enabled: true },
    { key: 'events_enabled', enabled: true },
    { key: 'directory_enabled', enabled: true },
    { key: 'messaging_enabled', enabled: true },
    { key: 'notifications_enabled', enabled: true },
    { key: 'ai_features_enabled', enabled: false },
    { key: 'alumni_giving_enabled', enabled: true },
    { key: 'mentorship_enabled', enabled: true },
  ];
  const { ok, data } = await dbQuery('feature_flags', 'insert', {
    body: flags,
    prefer: 'resolution=merge-duplicates',
  });
  if (!ok) {
    console.error('[seed-local-canonical-accounts] Failed to ensure feature flags:', JSON.stringify(data));
    return false;
  }
  console.log(`[seed-local-canonical-accounts] Ensured ${flags.length} feature flags.`);
  return true;
}

async function main() {
  console.log(`[seed-local-canonical-accounts] RUN_ID=${result.runId}. Creating ${ACCOUNTS.length} accounts...`);
  await ensureFeatureFlags();

  const isV2Schema = await isV2ProfilesSchema();
  if (isV2Schema) {
    console.log('[seed-local-canonical-accounts] V2 profiles schema detected (no `batch` column). Skipping Stage-1 profile inserts; auth passwords will still be updated.');
  }

  for (const account of ACCOUNTS) {
    const userId = await createAuthUser(account.email);
    if (!userId) {
      console.error(`[seed-local-canonical-accounts] Skipping profile for ${account.email} due to auth user creation failure.`);
      continue;
    }
    if (isV2Schema) {
      console.log(`[seed-local-canonical-accounts] Auth user ready (no profile created): ${account.email}`);
      continue;
    }
    const profileFields = buildLegacyProfileFields(account);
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
