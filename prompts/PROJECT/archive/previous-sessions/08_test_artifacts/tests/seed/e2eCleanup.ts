/**
 * E2E Cleanup Script
 * Removes all E2E test data from the database
 * Follows FORGECIRCLE_E2E_GOLDEN_DATA_CONTRACT.md
 *
 * Cleanup order (reverse dependency):
 * 1. Notifications
 * 2. dm_messages
 * 3. dm_participants
 * 4. dm_threads
 * 5. job_applications
 * 6. job_alerts
 * 7. job_alert_matches
 * 8. event_feedback
 * 9. event_attendees
 * 10. events
 * 11. mentorship_relationships
 * 12. mentorship_requests
 * 13. group_memberships
 * 14. groups
 * 15. connections
 * 16. profiles
 */

import { createClient } from '@supabase/supabase-js';
import * as path from 'path';
import * as dotenv from 'dotenv';

// Load environment variables from .env.e2e
dotenv.config({ path: path.join(__dirname, '../../.env.e2e') });

// Configuration
const E2E_RUN_ID = process.env.E2E_RUN_ID;
const SUPABASE_URL = process.env.E2E_SUPABASE_URL!;
const SUPABASE_SERVICE_KEY = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY!;

if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) {
  throw new Error('E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_ROLE_KEY are required');
}

if (!E2E_RUN_ID) {
  throw new Error('E2E_RUN_ID is required for safe cleanup');
}

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
  auth: { autoRefreshToken: false, persistSession: false },
});

// ============================================================================
// CLEANUP FUNCTIONS
// ============================================================================

async function cleanupNotifications() {
  console.log('[E2E Cleanup] Cleaning notifications...');
  const { count } = await supabase
    .from('notifications')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('notifications')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] notifications: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ notifications: deleted ${count || 0} records`);
}

async function cleanupDmMessages() {
  console.log('[E2E Cleanup] Cleaning dm_messages...');
  const { count } = await supabase
    .from('dm_messages')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('dm_messages')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] dm_messages: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ dm_messages: deleted ${count || 0} records`);
}

async function cleanupDmParticipants() {
  console.log('[E2E Cleanup] Cleaning dm_participants...');
  const { count } = await supabase
    .from('dm_participants')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('dm_participants')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] dm_participants: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ dm_participants: deleted ${count || 0} records`);
}

async function cleanupDmThreads() {
  console.log('[E2E Cleanup] Cleaning dm_threads...');
  const { count } = await supabase
    .from('dm_threads')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('dm_threads')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] dm_threads: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ dm_threads: deleted ${count || 0} records`);
}

async function cleanupJobApplications() {
  console.log('[E2E Cleanup] Cleaning job_applications...');
  const { count } = await supabase
    .from('job_applications')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('job_applications')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] job_applications: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ job_applications: deleted ${count || 0} records`);
}

async function cleanupJobAlerts() {
  console.log('[E2E Cleanup] Cleaning job_alerts...');
  const { count } = await supabase
    .from('job_alerts')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('job_alerts')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] job_alerts: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ job_alerts: deleted ${count || 0} records`);
}

async function cleanupJobAlertMatches() {
  console.log('[E2E Cleanup] Cleaning job_alert_matches...');
  // job_alert_matches doesn't have e2e_run_id, need to delete via job_alerts
  const { data: alerts } = await supabase
    .from('job_alerts')
    .select('id')
    .eq('e2e_run_id', E2E_RUN_ID);

  if (alerts && alerts.length > 0) {
    const alertIds = alerts.map((a) => a.id);
    const { count } = await supabase
      .from('job_alert_matches')
      .select('*', { count: 'exact', head: true })
      .in('job_alert_id', alertIds);
    const { error } = await supabase
      .from('job_alert_matches')
      .delete()
      .in('job_alert_id', alertIds);
    if (error) console.warn(`[E2E Cleanup] job_alert_matches: ${error.message}`);
    else console.log(`[E2E Cleanup] ✓ job_alert_matches: deleted ${count || 0} records`);
  } else {
    console.log('[E2E Cleanup] ✓ job_alert_matches: deleted 0 records (none found)');
  }
}

async function cleanupEventFeedback() {
  console.log('[E2E Cleanup] Cleaning event_feedback...');
  const { count } = await supabase
    .from('event_feedback')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('event_feedback')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] event_feedback: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ event_feedback: deleted ${count || 0} records`);
}

async function cleanupEventAttendees() {
  console.log('[E2E Cleanup] Cleaning event_attendees...');
  const { count } = await supabase
    .from('event_attendees')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('event_attendees')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] event_attendees: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ event_attendees: deleted ${count || 0} records`);
}

async function cleanupEvents() {
  console.log('[E2E Cleanup] Cleaning events...');
  const { count } = await supabase
    .from('events')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('events')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] events: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ events: deleted ${count || 0} records`);
}

async function cleanupMentorshipRelationships() {
  console.log('[E2E Cleanup] Cleaning mentorship_relationships...');
  const { count } = await supabase
    .from('mentorship_relationships')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('mentorship_relationships')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] mentorship_relationships: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ mentorship_relationships: deleted ${count || 0} records`);
}

async function cleanupMentorshipRequests() {
  console.log('[E2E Cleanup] Cleaning mentorship_requests...');
  const { count } = await supabase
    .from('mentorship_requests')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('mentorship_requests')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] mentorship_requests: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ mentorship_requests: deleted ${count || 0} records`);
}

async function cleanupGroupMemberships() {
  console.log('[E2E Cleanup] Cleaning group_memberships...');
  const { count } = await supabase
    .from('group_memberships')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('group_memberships')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] group_memberships: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ group_memberships: deleted ${count || 0} records`);
}

async function cleanupGroups() {
  console.log('[E2E Cleanup] Cleaning groups...');
  const { count } = await supabase
    .from('groups')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('groups')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] groups: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ groups: deleted ${count || 0} records`);
}

async function cleanupConnections() {
  console.log('[E2E Cleanup] Cleaning connections...');
  const { count } = await supabase
    .from('connections')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('connections')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] connections: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ connections: deleted ${count || 0} records`);
}

async function cleanupProfiles() {
  console.log('[E2E Cleanup] Cleaning profiles...');
  const { count } = await supabase
    .from('profiles')
    .select('*', { count: 'exact', head: true })
    .eq('e2e_run_id', E2E_RUN_ID);
  const { error } = await supabase
    .from('profiles')
    .delete()
    .eq('e2e_run_id', E2E_RUN_ID);
  if (error) console.warn(`[E2E Cleanup] profiles: ${error.message}`);
  else console.log(`[E2E Cleanup] ✓ profiles: deleted ${count || 0} records`);
}

async function cleanupAuthUsers() {
  console.log('[E2E Cleanup] Cleaning auth.users...');
  
  // Get all E2E profile IDs
  const { data: profiles, error: profileError } = await supabase
    .from('profiles')
    .select('id, email')
    .eq('e2e_run_id', E2E_RUN_ID);

  if (profileError) {
    console.warn(`[E2E Cleanup] Failed to fetch profiles for auth cleanup: ${profileError.message}`);
    return;
  }

  if (!profiles || profiles.length === 0) {
    console.log('[E2E Cleanup] ✓ auth.users cleaned (none found)');
    return;
  }

  // Delete auth users
  let deletedCount = 0;
  for (const profile of profiles) {
    try {
      const { error } = await supabase.auth.admin.deleteUser(profile.id);
      if (error) {
        console.warn(`[E2E Cleanup] Failed to delete auth user ${profile.email}: ${error.message}`);
      } else {
        deletedCount++;
      }
    } catch (err) {
      console.warn(`[E2E Cleanup] Error deleting auth user ${profile.email}:`, err);
    }
  }

  console.log(`[E2E Cleanup] ✓ auth.users cleaned (${deletedCount}/${profiles.length})`);
}

async function cleanupStorageAvatars() {
  console.log('[E2E Cleanup] Skipping Supabase Storage cleanup (using external avatar URLs)');
  console.log('[E2E Cleanup] ✓ Storage avatars skipped (using ui-avatars.com)');
}

// ============================================================================
// MAIN CLEANUP FUNCTION
// ============================================================================

async function main() {
  console.log(`[E2E Cleanup] Starting cleanup with E2E_RUN_ID: ${E2E_RUN_ID}`);
  console.log('[E2E Cleanup] This will delete all E2E test data tagged with this ID.');

  try {
    // Cleanup in dependency order
    await cleanupNotifications();
    await cleanupDmMessages();
    await cleanupDmParticipants();
    await cleanupDmThreads();
    await cleanupJobApplications();
    await cleanupJobAlerts();
    await cleanupJobAlertMatches();
    await cleanupEventFeedback();
    await cleanupEventAttendees();
    await cleanupEvents();
    await cleanupMentorshipRelationships();
    await cleanupMentorshipRequests();
    await cleanupGroupMemberships();
    await cleanupGroups();
    await cleanupConnections();
    await cleanupProfiles();
    await cleanupAuthUsers();
    await cleanupStorageAvatars();

    console.log('[E2E Cleanup] Cleanup completed successfully!');
    console.log(`[E2E Cleanup] E2E_RUN_ID: ${E2E_RUN_ID}`);

  } catch (error) {
    console.error('[E2E Cleanup] Cleanup failed:', error);
    process.exit(1);
  }
}

// Run cleanup
main();
