/**
 * Seed Mentorship E2E Test Data
 * Run with: node scripts/seed-mentorship-e2e.js
 * Requires: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY env vars
 *
 * Creates deterministic test accounts and mentorship data for 360° Playwright testing.
 * Safe for staging/dev DB. NEVER run against production.
 *
 * NOTE: Uses exact email addresses from frontend/tests/e2e/mentorship/_helpers.ts
 * to ensure test consistency.
 */

const { createClient } = require('@supabase/supabase-js');

// Polyfill WebSocket for Node 20 (Supabase realtime-js requires native WebSocket, only in Node 22+)
if (typeof global.WebSocket === 'undefined') {
  try { global.WebSocket = require('ws'); } catch (_) {}
}

const SUPABASE_URL = process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const TEST_PASSWORD = process.env.MENTORSHIP_TEST_PASSWORD || process.env.CANONICAL_TEST_PASSWORD;
if (!TEST_PASSWORD) {
  console.error('Missing MENTORSHIP_TEST_PASSWORD or CANONICAL_TEST_PASSWORD env variable.');
  process.exit(1);
}

const adminClient = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

const FORGE_DEFAULT_TENANT = '00000000-0000-0000-0000-000000000001';

const ROLE_TO_FORGE_TENANT_ROLE = {
  super_admin: 'tenant_admin',
  admin: 'admin',
  placement_officer: 'placement_officer',
  employer: 'employer',
  alumni: 'alumni',
  student: 'student',
  mentor: 'mentor',
};

function mapRoleToForgeTenantRole(role) {
  return ROLE_TO_FORGE_TENANT_ROLE[role] || 'alumni';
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
  if (options.select) url += (url.includes('?') ? '&' : '?') + `select=${encodeURIComponent(options.select)}`;
  if (options.order) url += (url.includes('?') ? '&' : '?') + `order=${options.order}`;

  const res = await fetch(url, {
    method: action === 'insert' ? 'POST' : action === 'update' ? 'PATCH' : action === 'delete' ? 'DELETE' : 'GET',
    headers: {
      Authorization: `Bearer ${SERVICE_ROLE_KEY}`,
      apikey: SERVICE_ROLE_KEY,
      'Content-Type': 'application/json',
      'Accept-Profile': 'public',
      'Content-Profile': 'public',
      Prefer: action === 'insert' ? 'return=representation' : action === 'update' ? 'return=representation' : '',
    },
    body: action !== 'select' && action !== 'delete' && options.body ? JSON.stringify(options.body) : undefined,
  });
  let data;
  try {
    const text = await res.text();
    data = text ? JSON.parse(text) : null;
  } catch (_) {
    data = null;
  }
  return { ok: res.ok, status: res.status, data };
}

async function ensureDegreePrograms() {
  const defaultPrograms = [
    { code: 'BE', label: 'B.E' },
    { code: 'BTECH', label: 'B.Tech' },
    { code: 'BSC_NS', label: 'B.Sc. Nautical Science' },
    { code: 'BE_ME', label: 'B.E. Marine Engineering' },
    { code: 'ME', label: 'M.E' },
    { code: 'MBA', label: 'MBA' },
    { code: 'HND', label: 'HND' },
    { code: 'GME', label: 'Graduate Marine Engineering (GME)' },
    { code: 'ETO', label: 'Electro Technical Officers (ETO)' },
  ];
  const { ok, data } = await dbQuery('degree_programs', 'insert', {
    body: defaultPrograms,
  });
  if (!ok) {
    // 23505 = unique violation; ignore if already seeded.
    if (data?.code !== '23505') {
      console.error('[seed-mentorship-e2e] Failed to ensure degree programs:', JSON.stringify(data));
    }
  }
}

async function isLegacyMentorshipSchemaPresent() {
  const { ok } = await dbQuery('mentors', 'select', { limit: 0 });
  return ok;
}

async function createAuthUser(email, metadata = {}) {
  const { data: createData, error: createError } = await adminClient.auth.admin.createUser({
    email,
    password: TEST_PASSWORD,
    email_confirm: true,
    user_metadata: metadata,
  });
  if (!createError && createData?.user?.id) return createData.user.id;

  const { data: listData, error: listError } = await adminClient.auth.admin.listUsers({
    page: 1,
    perPage: 1000,
  });
  if (listError) {
    console.error(`Failed to list users for ${email}:`, listError.message);
    return null;
  }

  const existing = (listData?.users || []).find((u) => u.email === email);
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
    console.error(`Failed to update ${email}:`, updateError.message);
    return null;
  }

  return existing.id;
}

function withDegreeDefaults(fields) {
  const { role } = fields;
  const defaults = {};
  if (role === 'alumni') {
    defaults.degree_program = 'BTECH';
    defaults.graduation_year = 2015;
  } else if (role === 'student') {
    defaults.degree_program = 'BTECH';
    defaults.expected_graduation_year = 2026;
    defaults.graduation_year = 2026;
  }
  return { ...defaults, ...fields };
}

async function ensureForgeProfileAndMembership(userId, email, tenantRole, profileFields) {
  const forgeProfile = {
    id: userId,
    tenant_id: FORGE_DEFAULT_TENANT,
    email,
    full_name: profileFields.full_name || null,
    first_name: profileFields.first_name || null,
    last_name: profileFields.last_name || null,
    company_name: profileFields.company_name || null,
    current_job_title: profileFields.current_job_title || null,
    degree_program: profileFields.degree_program || null,
    degree_code: profileFields.degree_code || null,
    graduation_year: profileFields.graduation_year || null,
    expected_graduation_year: profileFields.expected_graduation_year || null,
    is_available_for_mentorship: !!(
      profileFields.is_available_for_mentorship ||
      profileFields.is_mentor
    ),
    default_tenant_id: FORGE_DEFAULT_TENANT,
    lifecycle_status: 'active',
  };

  const { error: profileErr } = await adminClient
    .schema('public')
    .from('profiles')
    .upsert(forgeProfile, { onConflict: 'id' });
  if (profileErr) {
    console.error(`[seed-mentorship-e2e] Failed to upsert forge profile for ${email}:`, profileErr.message);
  }

  const { error: tmErr } = await adminClient
    .schema('public')
    .from('tenant_memberships')
    .upsert(
      {
        tenant_id: FORGE_DEFAULT_TENANT,
        user_id: userId,
        tenant_role: tenantRole,
        is_active: true,
        is_default: true,
      },
      { onConflict: 'tenant_id,user_id,tenant_role' }
    );
  if (tmErr) {
    console.error(`[seed-mentorship-e2e] Failed to upsert forge tenant_membership for ${email}:`, tmErr.message);
  } else {
    console.log(`[seed-mentorship-e2e] Ensured forge tenant membership for ${email} (${tenantRole}).`);
  }
}

async function ensureProfile(userId, fields) {
  const body = withDegreeDefaults(fields);
  const tenantRole = mapRoleToForgeTenantRole(fields.role || 'alumni');
  const existing = await dbQuery('profiles', 'select', { eq: { col: 'id', val: userId }, limit: 1 });
  let ok;
  if (existing.data?.length) {
    const { ok: updateOk, data } = await dbQuery('profiles', 'update', {
      eq: { col: 'id', val: userId },
      body,
    });
    if (!updateOk) console.error(`Failed to update profile ${userId}:`, JSON.stringify(data));
    ok = updateOk;
  } else {
    const { ok: insertOk, data } = await dbQuery('profiles', 'insert', {
      body: { id: userId, ...body },
    });
    if (!insertOk) console.error(`Failed to insert profile ${userId}:`, JSON.stringify(data));
    ok = insertOk;
  }

  // Mirror profile into forge.canonical auth tables so get_app_context() and
  // hasPermission('access:dashboard') work for every seeded test actor.
  if (ok) {
    await ensureForgeProfileAndMembership(userId, body.email || fields.email, tenantRole, body);
  }
  return ok;
}

async function upsertMentorProfile(userId, fields) {
  const existing = await dbQuery('mentors', 'select', { eq: { col: 'user_id', val: userId }, limit: 1 });
  if (existing.data?.length) {
    const { ok, data } = await dbQuery('mentors', 'update', {
      eq: { col: 'user_id', val: userId },
      body: fields,
    });
    if (!ok) console.error(`Failed to update mentor profile ${userId}:`, JSON.stringify(data));
    return existing.data[0].id;
  }
  const { ok, data } = await dbQuery('mentors', 'insert', {
    body: { user_id: userId, ...fields },
  });
  if (!ok) console.error(`Failed to create mentor profile ${userId}:`, JSON.stringify(data));
  return data?.[0]?.id || null;
}

async function createMentorshipRequest(menteeId, mentorId, status = 'pending', overrides = {}) {
  // Check for existing request to avoid duplicate-key violations (ux_mentorship_pending_once)
  const existing = await dbQuery('mentorship_requests', 'select', {
    eq: { col: 'mentee_id', val: menteeId },
    select: '*',
  });
  const existingRows = Array.isArray(existing.data) ? existing.data : [];
  const already = existingRows.find(r => r.mentor_id === mentorId && r.status === status);
  if (already) {
    // Silently skip — idempotent seeding
    return already;
  }

  const { ok, data } = await dbQuery('mentorship_requests', 'insert', {
    body: {
      mentee_id: menteeId,
      mentor_id: mentorId,
      status,
      message: overrides.message || 'Test mentorship request message',
      goals: overrides.goals || 'Career guidance and skill development',
      ...overrides,
    },
  });
  if (!ok) console.error('Failed to create request:', JSON.stringify(data));
  return data?.[0] || null;
}

async function createRelationship(menteeId, mentorId, status = 'active', overrides = {}) {
  // Check for existing relationship to avoid duplicates
  const existing = await dbQuery('mentorship_relationships', 'select', {
    eq: { col: 'mentee_id', val: menteeId },
    select: '*',
  });
  const existingRows = Array.isArray(existing.data) ? existing.data : [];
  const already = existingRows.find(r => r.mentor_id === mentorId);
  if (already) {
    return already;
  }

  const { ok, data } = await dbQuery('mentorship_relationships', 'insert', {
    body: {
      mentor_id: mentorId,
      mentee_id: menteeId,
      status,
      start_date: overrides.start_date || new Date().toISOString(),
      ...overrides,
    },
  });
  if (!ok) console.error('Failed to create relationship:', JSON.stringify(data));
  return data?.[0] || null;
}

async function createSessionHistory(mentorId, menteeId, requestId, overrides = {}) {
  const { ok, data } = await dbQuery('sessions_history', 'insert', {
    body: {
      mentor_id: mentorId,
      mentee_id: menteeId,
      mentorship_request_id: requestId,
      scheduled_start_time: overrides.scheduled_start_time || new Date().toISOString(),
      scheduled_end_time: overrides.scheduled_end_time || new Date(Date.now() + 3600000).toISOString(),
      duration_minutes: overrides.duration_minutes || 60,
      session_status: overrides.session_status || overrides.status || 'completed',
      ...overrides,
    },
  });
  if (!ok) console.error('Failed to create session history:', JSON.stringify(data));
  return data?.[0] || null;
}

async function deleteAllMentorshipDataForUser(userId) {
  await dbQuery('mentorship_relationships', 'delete', { eq: { col: 'mentor_id', val: userId } });
  await dbQuery('mentorship_relationships', 'delete', { eq: { col: 'mentee_id', val: userId } });
  await dbQuery('mentorship_requests', 'delete', { eq: { col: 'mentee_id', val: userId } });
  await dbQuery('mentorship_requests', 'delete', { eq: { col: 'mentor_id', val: userId } });
  await dbQuery('sessions_history', 'delete', { eq: { col: 'mentor_id', val: userId } });
  await dbQuery('sessions_history', 'delete', { eq: { col: 'mentee_id', val: userId } });
  await dbQuery('mentors', 'delete', { eq: { col: 'user_id', val: userId } });
}

async function cleanupExistingTestData() {
  console.log('Cleaning up existing mentorship E2E test data...');

  // Canonical real accounts — only delete mentorship data, NEVER delete auth user
  const canonicalEmails = [
    'forgeashtech@gmail.com',
    'forgeash320@gmail.com',
    'rashwin.kumar0120@gmail.com',
    'ashwinproject2024@gmail.com',
    'forgeash83@gmail.com',
  ];

  // @forgecircle.in test accounts — safe to fully delete and recreate
  const testEmails = [
    'mentor.pending@forgecircle.in',
    'mentor.pending2@forgecircle.in',
    'mentor.pending3@forgecircle.in',
    'mentor.rejected@forgecircle.in',
    'mentor.approved@forgecircle.in',
    'mentor.capacity@forgecircle.in',
    'mentor.unavailable@forgecircle.in',
    'alumni.dual@forgecircle.in',
  ];

  const { data: userData } = await adminApi('/users', 'GET');
  const allUsers = userData?.users || [];

  for (const email of canonicalEmails) {
    const user = allUsers.find(u => u.email === email);
    if (user?.id) {
      await deleteAllMentorshipDataForUser(user.id);
      console.log(`  Cleaned up mentorship data for: ${email}`);
    }
  }

  for (const email of testEmails) {
    const user = allUsers.find(u => u.email === email);
    if (user?.id) {
      await deleteAllMentorshipDataForUser(user.id);
    }
    // Delete any profile row(s) with this email — stale rows from old seeds may have
    // a different id than the current auth user, causing unique-email violations on recreate.
    await adminClient.from('profiles').delete().eq('email', email);
    if (user?.id) {
      await adminApi(`/users/${user.id}`, 'DELETE');
      console.log(`  Cleaned up: ${email}`);
    }
  }
}

async function seed() {
  console.log('=== Seeding Mentorship E2E Test Data ===\n');

  await ensureDegreePrograms();

  const hasLegacySchema = await isLegacyMentorshipSchemaPresent();
  if (!hasLegacySchema) {
    console.log('[seed-mentorship-e2e] Legacy mentorship tables (mentors, mentorship_requests, etc.) not found — skipping seed for V2 schema.');
    return;
  }

  await cleanupExistingTestData();

  const accounts = {};

  // ─── CANONICAL ACCOUNTS (real Gmail — only update profiles) ───

  const createOrUpdate = async (email, role, profileFields, mentorFields = null) => {
    const id = await createAuthUser(email, { full_name: profileFields.full_name });
    if (id) {
      await ensureProfile(id, { email, role, approval_status: 'approved', is_approved: true, is_active: true, ...profileFields });
      if (mentorFields) {
        await upsertMentorProfile(id, mentorFields);
      }
      accounts[email] = { id, email };
      console.log(`Created/Updated: ${email}`);
    }
    return id;
  };

  // 1. Student Mentee
  await createOrUpdate('forgeashtech@gmail.com', 'student', {
    full_name: 'Student Mentee',
    mentee_status: 'approved',
    primary_role: 'student',
  });

  // 2. Alumni Mentee
  await createOrUpdate('forgeash320@gmail.com', 'alumni', {
    full_name: 'Alumni Mentee',
    company_name: 'Test Corp',
    current_job_title: 'Engineer',
    mentee_status: 'approved',
    primary_role: 'alumni',
  });

  // 3. Admin
  await createOrUpdate('rashwin.kumar0120@gmail.com', 'admin', {
    full_name: 'Test Admin',
    primary_role: 'admin',
  });

  // 4. Super Admin
  await createOrUpdate('ashwinproject2024@gmail.com', 'super_admin', {
    full_name: 'Test Super Admin',
    primary_role: 'super_admin',
  });

  // 5. Employer
  await createOrUpdate('forgeash83@gmail.com', 'employer', {
    full_name: 'Test Employer',
    company_name: 'HireCo',
    primary_role: 'employer',
  });

  // ─── @FORGECIRCLE.IN TEST ACCOUNTS (safe to create/delete) ───

  // 6. Mentor Pending
  const mentorPendingId = await createAuthUser('mentor.pending@forgecircle.in', { full_name: 'Pending Mentor Applicant' });
  if (mentorPendingId) {
    await ensureProfile(mentorPendingId, {
      email: 'mentor.pending@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Pending Mentor Applicant',
      company_name: 'Maritime Solutions',
      current_job_title: 'Senior Engineer',
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorPendingId, {
      status: 'pending',
      mentoring_statement: 'I want to help students grow.',
      expertise: ['Marine Engineering', 'Leadership'],
      max_mentees: 3,
    });
    accounts.mentorPending = { id: mentorPendingId, email: 'mentor.pending@forgecircle.in' };
  }

  // 6b. Second Pending Mentor (for audit test — won't be approved by other tests)
  const mentorPending2Id = await createAuthUser('mentor.pending2@forgecircle.in', { full_name: 'Pending Mentor Two' });
  if (mentorPending2Id) {
    await ensureProfile(mentorPending2Id, {
      email: 'mentor.pending2@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Pending Mentor Two',
      company_name: 'Applicant Corp II',
      current_job_title: 'Designer',
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorPending2Id, {
      status: 'pending',
      mentoring_statement: 'Also eager to mentor.',
      expertise: ['UX', 'Research'],
      max_mentees: 3,
    });
    accounts.mentorPending2 = { id: mentorPending2Id, email: 'mentor.pending2@forgecircle.in' };
  }

  // 6c. Third Pending Mentor (extra buffer for sequential approve/reject/audit tests)
  const mentorPending3Id = await createAuthUser('mentor.pending3@forgecircle.in', { full_name: 'Pending Mentor Three' });
  if (mentorPending3Id) {
    await ensureProfile(mentorPending3Id, {
      email: 'mentor.pending3@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Pending Mentor Three',
      company_name: 'Applicant Corp III',
      current_job_title: 'Manager',
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorPending3Id, {
      status: 'pending',
      mentoring_statement: 'Ready to guide.',
      expertise: ['Management', 'Strategy'],
      max_mentees: 2,
    });
    accounts.mentorPending3 = { id: mentorPending3Id, email: 'mentor.pending3@forgecircle.in' };
  }

  // 7. Mentor Rejected
  const mentorRejectedId = await createAuthUser('mentor.rejected@forgecircle.in', { full_name: 'Rejected Mentor Applicant' });
  if (mentorRejectedId) {
    await ensureProfile(mentorRejectedId, {
      email: 'mentor.rejected@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Rejected Mentor Applicant',
      company_name: 'Old Shipping',
      current_job_title: 'Retired Captain',
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorRejectedId, {
      status: 'rejected',
      mentoring_statement: 'I have experience to share.',
      expertise: ['Ship Operations'],
      max_mentees: 2,
      mentoring_capacity_hours_per_month: 8,
      mentoring_experience_years: 10,
      mentoring_preferences: { communication: 'Email', format: '1-on-1 Sessions', duration: '3-6 Months' },
    });
    accounts.mentorRejected = { id: mentorRejectedId, email: 'mentor.rejected@forgecircle.in' };
  }

  // 8. Mentor Approved
  const mentorApprovedId = await createAuthUser('mentor.approved@forgecircle.in', { full_name: 'Approved Mentor' });
  if (mentorApprovedId) {
    await ensureProfile(mentorApprovedId, {
      email: 'mentor.approved@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Approved Mentor',
      company_name: 'NavalTech',
      current_job_title: 'Principal Architect',
      is_mentor: true,
      mentor_status: 'approved',
      is_available_for_mentorship: true,
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorApprovedId, {
      status: 'approved',
      mentoring_statement: 'Helping the next generation of engineers.',
      expertise: ['Naval Architecture', 'Career Guidance'],
      max_mentees: 5,
    });
    accounts.mentorApproved = { id: mentorApprovedId, email: 'mentor.approved@forgecircle.in' };
  }

  // 9. Mentor Capacity
  const mentorCapacityId = await createAuthUser('mentor.capacity@forgecircle.in', { full_name: 'Capacity Mentor' });
  if (mentorCapacityId) {
    await ensureProfile(mentorCapacityId, {
      email: 'mentor.capacity@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Capacity Mentor',
      company_name: 'FullHouse Maritime',
      current_job_title: 'Director',
      is_mentor: true,
      mentor_status: 'approved',
      is_available_for_mentorship: true,
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorCapacityId, {
      status: 'approved',
      mentoring_statement: 'Very busy but committed.',
      expertise: ['Port Management'],
      max_mentees: 1,
    });
    accounts.mentorCapacity = { id: mentorCapacityId, email: 'mentor.capacity@forgecircle.in' };
  }

  // 10. Mentor Unavailable
  const mentorUnavailableId = await createAuthUser('mentor.unavailable@forgecircle.in', { full_name: 'Unavailable Mentor' });
  if (mentorUnavailableId) {
    await ensureProfile(mentorUnavailableId, {
      email: 'mentor.unavailable@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Unavailable Mentor',
      company_name: 'Sabbatical Inc',
      current_job_title: 'Consultant',
      is_mentor: true,
      mentor_status: 'approved',
      is_available_for_mentorship: false,
      primary_role: 'alumni',
    });
    await upsertMentorProfile(mentorUnavailableId, {
      status: 'approved',
      mentoring_statement: 'On sabbatical.',
      expertise: ['Research'],
      max_mentees: 3,
    });
    accounts.mentorUnavailable = { id: mentorUnavailableId, email: 'mentor.unavailable@forgecircle.in' };
  }

  // 11. Dual Role Alumni
  const dualId = await createAuthUser('alumni.dual@forgecircle.in', { full_name: 'Dual Role Alumni' });
  if (dualId) {
    await ensureProfile(dualId, {
      email: 'alumni.dual@forgecircle.in',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Dual Role Alumni',
      company_name: 'DualTech',
      current_job_title: 'Engineering Manager',
      mentee_status: 'approved',
      is_mentor: true,
      mentor_status: 'approved',
      is_available_for_mentorship: true,
      primary_role: 'alumni',
    });
    await upsertMentorProfile(dualId, {
      status: 'approved',
      mentoring_statement: 'I mentor and am mentored.',
      expertise: ['Leadership', 'Technical Skills'],
      max_mentees: 3,
    });
    accounts.dual = { id: dualId, email: 'alumni.dual@forgecircle.in' };
  }

  console.log(`\n=== ${Object.keys(accounts).length} accounts ready ===\n`);

  // Map to easier names for data creation
  const studentMentee = accounts['forgeashtech@gmail.com'];
  const alumniMentee = accounts['forgeash320@gmail.com'];
  const admin = accounts['rashwin.kumar0120@gmail.com'];
  const superAdmin = accounts['ashwinproject2024@gmail.com'];
  const employer = accounts['forgeash83@gmail.com'];

  // ─── PHASE 2: SEED MENTORSHIP REQUESTS ───
  // Create ABUNDANT redundant data so sequential tests don't exhaust shared state.
  console.log('Seeding mentorship requests...');

  // Student → Approved Mentor (pending) x3 for redundancy
  if (studentMentee && accounts.mentorApproved) {
    for (let i = 0; i < 3; i++) {
      const req = await createMentorshipRequest(
        studentMentee.id,
        accounts.mentorApproved.id,
        'pending',
        { message: `Redundant pending ${i + 1}: naval architecture`, goals: 'Transition to design role' }
      );
      if (req) console.log(`  Created: student → approved mentor (pending ${i + 1})`);
    }
  }

  // Alumni Mentee → Approved Mentor (pending) x3 for redundancy
  if (alumniMentee && accounts.mentorApproved) {
    for (let i = 0; i < 3; i++) {
      const req = await createMentorshipRequest(
        alumniMentee.id,
        accounts.mentorApproved.id,
        'pending',
        { message: `Redundant pending ${i + 1}: career advice`, goals: 'Grow into management' }
      );
      if (req) console.log(`  Created: alumni mentee → approved mentor (pending ${i + 1})`);
    }
  }

  // Student → Capacity Mentor (pending) x2
  if (studentMentee && accounts.mentorCapacity) {
    for (let i = 0; i < 2; i++) {
      const req = await createMentorshipRequest(
        studentMentee.id,
        accounts.mentorCapacity.id,
        'pending',
        { message: `Redundant pending ${i + 1}: port management`, goals: 'Learn operations' }
      );
      if (req) console.log(`  Created: student → capacity mentor (pending ${i + 1})`);
    }
  }

  // Dual → Capacity Mentor (pending) — extra request so capacity test always has data
  if (accounts.dual && accounts.mentorCapacity) {
    const req = await createMentorshipRequest(
      accounts.dual.id,
      accounts.mentorCapacity.id,
      'pending',
      { message: 'Request for capacity mentor', goals: 'Leadership guidance' }
    );
    if (req) console.log('  Created: dual → capacity mentor (pending)');
  }

  // Alumni Mentee → Unavailable Mentor (pending) x2
  if (alumniMentee && accounts.mentorUnavailable) {
    for (let i = 0; i < 2; i++) {
      const req = await createMentorshipRequest(
        alumniMentee.id,
        accounts.mentorUnavailable.id,
        'pending',
        { message: `Redundant pending ${i + 1}: research collaboration`, goals: 'Publish paper together' }
      );
      if (req) console.log(`  Created: alumni mentee → unavailable mentor (pending ${i + 1})`);
    }
  }

  // Dual Role → Approved Mentor (accepted → active relationship)
  let activeRelationship = null;
  if (accounts.dual && accounts.mentorApproved) {
    const req = await createMentorshipRequest(
      accounts.dual.id,
      accounts.mentorApproved.id,
      'accepted',
      { message: 'I want to learn from you', goals: 'Become a better leader' }
    );
    if (req) {
      console.log('  Created: dual → approved mentor (accepted)');
      activeRelationship = await createRelationship(accounts.dual.id, accounts.mentorApproved.id, 'active', {
        mentorship_request_id: req.id,
      });
      if (activeRelationship) console.log('  Created: active relationship (dual as mentee, approved mentor)');
    }
  }

  // Approved Mentor → Student Mentee (accepted → active relationship, for My Mentees)
  let mentorStudentRel = null;
  let mentorStudentReq = null;
  if (accounts.mentorApproved && studentMentee) {
    // First create a pending request (for cancel-pending test)
    const pendingReq = await createMentorshipRequest(
      studentMentee.id,
      accounts.mentorApproved.id,
      'pending',
      { message: 'Please mentor me', goals: 'Learn engineering' }
    );
    if (pendingReq) {
      console.log('  Created: student → approved mentor (pending)');
    }

    // Then create an accepted request + active relationship (for session/schedule tests)
    const req = await createMentorshipRequest(
      studentMentee.id,
      accounts.mentorApproved.id,
      'accepted',
      { message: 'Please mentor me', goals: 'Learn engineering' }
    );
    if (req) {
      console.log('  Created: student → approved mentor (accepted)');
      mentorStudentReq = req;
      mentorStudentRel = await createRelationship(studentMentee.id, accounts.mentorApproved.id, 'active', {
        mentorship_request_id: req.id,
      });
      if (mentorStudentRel) console.log('  Created: active relationship (student mentee, approved mentor)');
    }
  }

  // ─── PHASE 3: SEED SESSIONS HISTORY ───
  console.log('\nSeeding sessions history...');

  if (mentorStudentRel && accounts.mentorApproved && studentMentee && mentorStudentReq) {
    const studentCompletedSession = await createSessionHistory(
      accounts.mentorApproved.id,
      studentMentee.id,
      mentorStudentReq.id,
      {
        scheduled_start_time: new Date(Date.now() - 604800000).toISOString(),
        scheduled_end_time: new Date(Date.now() - 604800000 + 3600000).toISOString(),
        session_status: 'completed',
        mentor_feedback: 'Excellent progress on design skills.',
        mentor_rating: 5,
        mentee_feedback: 'Great mentor, very helpful.',
        mentee_rating: 5,
      }
    );
    if (studentCompletedSession) console.log('  Created: completed session with feedback (student mentee)');

    // Completed session WITHOUT feedback (for feedback button tests)
    const noFeedbackSession = await createSessionHistory(
      accounts.mentorApproved.id,
      studentMentee.id,
      mentorStudentReq.id,
      {
        scheduled_start_time: new Date(Date.now() - 1209600000).toISOString(),
        scheduled_end_time: new Date(Date.now() - 1209600000 + 3600000).toISOString(),
        session_status: 'completed',
      }
    );
    if (noFeedbackSession) console.log('  Created: completed session without feedback (for feedback tests)');
  }

  if (activeRelationship && accounts.dual && accounts.mentorApproved) {
    const scheduledSession = await createSessionHistory(
      accounts.mentorApproved.id,
      accounts.dual.id,
      activeRelationship.mentorship_request_id,
      {
        scheduled_start_time: new Date(Date.now() + 86400000).toISOString(),
        scheduled_end_time: new Date(Date.now() + 86400000 + 3600000).toISOString(),
        session_status: 'scheduled',
        meeting_url: 'https://meet.google.com/test-scheduled',
      }
    );
    if (scheduledSession) console.log('  Created: scheduled session');

    const cancelledSession = await createSessionHistory(
      accounts.mentorApproved.id,
      accounts.dual.id,
      activeRelationship.mentorship_request_id,
      {
        scheduled_start_time: new Date(Date.now() - 172800000).toISOString(),
        scheduled_end_time: new Date(Date.now() - 172800000 + 3600000).toISOString(),
        session_status: 'cancelled',
        completion_reason: 'Mentor had emergency',
      }
    );
    if (cancelledSession) console.log('  Created: cancelled session');

    const completedSession = await createSessionHistory(
      accounts.mentorApproved.id,
      accounts.dual.id,
      activeRelationship.mentorship_request_id,
      {
        scheduled_start_time: new Date(Date.now() - 604800000).toISOString(),
        scheduled_end_time: new Date(Date.now() - 604800000 + 3600000).toISOString(),
        session_status: 'completed',
        mentor_feedback: 'Great session, very engaged.',
        mentor_rating: 5,
        mentee_feedback: 'Learned a lot about leadership.',
        mentee_rating: 5,
      }
    );
    if (completedSession) console.log('  Created: completed session with feedback');
  }

  // ─── PHASE 4: ENDED RELATIONSHIP ───
  console.log('\nSeeding ended relationship...');
  if (alumniMentee && accounts.mentorApproved) {
    const req = await createMentorshipRequest(
      alumniMentee.id,
      accounts.mentorApproved.id,
      'accepted',
      { message: 'Short term mentorship', goals: 'Quick advice' }
    );
    if (req) {
      const rel = await createRelationship(alumniMentee.id, accounts.mentorApproved.id, 'terminated_by_user', {
        mentorship_request_id: req.id,
        start_date: new Date(Date.now() - 2592000000).toISOString(),
        end_date: new Date(Date.now() - 604800000).toISOString(),
        end_reason: 'Goals achieved, no longer needed',
      });
      if (rel) console.log('  Created: ended relationship');
    }
  }

  console.log('\n=== Mentorship E2E seed complete ===');
  console.log('\nTest Accounts:');
  console.log('  forgeashtech@gmail.com              (Student, approved mentee)');
  console.log('  forgeash320@gmail.com               (Alumni, approved mentee)');
  console.log('  mentor.pending@forgecircle.in       (Alumni, pending mentor applicant)');
  console.log('  mentor.pending2@forgecircle.in      (Alumni, pending mentor applicant 2)');
  console.log('  mentor.pending3@forgecircle.in      (Alumni, pending mentor applicant 3)');
  console.log('  mentor.rejected@forgecircle.in      (Alumni, rejected mentor applicant)');
  console.log('  mentor.approved@forgecircle.in      (Alumni, approved available mentor)');
  console.log('  mentor.capacity@forgecircle.in      (Alumni, approved mentor at capacity)');
  console.log('  mentor.unavailable@forgecircle.in   (Alumni, approved unavailable mentor)');
  console.log('  alumni.dual@forgecircle.in          (Alumni, dual role mentee+mentor)');
  console.log('  rashwin.kumar0120@gmail.com         (Admin)');
  console.log('  ashwinproject2024@gmail.com         (Super Admin)');
  console.log('  forgeash83@gmail.com                (Employer)');
  console.log(`\nPassword for all: ${TEST_PASSWORD}`);
  console.log('\nRun Playwright with:');
  console.log('  cd frontend && npx playwright test tests/e2e/mentorship --headed');
}

seed().catch(err => {
  console.error('Seed failed:', err);
  process.exit(1);
});
