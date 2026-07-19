#!/usr/bin/env node
/**
 * scripts/seed-v2-pilot-staging.js
 *
 * Set canonical V2 pilot account passwords for E2E login.
 *
 * Pre-requisite: supabase/schema_blueprints/forgecircle_v2/seed_data.sql
 * has been applied to the target environment and the auth.users rows exist.
 *
 * Usage:
 *   DOTENV_CONFIG_PATH=.env.e2e.local \
 *   E2E_TEST_MODE=true \
 *   RUN_ID=v2-pilot-001 \
 *     node -r dotenv/config scripts/seed-v2-pilot-staging.js --apply --run-id v2-pilot-001
 *
 * Safety:
 *   - Dry-run by default.
 *   - --apply requires E2E_TEST_MODE=true and a RUN_ID.
 *   - Refuses production-looking Supabase URLs.
 *   - Does not create or delete auth users; only updates passwords.
 */

// Polyfill WebSocket for Node 20 (Supabase realtime-js requires native WebSocket, only in Node 22+)
if (typeof global.WebSocket === 'undefined') {
  try {
    global.WebSocket = require('ws');
  } catch (_) {
    // ws not available; realtime will fail later if needed
  }
}

const { createClient } = require('@supabase/supabase-js');
const { validateE2EOperation, exitWithStatus } = require('./lib/e2e-guards');

const validation = validateE2EOperation({
  scriptName: 'seed-v2-pilot-staging',
  argv: process.argv,
  requireSupabaseUrl: true,
  actionDescription: 'set V2 pilot auth passwords',
});

if (!validation.apply) exitWithStatus(validation, true);
if (!validation.ok) exitWithStatus(validation, false);

const SUPABASE_URL =
  process.env.REACT_APP_SUPABASE_URL ||
  process.env.SUPABASE_URL ||
  process.env.E2E_SUPABASE_URL ||
  '';

const SERVICE_ROLE_KEY =
  process.env.E2E_SUPABASE_SERVICE_ROLE_KEY ||
  process.env.SUPABASE_SERVICE_ROLE_KEY ||
  '';

const TEST_PASSWORD = process.env.CANONICAL_TEST_PASSWORD;
const RUN_ID = process.env.RUN_ID || validation.runId || 'unknown';

if (!SUPABASE_URL || !SERVICE_ROLE_KEY || !TEST_PASSWORD) {
  console.error(
    '[seed-v2-pilot-staging] Missing required environment variables:'
  );
  console.error(
    '  - REACT_APP_SUPABASE_URL or SUPABASE_URL or E2E_SUPABASE_URL'
  );
  console.error(
    '  - E2E_SUPABASE_SERVICE_ROLE_KEY or SUPABASE_SERVICE_ROLE_KEY'
  );
  console.error('  - CANONICAL_TEST_PASSWORD');
  process.exit(1);
}

const adminClient = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

// Canonical V2 pilot accounts from seed_data.sql.
// These UUIDs must match the auth.users rows inserted by seed_data.sql.
const V2_ACCOUNTS = [
  { id: '00000000-0000-0000-0000-000000000003', email: 'platform.owner@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000004', email: 'platform.admin@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000005', email: 'acme.owner@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000006', email: 'acme.admin@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000007', email: 'acme.placement@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000008', email: 'acme.alumni@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000009', email: 'acme.student@forgecircle.test' },
  { id: '00000000-0000-0000-0000-00000000000a', email: 'acme.member@forgecircle.test' },
  { id: '00000000-0000-0000-0000-00000000000b', email: 'beta.owner@forgecircle.test' },
  { id: '00000000-0000-0000-0000-00000000000c', email: 'beta.admin@forgecircle.test' },
  { id: '00000000-0000-0000-0000-00000000000d', email: 'beta.placement@forgecircle.test' },
  { id: '00000000-0000-0000-0000-00000000000e', email: 'beta.alumni@forgecircle.test' },
  { id: '00000000-0000-0000-0000-00000000000f', email: 'beta.student@forgecircle.test' },
  { id: '00000000-0000-0000-0000-000000000010', email: 'beta.member@forgecircle.test' },
];

async function verifySeedLoaded() {
  const { count: tenantCount, error: tenantError } = await adminClient
    .from('tenants')
    .select('*', { count: 'exact', head: true });

  if (tenantError) {
    throw new Error(`tenants check failed: ${tenantError.message}`);
  }

  const { count: profileCount, error: profileError } = await adminClient
    .from('profiles')
    .select('*', { count: 'exact', head: true });

  if (profileError) {
    throw new Error(`profiles check failed: ${profileError.message}`);
  }

  console.log(
    `[seed-v2-pilot-staging] Pre-check: tenants=${tenantCount}, profiles=${profileCount}`
  );

  if ((tenantCount || 0) < 2 || (profileCount || 0) < 14) {
    throw new Error(
      'V2 seed_data.sql does not appear to be loaded (expected >=2 tenants and >=14 profiles).'
    );
  }
}

async function loadExistingUserMap() {
  const { data, error } = await adminClient.auth.admin.listUsers({
    page: 1,
    perPage: 1000,
  });

  if (error) {
    throw new Error(`list users failed: ${error.message}`);
  }

  const map = new Map();
  for (const user of data.users || []) {
    if (user.id) map.set(user.id, user.email);
  }
  return map;
}

async function setPasswords(existingMap) {
  let updated = 0;
  let missing = 0;
  let failed = 0;

  for (const account of V2_ACCOUNTS) {
    if (!existingMap.has(account.id)) {
      console.warn(
        `  [missing] ${account.email} (${account.id}) — seed_data.sql auth row not found`
      );
      missing++;
      continue;
    }

    if (existingMap.get(account.id) !== account.email) {
      console.warn(
        `  [mismatch] ${account.email} UUID maps to ${existingMap.get(account.id)}; skipping`
      );
      failed++;
      continue;
    }

    const { error } = await adminClient.auth.admin.updateUserById(account.id, {
      password: TEST_PASSWORD,
      email_confirm: true,
      user_metadata: {
        run_id: RUN_ID,
        source: 'seed-v2-pilot-staging',
        updated_at: new Date().toISOString(),
      },
    });

    if (error) {
      console.error(
        `  [fail] ${account.email}: ${error.message}`
      );
      failed++;
    } else {
      console.log(`  [ok] ${account.email}`);
      updated++;
    }
  }

  return { updated, missing, failed };
}

async function main() {
  console.log('[seed-v2-pilot-staging] V2 pilot staging password seed');
  console.log(`  Supabase URL: ${SUPABASE_URL}`);
  console.log(`  Run ID: ${RUN_ID}`);

  await verifySeedLoaded();
  const existingMap = await loadExistingUserMap();
  const summary = await setPasswords(existingMap);

  console.log(
    `[seed-v2-pilot-staging] Done. updated=${summary.updated} missing=${summary.missing} failed=${summary.failed}`
  );

  if (summary.missing > 0 || summary.failed > 0) {
    process.exit(1);
  }
}

main().catch((err) => {
  console.error('[seed-v2-pilot-staging] Fatal error:', err.message || err);
  process.exit(1);
});
