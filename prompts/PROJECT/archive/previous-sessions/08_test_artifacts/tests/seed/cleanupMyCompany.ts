/**
 * Cleanup "My Company" from database
 * 
 * This script removes the default "My Company" entry that causes
 * duplicate key errors during E2E seeding.
 * 
 * Run with: npx ts-node tests/seed/cleanupMyCompany.ts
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

async function cleanupMyCompany() {
  console.log('========================================');
  console.log('Renaming "My Company" to avoid conflicts');
  console.log('========================================\n');

  // Check if "My Company" exists
  const { data: companies, error: fetchError } = await supabase
    .from('companies')
    .select('id, name, created_by')
    .eq('name', 'My Company');

  if (fetchError) {
    console.error('Error fetching companies:', fetchError);
    process.exit(1);
  }

  if (!companies || companies.length === 0) {
    console.log('✓ No "My Company" found in database');
    return;
  }

  console.log(`Found ${companies.length} "My Company" entries:`);
  companies.forEach((c: any) => {
    console.log(`  - ID: ${c.id}, Created by: ${c.created_by}`);
  });

  // Rename "My Company" to "My Company (Legacy)" to avoid conflicts
  const { error: updateError } = await supabase
    .from('companies')
    .update({ name: 'My Company (Legacy)' })
    .eq('name', 'My Company');

  if (updateError) {
    console.error('Error renaming "My Company":', updateError);
    console.log('\n⚠️  Cannot rename "My Company" due to RLS/trigger restrictions.');
    console.log('   Please rename it manually in Supabase SQL Editor:');
    console.log(`   UPDATE public.companies SET name = 'My Company (Legacy)' WHERE name = 'My Company';`);
    process.exit(1);
  }

  console.log(`\n✓ Renamed ${companies.length} "My Company" entries to "My Company (Legacy)"`);
  console.log('\n========================================');
  console.log('Cleanup Complete');
  console.log('========================================');
}

cleanupMyCompany().catch(console.error);
