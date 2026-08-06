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

const TENANT_A = '00000000-0000-0000-0000-000000000001';
const TENANT_B = '00000000-0000-0000-0000-000000000002';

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
  // V2 pilot accounts referenced by profile/module E2E specs.
  {
    email: 'platform.owner@forgecircle.test',
    role: 'super_admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Ashwin',
    last_name: 'Platform Owner',
    full_name: 'Ashwin Platform Owner',
    tenant_id: TENANT_A,
    department: 'Engineering',
  },
  {
    email: 'platform.admin@forgecircle.test',
    role: 'admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Priya',
    last_name: 'Platform Admin',
    full_name: 'Priya Platform Admin',
    tenant_id: TENANT_A,
    department: 'Engineering',
  },
  {
    email: 'acme.owner@forgecircle.test',
    role: 'admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Ravi',
    last_name: 'Acme Owner',
    full_name: 'Ravi Acme Owner',
    tenant_id: TENANT_A,
    department: 'Marine Engineering',
  },
  {
    email: 'acme.admin@forgecircle.test',
    role: 'admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Sneha',
    last_name: 'Acme Admin',
    full_name: 'Sneha Acme Admin',
    tenant_id: TENANT_A,
    department: 'Marine Engineering',
  },
  {
    email: 'acme.placement@forgecircle.test',
    role: 'placement_officer',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Arun',
    last_name: 'Acme Placement',
    full_name: 'Arun Acme Placement',
    tenant_id: TENANT_A,
    department: 'Marine Engineering',
  },
  {
    email: 'acme.alumni@forgecircle.test',
    role: 'alumni',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Meera',
    last_name: 'Acme Alumni',
    full_name: 'Meera Acme Alumni',
    tenant_id: TENANT_A,
    batch: '2020',
    department: 'Marine Engineering',
    degree_program: 'BTECH',
  },
  {
    email: 'acme.student@forgecircle.test',
    role: 'student',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Kiran',
    last_name: 'Acme Student',
    full_name: 'Kiran Acme Student',
    tenant_id: TENANT_A,
    batch: '2026',
    department: 'Marine Engineering',
    degree_program: 'BTECH',
  },
  {
    email: 'beta.owner@forgecircle.test',
    role: 'admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Vijay',
    last_name: 'Beta Owner',
    full_name: 'Vijay Beta Owner',
    tenant_id: TENANT_B,
    department: 'Nautical Science',
  },
  {
    email: 'beta.admin@forgecircle.test',
    role: 'admin',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Anita',
    last_name: 'Beta Admin',
    full_name: 'Anita Beta Admin',
    tenant_id: TENANT_B,
    department: 'Nautical Science',
  },
  {
    email: 'beta.placement@forgecircle.test',
    role: 'placement_officer',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Suresh',
    last_name: 'Beta Placement',
    full_name: 'Suresh Beta Placement',
    tenant_id: TENANT_B,
    department: 'Nautical Science',
  },
  {
    email: 'beta.alumni@forgecircle.test',
    role: 'alumni',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Divya',
    last_name: 'Beta Alumni',
    full_name: 'Divya Beta Alumni',
    tenant_id: TENANT_B,
    batch: '2019',
    department: 'Nautical Science',
    degree_program: 'BSC_NS',
  },
  {
    email: 'beta.student@forgecircle.test',
    role: 'student',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Nikhil',
    last_name: 'Beta Student',
    full_name: 'Nikhil Beta Student',
    tenant_id: TENANT_B,
    batch: '2027',
    department: 'Nautical Science',
    degree_program: 'BSC_NS',
  },
  // VULN-029: Dedicated institute_owner test account.
  {
    email: 'acme.institute_owner@forgecircle.test',
    role: 'institute_owner',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Rajesh',
    last_name: 'Acme Institute Owner',
    full_name: 'Rajesh Acme Institute Owner',
    tenant_id: TENANT_A,
    department: 'Marine Engineering',
  },
  // VULN-030: Platform staff seed accounts with platform_role mappings.
  {
    email: 'platform.implementation_officer@forgecircle.test',
    role: 'implementation_officer',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Karthik',
    last_name: 'Implementation Officer',
    full_name: 'Karthik Implementation Officer',
    tenant_id: TENANT_A,
    department: 'Engineering',
  },
  {
    email: 'platform.customer_success_manager@forgecircle.test',
    role: 'customer_success_manager',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Lakshmi',
    last_name: 'Customer Success Manager',
    full_name: 'Lakshmi Customer Success Manager',
    tenant_id: TENANT_A,
    department: 'Engineering',
  },
  {
    email: 'platform.account_manager@forgecircle.test',
    role: 'account_manager',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Deepak',
    last_name: 'Account Manager',
    full_name: 'Deepak Account Manager',
    tenant_id: TENANT_A,
    department: 'Engineering',
  },
  {
    email: 'platform.platform_support@forgecircle.test',
    role: 'platform_support',
    approval_status: 'approved',
    is_active: true,
    is_approved: true,
    first_name: 'Sneha',
    last_name: 'Platform Support',
    full_name: 'Sneha Platform Support',
    tenant_id: TENANT_A,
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

async function createAuthUser(account) {
  const metadata = {
    run_id: result.runId,
    source: 'seed-local-canonical-accounts',
    role: account.role,
    tenant_id: account.tenant_id || TENANT_A,
  };
  const { data: createData, error: createError } = await adminClient.auth.admin.createUser({
    email: account.email,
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
    console.error(`[seed-local-canonical-accounts] Failed to list users for ${account.email}:`, listError.message);
    return null;
  }

  const existing = (listData?.users || []).find((user) => user.email === account.email);
  if (!existing) {
    console.error(`Failed to create ${account.email}:`, createError?.message || 'User not found after create failure');
    return null;
  }

  const { error: updateError } = await adminClient.auth.admin.updateUserById(existing.id, {
    password: TEST_PASSWORD,
    email_confirm: true,
    user_metadata: metadata,
  });
  if (updateError) {
    console.error(`[seed-local-canonical-accounts] Failed to update password for ${account.email}:`, updateError.message);
    return null;
  }

  console.log(`[seed-local-canonical-accounts] Updated password for ${account.email}.`);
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
  const lifecycleStatus =
    account.approval_status === 'approved' ? 'active' :
    account.approval_status === 'rejected' ? 'rejected' : 'pending';
  return {
    email: account.email,
    role: account.role,
    approval_status: account.approval_status,
    lifecycle_status: lifecycleStatus,
    is_active: account.is_active,
    is_approved: account.is_approved,
    first_name: account.first_name,
    last_name: account.last_name,
    full_name: account.full_name,
    batch: account.batch,
    graduation_year: account.batch ? parseInt(account.batch, 10) : null,
    department: account.department,
    degree_program: account.degree_program || 'BTECH',
    tenant_id: account.tenant_id || TENANT_A,
    onboarding_completed_at: account.is_approved ? new Date().toISOString() : null,
    is_mentor: account.is_mentor === true,
    mentor_status: account.mentor_status || null,
    mentee_status: account.mentee_status || null,
  };
}

function buildV2ProfileFields(account) {
  const lifecycleStatus =
    account.approval_status === 'approved' ? 'active' :
    account.approval_status === 'rejected' ? 'rejected' : 'pending';
  return {
    email: account.email,
    lifecycle_status: lifecycleStatus,
    approval_status: account.approval_status || 'pending',
    is_approved: account.is_approved === true,
    first_name: account.first_name,
    last_name: account.last_name,
    full_name: account.full_name,
    role: account.role || null,
    department: account.department || null,
    graduation_year: account.batch ? parseInt(account.batch, 10) : null,
    degree_program: account.degree_program || 'BTECH',
    tenant_id: account.tenant_id || TENANT_A,
    onboarding_completed_at: account.is_approved ? new Date().toISOString() : null,
    is_mentor: account.is_mentor === true,
    mentor_status: account.mentor_status || null,
    mentee_status: account.mentee_status || null,
  };
}

async function getDefaultDegreeId() {
  const { data, error } = await adminClient
    .schema('public')
    .from('degrees')
    .select('id')
    .eq('code', 'legacy-default')
    .maybeSingle();
  if (error || !data) {
    console.warn('[seed-local-canonical-accounts] Default degree not found; degree program seed skipped:', error?.message);
    return null;
  }
  return data.id;
}

async function ensureDegreePrograms() {
  const degreeId = await getDefaultDegreeId();
  if (!degreeId) return false;

  const defaultPrograms = [
    { code: 'BE', name: 'B.E' },
    { code: 'BTECH', name: 'B.Tech' },
    { code: 'BSC_NS', name: 'B.Sc. Nautical Science' },
    { code: 'BE_ME', name: 'B.E. Marine Engineering' },
    { code: 'ME', name: 'M.E' },
    { code: 'MBA', name: 'MBA' },
    { code: 'HND', name: 'HND' },
    { code: 'GME', name: 'Graduate Marine Engineering (GME)' },
    { code: 'ETO', name: 'Electro Technical Officers (ETO)' },
  ].map((p) => ({ ...p, degree_id: degreeId }));

  const { error } = await adminClient
    .schema('public')
    .from('degree_programs')
    .upsert(defaultPrograms, { onConflict: 'degree_id,code' });
  if (error) {
    console.error('[seed-local-canonical-accounts] Failed to ensure degree programs:', error.message);
    return false;
  }
  console.log('[seed-local-canonical-accounts] Ensured degree programs.');
  return true;
}

async function ensureFeatureFlags() {
  const flags = [
    { key: 'admin_console_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'placements_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'jobs_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'events_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'directory_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'messaging_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'notifications_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'ai_features_enabled', enabled: false, tenant_id: TENANT_A },
    { key: 'alumni_giving_enabled', enabled: true, tenant_id: TENANT_A },
    { key: 'mentorship_enabled', enabled: true, tenant_id: TENANT_A },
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

function mapAccountToTenantRole(account) {
  const role = account.role;
  if (role === 'super_admin') return 'institute_admin';
  if (role === 'institute_owner') return 'institute_owner'; // VULN-029
  if (role === 'admin') return 'admin';
  if (role === 'placement_officer') return 'placement_officer';
  if (role === 'alumni') return 'alumni';
  if (role === 'student') return 'student';
  if (role === 'employer') return 'employer';
  // VULN-030: Platform staff roles get a default institute_admin role for their tenant.
  if (['implementation_officer', 'customer_success_manager', 'account_manager', 'platform_support'].includes(role)) {
    return 'institute_admin';
  }
  return 'alumni';
}

function mapAccountToPlatformRole(account) {
  if (account.email === 'platform.owner@forgecircle.test') return 'platform_owner';
  if (account.email === 'platform.admin@forgecircle.test') return 'platform_admin';
  if (account.role === 'super_admin') return 'platform_owner';
  // VULN-030: Map platform staff roles to their canonical platform_role.
  if (account.role === 'implementation_officer') return 'implementation_officer';
  if (account.role === 'customer_success_manager') return 'customer_success_manager';
  if (account.role === 'account_manager') return 'account_manager';
  if (account.role === 'platform_support') return 'platform_support';
  return null;
}

async function ensureTenants() {
  const tenants = [
    { id: TENANT_A, tenant_id: TENANT_A, slug: 'default', legal_name: 'Acme Institute', display_name: 'Acme Institute', status: 'active' },
    { id: TENANT_B, tenant_id: TENANT_B, slug: 'beta', legal_name: 'Beta Tech', display_name: 'Beta Tech', status: 'active' },
  ];
  for (const t of tenants) {
    const { error } = await adminClient
      .schema('public')
      .from('tenants')
      .upsert(t, { onConflict: 'id' });
    if (error) {
      console.error(`[seed-local-canonical-accounts] Failed to ensure tenant ${t.slug}:`, error.message);
    } else {
      console.log(`[seed-local-canonical-accounts] Ensured tenant ${t.slug} (${t.id}).`);
    }
  }
}

async function ensureMemberships(userId, account) {
  const tenantId = account.tenant_id || TENANT_A;
  const tenantRole = mapAccountToTenantRole(account);
  const platformRole = mapAccountToPlatformRole(account);

  const { error: tmErr } = await adminClient
    .schema('public')
    .from('tenant_memberships')
    .upsert(
      { tenant_id: tenantId, user_id: userId, tenant_role: tenantRole, is_active: true, is_default: true },
      { onConflict: 'tenant_id,user_id,tenant_role' }
    );
  if (tmErr) {
    console.error(`[seed-local-canonical-accounts] Failed to ensure tenant_membership for ${account.email}:`, tmErr.message);
  } else {
    console.log(`[seed-local-canonical-accounts] Ensured tenant membership for ${account.email} (${tenantRole}).`);
  }

  if (platformRole) {
    const { error: pmErr } = await adminClient
      .schema('public')
      .from('platform_memberships')
      .upsert(
        { user_id: userId, platform_role: platformRole, is_active: true },
        { onConflict: 'user_id,platform_role' }
      );
    if (pmErr) {
      console.error(`[seed-local-canonical-accounts] Failed to ensure platform_membership for ${account.email}:`, pmErr.message);
    } else {
      console.log(`[seed-local-canonical-accounts] Ensured platform membership for ${account.email} (${platformRole}).`);
    }
  }
}

async function main() {
  console.log(`[seed-local-canonical-accounts] RUN_ID=${result.runId}. Creating ${ACCOUNTS.length} accounts...`);
  await ensureFeatureFlags();
  await ensureDegreePrograms();
  await ensureTenants();

  const isV2Schema = await isV2ProfilesSchema();
  if (isV2Schema) {
    console.log('[seed-local-canonical-accounts] V2 profiles schema detected (no `batch` column). Using V2 profile fields.');
  }

  for (const account of ACCOUNTS) {
    const userId = await createAuthUser(account);
    if (!userId) {
      console.error(`[seed-local-canonical-accounts] Skipping profile/membership for ${account.email} due to auth user creation failure.`);
      continue;
    }
    // Create profile FIRST — tenant_memberships.user_id has a FK to profiles.id.
    const profileFields = isV2Schema
      ? buildV2ProfileFields(account)
      : buildLegacyProfileFields(account);
    const profileOk = await ensureProfile(userId, profileFields);
    if (!profileOk) {
      console.error(`[seed-local-canonical-accounts] Profile creation failed for ${account.email}; attempting memberships anyway.`);
    }
    await ensureMemberships(userId, account);
    if (profileOk) {
      console.log(`[seed-local-canonical-accounts] Ensured ${account.email} (role=${account.role}, approval_status=${account.approval_status}).`);
    } else {
      console.log(`[seed-local-canonical-accounts] Auth user ready (profile failed): ${account.email}`);
    }
  }
  console.log('[seed-local-canonical-accounts] Done.');
}

main().catch((err) => {
  console.error('[seed-local-canonical-accounts] Unexpected error:', err);
  process.exit(1);
});
