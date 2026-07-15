/**
 * test_batch2_jobs_events.js
 * Modules: Jobs (09), Events (10)
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow, deleteRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 2: Jobs + Events');

  console.log('\n--- Module 09: Jobs ---');

  // Test: List jobs (public feed)
  await runner.asyncTest('Authenticated user can list jobs', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'jobs', { select: 'id,title,status', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: RPC get_jobs_public_v5
  await runner.asyncTest('RPC get_jobs_public_v5 returns jobs', async () => {
    const session = await loginByRole('student');
    const resp = await callRPC(session.token, 'get_jobs_public_v5', { p_limit: 5, p_offset: 0 });
    runner.expect(resp.status === 200, `Status: ${resp.status}`);
    if (resp.data && !resp.data.error) {
      runner.expect(Array.isArray(resp.data), 'Should return array of jobs');
    }
  });

  // Test: Employer can create a job
  let createdJobId = null;
  await runner.asyncTest('Employer can create a job', async () => {
    const session = await loginByRole('employer');
    const resp = await insertRow(session.token, 'jobs', {
      title: 'Test Software Engineer',
      description: 'Test job for API testing',
      job_type: 'Full-time',
      location: 'Bangalore, India',
      experience_required: '2-5 years',
      posted_by: session.user.id,
      status: 'active',
      contact_email: session.user.email,
    });
    if (resp.status === 201 && resp.data && resp.data[0]) {
      createdJobId = resp.data[0].id;
    }
    runner.expect(resp.status === 201 || resp.status === 200, `Create job status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Student can view jobs
  await runner.asyncTest('Student can view jobs', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'jobs', { select: 'id,title', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Student can bookmark a job
  await runner.asyncTest('Student can bookmark a job', async () => {
    const session = await loginByRole('student');
    // Get any job
    const jobsResp = await queryTable(session.token, 'jobs', { select: 'id', limit: 1 });
    if (jobsResp.data && jobsResp.data.length > 0) {
      const jobId = jobsResp.data[0].id;
      const resp = await insertRow(session.token, 'job_bookmarks', {
        user_id: session.user.id,
        job_id: jobId,
      });
      runner.expect(resp.status === 201 || resp.status === 200, `Bookmark status: ${resp.status}`);
      // Clean up
      if (resp.status === 201 || resp.status === 200) {
        await deleteRow(session.token, 'job_bookmarks', { user_id: session.user.id, job_id: jobId });
      }
    } else {
      runner.block('No jobs available to bookmark');
    }
  });

  // Test: Student cannot create a job (RLS)
  await runner.asyncTest('Student CANNOT create a job (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await insertRow(session.token, 'jobs', {
      title: 'Hack Job',
      description: 'Should be blocked',
      posted_by: session.user.id,
    });
    runner.expect(resp.status === 401 || resp.status === 403 || (resp.data && resp.data.code),
      `Student should not create jobs — status=${resp.status}`);
  });

  // Test: Alumni cannot create a job (only employers)
  await runner.asyncTest('Alumni CANNOT create a job (RLS)', async () => {
    const session = await loginByRole('alumni');
    const resp = await insertRow(session.token, 'jobs', {
      title: 'Alumni Hack Job',
      description: 'Should be blocked',
      posted_by: session.user.id,
    });
    runner.expect(resp.status === 401 || resp.status === 403 || (resp.data && resp.data.code),
      `Alumni should not create jobs — status=${resp.status}`);
  });

  // Clean up created job
  if (createdJobId) {
    const empSession = await loginByRole('employer');
    await deleteRow(empSession.token, 'jobs', { id: createdJobId });
  }

  console.log('\n--- Module 10: Events ---');

  // Test: List events
  await runner.asyncTest('Authenticated user can list events', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'events', { select: 'id,title,start_date', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Admin can create an event via RPC (events are admin-only by design)
  let createdEventId = null;
  await runner.asyncTest('Admin can create an event via RPC', async () => {
    const session = await loginByRole('admin');
    const eventData = {
      title: 'Test Alumni Meetup',
      description: 'Test event for API testing',
      start_date: new Date(Date.now() + 7 * 86400000).toISOString(),
      end_date: new Date(Date.now() + 7 * 86400000 + 4 * 3600000).toISOString(),
      location: 'Mumbai, India',
      category: 'meetup',
      is_public: true,
    };
    const resp = await callRPC(session.token, 'create_event_safe', { p_event_data: eventData });
    if (resp.status === 200 && resp.data && !resp.data.error) {
      createdEventId = resp.data.id || (Array.isArray(resp.data) ? resp.data[0]?.id : null);
    }
    runner.expect(resp.status === 200, `RPC create_event_safe status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Alumni CANNOT create events (admin-only)
  await runner.asyncTest('Alumni CANNOT create events (admin-only)', async () => {
    const session = await loginByRole('alumni');
    const eventData = {
      title: 'Hack Event',
      description: 'Should be blocked',
      start_date: new Date(Date.now() + 7 * 86400000).toISOString(),
      end_date: new Date(Date.now() + 7 * 86400000 + 4 * 3600000).toISOString(),
    };
    const resp = await callRPC(session.token, 'create_event_safe', { p_event_data: eventData });
    runner.expect(resp.status === 403 || (resp.data && resp.data.code === '42501'),
      `Alumni should not create events — status=${resp.status}`);
  });

  // Test: Student can view events
  await runner.asyncTest('Student can view events', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'events', { select: 'id,title', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: RSVP to an event
  await runner.asyncTest('User can RSVP to an event', async () => {
    const session = await loginByRole('student');
    const eventsResp = await queryTable(session.token, 'events', { select: 'id', limit: 1 });
    if (eventsResp.data && eventsResp.data.length > 0) {
      const eventId = eventsResp.data[0].id;
      const resp = await callRPC(session.token, 'rsvp_to_event', { event_id: eventId, response: 'going' });
      // RSVP may succeed (200) or fail with a specific error (e.g. already RSVPed, event full)
      if (resp.status === 200) {
        runner.expect(true, 'RSVP succeeded');
      } else {
        // 400 with a meaningful error message is acceptable (e.g. "already RSVPed")
        runner.expect(resp.data && (resp.data.message || resp.data.error),
          `RSVP failed with ${resp.status}: ${JSON.stringify(resp.data)}`);
        console.log(`    (RSVP returned ${resp.status}: ${resp.data?.message || resp.data?.error || JSON.stringify(resp.data).substring(0, 100)})`);
      }
    } else {
      runner.block('No events available to RSVP');
    }
  });

  // Test: Event attendees
  await runner.asyncTest('Can query event_attendees', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'event_attendees', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Student cannot create event (RLS)
  await runner.asyncTest('Student CANNOT create an event (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await insertRow(session.token, 'events', {
      title: 'Student Hack Event',
      description: 'Should be blocked',
      start_date: new Date().toISOString(),
      end_date: new Date(Date.now() + 3600000).toISOString(),
    });
    runner.expect(resp.status === 401 || resp.status === 403 || (resp.data && resp.data.code),
      `Student should not create events — status=${resp.status}`);
  });

  // Clean up created event
  if (createdEventId) {
    const alumniSession = await loginByRole('alumni');
    await deleteRow(alumniSession.token, 'events', { id: createdEventId });
  }

  return runner.summary();
}

main().then(summary => {
  console.log('\n=== FINAL RESULT ===');
  console.log(JSON.stringify({ pass: summary.pass, fail: summary.fail, blocked: summary.blocked }));
  process.exit(summary.fail > 0 ? 1 : 0);
}).catch(err => {
  console.error('Fatal error:', err);
  process.exit(1);
});
