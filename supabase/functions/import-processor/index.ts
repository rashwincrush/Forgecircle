// @ts-nocheck — Deno Edge Function. IDE TS server cannot resolve Deno/jsr imports.
// Deno Edge Function: import-processor
// Processes CSV uploads for the ForgeCircle admin importer.
// Supports actions: dry-run, execute, rollback.
// V2 schema aligned: import_batches is the job root; csv_import_history is the user log.

import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { addCorsHeaders, handleOptionsRequest } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import type { CsvImportHistory, ImportBatch, ImportBatchMetadata, ImportRequest } from './types.ts';
import { findCsvPath, processImport, rollbackBatch } from './processor.ts';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY env for import-processor');
}

const supabaseAdmin = createClient(
  SUPABASE_URL || '',
  SERVICE_ROLE_KEY || "",
  { db: { schema: 'public' }, auth: { persistSession: false },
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

async function getAuthenticatedUser(req: Request): Promise<AuthUser> {
  const authHeader = req.headers.get('authorization') || req.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    throw new Error('unauthorized: missing bearer token');
  }

  const token = authHeader.replace('Bearer ', '');
  const { data: { user }, error } = await supabaseAdmin.auth.getUser(token);
  if (error || !user) {
    throw new Error('unauthorized: invalid token');
  }

  return { id: user.id };
}

async function isTenantAdmin(userId: string, tenantId: string): Promise<boolean> {
  const { data: membership } = await supabaseAdmin
    .from('tenant_memberships')
    .select('tenant_role')
    .eq('user_id', userId)
    .eq('tenant_id', tenantId)
    .eq('is_active', true)
    .in('tenant_role', ['admin', 'institute_admin', 'placement_officer', 'institute_owner', 'staff'])
    .maybeSingle();

  if (membership) return true;

  // Platform admins may also act as tenant admins for support.
  const { data: platform } = await supabaseAdmin
    .from('platform_memberships')
    .select('platform_role')
    .eq('user_id', userId)
    .eq('is_active', true)
    .in('platform_role', ['platform_owner', 'platform_admin'])
    .maybeSingle();

  return !!platform;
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
    console.error('failed to resolve tenant:', error);
    throw new Error('failed to resolve tenant');
  }

  // P0-SEC: Do NOT fall back to DEFAULT_TENANT_ID — reject if user has no active tenant
  if (!data || data.length === 0) {
    throw new Error('User has no active tenant membership. Access denied.');
  }

  return data[0].tenant_id;
}

async function checkModuleEnabled(tenantId: string): Promise<void> {
  const { data, error } = await supabaseAdmin.rpc('fc_tenant_module_enabled', {
    p_tenant_id: tenantId,
    p_module_key: 'imports',
  });
  if (error) {
    console.error('module check failed:', error);
    throw new Error('module check failed');
  }
  if (!data) {
    throw new Error('imports module is not enabled for this tenant');
  }
}

async function parseJsonBody(req: Request): Promise<ImportRequest> {
  try {
    return (await req.json()) as ImportRequest;
  } catch {
    throw new Error('invalid JSON body');
  }
}

function fileNameFromPath(filePath: string): string {
  return filePath.split('/').pop() || filePath;
}

function isPathForTenant(filePath: string, tenantId: string): boolean {
  // P1-SEC: Normalize path to prevent traversal (../, ./, //)
  const normalized = filePath.replace(/\.\.\//g, '').replace(/\.\//g, '').replace(/\/+/g, '/');
  // Enforce the storage path convention: csv_files/{tenantId}/{fileName}
  // filePath is the object name within the bucket, so it must begin with "{tenantId}/".
  return (
    normalized === tenantId ||
    normalized.startsWith(`${tenantId}/`)
  );
}

// P1-SEC: Sanitize CSV cell values to prevent formula injection (=, +, -, @, TAB, CR)
function sanitizeCsvCell(value: string): string {
  if (typeof value !== 'string') return value;
  const trimmed = value.trim();
  // Prefix dangerous formula characters with a single quote
  if (/^[=+\-@\t\r]/.test(trimmed)) {
    return `'${trimmed}`;
  }
  return value;
}

function buildBatchMetadata(
  targetTable: string,
  validationMode: string,
  duplicateStrategy: string,
  columnMapping: Record<string, string> | undefined,
  filePath: string
): ImportBatchMetadata {
  return {
    targetTable: targetTable === 'job_postings' ? 'jobs' : targetTable,
    validationMode: validationMode as 'strict' | 'lenient' | 'preview',
    duplicateStrategy: duplicateStrategy as 'skip' | 'update' | 'error',
    columnMapping: columnMapping || {},
    filePath,
  };
}

serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return handleOptionsRequest(req);
  }

  if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
    return errorResponse('Server misconfigured', 500, req);
  }

  if (req.method !== 'POST') {
    return errorResponse('Method not allowed', 405, req);
  }

  try {
    const user = await getAuthenticatedUser(req);
    const body = await parseJsonBody(req);

    if (!body.action || !['dry-run', 'execute', 'rollback'].includes(body.action)) {
      return errorResponse('action must be dry-run, execute, or rollback', 400, req);
    }

    const tenantId = await resolveTenantId(user.id);
    await checkModuleEnabled(tenantId);

    // Rate limit: 5 imports per tenant per minute
    const limit = await checkRateLimit('import-processor', tenantId, 5);
    if (!limit.allowed) {
      return errorResponse('Rate limit exceeded. Please try again in a moment.', 429, req);
    }

    if (body.action === 'rollback') {
      if (!body.batchId || typeof body.batchId !== 'string') {
        return errorResponse('batchId is required for rollback', 400, req);
      }
      const result = await rollbackBatch(supabaseAdmin, user, tenantId, body.batchId);
      return jsonResponse(result, 200, req);
    }

    // dry-run / execute require tenant admin or platform admin.
    if (!(await isTenantAdmin(user.id, tenantId))) {
      return errorResponse('forbidden: admin role required', 403, req);
    }

    // dry-run / execute
    if (!body.filePath || typeof body.filePath !== 'string') {
      return errorResponse('filePath is required', 400, req);
    }
    if (!body.targetTable || typeof body.targetTable !== 'string') {
      return errorResponse('targetTable is required', 400, req);
    }

    // P2-SEC: Validate file size and row count limits
    const MAX_FILE_SIZE_BYTES = 10 * 1024 * 1024; // 10MB
    const MAX_ROW_COUNT = 10000;
    const { data: fileMeta } = await supabaseAdmin.storage
      .from('csv_files')
      .createSignedUrl(body.filePath, 1);
    if (fileMeta) {
      const { data: fileData, error: fileError } = await supabaseAdmin.storage
        .from('csv_files')
        .download(body.filePath);
      if (fileError) {
        return errorResponse('Failed to download file for validation', 500, req);
      }
      const fileBytes = await fileData.arrayBuffer();
      if (fileBytes.byteLength > MAX_FILE_SIZE_BYTES) {
        return errorResponse(`File exceeds maximum size of 10MB (file is ${(fileBytes.byteLength / 1024 / 1024).toFixed(1)}MB)`, 413, req);
      }
      // Quick row count check (count newlines in first 1MB to estimate)
      const text = new TextDecoder().decode(fileBytes.slice(0, Math.min(fileBytes.byteLength, 1048576)));
      const lineCount = text.split('\n').length;
      if (lineCount > MAX_ROW_COUNT) {
        return errorResponse(`File exceeds maximum row count of ${MAX_ROW_COUNT} (estimated ${lineCount} rows)`, 413, req);
      }
    }

    let history: CsvImportHistory;
    let batch: ImportBatch;
    let filePath = body.filePath;
    const targetTable = body.targetTable === 'job_postings' ? 'jobs' : body.targetTable;
    const validationMode = body.validationMode || 'strict';
    const duplicateStrategy = body.duplicateStrategy || 'skip';

    // Reject cross-tenant file paths before any storage access.
    if (!isPathForTenant(filePath, tenantId)) {
      return errorResponse('filePath does not belong to the resolved tenant', 403, req);
    }

    if (body.csvImportHistoryId && typeof body.csvImportHistoryId === 'string') {
      const { data: fetchedHistory, error: historyError } = await supabaseAdmin
        .from('csv_import_history')
        .select('*, import_batches(*)')
        .eq('id', body.csvImportHistoryId)
        .eq('tenant_id', tenantId)
        .single();

      if (historyError || !fetchedHistory) {
        return errorResponse('csv import history not found', 404, req);
      }

      if (fetchedHistory.tenant_id && fetchedHistory.tenant_id !== tenantId) {
        return errorResponse('csv import history belongs to a different tenant', 403, req);
      }

      history = fetchedHistory as CsvImportHistory;
      batch = (fetchedHistory as Record<string, unknown>).import_batches as ImportBatch;

      if (!batch) {
        return errorResponse('import batch not found for this history record', 404, req);
      }

      // Refresh job settings from request body when resuming a previous import.
      const metadata: ImportBatchMetadata = (batch.metadata as ImportBatchMetadata) || {};
      metadata.targetTable = targetTable;
      metadata.validationMode = validationMode as 'strict' | 'lenient' | 'preview';
      metadata.duplicateStrategy = duplicateStrategy as 'skip' | 'update' | 'error';
      if (body.columnMapping) metadata.columnMapping = body.columnMapping;

      const { data: updatedBatch, error: updateError } = await supabaseAdmin
        .from('import_batches')
        .update({ metadata })
        .eq('id', batch.id)
        .select()
        .single();

      if (updateError || !updatedBatch) {
        console.error('failed to update import batch:', updateError);
        return errorResponse('failed to update import batch', 500, req);
      }
      batch = updatedBatch as ImportBatch;

      // When resuming via csvImportHistoryId, prefer the canonical path stored on
      // the batch (the dry-run may have moved the file from staging/ to
      // imports/{batch_id}/). Fall back to body.filePath only if the batch has
      // no file_url, then to a storage search.
      const batchFileUrl = batch.file_url || undefined;
      const metadataFilePath = batch.metadata?.filePath as string | undefined;
      if (batchFileUrl && isPathForTenant(batchFileUrl, tenantId)) {
        filePath = batchFileUrl;
      } else if (metadataFilePath && isPathForTenant(metadataFilePath, tenantId)) {
        filePath = metadataFilePath;
      } else if (body.filePath && isPathForTenant(body.filePath, tenantId)) {
        filePath = body.filePath;
      } else {
        const resolved = await findCsvPath(supabaseAdmin, history.file_name || '', tenantId, batch.id);
        if (!resolved) {
          return errorResponse('CSV file not found in storage', 404, req);
        }
        filePath = resolved;
      }
    } else {
      const fileName = fileNameFromPath(filePath);

      // 1. Create the job root in import_batches.
      const metadata = buildBatchMetadata(
        targetTable,
        validationMode,
        duplicateStrategy,
        body.columnMapping,
        filePath
      );

      const { data: insertedBatch, error: batchError } = await supabaseAdmin
        .from('import_batches')
        .insert({
          tenant_id: tenantId,
          module_key: 'imports',
          source: 'csv',
          original_filename: fileName,
          file_url: filePath,
          status: 'pending',
          row_count: null,
          processed_count: 0,
          success_count: 0,
          error_count: 0,
          metadata: metadata as Record<string, unknown>,
          initiated_by: user.id,
          started_at: new Date().toISOString(),
        })
        .select()
        .single();

      if (batchError || !insertedBatch) {
        console.error('failed to create import batch:', batchError);
        return errorResponse('failed to create import batch', 500, req);
      }
      batch = insertedBatch as ImportBatch;

      // 2. Create the user-visible log entry.
      const { data: insertedHistory, error: historyError } = await supabaseAdmin
        .from('csv_import_history')
        .insert({
          user_id: user.id,
          tenant_id: tenantId,
          file_name: fileName,
          status: 'pending',
          import_batch_id: batch.id,
        })
        .select()
        .single();

      if (historyError || !insertedHistory) {
        console.error('failed to create import history:', historyError);
        return errorResponse('failed to create import history', 500, req);
      }
      history = insertedHistory as CsvImportHistory;

      // 3. Relocate uploaded file to the canonical tenant-prefixed path:
      //    csv_files/{tenant_id}/imports/{batch_id}/{file_name}
      const canonicalPath = `${tenantId}/imports/${batch.id}/${fileName}`;
      try {
        const { error: moveError } = await supabaseAdmin.storage
          .from('csv_files')
          .move(filePath, canonicalPath);
        if (!moveError) {
          filePath = canonicalPath;
          const updatedMetadata = buildBatchMetadata(
            targetTable,
            validationMode,
            duplicateStrategy,
            body.columnMapping,
            filePath
          );
          await supabaseAdmin
            .from('import_batches')
            .update({ file_url: filePath, metadata: updatedMetadata as Record<string, unknown> })
            .eq('id', batch.id);
        }
      } catch (moveErr) {
        console.warn('csv_files move failed, continuing with original path:', moveErr);
      }
    }

    const result = await processImport(
      supabaseAdmin,
      user,
      tenantId,
      batch,
      history,
      body.action as 'dry-run' | 'execute',
      filePath
    );
    console.error('[import-processor] result success:', result.success, 'errors:', JSON.stringify(result.errors), 'summary:', JSON.stringify(result.summary));

    return jsonResponse(result, result.success ? 200 : 422, req);
  } catch (err) {
    console.error('[import-processor] ERROR:', err?.message || err, err?.stack || '');
    return errorResponse('Internal error', 500, req);
  }
});
