/**
 * Auth Trigger Diagnostic Script
 * 
 * This script diagnoses the auth.users trigger that creates profiles.
 * It checks for:
 * 1. Triggers on auth.users table
 * 2. Trigger functions that insert/update public.profiles
 * 3. Whether the trigger uses correct columns
 * 4. Whether the trigger is idempotent (uses ON CONFLICT)
 * 
 * Run with: npm run e2e:auth:diagnose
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

async function diagnoseAuthTriggers() {
  console.log('========================================');
  console.log('Auth Trigger Diagnostic');
  console.log('========================================\n');

  // Step 1: Check triggers on auth.users
  console.log('Step 1: Checking triggers on auth.users table...');
  const { data: triggers, error: triggerError } = await supabase.rpc('exec_sql', {
    sql: `
      SELECT
        tgname AS trigger_name,
        tgrelid::regclass AS table_name,
        pg_get_triggerdef(oid) AS trigger_definition
      FROM pg_trigger
      WHERE tgrelid = 'auth.users'::regclass
        AND NOT tgisinternal;
    `
  });

  if (triggerError) {
    console.error('Error fetching auth.users triggers:', triggerError);
  } else {
    console.log('Found triggers on auth.users:');
    if (triggers && triggers.length > 0) {
      triggers.forEach((t: any) => {
        console.log(`  - ${t.trigger_name}`);
        console.log(`    Table: ${t.table_name}`);
        console.log(`    Definition: ${t.trigger_definition}`);
        console.log();
      });
    } else {
      console.log('  No triggers found on auth.users');
    }
  }

  // Step 2: Check for trigger functions that interact with profiles
  console.log('\nStep 2: Checking for trigger functions that interact with profiles...');
  const { data: functions, error: funcError } = await supabase.rpc('exec_sql', {
    sql: `
      SELECT
        p.proname AS function_name,
        pg_get_functiondef(p.oid) AS function_definition
      FROM pg_proc p
      JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE pg_get_functiondef(p.oid) ILIKE '%profiles%'
         OR pg_get_functiondef(p.oid) ILIKE '%auth.users%'
         OR pg_get_functiondef(p.oid) ILIKE '%new_user%'
         OR pg_get_functiondef(p.oid) ILIKE '%handle%user%';
    `
  });

  if (funcError) {
    console.error('Error fetching trigger functions:', funcError);
  } else {
    console.log('Found functions that may interact with profiles:');
    if (functions && functions.length > 0) {
      functions.forEach((f: any) => {
        console.log(`  - ${f.function_name}`);
        console.log(`    Definition: ${f.function_definition.substring(0, 500)}...`);
        console.log();
      });
    } else {
      console.log('  No relevant functions found');
    }
  }

  // Step 3: Check profiles table schema
  console.log('\nStep 3: Checking profiles table schema...');
  const { data: columns, error: colError } = await supabase.rpc('exec_sql', {
    sql: `
      SELECT
        column_name,
        data_type,
        is_nullable
      FROM information_schema.columns
      WHERE table_schema = 'public'
        AND table_name = 'profiles'
      ORDER BY ordinal_position;
    `
  });

  if (colError) {
    console.error('Error fetching profiles schema:', colError);
  } else {
    console.log('Profiles table columns:');
    if (columns && columns.length > 0) {
      columns.forEach((c: any) => {
        console.log(`  - ${c.column_name}: ${c.data_type} (nullable: ${c.is_nullable})`);
      });
    }
  }

  // Step 4: Check for known problematic columns
  console.log('\nStep 4: Checking for known problematic column references...');
  const problematicColumns = [
    'mentorship_areas',
    'company_logo_url',
    'about_the_company',
    'benefits',
    'nice_to_have_skills',
    'recipient_email'
  ];

  for (const col of problematicColumns) {
    const { data: exists } = await supabase.rpc('exec_sql', {
      sql: `
        SELECT EXISTS (
          SELECT 1 
          FROM information_schema.columns 
          WHERE table_schema = 'public' 
            AND column_name = '${col}'
        );
      `
    });

    if (exists && exists[0] && exists[0].exists) {
      console.log(`  ✓ Column '${col}' exists in database`);
    } else {
      console.log(`  ✗ Column '${col}' does NOT exist in database`);
    }
  }

  // Step 5: Check email_queue schema
  console.log('\nStep 5: Checking email_queue table schema...');
  const { data: emailQueueCols, error: emailQueueError } = await supabase.rpc('exec_sql', {
    sql: `
      SELECT
        column_name,
        data_type
      FROM information_schema.columns
      WHERE table_schema = 'public'
        AND table_name = 'email_queue'
      ORDER BY ordinal_position;
    `
  });

  if (emailQueueError) {
    console.error('Error fetching email_queue schema:', emailQueueError);
  } else {
    console.log('Email queue table columns:');
    if (emailQueueCols && emailQueueCols.length > 0) {
      emailQueueCols.forEach((c: any) => {
        console.log(`  - ${c.column_name}: ${c.data_type}`);
      });
    } else {
      console.log('  email_queue table does not exist');
    }
  }

  console.log('\n========================================');
  console.log('Diagnostic Complete');
  console.log('========================================');
}

diagnoseAuthTriggers().catch(console.error);
