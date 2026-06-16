/**
 * UAT Batch A Test User Setup Script
 *
 * Ensures test users exist in the correct states for Batch A (Auth & Role States) UAT.
 * Run with: npx ts-node tests/seed/uatSetupBatchA.ts
 */

import { createClient } from '@supabase/supabase-js';
import path from 'path';
import dotenv from 'dotenv';

dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_SERVICE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY!;

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  throw new Error('Missing E2E_SUPABASE_URL or E2E_SUPABASE_SERVICE_ROLE_KEY');
}

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

const E2E_PASSWORD = 'E2E_TestPassword_123!';

async function getOrCreateAuthUser(email: string, role: string) {
  const { data: { users }, error: listError } = await supabase.auth.admin.listUsers();
  if (listError) throw listError;

  const existing = users?.find(u => u.email === email);
  if (existing) {
    console.log(`  ✓ EXISTS: ${email} (${existing.id})`);
    return existing.id;
  }

  console.log(`  → Creating auth user: ${email}`);
  const { data, error } = await supabase.auth.admin.createUser({
    email,
    password: E2E_PASSWORD,
    email_confirm: true,
    user_metadata: { role },
  });
  if (error) {
    console.error(`  ✗ FAILED: ${email} — ${error.message}`);
    throw error;
  }
  console.log(`  ✓ CREATED: ${email} (${data.user?.id})`);
  return data.user!.id;
}

async function ensureProfile(userId: string, overrides: Record<string, any>) {
  const { data: existing } = await supabase
    .from('profiles')
    .select('id')
    .eq('id', userId)
    .maybeSingle();

  if (existing) {
    const { error } = await supabase.from('profiles').update(overrides).eq('id', userId);
    if (error) {
      console.error(`  ✗ Profile update failed for ${userId}: ${error.message}`);
      throw error;
    }
    console.log(`  ✓ Profile updated for ${userId}`);
  } else {
    const { error } = await supabase.from('profiles').insert({ id: userId, ...overrides });
    if (error) {
      console.error(`  ✗ Profile insert failed for ${userId}: ${error.message}`);
      throw error;
    }
    console.log(`  ✓ Profile created for ${userId}`);
  }
}

async function main() {
  console.log('========================================');
  console.log('UAT Batch A — Test User Setup');
  console.log('========================================\n');

  // 1. Pending student
  console.log('[1/4] Pending Student');
  const pendingId = await getOrCreateAuthUser('e2e.pending@forgecircle.test', 'student');
  await ensureProfile(pendingId, {
    email: 'e2e.pending@forgecircle.test',
    role: 'student',
    first_name: 'Pending',
    last_name: 'User',
    approval_status: 'pending',
    is_approved: false,
    alumni_verification_status: 'pending',
    account_type: 'student',
  });

  // 2. Rejected user
  console.log('[2/4] Rejected User');
  const rejectedId = await getOrCreateAuthUser('e2e.rejected@forgecircle.test', 'student');
  await ensureProfile(rejectedId, {
    email: 'e2e.rejected@forgecircle.test',
    role: 'student',
    first_name: 'Rejected',
    last_name: 'User',
    approval_status: 'rejected',
    is_approved: false,
    alumni_verification_status: 'rejected',
    rejection_reason: 'Test rejection for UAT purposes.',
    account_type: 'student',
  });

  // 3. Blocked user
  console.log('[3/4] Blocked User');
  const blockedId = await getOrCreateAuthUser('e2e.blocked@forgecircle.test', 'student');
  await ensureProfile(blockedId, {
    email: 'e2e.blocked@forgecircle.test',
    role: 'student',
    first_name: 'Blocked',
    last_name: 'User',
    approval_status: 'approved',
    is_approved: true,
    alumni_verification_status: 'approved',
    blocked_at: new Date().toISOString(),
    blocked_reason: 'UAT blocked user test account.',
    account_type: 'student',
  });

  // 4. Confirm approved users exist with correct profiles
  console.log('[4/4] Confirming approved users');
  const approvedUsers = [
    { email: 'e2e.student@forgecircle.test', role: 'student' },
    { email: 'e2e.alumni@forgecircle.test', role: 'alumni' },
    { email: 'e2e.employer@forgecircle.test', role: 'employer' },
    { email: 'e2e.admin@forgecircle.test', role: 'admin' },
    { email: 'e2e.superadmin@forgecircle.test', role: 'super_admin' },
  ];

  for (const u of approvedUsers) {
    const uid = await getOrCreateAuthUser(u.email, u.role);
    const { data: profile } = await supabase.from('profiles').select('id').eq('id', uid).maybeSingle();
    if (!profile) {
      await ensureProfile(uid, {
        email: u.email,
        role: u.role,
        first_name: u.role.charAt(0).toUpperCase() + u.role.slice(1),
        last_name: 'Test',
        approval_status: 'approved',
        is_approved: true,
        alumni_verification_status: 'approved',
        account_type: u.role,
      });
    }
  }

  console.log('\n========================================');
  console.log('Setup complete');
  console.log('========================================');
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
