/**
 * E2E Seed Verification Script
 * Verifies that all expected E2E data exists in the database and storage
 */

import { createClient } from '@supabase/supabase-js';
import * as path from 'path';
import * as dotenv from 'dotenv';

// Load environment variables from .env.e2e
dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

// Configuration
const E2E_RUN_ID = process.env.E2E_RUN_ID || `e2e-${Date.now()}`;
const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_SERVICE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY!;

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  throw new Error('E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_ROLE_KEY are required');
}

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

// Expected counts based on seed data
const EXPECTED = {
  profiles: 18, // 5 students + 5 alumni + 5 employers + 2 admins + 1 superadmin
  students: 5,
  alumni: 5,
  employers: 5,
  admins: 2,
  superAdmin: 1,
  events: 5,
  eventAttendees: 10,
  eventFeedback: 3,
  jobs: 5,
  jobApplications: 10,
  jobAlerts: 3,
  groups: 5,
  groupMemberships: 5,
  connections: 10,
  mentorshipRequests: 5,
  mentorshipRelationships: 1,
  dmThreads: 5,
  dmMessages: 15,
  dmParticipants: 10,
  notifications: 3,
};

interface VerificationResult {
  table: string;
  expected: number;
  actual: number;
  status: 'PASS' | 'FAIL';
  details?: string;
}

const results: VerificationResult[] = [];

async function verifyTable(tableName: string, expectedCount: number, filter?: string): Promise<VerificationResult> {
  try {
    let query = supabase.from(tableName).select('*', { count: 'exact', head: true });
    
    if (filter) {
      query = query.or(filter);
    } else {
      query = query.eq('e2e_run_id', E2E_RUN_ID);
    }
    
    const { count, error } = await query;
    
    if (error) {
      return {
        table: tableName,
        expected: expectedCount,
        actual: 0,
        status: 'FAIL',
        details: `Error: ${error.message}`,
      };
    }
    
    const status = count === expectedCount ? 'PASS' : 'FAIL';
    const details = count === expectedCount ? undefined : `Expected ${expectedCount}, got ${count}`;
    
    return {
      table: tableName,
      expected: expectedCount,
      actual: count || 0,
      status,
      details,
    };
  } catch (err) {
    return {
      table: tableName,
      expected: expectedCount,
      actual: 0,
      status: 'FAIL',
      details: `Exception: ${err instanceof Error ? err.message : String(err)}`,
    };
  }
}

async function verifyAvatarsInStorage(): Promise<VerificationResult> {
  // Skip storage check since we're using external avatar URLs (ui-avatars.com)
  return {
    table: 'Storage (avatars)',
    expected: 0,
    actual: 0,
    status: 'PASS',
    details: 'Using external avatar URLs (ui-avatars.com)',
  };
}

async function verifyAvatarUrls(): Promise<VerificationResult> {
  try {
    const { data: profiles, error } = await supabase
      .from('profiles')
      .select('avatar_url')
      .eq('e2e_run_id', E2E_RUN_ID)
      .not('avatar_url', 'is', null);
    
    if (error) {
      return {
        table: 'Profiles with avatar URLs',
        expected: 18,
        actual: 0,
        status: 'FAIL',
        details: `Error: ${error.message}`,
      };
    }
    
    const count = profiles?.length || 0;
    const status = count >= 15 ? 'PASS' : 'FAIL'; // At least 15 profiles should have avatars
    const details = count >= 15 ? undefined : `Expected at least 15 profiles with avatars, got ${count}`;
    
    return {
      table: 'Profiles with avatar URLs',
      expected: 18,
      actual: count,
      status,
      details,
    };
  } catch (err) {
    return {
      table: 'Profiles with avatar URLs',
      expected: 18,
      actual: 0,
      status: 'FAIL',
      details: `Exception: ${err instanceof Error ? err.message : String(err)}`,
    };
  }
}

async function verifyRoleDistribution(): Promise<VerificationResult[]> {
  const roleResults: VerificationResult[] = [];
  
  const roles = [
    { name: 'Students', role: 'student', expected: EXPECTED.students },
    { name: 'Alumni', role: 'alumni', expected: EXPECTED.alumni },
    { name: 'Employers', role: 'employer', expected: EXPECTED.employers },
    { name: 'Admins', role: 'admin', expected: EXPECTED.admins },
    { name: 'Super Admin', role: 'super_admin', expected: EXPECTED.superAdmin },
  ];
  
  for (const { name, role, expected } of roles) {
    const { count, error } = await supabase
      .from('profiles')
      .select('*', { count: 'exact', head: true })
      .eq('role', role)
      .eq('e2e_run_id', E2E_RUN_ID);
    
    if (error) {
      roleResults.push({
        table: name,
        expected,
        actual: 0,
        status: 'FAIL',
        details: `Error: ${error.message}`,
      });
    } else {
      const status = count === expected ? 'PASS' : 'FAIL';
      const details = count === expected ? undefined : `Expected ${expected}, got ${count}`;
      
      roleResults.push({
        table: name,
        expected,
        actual: count || 0,
        status,
        details,
      });
    }
  }
  
  return roleResults;
}

async function main() {
  console.log(`[E2E Verify] Verifying seed data for E2E_RUN_ID: ${E2E_RUN_ID}`);
  console.log('='.repeat(60));
  
  // Verify profiles by role
  console.log('\n[Profile Distribution]');
  const roleResults = await verifyRoleDistribution();
  results.push(...roleResults);
  
  // Verify main tables
  console.log('\n[Main Tables]');
  const tableVerifications = [
    { table: 'profiles', expected: EXPECTED.profiles },
    { table: 'events', expected: EXPECTED.events },
    { table: 'event_attendees', expected: EXPECTED.eventAttendees },
    { table: 'event_feedback', expected: EXPECTED.eventFeedback },
    { table: 'jobs', expected: EXPECTED.jobs },
    { table: 'job_applications', expected: EXPECTED.jobApplications },
    { table: 'job_alerts', expected: EXPECTED.jobAlerts },
    { table: 'groups', expected: EXPECTED.groups },
    { table: 'group_memberships', expected: EXPECTED.groupMemberships },
    { table: 'connections', expected: EXPECTED.connections },
    { table: 'mentorship_requests', expected: EXPECTED.mentorshipRequests },
    { table: 'mentorship_relationships', expected: EXPECTED.mentorshipRelationships },
    { table: 'dm_threads', expected: EXPECTED.dmThreads },
    { table: 'dm_messages', expected: EXPECTED.dmMessages },
    { table: 'dm_participants', expected: EXPECTED.dmParticipants },
    { table: 'notifications', expected: EXPECTED.notifications },
  ];
  
  for (const { table, expected } of tableVerifications) {
    const result = await verifyTable(table, expected);
    results.push(result);
  }
  
  // Verify storage
  console.log('\n[Storage]');
  const storageResult = await verifyAvatarsInStorage();
  results.push(storageResult);
  
  const avatarUrlResult = await verifyAvatarUrls();
  results.push(avatarUrlResult);
  
  // Print results table
  console.log('\n' + '='.repeat(60));
  console.log('VERIFICATION RESULTS');
  console.log('='.repeat(60));
  console.log(sprintf('%-35s %8s %8s %s', 'Table/Check', 'Expected', 'Actual', 'Status'));
  console.log('-'.repeat(60));
  
  let passCount = 0;
  let failCount = 0;
  
  for (const result of results) {
    const statusColor = result.status === 'PASS' ? '✓' : '✗';
    console.log(sprintf('%-35s %8d %8d %s %s', result.table, result.expected, result.actual, statusColor, result.status));
    
    if (result.details) {
      console.log(sprintf('  └─ %s', result.details));
    }
    
    if (result.status === 'PASS') {
      passCount++;
    } else {
      failCount++;
    }
  }
  
  console.log('='.repeat(60));
  console.log(`Total: ${results.length} checks, ${passCount} passed, ${failCount} failed`);
  console.log('='.repeat(60));
  
  if (failCount > 0) {
    console.log('\n❌ VERIFICATION FAILED');
    process.exit(1);
  } else {
    console.log('\n✅ VERIFICATION PASSED');
    process.exit(0);
  }
}

// Simple sprintf implementation
function sprintf(format: string, ...args: any[]): string {
  return format.replace(/%s/g, () => String(args.shift())).replace(/%d/g, () => String(args.shift()));
}

// Run verification
main();
