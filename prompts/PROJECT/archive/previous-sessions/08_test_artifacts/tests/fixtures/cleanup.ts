import { tryGetServiceClient } from './supabase-test-client';
import { E2E_PREFIX } from './test-data';

async function safeDelete(table: string, column: string, prefix: string) {
  const sb = tryGetServiceClient();
  if (!sb) {
    console.warn(`[E2E cleanup] No service client — skipping cleanup of ${table}`);
    return;
  }
  const { error } = await sb.from(table).delete().ilike(column, `${prefix}%`);
  if (error) console.warn(`[E2E cleanup] ${table}: ${error.message}`);
}

export async function cleanupE2EJobs() {
  await safeDelete('jobs', 'title', E2E_PREFIX);
}

export async function cleanupE2EApplications() {
  const sb = tryGetServiceClient();
  if (!sb) return;
  const { data: jobs } = await sb.from('jobs').select('id').ilike('title', `${E2E_PREFIX}%`);
  if (!jobs?.length) return;
  const jobIds = jobs.map((j) => j.id);
  const { error } = await sb.from('job_applications').delete().in('job_id', jobIds);
  if (error) console.warn(`[E2E cleanup] job_applications: ${error.message}`);
}

export async function cleanupE2EEvents() {
  await safeDelete('events', 'title', E2E_PREFIX);
}

export async function cleanupE2EGroups() {
  await safeDelete('groups', 'name', E2E_PREFIX);
}

export async function cleanupE2EMessages() {
  const sb = tryGetServiceClient();
  if (!sb) return;
  const { error } = await sb.from('messages').delete().ilike('content', `${E2E_PREFIX}%`);
  if (error) console.warn(`[E2E cleanup] messages: ${error.message}`);
}

export async function cleanupE2EMentorshipRequests() {
  const sb = tryGetServiceClient();
  if (!sb) return;
  const { error } = await sb.from('mentorship_requests').delete().ilike('message', `${E2E_PREFIX}%`);
  if (error) console.warn(`[E2E cleanup] mentorship_requests: ${error.message}`);
}

export async function cleanupE2EConnections() {
  const sb = tryGetServiceClient();
  if (!sb) return;
  console.info('[E2E cleanup] Connection cleanup requires user IDs — skipped. Use per-test teardown.');
}

export async function cleanupAll() {
  await Promise.all([
    cleanupE2EJobs(),
    cleanupE2EApplications(),
    cleanupE2EEvents(),
    cleanupE2EGroups(),
    cleanupE2EMessages(),
    cleanupE2EMentorshipRequests(),
  ]);
}
