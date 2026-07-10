/**
 * ForgeCircle Comprehensive Test - Base Utilities
 * 
 * Provides Supabase client creation, user sign-in, and test result tracking
 * for all role-based testing.
 */

import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3QiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68';
const TEST_PASSWORD = 'ForgeCircleTest2026!';

export const TEST_ACCOUNTS = {
  super_admin_1: 'sa1.test@forgecircle.in',
  super_admin_2: 'sa2.test@forgecircle.in',
  admin_1: 'ad1.test@forgecircle.in',
  admin_2: 'ad2.test@forgecircle.in',
  alumni_1: 'al1.test@forgecircle.in',
  alumni_2: 'al2.test@forgecircle.in',
  student_1: 'st1.test@forgecircle.in',
  student_2: 'st2.test@forgecircle.in',
  employer_1: 'em1.test@forgecircle.in',
  employer_2: 'em2.test@forgecircle.in',
  placement_1: 'po1.test@forgecircle.in',
  placement_2: 'po2.test@forgecircle.in',
  tenant_admin: 'connect@forgeash.in',
};

export const ROLE_LABELS = {
  super_admin_1: 'Super Admin (Forward)',
  super_admin_2: 'Super Admin (Reverse)',
  admin_1: 'Admin (Forward)',
  admin_2: 'Admin (Reverse)',
  alumni_1: 'Alumni (Forward)',
  alumni_2: 'Alumni (Reverse)',
  student_1: 'Student (Forward)',
  student_2: 'Student (Reverse)',
  employer_1: 'Employer (Forward)',
  employer_2: 'Employer (Reverse)',
  placement_1: 'Placement Officer (Forward)',
  placement_2: 'Placement Officer (Reverse)',
  tenant_admin: 'Tenant Admin (connect@forgeash.in)',
};

const results = [];
let currentRole = '';
let currentPhase = '';

export function setPhase(phase) {
  currentPhase = phase;
}

export function setResult(role, test, status, details) {
  results.push({ phase: currentPhase, role, test, status, details, timestamp: new Date().toISOString() });
}

export function getResults() {
  return results;
}

export function printSummary() {
  const passed = results.filter(r => r.status === 'PASS').length;
  const failed = results.filter(r => r.status === 'FAIL').length;
  const blocked = results.filter(r => r.status === 'BLOCKED').length;
  const warnings = results.filter(r => r.status === 'WARN').length;
  
  console.log('\n' + '='.repeat(80));
  console.log('TEST SUMMARY');
  console.log('='.repeat(80));
  console.log(`Total: ${results.length} | PASS: ${passed} | FAIL: ${failed} | BLOCKED: ${blocked} | WARN: ${warnings}`);
  console.log('='.repeat(80));
  
  // Group by phase
  const phases = [...new Set(results.map(r => r.phase))];
  for (const phase of phases) {
    const phaseResults = results.filter(r => r.phase === phase);
    const phasePassed = phaseResults.filter(r => r.status === 'PASS').length;
    const phaseFailed = phaseResults.filter(r => r.status === 'FAIL').length;
    const phaseBlocked = phaseResults.filter(r => r.status === 'BLOCKED').length;
    console.log(`\n${phase}: ${phaseResults.length} tests | PASS: ${phasePassed} | FAIL: ${phaseFailed} | BLOCKED: ${phaseBlocked}`);
    
    // Show failures
    const failures = phaseResults.filter(r => r.status === 'FAIL' || r.status === 'BLOCKED');
    for (const f of failures) {
      console.log(`  [${f.status}] ${f.role}: ${f.test} - ${f.details}`);
    }
  }
}

export async function signInAs(accountKey) {
  const email = TEST_ACCOUNTS[accountKey];
  if (!email) throw new Error(`Unknown account: ${accountKey}`);
  
  const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
    auth: { persistSession: false, autoRefreshToken: false }
  });
  
  const { data, error } = await supabase.auth.signInWithPassword({
    email,
    password: TEST_PASSWORD,
  });
  
  if (error) {
    return { supabase, error, user: null, profile: null };
  }
  
  // Fetch profile
  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('*')
    .eq('id', data.user.id)
    .single();
  
  return { supabase, error: null, user: data.user, profile: profileError ? null : profile };
}

export async function signOut(supabase) {
  if (supabase) {
    await supabase.auth.signOut();
  }
}

export async function testRLS(supabase, tableName, operation, filter = null) {
  try {
    let query = supabase.from(tableName);
    
    if (operation === 'SELECT') {
      query = query.select('*').limit(10);
      if (filter) query = filter(query);
      const { data, error } = await query;
      return { success: !error, data, error, count: data ? data.length : 0 };
    } else if (operation === 'INSERT') {
      // Placeholder - specific tests will provide data
      return { success: false, error: 'INSERT requires specific data' };
    }
    
    return { success: false, error: `Unknown operation: ${operation}` };
  } catch (err) {
    return { success: false, error: err.message };
  }
}

export function logTest(role, testName, status, details = '') {
  const label = ROLE_LABELS[role] || role;
  const icon = status === 'PASS' ? '[PASS]' : status === 'FAIL' ? '[FAIL]' : status === 'BLOCKED' ? '[BLOCK]' : '[WARN]';
  console.log(`${icon} ${label}: ${testName}${details ? ' - ' + details : ''}`);
  setResult(label, testName, status, details);
}
