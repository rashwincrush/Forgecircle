/**
 * Seed Mentorship E2E Test Data
 * Run with: node scripts/seed-mentorship-e2e.js
 * Requires: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY env vars
 *
 * Creates deterministic test accounts and mentorship data for 360° Playwright testing.
 * Safe for local/dev DB only. NEVER run against production.
 */

const SUPABASE_URL = process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const TEST_PASSWORD = process.env.MENTORSHIP_TEST_PASSWORD || 'TestPass123!';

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
      Prefer: action === 'insert' ? 'return=representation' : action === 'update' ? 'return=representation' : '',
    },
    body: action !== 'select' && action !== 'delete' && options.body ? JSON.stringify(options.body) : undefined,
  });
  const data = await res.json().catch(() => null);
  return { ok: res.ok, status: res.status, data };
}

async function createAuthUser(email, metadata = {}) {
  const { ok, data, status } = await adminApi('/users', 'POST', {
    email,
    password: TEST_PASSWORD,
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
  // First check if profile exists
  const existing = await dbQuery('profiles', 'select', { eq: { col: 'id', val: userId }, limit: 1 });
  if (existing.data?.length) {
    // Update existing
    const { ok, data } = await dbQuery('profiles', 'update', {
      eq: { col: 'id', val: userId },
      body: fields,
    });
    if (!ok) console.error(`Failed to update profile ${userId}:`, JSON.stringify(data));
    return ok;
  }
  // Insert new
  const { ok, data } = await dbQuery('profiles', 'insert', {
    body: { id: userId, ...fields },
  });
  if (!ok) console.error(`Failed to insert profile ${userId}:`, JSON.stringify(data));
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
      session_status: overrides.session_status || overrides.status || 'scheduled',
      ...overrides,
    },
  });
  if (!ok) console.error('Failed to create session history:', JSON.stringify(data));
  return data?.[0] || null;
}

async function cleanupExistingTestData() {
  console.log('Cleaning up existing mentorship E2E test data...');
  const testEmails = [
    'student.mentee@test.local',
    'alumni.mentee@test.local',
    'alumni.mentor.pending@test.local',
    'alumni.mentor.rejected@test.local',
    'alumni.mentor.approved@test.local',
    'alumni.mentor.capacity@test.local',
    'alumni.mentor.unavailable@test.local',
    'alumni.dual@test.local',
    'admin@test.local',
    'superadmin@test.local',
    'employer@test.local',
  ];

  for (const email of testEmails) {
    const { data: userData } = await adminApi('/users', 'GET');
    const user = userData?.users?.find(u => u.email === email);
    if (user?.id) {
      await dbQuery('mentorship_relationships', 'delete', { eq: { col: 'mentor_id', val: user.id } });
      await dbQuery('mentorship_relationships', 'delete', { eq: { col: 'mentee_id', val: user.id } });
      await dbQuery('mentorship_requests', 'delete', { eq: { col: 'mentee_id', val: user.id } });
      await dbQuery('mentorship_requests', 'delete', { eq: { col: 'mentor_id', val: user.id } });
      await dbQuery('sessions_history', 'delete', { eq: { col: 'mentor_id', val: user.id } });
      await dbQuery('sessions_history', 'delete', { eq: { col: 'mentee_id', val: user.id } });
      await dbQuery('mentors', 'delete', { eq: { col: 'user_id', val: user.id } });
      await dbQuery('profiles', 'delete', { eq: { col: 'id', val: user.id } });
      await adminApi(`/users/${user.id}`, 'DELETE');
      console.log(`  Cleaned up: ${email}`);
    }
  }
}

async function seed() {
  console.log('=== Seeding Mentorship E2E Test Data ===\n');

  await cleanupExistingTestData();

  const accounts = {};

  // ─── 1. Student Mentee ───
  const studentId = await createAuthUser('student.mentee@test.local', { full_name: 'Student Mentee' });
  if (studentId) {
    await ensureProfile(studentId, {
      email: 'student.mentee@test.local',
      role: 'student',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Student Mentee',
      mentee_status: 'approved',
      primary_role: 'student',
    });
    accounts.studentMentee = { id: studentId, email: 'student.mentee@test.local' };
    console.log('Created: student.mentee@test.local');
  }

  // ─── 2. Alumni Mentee ───
  const alumniMenteeId = await createAuthUser('alumni.mentee@test.local', { full_name: 'Alumni Mentee' });
  if (alumniMenteeId) {
    await ensureProfile(alumniMenteeId, {
      email: 'alumni.mentee@test.local',
      role: 'alumni',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Alumni Mentee',
      company_name: 'Test Corp',
      current_job_title: 'Engineer',
      mentee_status: 'approved',
      primary_role: 'alumni',
    });
    accounts.alumniMentee = { id: alumniMenteeId, email: 'alumni.mentee@test.local' };
    console.log('Created: alumni.mentee@test.local');
  }

  // ─── 3. Alumni Mentor Applicant (Pending) ───
  const mentorPendingId = await createAuthUser('alumni.mentor.pending@test.local', { full_name: 'Pending Mentor Applicant' });
  if (mentorPendingId) {
    await ensureProfile(mentorPendingId, {
      email: 'alumni.mentor.pending@test.local',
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
    accounts.mentorPending = { id: mentorPendingId, email: 'alumni.mentor.pending@test.local' };
    console.log('Created: alumni.mentor.pending@test.local');
  }

  // ─── 4. Alumni Mentor Applicant (Rejected) ───
  const mentorRejectedId = await createAuthUser('alumni.mentor.rejected@test.local', { full_name: 'Rejected Mentor Applicant' });
  if (mentorRejectedId) {
    await ensureProfile(mentorRejectedId, {
      email: 'alumni.mentor.rejected@test.local',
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
    });
    accounts.mentorRejected = { id: mentorRejectedId, email: 'alumni.mentor.rejected@test.local' };
    console.log('Created: alumni.mentor.rejected@test.local');
  }

  // ─── 5. Approved Mentor (Available) ───
  const mentorApprovedId = await createAuthUser('alumni.mentor.approved@test.local', { full_name: 'Approved Mentor' });
  if (mentorApprovedId) {
    await ensureProfile(mentorApprovedId, {
      email: 'alumni.mentor.approved@test.local',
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
    accounts.mentorApproved = { id: mentorApprovedId, email: 'alumni.mentor.approved@test.local' };
    console.log('Created: alumni.mentor.approved@test.local');
  }

  // ─── 6. Approved Mentor (At Capacity) ───
  const mentorCapacityId = await createAuthUser('alumni.mentor.capacity@test.local', { full_name: 'Capacity Mentor' });
  if (mentorCapacityId) {
    await ensureProfile(mentorCapacityId, {
      email: 'alumni.mentor.capacity@test.local',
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
    accounts.mentorCapacity = { id: mentorCapacityId, email: 'alumni.mentor.capacity@test.local' };
    console.log('Created: alumni.mentor.capacity@test.local');
  }

  // ─── 7. Approved Mentor (Unavailable) ───
  const mentorUnavailableId = await createAuthUser('alumni.mentor.unavailable@test.local', { full_name: 'Unavailable Mentor' });
  if (mentorUnavailableId) {
    await ensureProfile(mentorUnavailableId, {
      email: 'alumni.mentor.unavailable@test.local',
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
    accounts.mentorUnavailable = { id: mentorUnavailableId, email: 'alumni.mentor.unavailable@test.local' };
    console.log('Created: alumni.mentor.unavailable@test.local');
  }

  // ─── 8. Dual Role Alumni ───
  const dualId = await createAuthUser('alumni.dual@test.local', { full_name: 'Dual Role Alumni' });
  if (dualId) {
    await ensureProfile(dualId, {
      email: 'alumni.dual@test.local',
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
    accounts.dual = { id: dualId, email: 'alumni.dual@test.local' };
    console.log('Created: alumni.dual@test.local');
  }

  // ─── 9. Admin ───
  const adminId = await createAuthUser('admin@test.local', { full_name: 'Test Admin' });
  if (adminId) {
    await ensureProfile(adminId, {
      email: 'admin@test.local',
      role: 'admin',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Test Admin',
      primary_role: 'admin',
    });
    accounts.admin = { id: adminId, email: 'admin@test.local' };
    console.log('Created: admin@test.local');
  }

  // ─── 10. Super Admin ───
  const superAdminId = await createAuthUser('superadmin@test.local', { full_name: 'Test Super Admin' });
  if (superAdminId) {
    await ensureProfile(superAdminId, {
      email: 'superadmin@test.local',
      role: 'super_admin',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Test Super Admin',
      primary_role: 'super_admin',
    });
    accounts.superAdmin = { id: superAdminId, email: 'superadmin@test.local' };
    console.log('Created: superadmin@test.local');
  }

  // ─── 11. Employer ───
  const employerId = await createAuthUser('employer@test.local', { full_name: 'Test Employer' });
  if (employerId) {
    await ensureProfile(employerId, {
      email: 'employer@test.local',
      role: 'employer',
      approval_status: 'approved',
      is_approved: true,
      is_active: true,
      full_name: 'Test Employer',
      company_name: 'HireCo',
      primary_role: 'employer',
    });
    accounts.employer = { id: employerId, email: 'employer@test.local' };
    console.log('Created: employer@test.local');
  }

  console.log(`\n=== ${Object.keys(accounts).length} accounts created ===\n`);

  // ─── PHASE 2: SEED MENTORSHIP REQUESTS ───
  console.log('Seeding mentorship requests...');

  // Student → Approved Mentor (pending)
  if (accounts.studentMentee && accounts.mentorApproved) {
    const req = await createMentorshipRequest(
      accounts.studentMentee.id,
      accounts.mentorApproved.id,
      'pending',
      { message: 'I want to learn naval architecture', goals: 'Transition to design role' }
    );
    if (req) console.log('  Created: student → approved mentor (pending)');
  }

  // Alumni Mentee → Approved Mentor (pending)
  if (accounts.alumniMentee && accounts.mentorApproved) {
    const req = await createMentorshipRequest(
      accounts.alumniMentee.id,
      accounts.mentorApproved.id,
      'pending',
      { message: 'Looking for career advice', goals: 'Grow into management' }
    );
    if (req) console.log('  Created: alumni mentee → approved mentor (pending)');
  }

  // Student → Capacity Mentor (pending)
  if (accounts.studentMentee && accounts.mentorCapacity) {
    const req = await createMentorshipRequest(
      accounts.studentMentee.id,
      accounts.mentorCapacity.id,
      'pending',
      { message: 'Interested in port management', goals: 'Learn operations' }
    );
    if (req) console.log('  Created: student → capacity mentor (pending)');
  }

  // Alumni Mentee → Unavailable Mentor (pending)
  if (accounts.alumniMentee && accounts.mentorUnavailable) {
    const req = await createMentorshipRequest(
      accounts.alumniMentee.id,
      accounts.mentorUnavailable.id,
      'pending',
      { message: 'Research collaboration request', goals: 'Publish paper together' }
    );
    if (req) console.log('  Created: alumni mentee → unavailable mentor (pending)');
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
  if (accounts.mentorApproved && accounts.studentMentee) {
    // First create a pending request (for cancel-pending test)
    const pendingReq = await createMentorshipRequest(
      accounts.studentMentee.id,
      accounts.mentorApproved.id,
      'pending',
      { message: 'Please mentor me', goals: 'Learn engineering' }
    );
    if (pendingReq) {
      console.log('  Created: student → approved mentor (pending)');
    }

    // Then create an accepted request + active relationship (for session/schedule tests)
    const req = await createMentorshipRequest(
      accounts.studentMentee.id,
      accounts.mentorApproved.id,
      'accepted',
      { message: 'Please mentor me', goals: 'Learn engineering' }
    );
    if (req) {
      console.log('  Created: student → approved mentor (accepted)');
      mentorStudentReq = req;
      mentorStudentRel = await createRelationship(accounts.studentMentee.id, accounts.mentorApproved.id, 'active', {
        mentorship_request_id: req.id,
      });
      if (mentorStudentRel) console.log('  Created: active relationship (student mentee, approved mentor)');
    }
  }

  // ─── PHASE 3: SEED SESSIONS HISTORY ───
  console.log('\nSeeding sessions history...');

  // Sessions for studentMentee → mentorApproved relationship
  if (mentorStudentRel && accounts.mentorApproved && accounts.studentMentee && mentorStudentReq) {
    // Scheduled session (for schedule/cancel tests)
    const studentScheduledSession = await createSessionHistory(
      accounts.mentorApproved.id,
      accounts.studentMentee.id,
      mentorStudentReq.id,
      {
        scheduled_start_time: new Date(Date.now() + 86400000).toISOString(),
        scheduled_end_time: new Date(Date.now() + 86400000 + 3600000).toISOString(),
        session_status: 'scheduled',
        meeting_url: 'https://meet.google.com/test-student-scheduled',
      }
    );
    if (studentScheduledSession) console.log('  Created: scheduled session (student mentee)');

    // Completed session with feedback (for feedback/history tests)
    const studentCompletedSession = await createSessionHistory(
      accounts.mentorApproved.id,
      accounts.studentMentee.id,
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
  }

  if (activeRelationship && accounts.dual && accounts.mentorApproved) {
    // Scheduled session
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

    // Cancelled session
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

    // Completed session with feedback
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
  if (accounts.alumniMentee && accounts.mentorApproved) {
    const req = await createMentorshipRequest(
      accounts.alumniMentee.id,
      accounts.mentorApproved.id,
      'accepted',
      { message: 'Short term mentorship', goals: 'Quick advice' }
    );
    if (req) {
      const rel = await createRelationship(accounts.alumniMentee.id, accounts.mentorApproved.id, 'terminated_by_user', {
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
  console.log('  student.mentee@test.local        (Student, approved mentee)');
  console.log('  alumni.mentee@test.local          (Alumni, approved mentee)');
  console.log('  alumni.mentor.pending@test.local  (Alumni, pending mentor applicant)');
  console.log('  alumni.mentor.rejected@test.local (Alumni, rejected mentor applicant)');
  console.log('  alumni.mentor.approved@test.local (Alumni, approved available mentor)');
  console.log('  alumni.mentor.capacity@test.local(Alumni, approved mentor at capacity)');
  console.log('  alumni.mentor.unavailable@test.local (Alumni, approved unavailable mentor)');
  console.log('  alumni.dual@test.local            (Alumni, dual role mentee+mentor)');
  console.log('  admin@test.local                 (Admin)');
  console.log('  superadmin@test.local              (Super Admin)');
  console.log('  employer@test.local                (Employer)');
  console.log(`\nPassword for all: ${TEST_PASSWORD}`);
  console.log('\nRun Playwright with:');
  console.log('  cd frontend && npx playwright test tests/e2e/mentorship --headed');
}

seed().catch(err => {
  console.error('Seed failed:', err);
  process.exit(1);
});
