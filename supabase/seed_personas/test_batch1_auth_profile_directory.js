/**
 * test_batch1_auth_profile_directory.js
 * Modules: Auth (06), Profile (07), Directory (08)
 * 
 * Tests:
 * - Auth: login all roles, token refresh, invalid credentials
 * - Profile: read own profile, read other profiles, update own profile, RLS
 * - Directory: list profiles, search, filter by role, public_profiles_view
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 1: Auth + Profile + Directory');
  
  console.log('\n--- Module 06: Authentication ---');

  // P3: Rate-limit mitigation — add small delay between login attempts to avoid
  // Supabase Auth throttling when running many sequential logins in quick succession.
  const sleep = (ms) => new Promise(r => setTimeout(r, ms));

  // Test: Login as each role
  for (const role of Object.keys(PERSONAS)) {
    await runner.asyncTest(`Login as ${role}`, async () => {
      const session = await loginByRole(role);
      runner.expect(session.token, 'No access token returned');
      runner.expect(session.user, 'No user object returned');
    });
    await sleep(300); // 300ms delay between logins to avoid 403 rate limiting
  }

  // Test: Invalid credentials
  await runner.asyncTest('Invalid credentials rejected', async () => {
    const resp = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
      method: 'POST',
      headers: { 'apikey': API_KEY, 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'arjun.mehta@forgecircle.edu', password: 'WrongPass!' }),
    });
    const data = await resp.json();
    runner.expect(!data.access_token, 'Should not return token for wrong password');
    runner.expect(data.error_code || data.error_description || data.msg, 'Should return error');
  });

  // Test: Non-existent user
  await runner.asyncTest('Non-existent user rejected', async () => {
    const resp = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
      method: 'POST',
      headers: { 'apikey': API_KEY, 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'nobody@nowhere.com', password: 'TestPass!' }),
    });
    const data = await resp.json();
    runner.expect(!data.access_token, 'Should not return token for non-existent user');
  });

  // Test: Token works for API calls
  await runner.asyncTest('Token works for REST API calls', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profiles', { select: 'id,full_name', limit: 1 });
    runner.expectStatus(resp, 200, 'profiles query');
  });

  console.log('\n--- Module 07: Profile ---');

  // Test: Read own profile (email is revoked at column level — get from JWT instead)
  await runner.asyncTest('User can read own profile', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profiles', { 
      select: 'id,first_name,last_name,role', 
      filters: { id: session.user.id } 
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
    runner.expectNonEmpty(resp.data, 'Should return own profile');
    runner.expect(resp.data[0].id === session.user.id, 'ID should match');
  });

  // Test: Profile has correct role
  for (const role of Object.keys(PERSONAS)) {
    await runner.asyncTest(`Profile role=${role} is correct`, async () => {
      const session = await loginByRole(role);
      const resp = await queryTable(session.token, 'profiles', {
        select: 'id,role',
        filters: { id: session.user.id }
      });
      runner.expectStatus(resp, 200);
      runner.expect(resp.data[0].role === role, `Expected role=${role}, got ${resp.data[0]?.role}`);
    });
  }

  // Test: Update own profile
  await runner.asyncTest('User can update own profile (headline)', async () => {
    const session = await loginByRole('alumni', 1); // priya
    const newHeadline = 'Senior Engineering Manager @ TechCorp';
    const resp = await updateRow(session.token, 'profiles', 
      { id: session.user.id }, 
      { headline: newHeadline }
    );
    runner.expectStatus(resp, 200, 'update profile');
    runner.expect(resp.data[0].headline === newHeadline, 'Headline should be updated');
    
    // Revert
    await updateRow(session.token, 'profiles', { id: session.user.id }, { headline: null });
  });

  // Test: Cannot update another user's profile
  await runner.asyncTest('User CANNOT update another user profile (RLS)', async () => {
    const session = await loginByRole('alumni', 0); // arjun
    const otherSession = await loginByRole('student', 0); // karthik
    const resp = await updateRow(session.token, 'profiles',
      { id: otherSession.user.id },
      { headline: 'HACKED' }
    );
    // Should return empty array (no rows updated) or error
    runner.expect(resp.status === 200 || resp.status === 403, `Unexpected status: ${resp.status}`);
    if (resp.status === 200) {
      runner.expect(!resp.data || resp.data.length === 0, 'Should not update other user profile');
    }
  });

  console.log('\n--- Module 08: Directory ---');

  // Test: List profiles (directory)
  await runner.asyncTest('Authenticated user can list profiles', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profiles', {
      select: 'id,first_name,last_name,role',
      limit: 10
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
    runner.expect(resp.data.length > 0, 'Should return profiles');
  });

  // Test: Filter profiles by role
  await runner.asyncTest('Can filter profiles by role=student', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profiles', {
      select: 'id,role',
      filters: { role: 'student' },
      limit: 20
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
    for (const p of resp.data) {
      runner.expect(p.role === 'student', `Expected role=student, got ${p.role}`);
    }
  });

  // Test: Search profiles by name (using ilike)
  await runner.asyncTest('Can search profiles by first_name', async () => {
    const session = await loginByRole('alumni');
    let url = `${SUPABASE_URL}/rest/v1/profiles?select=id,first_name&first_name=ilike.*arjun*&limit=5`;
    const resp = await fetch(url, { headers: authHeaders(session.token) });
    const data = await resp.json();
    runner.expect(resp.status === 200, `Status: ${resp.status}`);
    runner.expect(Array.isArray(data), 'Should return array');
    if (data.length > 0) {
      runner.expect(data[0].first_name.toLowerCase().includes('arjun'), 'Should match search');
    }
  });

  // Test: public_profiles_view accessible
  await runner.asyncTest('public_profiles_view is accessible', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'public_profiles_view', {
      limit: 5
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Unauthenticated cannot list profiles
  await runner.asyncTest('Unauthenticated CANNOT list profiles', async () => {
    const resp = await fetch(`${SUPABASE_URL}/rest/v1/profiles?select=id&limit=1`, {
      headers: { 'apikey': API_KEY }
    });
    const data = await resp.json();
    // RLS should block or return empty
    runner.expect(resp.status === 401 || (Array.isArray(data) && data.length === 0),
      `Unauthenticated should not see profiles — status=${resp.status}`);
  });

  // Test: Profile degrees
  await runner.asyncTest('User can read own profile_degrees', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profile_degrees', {
      filters: { profile_id: session.user.id },
      limit: 5
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Profile achievements
  await runner.asyncTest('User can read own profile_achievements', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'profile_achievements', {
      filters: { profile_id: session.user.id },
      limit: 5
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Social links
  await runner.asyncTest('User can read own social_links', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'social_links', {
      filters: { profile_id: session.user.id },
      limit: 5
    });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Print summary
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
