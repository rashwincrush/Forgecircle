/**
 * create-founder-test-accounts-admin.ts
 *
 * One-time recovery script to create ForgeCircle Founder QA test accounts
 * directly via the Supabase Admin API (service role key).
 *
 * WHY THIS EXISTS:
 *   The anon-key-based seed script (seed-founder-test-accounts.ts) cannot
 *   distinguish "user does not exist" from "user exists with wrong password"
 *   because Supabase returns the same `invalid_credentials` error for both.
 *   This script uses the service role key to query/create users unambiguously.
 *
 * SAFETY:
 *   - Idempotent — only creates missing users, never deletes.
 *   - Updates existing users' passwords to the canonical test password only if
 *     they are @forgecircle.dev test accounts.
 *   - Run against DEV/STAGING only. Never production.
 */

import { createClient } from '@supabase/supabase-js';

const supabaseUrl = process.env.REACT_APP_SUPABASE_URL;
const serviceRoleKey = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY;
// Password is read from env only — no hardcoded fallback in source.
const TEST_PASSWORD = process.env.FOUNDER_TEST_PASSWORD || process.env.REACT_APP_FOUNDER_TEST_PASSWORD;
if (!TEST_PASSWORD) {
  console.error('❌ Missing FOUNDER_TEST_PASSWORD env variable.');
  console.error('   Set it in .env.development or export it in your shell.');
  process.exit(1);
}
const DEFAULT_TENANT = '00000000-0000-0000-0000-000000000001';

if (!supabaseUrl || !serviceRoleKey) {
  console.error('❌ Missing REACT_APP_SUPABASE_URL or E2E_SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const adminClient = createClient(supabaseUrl, serviceRoleKey, {
  auth: { autoRefreshToken: false, persistSession: false },
});

interface Persona {
  id: string;
  label: string;
  email: string;
  role: string;
  tenantId: string;
  approvalStatus: string;
  plan: string;
  companyName?: string;
  graduationYear?: string;
}

const PERSONAS: Persona[] = [
  {
    id: 'student',
    label: 'Student',
    email: 'test+student@forgecircle.dev',
    role: 'student',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'approved',
    plan: 'starter',
    graduationYear: '2025',
  },
  {
    id: 'employer',
    label: 'Employer',
    email: 'test+employer@forgecircle.dev',
    role: 'employer',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'approved',
    plan: 'starter',
    companyName: 'ForgeCircle Test Corp',
  },
  {
    id: 'alumni',
    label: 'Alumni',
    email: 'test+alumni@forgecircle.dev',
    role: 'alumni',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'approved',
    plan: 'starter',
    graduationYear: '2020',
  },
  {
    id: 'placement',
    label: 'Placement Officer',
    email: 'test+placement@forgecircle.dev',
    role: 'placement_officer',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'approved',
    plan: 'starter',
  },
  {
    id: 'admin',
    label: 'Admin',
    email: 'test+admin@forgecircle.dev',
    role: 'admin',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'approved',
    plan: 'starter',
  },
  {
    id: 'super_admin',
    label: 'Super Admin',
    email: 'test+superadmin@forgecircle.dev',
    role: 'super_admin',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'approved',
    plan: 'enterprise',
  },
  {
    id: 'pending-employer',
    label: 'Pending Employer',
    email: 'test+pending-employer@forgecircle.dev',
    role: 'employer',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'pending',
    plan: 'starter',
    companyName: 'Pending Corp',
  },
  {
    id: 'rejected-student',
    label: 'Rejected Student',
    email: 'test+rejected-student@forgecircle.dev',
    role: 'student',
    tenantId: DEFAULT_TENANT,
    approvalStatus: 'rejected',
    plan: 'starter',
    graduationYear: '2025',
  },
];

async function upsertProfile(userId: string, persona: Persona) {
  const profileData: Record<string, unknown> = {
    id: userId,
    email: persona.email,
    role: persona.role,
    full_name: `Test ${persona.label}`,
    tenant_id: persona.tenantId,
    approval_status: persona.approvalStatus,
    plan: persona.plan,
    email_verified: true,
    onboarding_completed: true,
    profile_completed: true,
  };

  if (persona.companyName) profileData.company_name = persona.companyName;
  if (persona.graduationYear) profileData.graduation_year = persona.graduationYear;

  const { error } = await adminClient.from('profiles').upsert(profileData, { onConflict: 'id' });
  if (error) throw new Error(`profile upsert failed: ${error.message}`);
}

async function ensureUser(persona: Persona) {
  // Query existing users by email
  const { data: listData, error: listError } = await adminClient.auth.admin.listUsers({
    page: 1,
    perPage: 1000,
  });

  if (listError) throw new Error(`list users failed: ${listError.message}`);

  const existing = (listData?.users || []).find((u) => u.email === persona.email);

  if (existing) {
    // Update password and confirm email for existing test account
    const { error: updateError } = await adminClient.auth.admin.updateUserById(existing.id, {
      password: TEST_PASSWORD,
      email_confirm: true,
      user_metadata: { role: persona.role, full_name: `Test ${persona.label}` },
    });
    if (updateError) throw new Error(`update user failed: ${updateError.message}`);
    await upsertProfile(existing.id, persona);
    return { status: 'updated', userId: existing.id };
  }

  // Create new user
  const { data: createData, error: createError } = await adminClient.auth.admin.createUser({
    email: persona.email,
    password: TEST_PASSWORD,
    email_confirm: true,
    user_metadata: { role: persona.role, full_name: `Test ${persona.label}` },
  });

  if (createError) throw new Error(`create user failed: ${createError.message}`);
  if (!createData?.user) throw new Error('create user returned no user');

  await upsertProfile(createData.user.id, persona);
  return { status: 'created', userId: createData.user.id };
}

async function main() {
  console.log('═══════════════════════════════════════════════════════════════');
  console.log('  ForgeCircle — Create/Reset Founder QA Test Accounts (Admin)');
  console.log('═══════════════════════════════════════════════════════════════');
  console.log(`  Supabase URL: ${supabaseUrl}`);
  console.log(`  Test password: ${TEST_PASSWORD}`);
  console.log(`  Personas: ${PERSONAS.length}`);
  console.log('───────────────────────────────────────────────────────────────');

  let created = 0;
  let updated = 0;
  let failed = 0;

  for (const persona of PERSONAS) {
    try {
      const result = await ensureUser(persona);
      console.log(`  ${result.status === 'created' ? '✓ Created' : '↻ Updated'}  ${persona.label} (${persona.email})`);
      if (result.status === 'created') created++;
      else updated++;
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      console.log(`  ✕ Failed  ${persona.label}: ${message}`);
      failed++;
    }
  }

  console.log('───────────────────────────────────────────────────────────────');
  console.log(`  Created: ${created}  |  Updated: ${updated}  |  Failed: ${failed}`);
  console.log('═══════════════════════════════════════════════════════════════');

  if (failed > 0) process.exit(1);
}

main();
