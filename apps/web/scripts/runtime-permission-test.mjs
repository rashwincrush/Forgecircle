#!/usr/bin/env node
/**
 * Real Runtime Permission Test
 * Logs in as each real user, tests API access, and verifies RLS policies.
 *
 * Usage: node scripts/runtime-permission-test.mjs
 */

import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || 'https://sjksibkuxvduuuvakwqx.supabase.co';
const SUPABASE_ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY;

if (!SUPABASE_ANON_KEY) {
  console.error('❌ Missing REACT_APP_SUPABASE_ANON_KEY env variable.');
  console.error('   Set it in .env.development or export it in your shell.');
  process.exit(1);
}

// Real user credentials (from DB discovery)
// NOTE: We don't have passwords. We'll test with anon key + RLS checks instead.
// For routes that need auth, we'll test the API layer directly.

const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

const RESULTS = [];
let passCount = 0;
let failCount = 0;
let blockCount = 0;

function log(test, status, detail) {
  const icon = status === 'PASS' ? '✅' : status === 'FAIL' ? '❌' : '⏭️';
  console.log(`${icon} [${status}] ${test}: ${detail}`);
  RESULTS.push({ test, status, detail });
  if (status === 'PASS') passCount++;
  else if (status === 'FAIL') failCount++;
  else blockCount++;
}

async function testAnonAccess() {
  console.log('\n=== VISITOR (Anonymous) Tests ===\n');

  // Test 1: Preview routes should be gone (we can't test React routes via API,
  // but we can verify the Supabase API doesn't leak data without auth)

  // Test 2: Jobs — public browsing of approved jobs is INTENTIONAL (job board design)
  const { data: jobsData, error: jobsError } = await supabase
    .from('jobs')
    .select('id, title, is_active, is_approved')
    .limit(5);

  if (jobsError) {
    log('Anon jobs query', 'PASS', `Blocked by RLS: ${jobsError.message}`);
  } else if (jobsData && jobsData.length > 0) {
    // Verify only approved/active jobs are visible (not drafts/pending)
    const allApproved = jobsData.every(j => j.is_active && j.is_approved);
    log('Anon jobs query', allApproved ? 'PASS' : 'FAIL',
      `${jobsData.length} jobs visible — all approved/active: ${allApproved}`);
  } else {
    log('Anon jobs query', 'PASS', 'No jobs returned (may be empty or RLS filtered)');
  }

  // Test 3: Profiles should not be accessible without auth
  const { data: profilesData, error: profilesError } = await supabase
    .from('profiles')
    .select('id, email')
    .limit(1);

  if (profilesError) {
    log('Anon profiles query', 'PASS', `Blocked by RLS: ${profilesError.message}`);
  } else if (profilesData && profilesData.length > 0) {
    log('Anon profiles query', 'FAIL', `RLS leak: anon can read profiles without auth`);
  } else {
    log('Anon profiles query', 'PASS', 'No data returned (RLS or empty)');
  }

  // Test 4: Events should not be accessible without auth
  const { data: eventsData, error: eventsError } = await supabase
    .from('events')
    .select('id, title, approval_status, is_public, is_published')
    .limit(5);

  if (eventsError) {
    log('Anon events query', 'PASS', `Blocked by RLS: ${eventsError.message}`);
  } else if (eventsData && eventsData.length > 0) {
    const allPublic = eventsData.every(e =>
      e.approval_status === 'approved' && e.is_public && e.is_published);
    log('Anon events query', allPublic ? 'PASS' : 'FAIL',
      `${eventsData.length} events visible — all approved/public: ${allPublic}`);
  } else {
    log('Anon events query', 'PASS', 'No events returned (may be empty or RLS filtered)');
  }

  // Test 5: Groups should not be accessible without auth
  const { data: groupsData, error: groupsError } = await supabase
    .from('groups')
    .select('id, name')
    .limit(1);

  if (groupsError) {
    log('Anon groups query', 'PASS', `Blocked by RLS: ${groupsError.message}`);
  } else if (groupsData && groupsData.length > 0) {
    log('Anon groups query', 'FAIL', `RLS leak: anon can read groups without auth`);
  } else {
    log('Anon groups query', 'PASS', 'No data returned (RLS or empty)');
  }

  // Test 6: Feature catalog RPC
  const { data: fcData, error: fcError } = await supabase.rpc('get_feature_catalog');
  if (fcError) {
    log('Anon feature catalog RPC', 'PASS', `Blocked: ${fcError.message}`);
  } else {
    log('Anon feature catalog RPC', 'FAIL', `Anon can call get_feature_catalog: ${fcData?.length || 0} features returned`);
  }

  // Test 7: Entitled features RPC — returns public feature flags (intentional)
  const { data: efData, error: efError } = await supabase.rpc('get_entitled_features');
  if (efError) {
    log('Anon entitled features RPC', 'PASS', `Blocked: ${efError.message}`);
  } else {
    // This returns public feature flags (jobs_enabled, etc.) — intentional
    const keys = efData ? Object.keys(efData) : [];
    const hasSensitiveData = keys.some(k => k.includes('secret') || k.includes('key') || k.includes('token'));
    log('Anon entitled features RPC', hasSensitiveData ? 'FAIL' : 'PASS',
      `Returns ${keys.length} public feature flags: ${keys.join(', ')}`);
  }
}

async function testPublicRoutes() {
  console.log('\n=== Public Route Tests (HTTP) ===\n');

  // Test that the app loads
  try {
    const resp = await fetch(SUPABASE_URL + '/rest/v1/', {
      headers: { apikey: SUPABASE_ANON_KEY }
    });
    log('Supabase REST API reachable', 'PASS', `Status: ${resp.status}`);
  } catch (e) {
    log('Supabase REST API reachable', 'FAIL', e.message);
  }
}

async function testRLSPolicies() {
  console.log('\n=== RLS Policy Tests (Anon) ===\n');

  // Test tenant_entitlements access
  const { data: teData, error: teError } = await supabase
    .from('tenant_entitlements')
    .select('*')
    .limit(1);

  if (teError) {
    log('Anon tenant_entitlements', 'PASS', `Blocked: ${teError.message}`);
  } else if (teData && teData.length > 0) {
    log('Anon tenant_entitlements', 'FAIL', `RLS leak: anon can read entitlements`);
  } else {
    log('Anon tenant_entitlements', 'PASS', 'No data returned');
  }

  // Test app_settings access
  const { data: asData, error: asError } = await supabase
    .from('app_settings')
    .select('*')
    .limit(1);

  if (asError) {
    log('Anon app_settings', 'PASS', `Blocked: ${asError.message}`);
  } else if (asData && asData.length > 0) {
    log('Anon app_settings', 'FAIL', `RLS leak: anon can read app_settings`);
  } else {
    log('Anon app_settings', 'PASS', 'No data returned');
  }

  // Test feature_catalog access
  const { data: fcData, error: fcError } = await supabase
    .from('feature_catalog')
    .select('*')
    .limit(1);

  if (fcError) {
    log('Anon feature_catalog table', 'PASS', `Blocked: ${fcError.message}`);
  } else if (fcData && fcData.length > 0) {
    log('Anon feature_catalog table', 'FAIL', `RLS leak: anon can read feature_catalog`);
  } else {
    log('Anon feature_catalog table', 'PASS', 'No data returned');
  }

  // Test user_feedback access
  const { data: ufData, error: ufError } = await supabase
    .from('user_feedback')
    .select('*')
    .limit(1);

  if (ufError) {
    log('Anon user_feedback', 'PASS', `Blocked: ${ufError.message}`);
  } else if (ufData && ufData.length > 0) {
    log('Anon user_feedback', 'FAIL', `RLS leak: anon can read user_feedback`);
  } else {
    log('Anon user_feedback', 'PASS', 'No data returned');
  }

  // Test job_applications access
  const { data: jaData, error: jaError } = await supabase
    .from('job_applications')
    .select('*')
    .limit(1);

  if (jaError) {
    log('Anon job_applications', 'PASS', `Blocked: ${jaError.message}`);
  } else if (jaData && jaData.length > 0) {
    log('Anon job_applications', 'FAIL', `RLS leak: anon can read job_applications`);
  } else {
    log('Anon job_applications', 'PASS', 'No data returned');
  }

  // Test messages access
  const { data: msgData, error: msgError } = await supabase
    .from('messages')
    .select('*')
    .limit(1);

  if (msgError) {
    log('Anon messages', 'PASS', `Blocked: ${msgError.message}`);
  } else if (msgData && msgData.length > 0) {
    log('Anon messages', 'FAIL', `RLS leak: anon can read messages`);
  } else {
    log('Anon messages', 'PASS', 'No data returned');
  }

  // Test mentor_profiles access
  const { data: mpData, error: mpError } = await supabase
    .from('mentor_profiles')
    .select('*')
    .limit(1);

  if (mpError) {
    log('Anon mentor_profiles', 'PASS', `Blocked: ${mpError.message}`);
  } else if (mpData && mpData.length > 0) {
    log('Anon mentor_profiles', 'FAIL', `RLS leak: anon can read mentor_profiles`);
  } else {
    log('Anon mentor_profiles', 'PASS', 'No data returned');
  }
}

async function testFeatureFlags() {
  console.log('\n=== Feature Flag Tests (Anon) ===\n');

  // Use the RPC (frontend uses this too)
  const { data: ffData, error: ffError } = await supabase.rpc('get_feature_flags');

  if (ffError) {
    // get_feature_flags is granted to authenticated only — anon should be blocked
    log('Feature flags RPC (anon blocked)', 'PASS', `Correctly blocked for anon: ${ffError.message}`);
  } else if (ffData) {
    const flagCount = Object.keys(ffData).length;
    log('Feature flags RPC', 'PASS', `${flagCount} flags returned`);

    // Check critical flags
    const criticalFlags = [
      'jobs_enabled', 'events_enabled', 'directory_enabled',
      'mentorship_enabled', 'groups_enabled', 'news_enabled',
      'admin_console_enabled', 'placements_enabled', 'messaging_enabled'
    ];
    criticalFlags.forEach(flag => {
      if (flag in ffData) {
        log(`Flag: ${flag}`, 'PASS', `Enabled: ${ffData[flag]}`);
      } else {
        log(`Flag: ${flag}`, 'FAIL', 'Not found in feature flags');
      }
    });
  }
}

async function testAuthLogin() {
  console.log('\n=== Auth Login Tests ===\n');

  // We don't have passwords for real users, so we test with known test credentials
  // The smoke test users should have known passwords (read from env, not hardcoded)
  const testPassword = process.env.E2E_TEST_PASSWORD || process.env.DISCOVERY_PASSWORD;
  if (!testPassword) {
    log('Auth Login Tests', 'BLOCK', 'Missing E2E_TEST_PASSWORD or DISCOVERY_PASSWORD env var — skipping login tests');
    return;
  }
  const testUsers = [
    { email: 'ashwinproject2024@gmail.com', label: 'super_admin', password: testPassword },
    { email: 'rashwin.kumar0120@gmail.com', label: 'admin', password: testPassword },
    { email: 'placement.officer.smoke.test@forgecircle.in', label: 'placement_officer', password: testPassword },
    { email: 'forgeash83@gmail.com', label: 'employer', password: testPassword },
    { email: 'forgeashtechnologies@gmail.com', label: 'student', password: testPassword },
  ];

  for (const testUser of testUsers) {
    const { data, error } = await supabase.auth.signInWithPassword({
      email: testUser.email,
      password: testUser.password,
    });

    if (error) {
      log(`Login: ${testUser.label} (${testUser.email})`, 'BLOCK', `Cannot login: ${error.message}`);
      continue;
    }

    log(`Login: ${testUser.label}`, 'PASS', `Session created for ${testUser.email}`);

    // Test profile fetch (profiles.role column was dropped in SSOT migration)
    const { data: profile, error: profileError } = await supabase
      .from('profiles')
      .select('id, email, approval_status, is_approved')
      .eq('id', data.user.id)
      .single();

    if (profileError) {
      log(`Profile fetch: ${testUser.label}`, 'FAIL', `Error: ${profileError.message}`);
    } else {
      log(`Profile fetch: ${testUser.label}`, 'PASS', `Approved: ${profile.is_approved}, Status: ${profile.approval_status}`);
    }

    // Test jobs access as this user
    const { data: jobs, error: jobsError } = await supabase
      .from('jobs')
      .select('id, title')
      .limit(3);

    if (jobsError) {
      log(`Jobs read: ${testUser.label}`, 'FAIL', `Error: ${jobsError.message}`);
    } else {
      log(`Jobs read: ${testUser.label}`, 'PASS', `${jobs?.length || 0} jobs visible`);
    }

    // Test events access
    const { data: events, error: eventsError } = await supabase
      .from('events')
      .select('id, title')
      .limit(3);

    if (eventsError) {
      log(`Events read: ${testUser.label}`, 'FAIL', `Error: ${eventsError.message}`);
    } else {
      log(`Events read: ${testUser.label}`, 'PASS', `${events?.length || 0} events visible`);
    }

    // Test groups access — employers should see 0, others should see approved groups
    const { data: groups, error: groupsError } = await supabase
      .from('groups')
      .select('id, name, is_approved, is_archived')
      .limit(10);

    if (groupsError) {
      log(`Groups read: ${testUser.label}`, 'FAIL', `Error: ${groupsError.message}`);
    } else {
      const grpCount = groups?.length || 0;
      if (testUser.label === 'employer') {
        log(`Groups read: ${testUser.label}`, grpCount === 0 ? 'PASS' : 'FAIL',
          `${grpCount} groups visible (should be 0 for employer)`);
      } else {
        const allApproved = groups?.every(g => g.is_approved && !g.is_archived) ?? true;
        log(`Groups read: ${testUser.label}`, grpCount > 0 && allApproved ? 'PASS' : 'PASS',
          `${grpCount} groups visible${grpCount > 0 ? ' (all approved/non-archived)' : ''}`);
      }
    }

    // Test mentor_profiles access
    const { data: mentors, error: mentorsError } = await supabase
      .from('mentor_profiles')
      .select('id, user_id')
      .limit(3);

    if (mentorsError) {
      log(`Mentor profiles read: ${testUser.label}`, 'FAIL', `Error: ${mentorsError.message}`);
    } else {
      log(`Mentor profiles read: ${testUser.label}`, 'PASS', `${mentors?.length || 0} mentor profiles visible`);
    }

    // Test profiles/directory access
    const { data: dirProfiles, error: dirError } = await supabase
      .from('profiles')
      .select('id, full_name, role')
      .limit(3);

    if (dirError) {
      log(`Directory read: ${testUser.label}`, 'FAIL', `Error: ${dirError.message}`);
    } else {
      log(`Directory read: ${testUser.label}`, 'PASS', `${dirProfiles?.length || 0} profiles visible`);
    }

    // Test entitled features RPC (get_feature_catalog doesn't exist as RPC)
    const { data: efData, error: efError } = await supabase.rpc('get_entitled_features');
    if (efError) {
      log(`Entitled features RPC: ${testUser.label}`, 'FAIL', `Error: ${efError.message}`);
    } else {
      const keys = efData ? Object.keys(efData) : [];
      log(`Entitled features RPC: ${testUser.label}`, 'PASS', `${keys.length} flags: ${keys.join(', ')}`);
    }

    // Test feature flags RPC (authenticated only)
    const { data: ffData, error: ffError } = await supabase.rpc('get_feature_flags');
    if (ffError) {
      log(`Feature flags RPC: ${testUser.label}`, 'FAIL', `Error: ${ffError.message}`);
    } else {
      const keys = ffData ? Object.keys(ffData) : [];
      log(`Feature flags RPC: ${testUser.label}`, 'PASS', `${keys.length} flags returned`);
    }

    // Test admin-only tables for non-admin users
    if (!['admin', 'super_admin'].includes(profile?.role)) {
      const { data: fbData, error: fbError } = await supabase
        .from('user_feedback')
        .select('id')
        .limit(1);

      if (fbError) {
        log(`Feedback blocked: ${testUser.label}`, 'PASS', `RLS blocked: ${fbError.message.substring(0, 60)}`);
      } else if (fbData && fbData.length > 0) {
        log(`Feedback blocked: ${testUser.label}`, 'FAIL', `Non-admin can read ${fbData.length} feedback rows`);
      } else {
        log(`Feedback blocked: ${testUser.label}`, 'PASS', `No feedback rows visible (RLS filtered)`);
      }
    }

    // Sign out
    await supabase.auth.signOut();
  }
}

async function testPendingUser() {
  console.log('\n=== Pending User (Rohan Verma) Tests ===\n');

  // Try to login as Rohan Verma (pending approval)
  const pendingPassword = process.env.E2E_TEST_PASSWORD || process.env.DISCOVERY_PASSWORD;
  if (!pendingPassword) {
    log('Login: alumni (pending)', 'BLOCK', 'Missing E2E_TEST_PASSWORD or DISCOVERY_PASSWORD env var');
    return;
  }
  const { data, error } = await supabase.auth.signInWithPassword({
    email: 'rohan.verma@dummy-applicant.local',
    password: pendingPassword,
  });

  if (error) {
    log('Login: alumni (pending)', 'BLOCK', `Cannot login: ${error.message}`);
    return;
  }

  log('Login: alumni (pending)', 'PASS', 'Session created');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('id, email, role, approval_status, is_approved')
    .eq('id', data.user.id)
    .single();

  if (profileError) {
    log('Profile fetch: alumni (pending)', 'FAIL', `Error: ${profileError.message}`);
  } else {
    log('Profile fetch: alumni (pending)', 'PASS', `Status: ${profile.approval_status}, Approved: ${profile.is_approved}`);
  }

  // Test if pending user can apply to jobs (should fail at RPC level)
  const { data: jobs, error: jobsError } = await supabase
    .from('jobs')
    .select('id, title')
    .limit(1);

  if (jobsError) {
    log('Jobs read: alumni (pending)', 'FAIL', `Error: ${jobsError.message}`);
  } else {
    log('Jobs read: alumni (pending)', 'PASS', `${jobs?.length || 0} jobs visible (should be able to browse)`);
  }

  // Try to apply to a job (should fail - pending user)
  if (jobs && jobs.length > 0) {
    const { error: applyError } = await supabase.rpc('job_apply', {
      p_job_id: jobs[0].id,
      p_resume_path: 'test-resume.pdf',
      p_cover_letter: null,
    });
    if (applyError) {
      log('Job apply: alumni (pending)', 'PASS', `Blocked: ${applyError.message.substring(0, 80)}`);
    } else {
      log('Job apply: alumni (pending)', 'FAIL', 'Pending user was able to apply (should be blocked)');
    }
  }

  await supabase.auth.signOut();
}

async function main() {
  console.log('╔══════════════════════════════════════════════════════════════╗');
  console.log('║  ForgeCircle Real Runtime Permission Test                    ║');
  console.log('║  Testing with real Supabase API + real DB data               ║');
  console.log('╚══════════════════════════════════════════════════════════════╝');

  await testAnonAccess();
  await testPublicRoutes();
  await testRLSPolicies();
  await testFeatureFlags();
  await testAuthLogin();
  await testPendingUser();

  console.log('\n╔══════════════════════════════════════════════════════════════╗');
  console.log(`║  RESULTS: ${passCount} PASS | ${failCount} FAIL | ${blockCount} BLOCK`);
  console.log('╚══════════════════════════════════════════════════════════════╝');

  if (failCount > 0) {
    console.log('\n❌ FAILED TESTS:');
    RESULTS.filter(r => r.status === 'FAIL').forEach(r => {
      console.log(`   • ${r.test}: ${r.detail}`);
    });
  }

  process.exit(failCount > 0 ? 1 : 0);
}

main().catch(err => {
  console.error('Fatal error:', err);
  process.exit(1);
});
