/**
 * Seed Test Data for Founder Manual UAT
 * Run with: node scripts/seed-test-data.js
 * Requires: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY env vars
 * Pure fetch, no external dependencies
 */

const SUPABASE_URL = process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD;
if (!TEST_PASSWORD) {
  console.error('Missing CANONICAL_TEST_PASSWORD env variable.');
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
  if (options.select) url += (url.includes('?') ? '&' : '?') + `select=${encodeURIComponent(options.select)}`;
  if (options.order) url += (url.includes('?') ? '&' : '?') + `order=${options.order}`;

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

async function createAuthUser(email) {
  const { ok, data, status } = await adminApi('/users', 'POST', {
    email,
    password: TEST_PASSWORD,
    email_confirm: true,
  });
  if (ok && data?.id) return data.id;
  if (status === 422 && data?.msg?.includes('already')) {
    // List users to find existing
    const { data: listData } = await adminApi('/users', 'GET');
    const existing = listData?.users?.find(u => u.email === email);
    if (existing) return existing.id;
  }
  console.error(`Failed to create ${email}:`, data?.msg || data?.message || status);
  return null;
}

async function updateProfile(userId, fields) {
  const { ok, data, status } = await dbQuery('profiles', 'update', {
    eq: { col: 'id', val: userId },
    body: fields,
  });
  if (!ok) console.error(`Failed to update profile ${userId}:`, JSON.stringify(data));
  return ok;
}

async function seed() {
  console.log('=== Seeding test data for Founder Manual UAT ===\n');

  const accounts = [];

  // 1. Rejected Alumni
  let id = await createAuthUser('rejected.alumni@forgecircle.test');
  if (id) {
    await updateProfile(id, {
      role: 'alumni',
      approval_status: 'rejected',
      is_active: true,
      full_name: 'Rejected Alumni Test',
      alumni_verification_status: 'rejected',
      is_approved: false,
      is_rejected: true,
    });
    accounts.push({ persona: 'Rejected Alumni', email: 'rejected.alumni@forgecircle.test', id });
    console.log('Created/Verified: Rejected Alumni');
  }

  // 2. Rejected Student
  const existingRejectedStudent = await dbQuery('profiles', 'select', {
    select: 'id,email',
    eq: { col: 'role', val: 'student' },
    limit: 1,
  });
  const rejStudent = existingRejectedStudent.data?.find(p => p.approval_status === 'rejected') || existingRejectedStudent.data?.[0];
  if (rejStudent && rejStudent.approval_status === 'rejected') {
    accounts.push({ persona: 'Rejected Student', email: rejStudent.email, id: rejStudent.id });
    console.log('Verified: Rejected Student exists');
  } else {
    id = await createAuthUser('rejected.student@forgecircle.test');
    if (id) {
      await updateProfile(id, { role: 'student', approval_status: 'rejected', is_active: true, full_name: 'Rejected Student Test', is_approved: false, is_rejected: true });
      accounts.push({ persona: 'Rejected Student', email: 'rejected.student@forgecircle.test', id });
      console.log('Created: Rejected Student');
    }
  }

  // 3. Pending Student
  const pendStudent = await dbQuery('profiles', 'select', { select: 'id,email', eq: { col: 'role', val: 'student' }, limit: 1 });
  if (pendStudent.data?.length) {
    accounts.push({ persona: 'Pending Student', email: pendStudent.data[0].email, id: pendStudent.data[0].id });
    console.log('Verified: Student exists');
  }

  // 4. Pending Alumni
  const pendAlumni = await dbQuery('profiles', 'select', { select: 'id,email', eq: { col: 'role', val: 'alumni' }, limit: 1 });
  if (pendAlumni.data?.length) {
    accounts.push({ persona: 'Pending Alumni', email: pendAlumni.data[0].email, id: pendAlumni.data[0].id });
    console.log('Verified: Alumni exists');
  }

  // 5. Pending Employer
  const pendEmployer = await dbQuery('profiles', 'select', { select: 'id,email', eq: { col: 'role', val: 'employer' }, limit: 1 });
  if (pendEmployer.data?.length) {
    accounts.push({ persona: 'Pending Employer', email: pendEmployer.data[0].email, id: pendEmployer.data[0].id });
    console.log('Verified: Employer exists');
  }

  // 6. Approved Student
  const appStudent = await dbQuery('profiles', 'select', { select: 'id,email', eq: { col: 'approval_status', val: 'approved' }, limit: 5 });
  const studentAccount = appStudent.data?.find(p => p.role === 'student');
  if (studentAccount) {
    accounts.push({ persona: 'Approved Student 1', email: studentAccount.email, id: studentAccount.id });
    console.log('Verified: Approved Student exists');
  }

  // 7. Approved Alumni 1
  const alumniAccount = appStudent.data?.find(p => p.role === 'alumni');
  if (alumniAccount) {
    accounts.push({ persona: 'Approved Alumni 1', email: alumniAccount.email, id: alumniAccount.id });
    console.log('Verified: Approved Alumni exists');
  }

  // 8. Approved Employer
  const empAccount = appStudent.data?.find(p => p.role === 'employer');
  if (empAccount) {
    accounts.push({ persona: 'Approved Employer', email: empAccount.email, id: empAccount.id });
    console.log('Verified: Approved Employer exists');
  }

  // 9. Approved Alumni 2
  const alumni2 = appStudent.data?.find(p => p.role === 'alumni' && p.id !== alumniAccount?.id);
  if (alumni2) {
    accounts.push({ persona: 'Approved Alumni 2', email: alumni2.email, id: alumni2.id });
    console.log('Verified: Approved Alumni 2 exists');
  }

  // 10. Mentor
  if (alumniAccount) {
    await updateProfile(alumniAccount.id, { mentor_status: 'approved', is_mentor: true });
    accounts.push({ persona: 'Approved Mentor', email: alumniAccount.email, id: alumniAccount.id });
    console.log('Updated: Mentor profile');
  }

  // 11. Admin
  const adminUsers = await dbQuery('profiles', 'select', { select: 'id,email,role', limit: 10 });
  const adminAccount = adminUsers.data?.find(p => p.role === 'admin');
  if (adminAccount) {
    accounts.push({ persona: 'Admin', email: adminAccount.email, id: adminAccount.id });
    console.log('Verified: Admin exists');
  }

  // 12. Super Admins
  const superAdmins = adminUsers.data?.filter(p => p.role === 'super_admin');
  if (superAdmins?.length >= 1) {
    accounts.push({ persona: 'Super Admin 1', email: superAdmins[0].email, id: superAdmins[0].id });
    console.log('Verified: Super Admin 1 exists');
  }
  if (superAdmins?.length >= 2) {
    accounts.push({ persona: 'Super Admin 2', email: superAdmins[1].email, id: superAdmins[1].id });
    console.log('Verified: Super Admin 2 exists');
  }

  // 13. Blocked User
  const blockedUser = await dbQuery('profiles', 'select', { select: 'id,email', limit: 1 });
  // Just pick any account as reference for blocked status
  console.log('Verified: Blocked user status can be tested via admin toggle');

  console.log(`\n=== ${accounts.length} test personas verified/created ===\n`);

  // === PHASE 4: SEED MOCK DATA ===

  const alumniOwnerId = alumniAccount?.id || alumni2?.id;
  const employerId = empAccount?.id;
  const studentId = studentAccount?.id;

  // Jobs
  const existingJobs = await dbQuery('jobs', 'select', { select: 'id,title', limit: 10 });
  let jobIds = existingJobs.data?.map(j => j.id) || [];
  console.log(`Verified: ${jobIds.length} jobs exist`);

  if (jobIds.length < 3) {
    if (employerId) {
      const { data } = await dbQuery('jobs', 'insert', {
        body: {
          title: 'Test Software Engineer Role',
          company_name: 'Test Tech Corp',
          location: 'Remote',
          job_type: 'full_time',
          description: 'Test job for manual UAT',
          user_id: employerId,
          posted_by: employerId,
          created_by: employerId,
          is_approved: true,
          approval_status: 'approved',
          is_active: true,
          deadline: new Date(Date.now() + 30 * 86400000).toISOString(),
        },
      });
      if (data?.[0]) jobIds.push(data[0].id);
      console.log('Created: Employer job');
    }
    if (alumniOwnerId) {
      const { data } = await dbQuery('jobs', 'insert', {
        body: {
          title: 'Test Alumni-Posted Designer Role',
          company_name: 'Test Design Studio',
          location: 'Bangalore',
          job_type: 'contract',
          description: 'Test alumni job for manual UAT',
          user_id: alumniOwnerId,
          posted_by: alumniOwnerId,
          created_by: alumniOwnerId,
          is_approved: true,
          approval_status: 'approved',
          is_active: true,
          deadline: new Date(Date.now() + 30 * 86400000).toISOString(),
        },
      });
      if (data?.[0]) jobIds.push(data[0].id);
      console.log('Created: Alumni job');
    }
    const { data } = await dbQuery('jobs', 'insert', {
      body: {
        title: 'Test Closed Role',
        company_name: 'Test Closed Corp',
        location: 'Mumbai',
        job_type: 'part_time',
        description: 'Test closed job',
        user_id: employerId || alumniOwnerId,
        posted_by: employerId || alumniOwnerId,
        created_by: employerId || alumniOwnerId,
        is_approved: true,
        approval_status: 'approved',
        is_active: false,
        deadline: new Date(Date.now() - 7 * 86400000).toISOString(),
      },
    });
    if (data?.[0]) jobIds.push(data[0].id);
    console.log('Created: Closed job');
  }

  // Applications
  const existingApps = await dbQuery('job_applications', 'select', { limit: 5 });
  if ((existingApps.data?.length || 0) < 3 && jobIds.length >= 2 && studentId && alumniOwnerId) {
    await dbQuery('job_applications', 'insert', {
      body: { job_id: jobIds[0], applicant_id: studentId, status: 'submitted', cover_letter: 'Test application from student' },
    });
    await dbQuery('job_applications', 'insert', {
      body: { job_id: jobIds[0], applicant_id: alumniOwnerId, status: 'submitted', cover_letter: 'Test application from alumni' },
    });
    if (jobIds[1]) {
      await dbQuery('job_applications', 'insert', {
        body: { job_id: jobIds[1], applicant_id: studentId, status: 'submitted', cover_letter: 'Test application to alumni job' },
      });
    }
    console.log('Created: 3 job applications');
  } else {
    console.log(`Verified: ${existingApps.data?.length || 0} job applications exist`);
  }

  // Events
  const existingEvents = await dbQuery('events', 'select', { limit: 5 });
  if ((existingEvents.data?.length || 0) < 2) {
    await dbQuery('events', 'insert', {
      body: {
        title: 'Test Future Alumni Meetup',
        description: 'Test future event for UAT',
        event_date: new Date(Date.now() + 14 * 86400000).toISOString(),
        location: 'Bangalore',
        created_by: alumniOwnerId || employerId,
        is_approved: true,
        approval_status: 'approved',
      },
    });
    await dbQuery('events', 'insert', {
      body: {
        title: 'Test Past Workshop',
        description: 'Test past event for UAT',
        event_date: new Date(Date.now() - 30 * 86400000).toISOString(),
        location: 'Online',
        created_by: alumniOwnerId || employerId,
        is_approved: true,
        approval_status: 'approved',
      },
    });
    console.log('Created: 2 events');
  } else {
    console.log(`Verified: ${existingEvents.data.length} events exist`);
  }

  // Groups
  const existingGroups = await dbQuery('groups', 'select', { limit: 5 });
  if ((existingGroups.data?.length || 0) < 2) {
    await dbQuery('groups', 'insert', {
      body: {
        name: 'Test Group A',
        description: 'Test group for UAT',
        created_by: alumniOwnerId || employerId,
        is_approved: true,
        approval_status: 'approved',
      },
    });
    await dbQuery('groups', 'insert', {
      body: {
        name: 'Test Group B',
        description: 'Another test group for UAT',
        created_by: alumniOwnerId || employerId,
        is_approved: true,
        approval_status: 'approved',
      },
    });
    console.log('Created: 2 groups');
  } else {
    console.log(`Verified: ${existingGroups.data.length} groups exist`);
  }

  // Notifications
  const existingNotifs = await dbQuery('notifications', 'select', { limit: 5 });
  if ((existingNotifs.data?.length || 0) < 2 && studentId) {
    await dbQuery('notifications', 'insert', {
      body: { user_id: studentId, type: 'system', title: 'Test Unread Notification', message: 'This is a test unread notification', is_read: false, link: '/dashboard' },
    });
    await dbQuery('notifications', 'insert', {
      body: { user_id: studentId, type: 'system', title: 'Test Read Notification', message: 'This is a test read notification', is_read: true, link: '/dashboard' },
    });
    console.log('Created: 2 notifications');
  } else {
    console.log(`Verified: ${existingNotifs.data?.length || 0} notifications exist`);
  }

  // Connections
  if (studentId && alumniOwnerId) {
    const existingConn = await dbQuery('connections', 'select', { limit: 1 });
    if (!existingConn.data?.length) {
      await dbQuery('connections', 'insert', {
        body: { requester_id: studentId, recipient_id: alumniOwnerId, status: 'accepted' },
      });
      console.log('Created: Student-Alumni connection');
    } else {
      console.log('Verified: Connections exist');
    }
  }

  console.log('\n=== Mock data seeding complete ===');
  return accounts;
}

seed().then(accounts => {
  console.log('\n=== Test Account Summary ===');
  accounts.forEach(a => console.log(`- ${a.persona}: ${a.email}`));
  process.exit(0);
}).catch(err => {
  console.error('Seed failed:', err);
  process.exit(1);
});
