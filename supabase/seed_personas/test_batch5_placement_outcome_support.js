/**
 * test_batch5_placement_outcome_support.js
 * Modules: Placement (17), Outcome (18), Support (19)
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow, deleteRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 5: Placement + Outcome + Support');

  console.log('\n--- Module 17: Placement ---');

  // Test: List placement drives
  await runner.asyncTest('Authenticated user can list placement_drives', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'placement_drives', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Placement eligibility rules
  await runner.asyncTest('Can query placement_eligibility_rules', async () => {
    const session = await loginByRole('placement_officer');
    const resp = await queryTable(session.token, 'placement_eligibility_rules', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Student placement profiles
  await runner.asyncTest('Student can query student_placement_profiles', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'student_placement_profiles', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Alumni referrals
  await runner.asyncTest('Can query alumni_referrals', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'alumni_referrals', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Admin can create a placement drive (INSERT RLS policy now added)
  let createdDriveId = null;
  await runner.asyncTest('Admin can create a placement drive', async () => {
    const session = await loginByRole('admin');
    const resp = await insertRow(session.token, 'placement_drives', {
      title: 'Test Placement Drive ' + Date.now(),
      academic_year: '2025-2026',
      season: 'autumn',
      drive_type: 'campus',
      status: 'draft',
    });
    if (resp.status === 201 && resp.data && resp.data[0]) {
      createdDriveId = resp.data[0].id;
    }
    runner.expect(resp.status === 201 || resp.status === 200, `Create drive status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Student cannot create a drive (RLS)
  await runner.asyncTest('Student CANNOT create placement drive (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await insertRow(session.token, 'placement_drives', {
      title: 'Hack Drive',
      academic_year: '2025-2026',
      season: 'autumn',
      drive_type: 'campus',
      status: 'draft',
    });
    runner.expect(resp.status === 401 || resp.status === 403 || (resp.data && resp.data.code),
      `Student should not create drives — status=${resp.status}`);
  });

  // Clean up
  if (createdDriveId) {
    const adminSession = await loginByRole('admin');
    await deleteRow(adminSession.token, 'placement_drives', { id: createdDriveId });
  }

  console.log('\n--- Module 18: Outcome ---');

  // Test: Offer letters
  await runner.asyncTest('Can query offer_letters', async () => {
    const session = await loginByRole('placement_officer');
    const resp = await queryTable(session.token, 'offer_letters', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: User resumes
  await runner.asyncTest('User can query user_resumes', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'user_resumes', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Job applications
  await runner.asyncTest('Can query job_applications', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'job_applications', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  console.log('\n--- Module 19: Support ---');

  // Test: List support tickets
  await runner.asyncTest('User can list own support_tickets', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'support_tickets', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Create support ticket via RPC
  let createdTicketId = null;
  await runner.asyncTest('User can create a support ticket', async () => {
    const session = await loginByRole('alumni');
    const resp = await callRPC(session.token, 'create_support_ticket', {
      p_ticket_type: 'bug',
      p_subject: 'Test Support Ticket ' + Date.now(),
      p_description: 'This is a test support ticket for API testing',
      p_severity: 'medium',
    });
    if (resp.status === 200 && resp.data && !resp.data.error) {
      createdTicketId = typeof resp.data === 'string' ? resp.data : (resp.data.id || (Array.isArray(resp.data) ? resp.data[0]?.id : null));
    }
    runner.expect(resp.status === 200, `Create ticket status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Add message to support ticket
  await runner.asyncTest('User can add message to support ticket', async () => {
    if (!createdTicketId) { runner.block('No ticket created'); return; }
    const session = await loginByRole('alumni');
    const resp = await callRPC(session.token, 'add_support_ticket_message', {
      p_ticket_id: createdTicketId,
      p_body: 'This is a follow-up message to the test ticket',
    });
    runner.expect(resp.status === 200 || resp.status === 204, `Add message status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Admin can list all tickets
  await runner.asyncTest('Admin can list all support tickets', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'support_tickets', { select: 'id', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Support ticket messages
  await runner.asyncTest('Can query support_ticket_messages', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'support_ticket_messages', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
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
