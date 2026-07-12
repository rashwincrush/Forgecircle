/**
 * seed-founder-test-accounts.ts
 *
 * Seeds canonical test accounts for the Founder QA Cockpit.
 * Creates Supabase Auth users + profiles for each persona defined in
 * personas.config.js.
 *
 * USAGE:
 *   cd apps/legacy
 *   npx tsx scripts/seed-founder-test-accounts.ts
 *
 * PREREQUISITES:
 *   - REACT_APP_SUPABASE_URL and REACT_APP_SUPABASE_ANON_KEY in .env.development
 *   - The script uses the Supabase JS client (same as the app)
 *   - Run this against your DEV/STAGING Supabase project only
 *
 * WHAT IT DOES:
 *   1. For each persona in PERSONAS config:
 *      a. Check if a user with that email already exists
 *      b. If not, create the auth user via supabase.auth.signUp()
 *      c. Upsert a profile row with the correct role/tenant/approval state
 *   2. Prints a summary of what was created/skipped
 *
 * SAFETY:
 *   - Idempotent — safe to run multiple times
 *   - Never deletes or overwrites existing users
 *   - Only creates missing accounts
 */

import { createClient } from '@supabase/supabase-js';

// ─── Load env ──────────────────────────────────────────────────────────
const supabaseUrl = process.env.REACT_APP_SUPABASE_URL;
const supabaseKey = process.env.REACT_APP_SUPABASE_ANON_KEY || process.env.REACT_APP_SUPABASE_KEY;

if (!supabaseUrl || !supabaseKey) {
  console.error('❌ Missing REACT_APP_SUPABASE_URL or REACT_APP_SUPABASE_ANON_KEY');
  console.error('   Ensure .env.development is populated.');
  process.exit(1);
}

const supabase = createClient(supabaseUrl, supabaseKey, {
  auth: { autoRefreshToken: false, persistSession: false },
});

// ─── Persona definitions (must match personas.config.js) ───────────────
// Password is read from env only — no hardcoded fallback in source.
// Set FOUNDER_TEST_PASSWORD in your .env.development or shell environment.
const TEST_PASSWORD = process.env.FOUNDER_TEST_PASSWORD || process.env.REACT_APP_FOUNDER_TEST_PASSWORD;
if (!TEST_PASSWORD) {
  console.error('❌ Missing FOUNDER_TEST_PASSWORD env variable.');
  console.error('   Set it in .env.development or export it in your shell.');
  console.error('   Do NOT hardcode a fallback in source — this caused a P0 credential exposure.');
  process.exit(1);
}
const DEFAULT_TENANT = '00000000-0000-0000-0000-000000000001';

interface Persona {
  id: string;
  label: string;
  email: string;
  role: string;
  tenantId: string;
  tenantLabel: string;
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
    tenantLabel: 'Default Institution',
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
    tenantLabel: 'Default Institution',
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
    tenantLabel: 'Default Institution',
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
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
  },
  {
    id: 'admin',
    label: 'Admin',
    email: 'test+admin@forgecircle.dev',
    role: 'admin',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
  },
  {
    id: 'super_admin',
    label: 'Super Admin',
    email: 'test+superadmin@forgecircle.dev',
    role: 'super_admin',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'enterprise',
  },
  {
    id: 'pending-employer',
    label: 'Pending Employer',
    email: 'test+pending-employer@forgecircle.dev',
    role: 'employer',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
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
    tenantLabel: 'Default Institution',
    approvalStatus: 'rejected',
    plan: 'starter',
    graduationYear: '2025',
  },
];

// ─── Seeding Logic ─────────────────────────────────────────────────────

async function signInOrCreate(email: string, persona: Persona): Promise<{ status: string; userId?: string }> {
  // Try to sign in with the test password — if it works, user exists with correct password
  const { data, error } = await supabase.auth.signInWithPassword({
    email,
    password: TEST_PASSWORD,
  });
  if (data?.user) {
    // Sign out immediately
    await supabase.auth.signOut();
    return { status: 'exists', userId: data.user.id };
  }

  // If sign-in failed, the account either:
  //   (a) does not exist, or
  //   (b) exists with a different password.
  // Supabase returns the same ambiguous error for both.
  // Try signUp: if it succeeds, the account did not exist and is now created.
  // If signUp fails with "User already registered", the account exists with a different password.
  const { data: signUpData, error: signUpError } = await supabase.auth.signUp({
    email,
    password: TEST_PASSWORD,
    options: {
      data: {
        role: persona.role,
        full_name: `Test ${persona.label}`,
      },
    },
  });

  if (signUpData?.user) {
    return { status: 'created', userId: signUpData.user.id };
  }

  if (signUpError?.message?.includes('already registered') || signUpError?.code === 'user_already_exists') {
    return { status: 'skipped_different_password' };
  }

  // Some other signUp error — surface it
  throw new Error(signUpError?.message || 'signUp failed with no error details');
}

async function seedPersona(persona: Persona): Promise<{ status: string; userId?: string; error?: string }> {
  console.log(`\n  Processing: ${persona.label} (${persona.email})`);

  // 1. Sign in (if password matches) or create via signUp
  let result;
  try {
    result = await signInOrCreate(persona.email, persona);
  } catch (err: any) {
    console.log(`  ✕ Failed to create/auth user: ${err.message}`);
    return { status: 'error', error: err.message };
  }

  if (result.status === 'skipped_different_password') {
    console.log(`  ⚠️  User exists with different password. Skipping. Update password in Supabase Studio to: ${TEST_PASSWORD}`);
    return { status: 'skipped_different_password' };
  }

  if (result.status === 'exists') {
    console.log(`  ✓ User already exists (ID: ${result.userId}). Upserting profile...`);
  } else if (result.status === 'created') {
    console.log(`  ✓ Created auth user (ID: ${result.userId})`);
  }

  // 2. Upsert profile
  await upsertProfile(result.userId!, persona);

  return result;
}

async function upsertProfile(userId: string, persona: Persona): Promise<void> {
  // Match the live profiles schema. is_profile_complete is GENERATED ALWAYS,
  // so we must populate every column it checks:
  //   email, first_name, last_name, graduation_year, degree_program,
  //   current_job_title, company_name, avatar_url
  const profileData: Record<string, unknown> = {
    id: userId,
    email: persona.email,
    role: persona.role,
    first_name: 'Test',
    last_name: persona.label,
    full_name: `Test ${persona.label}`,
    graduation_year: persona.graduationYear ? parseInt(persona.graduationYear, 10) : 2020,
    degree_program: 'B.Tech',
    current_job_title: persona.companyName ? 'Hiring Manager' : 'Software Engineer',
    company_name: persona.companyName || 'ForgeCircle Test Co',
    avatar_url: 'https://ui-avatars.com/api/?name=Test&background=random',
    approval_status: persona.approvalStatus,
    is_approved: persona.approvalStatus === 'approved',
    alumni_verification_status: persona.approvalStatus === 'approved' ? 'approved' : persona.approvalStatus,
    is_admin: persona.role === 'admin' || persona.role === 'super_admin',
    plan: persona.plan,
    verified: persona.approvalStatus === 'approved',
  };

  const { error: profileError } = await supabase
    .from('profiles')
    .upsert(profileData, { onConflict: 'id' });

  if (profileError) {
    console.log(`  ⚠️  Profile upsert warning: ${profileError.message}`);
    console.log(`     The auth user was created. You may need to manually set the profile in Supabase Studio.`);
  } else {
    console.log(`  ✓ Profile upserted (role: ${persona.role}, approval: ${persona.approvalStatus})`);
  }
}

// ─── Main ──────────────────────────────────────────────────────────────

async function main() {
  console.log('═══════════════════════════════════════════════════════════════');
  console.log('  ForgeCircle — Founder QA Cockpit Test Account Seeder');
  console.log('═══════════════════════════════════════════════════════════════');
  console.log(`  Supabase URL: ${supabaseUrl}`);
  console.log(`  Test password: ${TEST_PASSWORD}`);
  console.log(`  Personas to seed: ${PERSONAS.length}`);
  console.log('───────────────────────────────────────────────────────────────');

  const results: Record<string, { status: string; error?: string }> = {};

  for (const persona of PERSONAS) {
    const result = await seedPersona(persona);
    results[persona.id] = result;
  }

  // ─── Summary ────────────────────────────────────────────────────────
  console.log('\n═══════════════════════════════════════════════════════════════');
  console.log('  SUMMARY');
  console.log('═══════════════════════════════════════════════════════════════');

  let created = 0, exists = 0, errors = 0, skipped = 0;
  for (const [id, result] of Object.entries(results)) {
    const icon = result.status === 'created' ? '✓' : result.status === 'exists' ? '✓' : result.status === 'error' ? '✕' : '⚠';
    console.log(`  ${icon} ${id.padEnd(22)} ${result.status}${result.error ? ` — ${result.error}` : ''}`);
    if (result.status === 'created') created++;
    else if (result.status === 'exists') exists++;
    else if (result.status === 'error') errors++;
    else skipped++;
  }

  console.log('───────────────────────────────────────────────────────────────');
  console.log(`  Created: ${created}  |  Already existed: ${exists}  |  Skipped: ${skipped}  |  Errors: ${errors}`);
  console.log('');

  if (errors > 0) {
    console.log('  ⚠️  Some accounts failed to seed. Check errors above.');
    console.log('     Common causes:');
    console.log('     - Email confirmation required (check Supabase Auth settings)');
    console.log('     - Rate limiting (wait and retry)');
    console.log('     - RLS blocking profile inserts (run as service role)');
    process.exit(1);
  }

  console.log('  ✅ All test accounts ready!');
  console.log('');
  console.log('  Next steps:');
  console.log('  1. Log in to ForgeCircle as super_admin');
  console.log('  2. Navigate to /founder-cockpit');
  console.log('  3. Click any persona to start roleplaying');
  console.log('');
  console.log('  ⚠️  If email confirmation is enabled, confirm the test accounts');
  console.log('     in Supabase Studio → Authentication → Users.');
  console.log('');
}

main().catch((err) => {
  console.error('Fatal error:', err);
  process.exit(1);
});
