// Deno Edge Function: import-processor
// Processes CSV uploads for the ForgeCircle admin importer.
// Supports actions: dry-run, execute, rollback.

import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { addCorsHeaders, handleOptionsRequest } from '../_shared/cors.ts';
import type { CsvImportHistory, ImportRequest } from './types.ts';
import { findCsvPath, processImport, rollbackBatch } from './processor.ts';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY env for import-processor');
}

const supabaseAdmin = createClient(SUPABASE_URL!, SERVICE_ROLE_KEY!, {
  auth: { persistSession: false },
});

const DEFAULT_TENANT_ID = '00000000-0000-0000-0000-000000000001';

interface AuthUser {
  id: string;
}

function jsonResponse(body: unknown, status = 200, req?: Request): Response {
  const response = new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
  return req ? addCorsHeaders(response, req) : response;
}

function errorResponse(message: string, status = 400, req?: Request): Response {
  return jsonResponse({ error: message }, status, req);
}

async function getAuthenticatedAdmin(req: Request): Promise<AuthUser> {
  const authHeader = req.headers.get('authorization') || req.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    throw new Error('unauthorized: missing bearer token');
  }

  const token = authHeader.replace('Bearer ', '');
  const { data: { user }, error } = await supabaseAdmin.auth.getUser(token);
  if (error || !user) {
    throw new Error('unauthorized: invalid token');
  }

  const { data: profile, error: profileError } = await supabaseAdmin
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .single();

  if (profileError || !profile || (profile.role !== 'admin' && profile.role !== 'super_admin')) {
    throw new Error('forbidden: admin role required');
  }

  return { id: user.id };
}

async function resolveTenantId(userId: string): Promise<string> {
  const { data, error } = await supabaseAdmin
    .from('tenant_memberships')
    .select('tenant_id')
    .eq('user_id', userId)
    .eq('is_active', true)
    .order('is_default', { ascending: false })
    .limit(1);

  if (error) {
    throw new Error(`failed to resolve tenant: ${error.message}`);
  }

  return data?.[0]?.tenant_id || DEFAULT_TENANT_ID;
}

async function parseJsonBody(req: Request): Promise<ImportRequest> {
  try {
    return (await req.json()) as ImportRequest;
  } catch {
    throw new Error('invalid JSON body');
  }
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return handleOptionsRequest(req);
  }

  if (req.method !== 'POST') {
    return errorResponse('Method not allowed', 405, req);
  }

  try {
    const user = await getAuthenticatedAdmin(req);
    const body = await parseJsonBody(req);

    if (!body.action || !['dry-run', 'execute', 'rollback'].includes(body.action)) {
      return errorResponse('action must be dry-run, execute, or rollback', 400, req);
    }

    const tenantId = await resolveTenantId(user.id);

    if (body.action === 'rollback') {
      if (!body.batchId || typeof body.batchId !== 'string') {
        return errorResponse('batchId is required for rollback', 400, req);
      }
      const result = await rollbackBatch(supabaseAdmin, user, tenantId, body.batchId);
      return jsonResponse(result, 200, req);
    }

    // dry-run / execute
    if (!body.filePath || typeof body.filePath !== 'string') {
      return errorResponse('filePath is required', 400, req);
    }
    if (!body.targetTable || typeof body.targetTable !== 'string') {
      return errorResponse('targetTable is required', 400, req);
    }

    let history: CsvImportHistory;
    let filePath = body.filePath;

    if (body.csvImportHistoryId && typeof body.csvImportHistoryId === 'string') {
      const { data: fetched, error: historyError } = await supabaseAdmin
        .from('csv_import_history')
        .select('*')
        .eq('id', body.csvImportHistoryId)
        .single();

      if (historyError || !fetched) {
        return errorResponse('csv import history not found', 404, req);
      }

      if (fetched.tenant_id && fetched.tenant_id !== tenantId) {
        return errorResponse('csv import history belongs to a different tenant', 403, req);
      }

      history = {
        ...fetched,
        target_table: body.targetTable || fetched.target_table,
        validation_mode: body.validationMode || fetched.validation_mode,
        duplicate_strategy: body.duplicateStrategy || fetched.duplicate_strategy,
        mapping_config: body.columnMapping ?? fetched.mapping_config,
      } as CsvImportHistory;

      // Fall back to storage lookup only when the legacy historyId path is used
      // without an explicit filePath.
      if (!body.filePath) {
        const resolved = await findCsvPath(supabaseAdmin, history.filename, tenantId);
        if (!resolved) {
          return errorResponse('CSV file not found in storage', 404, req);
        }
        filePath = resolved;
      }
    } else {
      const fileName = filePath.split('/').pop() || filePath;
      const targetTable = body.targetTable === 'job_postings' ? 'jobs' : body.targetTable;

      const { data: inserted, error: insertError } = await supabaseAdmin
        .from('csv_import_history')
        .insert({
          user_id: user.id,
          filename: fileName,
          target_table: targetTable,
          validation_mode: body.validationMode || 'strict',
          duplicate_strategy: body.duplicateStrategy || 'skip',
          mapping_config: body.columnMapping || null,
          tenant_id: tenantId,
          status: 'pending',
        })
        .select('*')
        .single();

      if (insertError || !inserted) {
        return errorResponse(`failed to create import history: ${insertError?.message || 'unknown'}`, 500, req);
      }

      history = inserted as CsvImportHistory;
    }

    const result = await processImport(
      supabaseAdmin,
      user,
      tenantId,
      history,
      body.action as 'dry-run' | 'execute',
      filePath
    );

    return jsonResponse(result, result.success ? 200 : 422, req);
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Internal error';
    console.error('import-processor error:', message);
    return errorResponse(message, 500, req);
  }
});
