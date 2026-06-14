/**
 * Dashboard Stage 2 E2E Fixture Seed Script
 *
 * Creates deterministic test accounts for blocked, inactive, pending,
 * rejected, unknown-role, and incomplete-profile dashboard states.
 *
 * Run with:
 *   CANONICAL_TEST_PASSWORD='YourPassword' node scripts/seed-dashboard-stage2-fixtures.js
 *
 * Requires: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY env vars.
 * Safe for local/dev DB only. NEVER run against production.
 *
 * Idempotent: re-running will update existing fixtures rather than create duplicates.
 */

const SUPABASE_URL = process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || '';

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

if (!TEST_PASSWORD) {
  console.warn('Warning: CANONICAL_TEST_PASSWORD not set. Fixtures will be created but you must know the password used.');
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
  return { ok: res.ok, status: res.status, data };
}

async function createAuthUser(email, metadata = {}) {
  const { ok, data, status } = await adminApi('/users', 'POST', {
    email,
    password: TEST_PASSWORD || 'ChangeMe123!',
    email_confirm: true,
    user_metadata: metadata,
  });
  if (ok && data?.id) return data.id;
  if (status === 422) {
    const { data: listData } = await adminApi('/users', 'GET');
    const existing = listData?.users?.find(u => u.email === email);
    if (existing) return existing.id;
  }
  console.error(`Failed to create ${email}:`, data?.msg || data?.message || status);
  return null;
}

async function ensureProfile(userId, fields) {
  const existing = await dbQuery('profiles', 'select', { eq: { col: 'id', val: userId }, limit: 1 });
  if (existing.data?.length) {
    const { ok } = await dbQuery('profiles', 'update', {
      eq: { col: 'id', val: userId },
      body: fields,
    });
    return ok;
  }
  const { ok } = await dbQuery('profiles', 'insert', { body: { id: userId, ...fields } });
  return ok;
}

// ============================================
// FIXTURE DEFINITIONS
// ============================================

const FIXTURES = [
  {
    key: 'blockedAlumni',
    email: 'alumni.blocked@forgecircle.in',
    role: 'alumni',
    profile: {
      approval_status: 'approved',
      is_active: false,
      blocked_at: new Date().toISOString(),
      blocked_reason: 'E2E test fixture — policy violation simulation',
      full_name: 'Blocked Alumni Test',
      is_approved: true,
      alumni_verification_status: 'approved',
    },
    expected: 'Account Restricted banner, no Quick Actions, no WelcomeGuide',
  },
  {
    key: 'inactiveAlumni',
    email: 'alumni.inactive@forgecircle.in',
    role: 'alumni',
    profile: {
      approval_status: 'approved',
      is_active: false,
      blocked_at: null,
      blocked_reason: null,
      full_name: 'Inactive Alumni Test',
      is_approved: true,
      alumni_verification_status: 'approved',
    },
    expected: 'Read-Only Mode banner, no Quick Actions, no WelcomeGuide',
  },
  {
    key: 'pendingAlumni',
    email: 'alumni.pending@forgecircle.in',
    role: 'alumni',
    profile: {
      approval_status: 'pending',
      is_active: true,
      full_name: 'Pending Alumni Test',
      is_approved: false,
      alumni_verification_status: 'pending',
    },
    expected: 'Pending approval redirect or banner',
  },
  {
    key: 'pendingStudent',
    email: 'student.pending@forgecircle.in',
    role: 'student',
    profile: {
      approval_status: 'pending',
      is_active: true,
      full_name: 'Pending Student Test',
      is_approved: false,
      alumni_verification_status: 'pending',
    },
    expected: 'Pending approval redirect or banner',
  },
  {
    key: 'pendingEmployer',
    email: 'employer.pending@forgecircle.in',
    role: 'employer',
    profile: {
      approval_status: 'pending',
      is_active: true,
      full_name: 'Pending Employer Test',
      is_approved: false,
      alumni_verification_status: 'pending',
    },
    expected: 'Pending approval redirect or banner',
  },
  {
    key: 'rejectedAlumni',
    email: 'alumni.rejected@forgecircle.in',
    role: 'alumni',
    profile: {
      approval_status: 'rejected',
      is_active: true,
      full_name: 'Rejected Alumni Test',
      is_approved: false,
      is_rejected: true,
      alumni_verification_status: 'rejected',
    },
    expected: 'Rejection redirect or page',
  },
  {
    key: 'rejectedStudent',
    email: 'student.rejected@forgecircle.in',
    role: 'student',
    profile: {
      approval_status: 'rejected',
      is_active: true,
      full_name: 'Rejected Student Test',
      is_approved: false,
      is_rejected: true,
      alumni_verification_status: 'rejected',
    },
    expected: 'Rejection redirect or page',
  },
  {
    key: 'rejectedEmployer',
    email: 'employer.rejected@forgecircle.in',
    role: 'employer',
    profile: {
      approval_status: 'rejected',
      is_active: true,
      full_name: 'Rejected Employer Test',
      is_approved: false,
      is_rejected: true,
      alumni_verification_status: 'rejected',
    },
    expected: 'Rejection redirect or page',
  },
  {
    key: 'unknownRoleUser',
    email: 'unknown.role@forgecircle.in',
    role: 'alumni', // DB constraint requires valid role; unknown role injected via user_metadata
    metadata: { role: 'unknown_role' },
    profile: {
      approval_status: 'approved',
      is_active: true,
      full_name: 'Unknown Role Test',
      is_approved: true,
      alumni_verification_status: 'approved',
    },
    expected: 'Dashboard falls back to AlumniDashboard via App.js default',
  },
  {
    key: 'incompleteProfileApprovedUser',
    email: 'incomplete.approved@forgecircle.in',
    role: 'alumni',
    profile: {
      approval_status: 'approved',
      is_active: true,
      full_name: null,
      first_name: null,
      last_name: null,
      graduation_year: null,
      degree_program: null,
      current_job_title: null,
      company_name: null,
      avatar_url: null,
      is_approved: true,
      alumni_verification_status: 'approved',
    },
    expected: 'Approved but profile incomplete — may trigger WelcomeGuide or profile-completion prompts',
  },
];

// ============================================
// ROLLBACK SQL (printed to console, not executed)
// ============================================

function printRollbackSql() {
  const emails = FIXTURES.map(f => `'${f.email}'`).join(', ');
  console.log('\n--- ROLLBACK SQL (copy-paste into Supabase SQL Editor if needed) ---');
  console.log(`-- Delete fixture auth users`);
  console.log(`DELETE FROM auth.users WHERE email IN (${emails});`);
  console.log(`-- Delete fixture profiles (cascades via FK if auth user deleted first)`);
  console.log(`DELETE FROM public.profiles WHERE email IN (${emails});`);
  console.log('--- END ROLLBACK SQL ---\n');
}

// ============================================
// MAIN
// ============================================

async function seed() {
  console.log('=== Dashboard Stage 2 Fixture Seed ===\n');
  console.log(`Target: ${SUPABASE_URL}`);
  console.log(`Fixtures to create/update: ${FIXTURES.length}\n`);

  const results = [];

  for (const fixture of FIXTURES) {
    const userId = await createAuthUser(fixture.email, fixture.metadata || {});
    if (!userId) {
      results.push({ key: fixture.key, status: 'FAILED', reason: 'Auth user creation failed' });
      continue;
    }

    const profileOk = await ensureProfile(userId, {
      email: fixture.email,
      role: fixture.role,
      ...fixture.profile,
    });

    results.push({
      key: fixture.key,
      status: profileOk ? 'OK' : 'PARTIAL',
      email: fixture.email,
      userId,
      expected: fixture.expected,
    });

    console.log(`${profileOk ? '✓' : '⚠'} ${fixture.key}: ${fixture.email}`);
  }

  console.log('\n=== Results ===');
  for (const r of results) {
    console.log(`  ${r.status === 'OK' ? '✓' : r.status === 'FAILED' ? '✗' : '⚠'} ${r.key} — ${r.status}${r.reason ? ` (${r.reason})` : ''}`);
  }

  printRollbackSql();
  console.log('Done. Run E2E tests after confirming fixtures exist.');
}

seed().catch(err => {
  console.error('Seed failed:', err);
  process.exit(1);
});
