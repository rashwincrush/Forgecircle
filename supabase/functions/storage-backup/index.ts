// @ts-nocheck — Deno Edge Function. IDE TS server cannot resolve jsr: imports or Deno globals.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { getAppContext, hasPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

/**
 * Storage Backup Edge Function
 *
 * Triggered by pg_cron daily (or manually by admin).
 * Backs up storage bucket metadata to a backup table for disaster recovery.
 * In production, this should be extended to sync to S3/R2.
 *
 * Security: service_role key (cron) or platform.tenants.manage permission.
 */

Deno.serve(async (req: Request) => {
  const cors = corsHeaders(req);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  const authHeader = req.headers.get('authorization');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
  const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

  // P1-SEC: Constant-time comparison to prevent timing attacks on service role key
  const providedKey = authHeader?.replace('Bearer ', '') || '';
  function constantTimeCompare(a: string, b: string): boolean {
    if (a.length !== b.length) return false;
    let diff = 0;
    for (let i = 0; i < a.length; i++) {
      diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
    }
    return diff === 0;
  }
  const isServiceCall = serviceKey && constantTimeCompare(providedKey, serviceKey);

  if (!isServiceCall) {
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ error: 'Authentication required' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false },
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: 'Invalid token' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    const ctx = await getAppContext(userClient);
    if (!hasPermission(ctx, PERMISSIONS.platform.tenants)) {
      return new Response(JSON.stringify({ error: 'Admin access required' }), {
        status: 403, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    // P1-SEC: Rate limit manual admin triggers (cron bypasses via service_role)
    const rl = await checkRateLimit('storage-backup', user.id, 3);
    if (!rl.allowed) {
      return new Response(JSON.stringify({ error: 'Rate limit exceeded. Max 3 calls/minute.' }), {
        status: 429, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
  }

  const serviceClient = createClient(supabaseUrl, serviceKey!, { db: { schema: 'public' } });

  try {
    // 1. List all storage buckets
    const { data: buckets, error: bucketError } = await serviceClient.storage.listBuckets();
    if (bucketError) throw bucketError;

    const backupEntries: any[] = [];
    let totalFiles = 0;
    let totalSize = 0;

    // 2. For each bucket, list files and record metadata
    for (const bucket of buckets || []) {
      try {
        const { data: files, error: listError } = await serviceClient.storage
          .from(bucket.name)
          .list('', { limit: 1000, sortBy: { column: 'created_at', order: 'desc' } });

        if (listError) {
          console.warn(`[storage-backup] Failed to list bucket ${bucket.name}:`, listError);
          continue;
        }

        for (const file of files || []) {
          totalFiles++;
          backupEntries.push({
            bucket_name: bucket.name,
            file_name: file.name,
            file_id: file.id,
            file_size: file.metadata?.size || 0,
            file_type: file.metadata?.mimetype || 'unknown',
            last_modified: file.updated_at || file.created_at,
            backup_timestamp: new Date().toISOString(),
          });
          totalSize += file.metadata?.size || 0;
        }
      } catch (err) {
        console.warn(`[storage-backup] Error backing up bucket ${bucket.name}:`, err);
      }
    }

    // 3. Insert backup metadata into storage_backup_log table
    if (backupEntries.length > 0) {
      // Batch insert (100 at a time to avoid payload limits)
      for (let i = 0; i < backupEntries.length; i += 100) {
        const batch = backupEntries.slice(i, i + 100);
        const { error: insertError } = await serviceClient
          .from('storage_backup_log')
          .insert(batch);
        if (insertError) {
          console.error('[storage-backup] Insert error:', insertError);
        }
      }
    }

    // 4. Record backup summary
    const { error: summaryError } = await serviceClient
      .from('storage_backup_summaries')
      .insert({
        backup_timestamp: new Date().toISOString(),
        bucket_count: buckets?.length || 0,
        file_count: totalFiles,
        total_size_bytes: totalSize,
        status: 'completed',
      });

    if (summaryError) {
      console.error('[storage-backup] Summary insert error:', summaryError);
    }

    // 5. Log to security_events for audit trail
    await serviceClient.from('security_events').insert({
      event_type: 'storage_backup_completed',
      severity: 'low',
      details: {
        bucket_count: buckets?.length || 0,
        file_count: totalFiles,
        total_size_bytes: totalSize,
        backup_timestamp: new Date().toISOString(),
      },
    });

    return new Response(JSON.stringify({
      status: 'completed',
      bucket_count: buckets?.length || 0,
      file_count: totalFiles,
      total_size_bytes: totalSize,
      backup_timestamp: new Date().toISOString(),
    }), {
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  } catch (err) {
    console.error('[storage-backup] Error:', err);
    // P0-SEC: Don't leak internal error details to client
    return new Response(JSON.stringify({ error: 'Backup failed' }), {
      status: 500, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
