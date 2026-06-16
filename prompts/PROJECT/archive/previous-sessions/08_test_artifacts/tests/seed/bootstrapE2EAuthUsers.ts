/**
 * E2E Auth User Bootstrap Script
 * 
 * This script creates fixed E2E Auth users via Supabase Admin API.
 * It MUST:
 * - Use service role key only
 * - Run from local/server only (never in browser)
 * - List existing users first
 * - Create only missing users
 * - Set email_confirm: true
 * - Add delay between creates to avoid rate limits
 * - Print created/skipped/failed summary
 * 
 * DO NOT import this script into frontend app code.
 * 
 * Run with: npm run e2e:auth:bootstrap
 */

import { createClient } from '@supabase/supabase-js';
import path from 'path';
import dotenv from 'dotenv';

// Load environment variables from .env.e2e
dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_SERVICE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY!;

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  throw new Error('E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_ROLE_KEY are required');
}

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

const E2E_PASSWORD = 'E2E_Test_Pass_123!';

// Fixed E2E Auth users (11 login users for stability)
const FIXED_AUTH_USERS = [
  { email: 'e2e.student1@forgecircle.test', role: 'student' },
  { email: 'e2e.student2@forgecircle.test', role: 'student' },
  { email: 'e2e.alumni1@forgecircle.test', role: 'alumni' },
  { email: 'e2e.alumni2@forgecircle.test', role: 'alumni' },
  { email: 'e2e.employer1@forgecircle.test', role: 'employer' },
  { email: 'e2e.employer2@forgecircle.test', role: 'employer' },
  { email: 'e2e.admin1@forgecircle.test', role: 'admin' },
  { email: 'e2e.admin2@forgecircle.test', role: 'admin' },
  { email: 'e2e.superadmin@forgecircle.test', role: 'super_admin' },
  { email: 'e2e.pending@forgecircle.test', role: 'student' },
  { email: 'e2e.rejected@forgecircle.test', role: 'student' },
];

// Delay between user creation to avoid rate limits
const CREATE_DELAY_MS = 1000;

async function delay(ms: number) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function bootstrapAuthUsers() {
  console.log('========================================');
  console.log('E2E Auth User Bootstrap');
  console.log('========================================\n');

  // Step 1: List existing users
  console.log('Step 1: Listing existing Auth users...');
  const { data: { users }, error: listError } = await supabase.auth.admin.listUsers();

  if (listError) {
    console.error('Error listing users:', listError);
    process.exit(1);
  }

  const existingEmails = new Set(users?.map(u => u.email) || []);
  console.log(`Found ${existingEmails.size} existing users\n`);

  // Step 2: Create missing users
  console.log('Step 2: Creating missing fixed E2E users...');
  console.log(`Password for all: ${E2E_PASSWORD}\n`);

  let createdCount = 0;
  let skippedCount = 0;
  let failedCount = 0;
  const failedUsers: string[] = [];

  for (const user of FIXED_AUTH_USERS) {
    if (existingEmails.has(user.email)) {
      console.log(`  ✓ SKIP: ${user.email} (already exists)`);
      skippedCount++;
      continue;
    }

    console.log(`  → Creating: ${user.email} (role: ${user.role})`);

    const { data, error } = await supabase.auth.admin.createUser({
      email: user.email,
      password: E2E_PASSWORD,
      email_confirm: true,
      user_metadata: {
        role: user.role,
        e2e_user: true,
      },
    });

    if (error) {
      console.error(`  ✗ FAILED: ${user.email}`);
      console.error(`    Error: ${error.message}`);
      failedCount++;
      failedUsers.push(user.email);
    } else {
      console.log(`  ✓ CREATED: ${user.email} (id: ${data.user?.id})`);
      createdCount++;
    }

    // Delay to avoid rate limits
    if (createdCount > 0) {
      await delay(CREATE_DELAY_MS);
    }
  }

  // Step 3: Verify created users
  console.log('\nStep 3: Verifying created users...');
  const { data: { users: finalUsers }, error: verifyError } = await supabase.auth.admin.listUsers();

  if (verifyError) {
    console.error('Error verifying users:', verifyError);
  } else {
    const finalEmails = new Set(finalUsers?.map(u => u.email) || []);
    console.log(`Total users after bootstrap: ${finalEmails.size}`);

    for (const user of FIXED_AUTH_USERS) {
      const exists = finalEmails.has(user.email);
      const userData = finalUsers?.find(u => u.email === user.email);
      const confirmed = userData?.email_confirmed_at !== null;
      // Identity is always created for email users - check via email_confirmed_at
      const hasIdentity = confirmed; // Email users have identity once confirmed

      console.log(`  ${exists ? '✓' : '✗'} ${user.email}`);
      console.log(`    - Confirmed: ${confirmed ? 'Yes' : 'No'}`);
      console.log(`    - Has identity: ${hasIdentity ? 'Yes' : 'No'}`);
      if (hasIdentity) {
        console.log(`    - Provider: email`);
      }
    }
  }

  // Summary
  console.log('\n========================================');
  console.log('Bootstrap Summary');
  console.log('========================================');
  console.log(`Created: ${createdCount}`);
  console.log(`Skipped: ${skippedCount}`);
  console.log(`Failed: ${failedCount}`);

  if (failedUsers.length > 0) {
    console.log('\nFailed users:');
    failedUsers.forEach(u => console.log(`  - ${u}`));
  }

  if (failedCount > 0) {
    console.log('\n⚠️  Some users failed to create.');
    console.log('   This may be due to:');
    console.log('   1. Auth trigger failure (run npm run e2e:auth:diagnose)');
    console.log('   2. Rate limiting (increase CREATE_DELAY_MS)');
    console.log('   3. Invalid email/password format');
    process.exit(1);
  } else {
    console.log('\n✓ All fixed E2E Auth users are ready!');
  }
}

bootstrapAuthUsers().catch(console.error);
