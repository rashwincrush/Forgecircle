/**
 * test_batch7_companies_connections_founder_landing.js
 * Modules: Companies (23), Connections (24), Founder (25), Landing (26)
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow, deleteRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 7: Companies + Connections + Founder + Landing');

  console.log('\n--- Module 23: Companies ---');

  // Test: List companies
  await runner.asyncTest('Authenticated user can list companies', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'companies', { select: 'id,name', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Employer can create a company
  let createdCompanyId = null;
  await runner.asyncTest('Employer can create a company', async () => {
    const session = await loginByRole('employer');
    const resp = await insertRow(session.token, 'companies', {
      name: 'Test Company ' + Date.now(),
      website: 'https://example.com',
      industry: 'Technology',
    });
    if (resp.status === 201 && resp.data && resp.data[0]) {
      createdCompanyId = resp.data[0].id;
    }
    runner.expect(resp.status === 201 || resp.status === 200, `Create company status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Student cannot create a company (RLS)
  await runner.asyncTest('Student CANNOT create a company (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await insertRow(session.token, 'companies', {
      name: 'Hack Company',
      description: 'Should be blocked',
    });
    runner.expect(resp.status === 401 || resp.status === 403 || (resp.data && resp.data.code),
      `Student should not create companies — status=${resp.status}`);
  });

  // Clean up
  if (createdCompanyId) {
    const empSession = await loginByRole('employer');
    await deleteRow(empSession.token, 'companies', { id: createdCompanyId });
  }

  console.log('\n--- Module 24: Connections ---');

  // Test: List connections
  await runner.asyncTest('User can list own connections', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'connections', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Create a connection request (alumni → student)
  let createdConnectionId = null;
  await runner.asyncTest('Alumni can send connection request to student', async () => {
    const alumniSession = await loginByRole('alumni', 3); // ananya
    const studentSession = await loginByRole('student', 1); // sneha
    const resp = await insertRow(alumniSession.token, 'connections', {
      requester_id: alumniSession.user.id,
      recipient_id: studentSession.user.id,
      status: 'pending',
    });
    if (resp.status === 201 && resp.data && resp.data[0]) {
      createdConnectionId = resp.data[0].id;
    }
    // 409 is acceptable (already connected from prior runs)
    if (resp.status === 409) {
      console.log('    (Connection already exists — OK)');
      runner.expect(true, 'Duplicate handled');
    } else {
      runner.expect(resp.status === 201 || resp.status === 200, `Connection request status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
    }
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
  });

  // Clean up connection
  if (createdConnectionId) {
    const alumniSession = await loginByRole('alumni', 3);
    await deleteRow(alumniSession.token, 'connections', { id: createdConnectionId });
  }

  console.log('\n--- Module 25: Founder ---');

  // Test: Founder/super_admin can access admin functions
  await runner.asyncTest('Super admin can list all profiles', async () => {
    const session = await loginByRole('super_admin');
    const resp = await queryTable(session.token, 'profiles', { select: 'id,role', limit: 20 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
    runner.expect(resp.data.length > 5, 'Super admin should see multiple profiles');
  });

  // Test: is_platform_admin RPC
  await runner.asyncTest('is_platform_admin RPC returns true for super_admin', async () => {
    const session = await loginByRole('super_admin');
    const resp = await callRPC(session.token, 'is_platform_admin', {});
    runner.expect(resp.status === 200, `is_platform_admin status: ${resp.status}`);
    runner.expect(resp.data === true, `Super admin should return true, got ${resp.data}`);
  });

  // Test: is_platform_admin returns false for student
  await runner.asyncTest('is_platform_admin RPC returns false for student', async () => {
    const session = await loginByRole('student');
    const resp = await callRPC(session.token, 'is_platform_admin', {});
    runner.expect(resp.status === 200, `is_platform_admin status: ${resp.status}`);
    runner.expect(resp.data === false, `Student should return false, got ${resp.data}`);
  });

  console.log('\n--- Module 26: Landing ---');

  // Test: Public profiles view (for landing page)
  await runner.asyncTest('public_profiles_view is accessible for landing', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'public_profiles_view', { limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Jobs public view (for landing page)
  await runner.asyncTest('v_jobs_public view is accessible', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'v_jobs_public', { limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Events public view
  await runner.asyncTest('Events are accessible for landing page', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'events', { select: 'id,title', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Unauthenticated access to public views
  await runner.asyncTest('Unauthenticated can access v_jobs_public', async () => {
    const resp = await fetch(`${SUPABASE_URL}/rest/v1/v_jobs_public?limit=3`, {
      headers: { 'apikey': API_KEY }
    });
    const data = await resp.json();
    runner.expect(resp.status === 200, `Status: ${resp.status}`);
    runner.expect(Array.isArray(data), 'Should return array');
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
