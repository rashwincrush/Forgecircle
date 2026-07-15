/**
 * test_batch6_privacy_admin_featureflags.js
 * Modules: Privacy (20), Admin (21), Feature Flags (22)
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow, deleteRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 6: Privacy + Admin + Feature Flags');

  console.log('\n--- Module 20: Privacy ---');

  // Test: User can read own profile privacy settings
  await runner.asyncTest('User can read own profile (privacy check)', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profiles', {
      select: 'id,is_active,approval_status',
      filters: { id: session.user.id }
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
    runner.expectNonEmpty(resp.data, 'Should see own profile');
  });

  // Test: User cannot read other users' email (column-level security)
  await runner.asyncTest('User CANNOT read other user email (column security)', async () => {
    const session = await loginByRole('student');
    const otherSession = await loginByRole('alumni');
    // Try to read another user's email — should fail with 400 (column not accessible)
    const resp = await queryTable(session.token, 'profiles', {
      select: 'id,email',
      filters: { id: otherSession.user.id }
    });
    // Should get 400 or 403 error because email column SELECT is revoked
    runner.expect(resp.status === 400 || resp.status === 403, `Email query should fail — status=${resp.status}`);
  });

  // Test: Activity events (audit log)
  await runner.asyncTest('User can query activity_events (own)', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'activity_events', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  console.log('\n--- Module 21: Admin ---');

  // Test: Admin can list all profiles
  await runner.asyncTest('Admin can list all profiles', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'profiles', { select: 'id,role', limit: 20 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
    runner.expect(resp.data.length > 5, 'Admin should see multiple profiles');
  });

  // Test: Admin pending counts RPC
  await runner.asyncTest('Admin pending_counts RPC works', async () => {
    const session = await loginByRole('admin');
    const resp = await callRPC(session.token, 'admin_pending_counts', {});
    runner.expect(resp.status === 200, `admin_pending_counts status: ${resp.status}`);
  });

  // Test: Admin actions log
  await runner.asyncTest('Admin can query admin_actions', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'admin_actions', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Admin notifications
  await runner.asyncTest('Admin can query admin_notifications', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'admin_notifications', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Non-admin cannot access admin_actions
  await runner.asyncTest('Student CANNOT access admin_actions (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'admin_actions', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    // RLS should return empty array
    runner.expect(!resp.data || resp.data.length === 0, 'Student should not see admin actions');
  });

  // Test: app_is_admin RPC
  await runner.asyncTest('app_is_admin RPC returns true for admin', async () => {
    const session = await loginByRole('admin');
    const resp = await callRPC(session.token, 'app_is_admin', {});
    runner.expect(resp.status === 200, `app_is_admin status: ${resp.status}`);
    runner.expect(resp.data === true, `Admin should return true, got ${resp.data}`);
  });

  // Test: app_is_admin RPC returns false for student
  await runner.asyncTest('app_is_admin RPC returns false for student', async () => {
    const session = await loginByRole('student');
    const resp = await callRPC(session.token, 'app_is_admin', {});
    runner.expect(resp.status === 200, `app_is_admin status: ${resp.status}`);
    runner.expect(resp.data === false, `Student should return false, got ${resp.data}`);
  });

  console.log('\n--- Module 22: Feature Flags ---');

  // Test: Feature flags table
  await runner.asyncTest('Admin can query feature_flags', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'feature_flags', { select: 'key,enabled', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Student cannot query feature_flags (RLS)
  await runner.asyncTest('Student CANNOT query feature_flags (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await queryTable(session.token, 'feature_flags', { select: 'key', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expect(!resp.data || resp.data.length === 0, 'Student should not see feature flags');
  });

  // Test: Rate limit buckets
  await runner.asyncTest('Admin can query rate_limit_buckets', async () => {
    const session = await loginByRole('admin');
    const resp = await queryTable(session.token, 'rate_limit_buckets', { select: 'id', limit: 5 });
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
