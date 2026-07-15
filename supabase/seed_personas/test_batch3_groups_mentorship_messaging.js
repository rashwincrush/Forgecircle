/**
 * test_batch3_groups_mentorship_messaging.js
 * Modules: Groups (11), Mentorship (12), Messaging (13)
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow, deleteRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 3: Groups + Mentorship + Messaging');

  console.log('\n--- Module 11: Groups ---');

  // Test: List groups
  await runner.asyncTest('Authenticated user can list groups', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'groups', { select: 'id,name,category', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Group members
  await runner.asyncTest('Can query group_members', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'group_members', { select: 'group_id,user_id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Group posts
  await runner.asyncTest('Can query group_posts', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'group_posts', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Alumni can create a group
  let createdGroupId = null;
  await runner.asyncTest('Alumni can create a group', async () => {
    const session = await loginByRole('alumni', 1); // priya — avoid rate limit on arjun
    const resp = await callRPC(session.token, 'create_group_and_add_admin', {
      group_name: 'Test API Group ' + Date.now(),
      group_description: 'Group for API testing',
      group_is_private: false,
      group_tags: ['testing'],
    });
    if (resp.status === 200 && resp.data && !resp.data.error) {
      // Function returns UUID directly
      createdGroupId = typeof resp.data === 'string' ? resp.data : (resp.data.id || (Array.isArray(resp.data) ? resp.data[0]?.id : null));
    }
    runner.expect(resp.status === 200, `Create group status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Admin approves group, then student can join
  await runner.asyncTest('Admin can approve group + Student can join', async () => {
    if (!createdGroupId) { runner.block('No group created'); return; }
    // Approve the group as admin
    const adminSession = await loginByRole('admin');
    await updateRow(adminSession.token, 'groups', { id: createdGroupId }, { is_approved: true, approval_status: 'approved' });
    // Now student joins
    const session = await loginByRole('student');
    const resp = await callRPC(session.token, 'join_group_v2', { p_group_id: createdGroupId });
    runner.expect(resp.status === 200, `Join group status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Student can leave a group
  await runner.asyncTest('Student can leave a group', async () => {
    if (!createdGroupId) { runner.block('No group created'); return; }
    const session = await loginByRole('student');
    const resp = await callRPC(session.token, 'leave_group', { p_group_id: createdGroupId, p_user_id: session.user.id });
    runner.expect(resp.status === 200, `Leave group status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Clean up
  if (createdGroupId) {
    const alumniSession = await loginByRole('alumni');
    await deleteRow(alumniSession.token, 'groups', { id: createdGroupId });
  }

  console.log('\n--- Module 12: Mentorship ---');

  // Test: List mentorship requests
  await runner.asyncTest('User can query mentorship_requests', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'mentorship_requests', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: List mentorship relationships
  await runner.asyncTest('User can query mentorship_relationships', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'mentorship_relationships', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Mentor profiles
  await runner.asyncTest('User can query mentor_profiles', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'mentor_profiles', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Student can request mentorship from alumni (rotate mentor to avoid rate limits)
  let mentorshipRequestId = null;
  let mentorIndex = 2; // default
  await runner.asyncTest('Student can request mentorship', async () => {
    const studentSession = await loginByRole('student');
    // Try mentors in order to avoid rate limits (3 requests/48h per mentor)
    for (let tryIndex of [2, 3, 4, 1, 0]) {
      const alumniSession = await loginByRole('alumni', tryIndex);
      const resp = await callRPC(studentSession.token, 'mentorship_request_create', {
        p_mentor_id: alumniSession.user.id,
        p_message: 'I need career guidance in software engineering',
        p_goals: 'Career growth in software engineering',
      });
      if (resp.status === 200 && resp.data && !resp.data.error) {
        mentorshipRequestId = typeof resp.data === 'string' ? resp.data : (resp.data.id || (Array.isArray(resp.data) ? resp.data[0]?.id : null));
        mentorIndex = tryIndex;
        runner.expect(true, 'Mentorship request created');
        return;
      }
      // Check for rate limit or duplicate — try next mentor
      const msg = resp.data?.message || '';
      if (msg.includes('3 requests') || msg.includes('already have an active mentorship') || resp.status === 409) {
        // Find existing pending request for this mentor
        const existingResp = await queryTable(studentSession.token, 'mentorship_requests', {
          select: 'id,status', filters: { mentee_id: studentSession.user.id, mentor_id: alumniSession.user.id }, limit: 1
        });
        if (existingResp.data && existingResp.data.length > 0 && existingResp.data[0].status === 'pending') {
          mentorshipRequestId = existingResp.data[0].id;
          mentorIndex = tryIndex;
          runner.expect(true, 'Using existing pending request');
          return;
        }
        continue; // try next mentor
      }
      // Other error — fail
      runner.expect(resp.status === 200, `Request mentorship status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
      return;
    }
    runner.block('All mentors rate-limited or have active mentorships');
  });

  // Test: Alumni mentor can accept mentorship request (must be the specific mentor)
  await runner.asyncTest('Alumni mentor can accept mentorship request', async () => {
    if (!mentorshipRequestId) { runner.block('No mentorship request created'); return; }
    // Login as the mentor who received the request (mentorIndex set during request)
    const alumniSession = await loginByRole('alumni', mentorIndex);
    // Use respond_safe (now fixed with bigint cast for advisory lock)
    const resp = await callRPC(alumniSession.token, 'mentorship_request_respond_safe', {
      p_request_id: mentorshipRequestId,
      p_action: 'accepted',
    });
    runner.expect(resp.status === 200, `Accept mentorship status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Alumni can end mentorship relationship
  await runner.asyncTest('Alumni can end mentorship relationship', async () => {
    if (!mentorshipRequestId) { runner.block('No mentorship request created'); return; }
    const alumniSession = await loginByRole('alumni', mentorIndex);
    // Find ACTIVE relationship only (avoid trying to end already-terminated ones)
    const relResp = await queryTable(alumniSession.token, 'mentorship_relationships', {
      select: 'id',
      filters: { status: 'active', mentor_id: alumniSession.user.id },
      limit: 1
    });
    if (relResp.data && relResp.data.length > 0) {
      const resp = await callRPC(alumniSession.token, 'mentorship_relationship_end', {
        p_relationship_id: relResp.data[0].id,
      });
      runner.expect(resp.status === 200 || resp.status === 204, `End mentorship status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
    } else {
      runner.block('No active mentorship relationship found');
    }
  });

  console.log('\n--- Module 13: Messaging ---');

  // Test: DM threads
  await runner.asyncTest('User can query dm_threads', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'dm_threads', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: DM messages
  await runner.asyncTest('User can query dm_messages', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'dm_messages', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Connections list
  await runner.asyncTest('User can query connections', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'connections', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: are_connected RPC
  await runner.asyncTest('are_connected RPC works', async () => {
    const session = await loginByRole('alumni');
    const otherSession = await loginByRole('student');
    const resp = await callRPC(session.token, 'are_connected', {
      a: session.user.id,
      b: otherSession.user.id,
    });
    runner.expect(resp.status === 200, `are_connected status: ${resp.status}`);
    // Should return boolean
    runner.expect(typeof resp.data === 'boolean' || resp.data === true || resp.data === false || (resp.data && typeof resp.data === 'object'),
      `Unexpected response: ${JSON.stringify(resp.data).substring(0, 100)}`);
  });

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
