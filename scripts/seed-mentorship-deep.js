/**
 * Deep Mentorship Seed — adds child-workflow data (plans, appointments,
 * availability, programs, mentee profiles) on top of the base E2E seed.
 *
 * Run with: node scripts/seed-mentorship-deep.js
 * Requires: SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY env vars.
 */

const { createClient } = require('@supabase/supabase-js');

if (typeof global.WebSocket === 'undefined') {
  try { global.WebSocket = require('ws'); } catch (_) {}
}

const SUPABASE_URL = process.env.SUPABASE_URL;
const SERVICE_ROLE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const adminClient = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

const TENANT_ID = process.env.V2_TENANT_A_ID || '00000000-0000-0000-0000-000000000001';

const ACCOUNT_EMAILS = {
  student: 'forgeashtech@gmail.com',
  alumniMentee: 'forgeash320@gmail.com',
  approvedMentor: 'mentor.approved@forgecircle.in',
  capacityMentor: 'mentor.capacity@forgecircle.in',
  unavailableMentor: 'mentor.unavailable@forgecircle.in',
  dual: 'alumni.dual@forgecircle.in',
  admin: 'rashwin.kumar0120@gmail.com',
};

async function fetchUserIdByEmail(email) {
  const { data, error } = await adminClient.auth.admin.listUsers({ page: 1, perPage: 1000 });
  if (error) {
    console.error(`Failed to list users for ${email}:`, error.message);
    return null;
  }
  const user = data.users.find((u) => u.email === email);
  return user?.id || null;
}

async function fetchProfileIdByEmail(email) {
  const { data, error } = await adminClient
    .from('profiles')
    .select('id')
    .eq('email', email)
    .maybeSingle();
  if (error) {
    console.error(`Failed to fetch profile for ${email}:`, error.message);
    return null;
  }
  return data?.id || null;
}



async function dbInsert(table, rows) {
  const { data, error } = await adminClient.from(table).insert(rows).select();
  if (error) {
    console.error(`Insert into ${table} failed:`, error.message);
    return null;
  }
  return data;
}

async function dbUpsert(table, rows, onConflict) {
  const { data, error } = await adminClient.from(table).upsert(rows, { onConflict }).select();
  if (error) {
    console.error(`Upsert into ${table} failed:`, error.message);
    return null;
  }
  return data;
}

async function dbDeleteIn(table, col, values) {
  const { error } = await adminClient.from(table).delete().in(col, values);
  if (error) {
    console.error(`Delete from ${table} failed:`, error.message);
  }
}

async function dbDeleteEq(table, col, val) {
  const { error } = await adminClient.from(table).delete().eq(col, val);
  if (error) {
    console.error(`Delete from ${table} failed:`, error.message);
  }
}

async function seed() {
  console.log('=== Deep Mentorship Child-Workflow Seed ===\n');

  const ids = {};
  const profileIds = {};
  for (const [key, email] of Object.entries(ACCOUNT_EMAILS)) {
    ids[key] = await fetchUserIdByEmail(email);
    profileIds[key] = await fetchProfileIdByEmail(email);
    if (!ids[key]) console.warn(`  Missing account: ${email}`);
    else console.log(`  Found ${key}: ${ids[key]} (profile: ${profileIds[key] || 'none'})`);
  }

  const mentorIds = [ids.approvedMentor, ids.capacityMentor, ids.unavailableMentor, ids.dual].filter(Boolean);
  const mentorProfileIds = [profileIds.approvedMentor, profileIds.capacityMentor, profileIds.unavailableMentor, profileIds.dual].filter(Boolean);
  const menteeIds = [ids.student, ids.alumniMentee, ids.dual].filter(Boolean);
  const allIds = [...new Set([...Object.values(ids).filter(Boolean)])];

  // ─── Idempotent cleanup ───
  console.log('  Cleaning up existing deep seed data...');
  const { data: existingMentees } = await adminClient
    .from('mentee_profiles')
    .select('id, user_id')
    .in('user_id', menteeIds);
  const menteeProfileIdList = (existingMentees || []).map((m) => m.id);
  await dbDeleteIn('mentorship_appointments', 'mentee_id', menteeProfileIdList);
  await dbDeleteIn('mentor_availability', 'mentor_id', mentorProfileIds);
  await dbDeleteIn('mentorship_plans', 'mentor_id', mentorIds);
  await dbDeleteIn('mentorship_plans', 'mentee_id', menteeIds);
  await dbDeleteIn('mentee_profiles', 'user_id', menteeIds);
  {
    // Remove existing test programs for this tenant
    const { data: programs } = await adminClient
      .from('mentorship_programs')
      .select('id')
      .eq('tenant_id', TENANT_ID)
      .in('title', ['Leadership Accelerator 2026', 'Student-to-Alumni Bridge']);
    if (programs?.length) {
      await dbDeleteIn('mentorship_programs', 'id', programs.map((p) => p.id));
    }
  }

  // ─── Mentee Profiles ───
  const menteeProfileIds = {};
  if (ids.student) {
    const studentMentee = await dbUpsert('mentee_profiles', [{
      tenant_id: TENANT_ID,
      user_id: ids.student,
      career_direction: 'Marine Engineering',
      career_goals: 'Land a design role at a leading maritime firm.',
      areas_seeking_mentorship: ['Naval Architecture', 'CAD Design'],
      specific_skills_to_develop: ['Structural Analysis', 'Project Management'],
      areas_to_excel_in: ['Leadership', 'Communication'],
      preferred_mentor_characteristics: ['Patient, industry-experienced, hands-on'],
      time_commitment_available: '5',
      preferred_communication_method: ['Video calls and email'],
      statement_of_expectations: 'Guidance on portfolio and interview prep.',
      help_needed: 'Career direction and skill roadmap.',
      mentor_visibility_consent: true,
    }], 'tenant_id,user_id');
    menteeProfileIds.student = studentMentee?.[0]?.id || null;
    console.log('  Upserted student mentee profile');
  }

  if (ids.alumniMentee) {
    await dbUpsert('mentee_profiles', [{
      tenant_id: TENANT_ID,
      user_id: ids.alumniMentee,
      career_direction: 'Engineering Management',
      career_goals: 'Transition from IC to Engineering Manager within 2 years.',
      areas_seeking_mentorship: ['Leadership', 'Team Building'],
      specific_skills_to_develop: ['Conflict Resolution', 'Hiring'],
      areas_to_excel_in: ['Mentoring Others', 'Strategic Planning'],
      preferred_mentor_characteristics: ['Experienced engineering leader'],
      time_commitment_available: '3',
      preferred_communication_method: ['Bi-weekly video calls'],
      statement_of_expectations: 'Leadership coaching and growth plan.',
      help_needed: 'Navigating first management role.',
      mentor_visibility_consent: true,
    }], 'tenant_id,user_id');
    console.log('  Upserted alumni mentee profile');
  }

  // ─── Mentorship Plans ───
  const relationships = await adminClient
    .from('mentorship_relationships')
    .select('id, mentor_id, mentee_id')
    .eq('status', 'active')
    .eq('tenant_id', TENANT_ID);

  if (relationships.data?.length) {
    const planRows = relationships.data
      .filter((r) => [ids.approvedMentor, ids.dual].includes(r.mentor_id))
      .slice(0, 2)
      .map((r, i) => ({
        mentor_id: r.mentor_id,
        mentee_id: r.mentee_id,
        plan: {
          title: `Mentorship Plan ${i + 1}`,
          milestones: [
            { title: 'Initial goal setting', completed: true, due_date: new Date(Date.now() - 7 * 86400000).toISOString() },
            { title: 'Skill assessment', completed: false, due_date: new Date(Date.now() + 7 * 86400000).toISOString() },
            { title: 'Mock interview / project review', completed: false, due_date: new Date(Date.now() + 21 * 86400000).toISOString() },
          ],
        },
        status: 'active',
      }));

    if (planRows.length) {
      await dbInsert('mentorship_plans', planRows);
      console.log(`  Inserted ${planRows.length} mentorship plans`);
    }
  }

  // ─── Mentor Availability ───
  const availabilityRows = [];
  const now = new Date();
  for (const mentorProfileId of mentorProfileIds) {
    for (let i = 1; i <= 3; i++) {
      const start = new Date(now.getTime() + i * 86400000 + 10 * 3600000);
      const end = new Date(start.getTime() + 60 * 60 * 1000);
      const pad = (n) => String(n).padStart(2, '0');
      const toTime = (d) => `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}:00`;
      availabilityRows.push({
        mentor_id: mentorProfileId,
        date: start.toISOString().slice(0, 10),
        start_time: toTime(start),
        end_time: toTime(end),
        status: 'open',
        notes: `Open slot ${i}`,
      });
    }
  }
  if (availabilityRows.length) {
    await dbInsert('mentor_availability', availabilityRows);
    console.log(`  Inserted ${availabilityRows.length} mentor availability slots`);
  }

  // ─── Book an Appointment ───
  if (menteeProfileIds.student && profileIds.approvedMentor) {
    const slots = await adminClient
      .from('mentor_availability')
      .select('id')
      .eq('mentor_id', profileIds.approvedMentor)
      .eq('status', 'open')
      .limit(1);

    if (slots.data?.[0]) {
      const slotId = slots.data[0].id;
      await dbInsert('mentorship_appointments', [{
        availability_id: slotId,
        mentee_id: menteeProfileIds.student,
        topic: 'Portfolio review',
        notes: 'Please review my naval architecture portfolio.',
        status: 'scheduled',
        meeting_url: 'https://meet.google.com/test-appointment',
      }]);
      await adminClient.from('mentor_availability').update({ status: 'booked' }).eq('id', slotId);
      console.log('  Booked mentorship appointment');
    }
  }

  // ─── Mentorship Programs ───
  if (ids.admin) {
    await dbInsert('mentorship_programs', [
      {
        title: 'Leadership Accelerator 2026',
        description: 'A 12-week structured mentorship program for aspiring engineering leaders.',
        start_date: new Date(Date.now() - 7 * 86400000).toISOString(),
        end_date: new Date(Date.now() + 77 * 86400000).toISOString(),
        is_active: true,
        tenant_id: TENANT_ID,
      },
      {
        title: 'Student-to-Alumni Bridge',
        description: 'Helping final-year students transition into alumni careers.',
        start_date: new Date(Date.now() - 30 * 86400000).toISOString(),
        end_date: new Date(Date.now() + 60 * 86400000).toISOString(),
        is_active: true,
        tenant_id: TENANT_ID,
      },
    ]);
    console.log('  Inserted mentorship programs');
  }

  console.log('\n=== Deep mentorship seed complete ===');
}

seed().catch((err) => {
  console.error('Deep seed failed:', err);
  process.exit(1);
});
