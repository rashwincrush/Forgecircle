import { tryGetServiceClient } from '../fixtures/supabase-test-client';
import { E2E_PREFIX, extractE2EIdentifier, isE2EData, getE2ERunId } from '../factories/testData';

/**
 * Enhanced cleanup utilities for E2E test data
 * Only deletes data with E2E identifiers to ensure safety
 * Uses run ID isolation to prevent race conditions in parallel tests
 */

interface CleanupResult {
  table: string;
  deleted: number;
  error?: string;
}

class CleanupManager {
  private serviceClient: any;
  private results: CleanupResult[] = [];
  private runId: string;

  constructor() {
    this.serviceClient = tryGetServiceClient();
    this.runId = getE2ERunId();
  }

  private async safeDelete(table: string, column: string, pattern: string): Promise<CleanupResult> {
    if (!this.serviceClient) {
      const error = 'No service client available';
      console.warn(`[E2E cleanup] ${error} - skipping ${table}`);
      return { table, deleted: 0, error };
    }

    try {
      const { data, error, count } = await this.serviceClient
        .from(table)
        .delete()
        .ilike(column, pattern)
        .select('id', { count: 'exact' });

      if (error) {
        console.warn(`[E2E cleanup] ${table}: ${error.message}`);
        return { table, deleted: 0, error: error.message };
      }

      console.info(`[E2E cleanup] ${table}: deleted ${count} records`);
      return { table, deleted: count || 0 };
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      console.warn(`[E2E cleanup] ${table}: ${error}`);
      return { table, deleted: 0, error };
    }
  }

  private async safeDeleteWithIds(table: string, idColumn: string, ids: string[]): Promise<CleanupResult> {
    if (!this.serviceClient || !ids.length) {
      return { table, deleted: 0 };
    }

    try {
      const { data, error, count } = await this.serviceClient
        .from(table)
        .delete()
        .in(idColumn, ids)
        .select('id', { count: 'exact' });

      if (error) {
        console.warn(`[E2E cleanup] ${table}: ${error.message}`);
        return { table, deleted: 0, error: error.message };
      }

      console.info(`[E2E cleanup] ${table}: deleted ${count} records`);
      return { table, deleted: count || 0 };
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      console.warn(`[E2E cleanup] ${table}: ${error}`);
      return { table, deleted: 0, error };
    }
  }

  async cleanupJobs(): Promise<CleanupResult> {
    const pattern = `${E2E_PREFIX}${this.runId}%`;
    return await this.safeDelete('jobs', 'title', pattern);
  }

  async cleanupJobApplications(): Promise<CleanupResult> {
    if (!this.serviceClient) return { table: 'job_applications', deleted: 0 };

    try {
      const pattern = `${E2E_PREFIX}${this.runId}%`;
      const { data: jobs, error: jobsError } = await this.serviceClient
        .from('jobs')
        .select('id')
        .ilike('title', pattern);

      if (jobsError || !jobs?.length) {
        return { table: 'job_applications', deleted: 0, error: jobsError?.message };
      }

      const jobIds = jobs.map((j: any) => j.id);
      return await this.safeDeleteWithIds('job_applications', 'job_id', jobIds);
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      return { table: 'job_applications', deleted: 0, error };
    }
  }

  async cleanupEvents(): Promise<CleanupResult> {
    const pattern = `${E2E_PREFIX}${this.runId}%`;
    return await this.safeDelete('events', 'title', pattern);
  }

  async cleanupEventAttendees(): Promise<CleanupResult> {
    if (!this.serviceClient) return { table: 'event_attendees', deleted: 0 };

    try {
      const pattern = `${E2E_PREFIX}${this.runId}%`;
      const { data: events, error: eventsError } = await this.serviceClient
        .from('events')
        .select('id')
        .ilike('title', pattern);

      if (eventsError || !events?.length) {
        return { table: 'event_attendees', deleted: 0, error: eventsError?.message };
      }

      const eventIds = events.map((e: any) => e.id);
      return await this.safeDeleteWithIds('event_attendees', 'event_id', eventIds);
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      return { table: 'event_attendees', deleted: 0, error };
    }
  }

  async cleanupGroups(): Promise<CleanupResult> {
    const pattern = `${E2E_PREFIX}${this.runId}%`;
    return await this.safeDelete('groups', 'name', pattern);
  }

  async cleanupGroupMembers(): Promise<CleanupResult> {
    if (!this.serviceClient) return { table: 'group_members', deleted: 0 };

    try {
      const pattern = `${E2E_PREFIX}${this.runId}%`;
      const { data: groups, error: groupsError } = await this.serviceClient
        .from('groups')
        .select('id')
        .ilike('name', pattern);

      if (groupsError || !groups?.length) {
        return { table: 'group_members', deleted: 0, error: groupsError?.message };
      }

      const groupIds = groups.map((g: any) => g.id);
      return await this.safeDeleteWithIds('group_members', 'group_id', groupIds);
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      return { table: 'group_members', deleted: 0, error };
    }
  }

  async cleanupMessages(): Promise<CleanupResult> {
    const pattern = `${E2E_PREFIX}${this.runId}%`;
    return await this.safeDelete('messages', 'content', pattern);
  }

  async cleanupMentorshipRequests(): Promise<CleanupResult> {
    const pattern = `${E2E_PREFIX}${this.runId}%`;
    return await this.safeDelete('mentorship_requests', 'message', pattern);
  }

  async cleanupConnections(): Promise<CleanupResult> {
    if (!this.serviceClient) return { table: 'connections', deleted: 0 };

    try {
      const pattern = `${E2E_PREFIX}${this.runId}%`;
      const { data: profiles, error: profilesError } = await this.serviceClient
        .from('profiles')
        .select('id')
        .or(`bio.ilike.${pattern}%,first_name.ilike.${pattern}%,last_name.ilike.${pattern}%`);

      if (profilesError) {
        return { table: 'connections', deleted: 0, error: `Failed to get E2E profiles: ${profilesError.message}` };
      }

      if (!profiles || profiles.length === 0) {
        return { table: 'connections', deleted: 0 };
      }

      const profileIds = profiles.map((p: any) => p.id);
      
      const { data, error, count } = await this.serviceClient
        .from('connections')
        .delete()
        .or(`requester_id.in.(${profileIds.join(',')}),recipient_id.in.(${profileIds.join(',')})`)
        .select('id', { count: 'exact' });

      if (error) {
        return { table: 'connections', deleted: 0, error: `Delete failed: ${error.message}` };
      }

      console.info(`[E2E cleanup] connections: deleted ${count} records`);
      return { table: 'connections', deleted: count || 0 };
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      console.warn(`[E2E cleanup] connections: ${error}`);
      return { table: 'connections', deleted: 0, error };
    }
  }

  async cleanupNotifications(): Promise<CleanupResult> {
    if (!this.serviceClient) return { table: 'notifications', deleted: 0 };

    try {
      const pattern = `${E2E_PREFIX}${this.runId}%`;
      const { data: notifications, error: notificationsError } = await this.serviceClient
        .from('notifications')
        .select('id')
        .or(`title.ilike.${pattern}%,message.ilike.${pattern}%`);

      if (notificationsError) {
        return { table: 'notifications', deleted: 0, error: notificationsError.message };
      }

      const notificationIds = notifications?.map((n: any) => n.id) || [];
      return await this.safeDeleteWithIds('notifications', 'id', notificationIds);
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      return { table: 'notifications', deleted: 0, error };
    }
  }

  async cleanupUserProfiles(): Promise<CleanupResult> {
    if (!this.serviceClient) return { table: 'profiles', deleted: 0 };

    try {
      const pattern = `${E2E_PREFIX}${this.runId}%`;
      const { data: profiles, error: profilesError } = await this.serviceClient
        .from('profiles')
        .select('id')
        .or(`bio.ilike.${pattern}%,first_name.ilike.${pattern}%,last_name.ilike.${pattern}%`);

      if (profilesError) {
        return { table: 'profiles', deleted: 0, error: profilesError.message };
      }

      const profileIds = profiles?.map((p: any) => p.id) || [];
      return await this.safeDeleteWithIds('profiles', 'id', profileIds);
    } catch (err) {
      const error = err instanceof Error ? err.message : 'Unknown error';
      return { table: 'profiles', deleted: 0, error };
    }
  }

  async cleanupAll(): Promise<CleanupResult[]> {
    console.info(`[E2E cleanup] Starting cleanup for run ID: ${this.runId}`);
    
    this.results = [];
    
    this.results.push(await this.cleanupJobApplications());
    this.results.push(await this.cleanupJobs());
    this.results.push(await this.cleanupEventAttendees());
    this.results.push(await this.cleanupEvents());
    this.results.push(await this.cleanupGroupMembers());
    this.results.push(await this.cleanupGroups());
    this.results.push(await this.cleanupMessages());
    this.results.push(await this.cleanupMentorshipRequests());
    this.results.push(await this.cleanupConnections());
    this.results.push(await this.cleanupNotifications());
    this.results.push(await this.cleanupUserProfiles());

    const totalDeleted = this.results.reduce((sum, result) => sum + result.deleted, 0);
    const errors = this.results.filter(result => result.error);
    
    console.info(`[E2E cleanup] Complete. Deleted ${totalDeleted} records across ${this.results.length} tables`);
    
    if (errors.length > 0) {
      console.warn(`[E2E cleanup] ${errors.length} errors occurred:`);
      errors.forEach(error => console.warn(`  - ${error.table}: ${error.error}`));
    }

    return this.results;
  }

  getCleanupSummary(): { totalDeleted: number; errors: string[]; results: CleanupResult[] } {
    const totalDeleted = this.results.reduce((sum, result) => sum + result.deleted, 0);
    const errors = this.results
      .filter(result => result.error)
      .map(result => `${result.table}: ${result.error}`);

    return {
      totalDeleted,
      errors,
      results: this.results
    };
  }
}

// Exported functions for backward compatibility
export async function cleanupE2EJobs(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupJobs();
}

export async function cleanupE2EApplications(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupJobApplications();
}

export async function cleanupE2EEvents(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupEvents();
}

export async function cleanupE2EGroups(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupGroups();
}

export async function cleanupE2EMessages(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupMessages();
}

export async function cleanupE2EMentorshipRequests(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupMentorshipRequests();
}

export async function cleanupE2EConnections(): Promise<CleanupResult> {
  const manager = new CleanupManager();
  return await manager.cleanupConnections();
}

export async function cleanupAll(): Promise<CleanupResult[]> {
  const manager = new CleanupManager();
  return await manager.cleanupAll();
}

export async function cleanupSpecificTables(tables: string[]): Promise<CleanupResult[]> {
  const manager = new CleanupManager();
  const results: CleanupResult[] = [];

  for (const table of tables) {
    switch (table) {
      case 'jobs':
        results.push(await manager.cleanupJobs());
        break;
      case 'job_applications':
        results.push(await manager.cleanupJobApplications());
        break;
      case 'events':
        results.push(await manager.cleanupEvents());
        break;
      case 'groups':
        results.push(await manager.cleanupGroups());
        break;
      case 'messages':
        results.push(await manager.cleanupMessages());
        break;
      case 'mentorship_requests':
        results.push(await manager.cleanupMentorshipRequests());
        break;
      case 'connections':
        results.push(await manager.cleanupConnections());
        break;
      default:
        console.warn(`[E2E cleanup] Unknown table: ${table}`);
        results.push({ table, deleted: 0, error: 'Unknown table' });
    }
  }

  return results;
}

export function generateCleanupReport(results: CleanupResult[]): string {
  const totalDeleted = results.reduce((sum, result) => sum + result.deleted, 0);
  const errors = results.filter(result => result.error);
  const successful = results.filter(result => !result.error);

  let report = `# E2E Cleanup Report\n\n`;
  report += `**Summary:** ${totalDeleted} records deleted across ${results.length} tables\n\n`;
  
  if (successful.length > 0) {
    report += `## Successful Cleanups\n\n`;
    successful.forEach(result => {
      report += `- **${result.table}:** ${result.deleted} records deleted\n`;
    });
    report += `\n`;
  }

  if (errors.length > 0) {
    report += `## Errors\n\n`;
    errors.forEach(result => {
      report += `- **${result.table}:** ${result.error}\n`;
    });
    report += `\n`;
  }

  return report;
}

export async function verifyCleanupComplete(): Promise<boolean> {
  const manager = new CleanupManager();
  
  if (!manager.serviceClient) {
    console.warn('[E2E cleanup] Cannot verify without service client');
    return false;
  }

  const pattern = `${E2E_PREFIX}${manager.runId}%`;
  const tables = ['jobs', 'events', 'groups', 'messages', 'mentorship_requests'];
  
  for (const table of tables) {
    const column = table === 'messages' || table === 'mentorship_requests' ? 'content' : 'title';
    const { count, error } = await manager.serviceClient
      .from(table)
      .select('*', { count: 'exact', head: true })
      .ilike(column, pattern);

    if (error) {
      console.warn(`[E2E cleanup] Verification error for ${table}: ${error.message}`);
      continue;
    }

    if (count && count > 0) {
      console.warn(`[E2E cleanup] Found ${count} remaining E2E records in ${table}`);
      return false;
    }
  }

  console.info('[E2E cleanup] Verification complete - no E2E data found');
  return true;
}

export { CleanupResult, CleanupManager };
