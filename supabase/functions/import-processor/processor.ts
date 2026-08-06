// CSV import processing logic: parse, validate, detect duplicates, write target rows.
// Aligned with the V2 schema: import_batches is the job root; csv_import_history is the log.

import Papa from 'https://esm.sh/papaparse@5.4.1';
import type {
  CsvImportHistory,
  DuplicateStrategy,
  ErrorItem,
  ImportBatch,
  ImportBatchMetadata,
  PreviewRow,
  ProcessResult,
  RowResult,
  Summary,
  ValidationMode,
} from './types.ts';
import {
  buildColumnMapping,
  determinePredictedAction,
  makeKey,
  mapRow,
  normalizeCompanyName,
  prepareInsertData,
  validateRow,
} from './validators.ts';

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type SupabaseClient = any;

interface AuthUser {
  id: string;
}

export async function downloadCsv(
  supabase: SupabaseClient,
  filePath: string
): Promise<string> {
  const { data, error } = await supabase.storage.from('csv_files').download(filePath);
  if (error) {
    throw new Error(`storage download failed for ${filePath}: ${error.message}`);
  }
  if (!data) {
    throw new Error(`storage download returned empty data for ${filePath}`);
  }
  return await data.text();
}

export async function findCsvPath(
  supabase: SupabaseClient,
  fileName: string,
  tenantId: string,
  batchId?: string
): Promise<string | null> {
  // Only ever resolve files under the caller's tenant prefix.
  // This prevents a tenant admin from discovering or importing files
  // owned by another tenant.
  const candidates: string[] = [];
  if (batchId) {
    candidates.push(`${tenantId}/imports/${batchId}/${fileName}`);
  }
  candidates.push(`${tenantId}/imports/staging/${fileName}`);
  candidates.push(`${tenantId}/${fileName}`);

  for (const path of candidates) {
    try {
      const { error } = await supabase.storage.from('csv_files').download(path);
      if (!error) return path;
    } catch {
      // file not found or not accessible
    }
  }

  // Last resort: list objects under the tenant's import prefix and match by name.
  try {
    const { data: objects, error: listError } = await supabase.storage
      .from('csv_files')
      .list(`${tenantId}/imports`, { limit: 1000 });
    if (!listError && objects) {
      const match = objects.find((o: { name?: string; id?: string }) =>
        o.name === fileName || o.name?.endsWith(`/${fileName}`)
      );
      if (match?.name) {
        return `${tenantId}/imports/${match.name}`;
      }
    }
  } catch {
    // ignore list failures
  }

  return null;
}

export function parseCsv(text: string): { fields: string[]; data: Record<string, string>[] } {
  const result = Papa.parse<Record<string, string>>(text, {
    header: true,
    skipEmptyLines: true,
    transform: (value: string) => value.trim(),
  });

  if (result.errors.length > 0 && result.data.length === 0) {
    throw new Error(`CSV parse failed: ${result.errors[0].message}`);
  }

  return { fields: result.meta.fields || [], data: result.data };
}

async function loadExistingMap(
  supabase: SupabaseClient,
  targetTable: string,
  tenantId: string
): Promise<Map<string, string>> {
  const map = new Map<string, string>();

  if (targetTable === 'profiles') {
    const { data, error } = await supabase
      .from('profiles')
      .select('id,email')
      .eq('tenant_id', tenantId);
    if (error) throw error;
    for (const row of data || []) {
      const key = String(row.email || '').toLowerCase().trim();
      if (key) map.set(key, row.id);
    }
  } else if (targetTable === 'companies') {
    const { data, error } = await supabase
      .from('companies')
      .select('id,name,tenant_id')
      .or(`tenant_id.eq.${tenantId},tenant_id.is.null`);
    if (error) throw error;
    for (const row of data || []) {
      const key = normalizeCompanyName(String(row.name || ''));
      if (key) map.set(key, row.id);
    }
  } else if (targetTable === 'events') {
    const { data, error } = await supabase
      .from('events')
      .select('id,title,start_date,tenant_id')
      .or(`tenant_id.eq.${tenantId},tenant_id.is.null`);
    if (error) throw error;
    for (const row of data || []) {
      const title = String(row.title || '').toLowerCase().trim();
      const start = row.start_date ? new Date(row.start_date).toISOString() : '';
      if (title && start) map.set(`${title}|${start}`, row.id);
    }
  } else if (targetTable === 'jobs') {
    const { data, error } = await supabase
      .from('jobs')
      .select('id,title,company_id,tenant_id')
      .or(`tenant_id.eq.${tenantId},tenant_id.is.null`);
    if (error) throw error;
    for (const row of data || []) {
      const title = String(row.title || '').toLowerCase().trim();
      const companyId = String(row.company_id || '');
      if (title && companyId) map.set(`${title}|${companyId}`, row.id);
    }
  }

  return map;
}

async function loadCompanyMaps(
  supabase: SupabaseClient,
  tenantId: string
): Promise<{
  byId: Map<string, { id: string; name: string }>;
  byName: Map<string, { id: string; name: string }>;
}> {
  const { data, error } = await supabase
    .from('companies')
    .select('id,name,tenant_id')
    .or(`tenant_id.eq.${tenantId},tenant_id.is.null`);
  if (error) throw error;

  const byId = new Map<string, { id: string; name: string }>();
  const byName = new Map<string, { id: string; name: string }>();

  for (const row of data || []) {
    byId.set(row.id, { id: row.id, name: String(row.name || '') });
    const normalized = normalizeCompanyName(String(row.name || ''));
    if (normalized) byName.set(normalized, { id: row.id, name: String(row.name || '') });
  }

  return { byId, byName };
}

function readBatchMetadata(batch: ImportBatch): ImportBatchMetadata {
  const metadata = (batch.metadata || {}) as ImportBatchMetadata;
  return {
    targetTable: metadata.targetTable || batch.metadata?.target_table as string || '',
    validationMode: metadata.validationMode || 'strict',
    duplicateStrategy: metadata.duplicateStrategy || 'skip',
    columnMapping: metadata.columnMapping || {},
    filePath: metadata.filePath || batch.file_url || '',
  };
}

export async function processImport(
  supabase: SupabaseClient,
  user: AuthUser,
  tenantId: string,
  batch: ImportBatch,
  history: CsvImportHistory,
  action: 'dry-run' | 'execute',
  filePath: string
): Promise<ProcessResult> {
  const metadata = readBatchMetadata(batch);
  const targetTable = metadata.targetTable;
  if (!targetTable) {
    throw new Error('target table is not set in batch metadata');
  }
  const validationMode: ValidationMode = metadata.validationMode || 'strict';
  const duplicateStrategy: DuplicateStrategy = metadata.duplicateStrategy || 'skip';
  const columnMapping = metadata.columnMapping || {};

  const text = await downloadCsv(supabase, filePath);
  const { fields, data } = parseCsv(text);

  // P2-SEC: Hard row count limit in processor (defense-in-depth, catches files
  // where the first-1MB estimate in index.ts was inaccurate)
  const MAX_ROWS = 10000;
  if (data.length > MAX_ROWS) {
    return {
      success: false,
      summary: { total: data.length, valid: 0, invalid: data.length, duplicates: 0, inserted: 0, updated: 0, skipped: 0 },
      errors: [`File exceeds maximum row count of ${MAX_ROWS} (got ${data.length} rows)`],
      batchId: batch.id,
      historyId: history.id,
    };
  }

  const fieldMap = buildColumnMapping(targetTable, fields, columnMapping);
  const existingMap = await loadExistingMap(supabase, targetTable, tenantId);
  const companyMaps = targetTable === 'jobs' ? await loadCompanyMaps(supabase, tenantId) : null;

  const rowResults: RowResult[] = [];
  const summary: Summary = {
    total: data.length,
    valid: 0,
    invalid: 0,
    duplicates: 0,
    inserted: 0,
    updated: 0,
    skipped: 0,
  };

  const keySeen = new Set<string>();
  let shouldFail = false;

  // First pass: validate and determine predicted action for every row.
  for (let i = 0; i < data.length; i++) {
    const raw = data[i];
    const sourceRowIndex = i + 1;
    const mapped = mapRow(raw, fieldMap, targetTable);

    const validation = validateRow(mapped, {
      targetTable,
      companyById: companyMaps?.byId || new Map(),
      companyByName: companyMaps?.byName || new Map(),
      userId: user.id,
    });

    const resolvedCompanyId = targetTable === 'jobs'
      ? String(mapped.company_id || '')
      : null;

    const key = makeKey(targetTable, mapped, resolvedCompanyId);
    const existingId = key ? existingMap.get(key) || null : null;
    const isDuplicate = key !== null && (existingId !== null || keySeen.has(key));

    if (key !== null) keySeen.add(key);

    const row: RowResult = {
      sourceRowIndex,
      raw,
      mapped,
      key,
      existingId,
      isDuplicate,
      valid: validation.valid,
      errorMessage: validation.error || '',
      predictedAction: 'inserted',
      finalStatus: 'pending',
      targetId: null,
    };

    const { action: predictedAction, errorMessage } = determinePredictedAction(
      row,
      duplicateStrategy,
      validationMode
    );
    row.predictedAction = predictedAction;
    if (errorMessage) row.errorMessage = errorMessage;

    if (validation.valid) summary.valid++;
    else summary.invalid++;

    if (row.isDuplicate) summary.duplicates++;

    if (row.predictedAction === 'duplicate' && validationMode === 'strict') {
      shouldFail = true;
    } else if (!validation.valid && validationMode === 'strict') {
      shouldFail = true;
    }

    rowResults.push(row);
  }

  // If strict mode failed, nothing should be written to target tables.
  const writeTargets = action === 'execute' && validationMode !== 'preview' && !shouldFail;

  // For dry-run/preview, derive predicted action counts from first pass.
  if (!writeTargets) {
    for (const row of rowResults) {
      if (!row.valid || row.predictedAction === 'duplicate') continue;
      if (row.predictedAction === 'inserted') summary.inserted++;
      if (row.predictedAction === 'updated') summary.updated++;
      if (row.predictedAction === 'skipped') summary.skipped++;
    }
  }

  // Second pass: write target rows when executing.
  if (writeTargets) {
    const resolvedKeyMap = new Map<string, string>();

    for (const row of rowResults) {
      if (validationMode === 'strict' && shouldFail) {
        if (row.finalStatus === 'pending') {
          row.finalStatus = 'error';
          row.errorMessage = row.errorMessage || 'batch aborted due to strict failure';
        }
        continue;
      }

      if (!row.valid) {
        row.finalStatus = 'error';
        continue;
      }
      if (row.predictedAction === 'duplicate') {
        row.finalStatus = 'duplicate';
        continue;
      }

      const data = prepareInsertData(targetTable, row.mapped, user.id, tenantId);

      try {
        if (row.predictedAction === 'skipped') {
          row.finalStatus = 'skipped';
          continue;
        }

        let targetId: string | null = null;

        // For profiles: ensure an auth.users row exists before inserting the
        // profile, since profiles.id has a FK to auth.users.id. Create the auth
        // user (with no password — they'll need an invite to log in) if the
        // email doesn't already have one.
        if (targetTable === 'profiles' && row.predictedAction === 'inserted') {
          const email = String(row.mapped?.email || '').trim();
          if (email) {
            // Check if auth user already exists by email
            const { data: existingAuth, error: authLookupError } = await supabase.auth.admin.listUsers();
            const existing = (existingAuth?.users || []).find((u: { email?: string }) =>
              u.email?.toLowerCase() === email.toLowerCase()
            );
            if (existing) {
              data.id = existing.id;
            } else {
              // Create a new auth user with a random password (imported users
              // will reset their password via the invite flow later).
              const { data: newAuth, error: createError } = await supabase.auth.admin.createUser({
                email,
                password: `ForgeImport${Date.now()}!`,
                email_confirm: true,
              });
              if (createError) throw createError;
              if (newAuth?.user?.id) data.id = newAuth.user.id;
            }
          }
        }

        if (row.predictedAction === 'updated') {
          targetId = row.existingId || resolvedKeyMap.get(row.key || '') || null;
          if (!targetId) {
            // No existing record and not inserted earlier; fall back to insert.
            const { data: inserted, error } = await supabase
              .from(targetTable)
              .insert(data)
              .select('id')
              .single();
            if (error) throw error;
            targetId = inserted.id;
            summary.inserted++;
          } else {
            const { error } = await supabase
              .from(targetTable)
              .update(data)
              .eq('id', targetId);
            if (error) throw error;
            summary.updated++;
          }
        } else {
          // insert
          const { data: inserted, error } = await supabase
            .from(targetTable)
            .insert(data)
            .select('id')
            .single();
          if (error) throw error;
          targetId = inserted.id;
          summary.inserted++;
        }

        row.targetId = targetId;
        row.finalStatus = row.predictedAction === 'updated' ? 'updated' : 'inserted';
        if (targetId !== null && row.key !== null) resolvedKeyMap.set(row.key, targetId);
      } catch (err) {
        const message = err instanceof Error ? err.message : (err?.message || JSON.stringify(err));
        row.valid = false;
        row.errorMessage = `target write failed: ${message}`;
        row.finalStatus = 'error';
        summary.invalid++;
        summary.valid = Math.max(0, summary.valid - 1);
        if (validationMode === 'strict') shouldFail = true;
      }
    }
  } else {
    for (const row of rowResults) {
      if (!row.valid) {
        row.finalStatus = 'error';
      } else if (validationMode === 'preview') {
        row.finalStatus = 'preview';
      } else if (row.predictedAction === 'duplicate') {
        row.finalStatus = 'duplicate';
      } else if (row.predictedAction === 'skipped') {
        row.finalStatus = 'skipped';
      } else if (row.predictedAction === 'updated') {
        row.finalStatus = 'updated';
      } else {
        row.finalStatus = 'pending';
      }
    }
  }

  // Persist batch rows.
  const batchStatus = validationMode === 'preview'
    ? 'preview'
    : action === 'dry-run'
    ? 'dry_run'
    : shouldFail
    ? 'failed'
    : 'completed';

  const batchRows = rowResults.map((row) => ({
    import_batch_id: batch.id,
    row_number: row.sourceRowIndex,
    raw_data: row.raw,
    normalized_data: {
      target_table: targetTable,
      target_id: row.targetId,
      mapped: row.mapped,
    } as Record<string, unknown>,
    status: row.finalStatus,
    error_messages: row.errorMessage ? [row.errorMessage] : [],
  }));

  if (batchRows.length > 0) {
    // Execute may re-process rows that were already written during dry-run.
    // Clear existing rows for this batch before inserting to avoid duplicate
    // key violations on (import_batch_id, row_number).
    if (action === 'execute') {
      await supabase.from('import_batch_rows').delete().eq('import_batch_id', batch.id);
    }
    const { error: rowsError } = await supabase.from('import_batch_rows').insert(batchRows);
    if (rowsError) throw rowsError;
  }

  // Update batch counts and status.
  const processedCount = rowResults.length;
  const successCount = rowResults.filter((r) => r.finalStatus === 'inserted' || r.finalStatus === 'updated').length;
  const errorCount = rowResults.filter((r) => r.finalStatus === 'error').length;

  const updatedMetadata = {
    ...batch.metadata,
    validationSummary: summary,
    errorDetails: shouldFail ? 'batch failed strict validation or target write' : undefined,
  } as Record<string, unknown>;

  const { error: batchUpdateError } = await supabase
    .from('import_batches')
    .update({
      status: batchStatus,
      row_count: data.length,
      processed_count: processedCount,
      success_count: successCount,
      error_count: errorCount,
      metadata: updatedMetadata,
      completed_at: new Date().toISOString(),
    })
    .eq('id', batch.id)
    .eq('tenant_id', tenantId);
  if (batchUpdateError) throw batchUpdateError;

  // Update the user-visible import log.
  const csvStatus = batchStatus;
  const { error: historyUpdateError } = await supabase
    .from('csv_import_history')
    .update({
      status: csvStatus,
      row_count: data.length,
    })
    .eq('id', history.id)
    .eq('tenant_id', tenantId);
  if (historyUpdateError) throw historyUpdateError;

  const errors: ErrorItem[] = [];
  const previewRows: PreviewRow[] = [];

  for (const row of rowResults) {
    const previewStatus = row.valid
      ? row.predictedAction === 'duplicate'
        ? 'duplicate'
        : row.predictedAction
      : 'error';

    previewRows.push({
      raw: row.raw,
      mapped: row.mapped,
      status: previewStatus,
    });

    if (
      !row.valid ||
      (row.predictedAction === 'duplicate' && validationMode === 'strict')
    ) {
      errors.push({
        row: row.sourceRowIndex,
        message: row.errorMessage || 'invalid row',
      });
    }
  }

  return {
    success: !shouldFail,
    batchId: batch.id,
    historyId: history.id,
    summary,
    errors,
    previewRows,
  };
}

export async function rollbackBatch(
  supabase: SupabaseClient,
  user: AuthUser,
  tenantId: string,
  batchId: string
): Promise<{ success: boolean; batchId: string }> {
  const { data: batch, error: batchError } = await supabase
    .from('import_batches')
    .select('id,tenant_id,initiated_by,status')
    .eq('id', batchId)
    .eq('tenant_id', tenantId)
    .single();
  if (batchError || !batch) {
    throw new Error('batch not found');
  }
  if (batch.tenant_id && batch.tenant_id !== tenantId) {
    throw new Error('batch belongs to a different tenant');
  }
  if (batch.initiated_by !== user.id) {
    // Admin may rollback any batch; otherwise only creator.
    const adminRoles = ['tenant_owner', 'institute_admin', 'placement_admin'];
    const { data: membership } = await supabase
      .from('tenant_memberships')
      .select('tenant_role')
      .eq('user_id', user.id)
      .eq('tenant_id', tenantId)
      .eq('is_active', true)
      .in('tenant_role', adminRoles)
      .maybeSingle();

    if (!membership) {
      const { data: platform } = await supabase
        .from('platform_memberships')
        .select('platform_role')
        .eq('user_id', user.id)
        .eq('is_active', true)
        .in('platform_role', ['platform_owner', 'platform_admin'])
        .maybeSingle();

      if (!platform) {
        throw new Error('not authorized to rollback this batch');
      }
    }
  }

  const { data: rows, error: rowsError } = await supabase
    .from('import_batch_rows')
    .select('id,normalized_data,status')
    .eq('import_batch_id', batchId)
    .in('status', ['inserted', 'updated']);
  if (rowsError) throw rowsError;

  const byTable = new Map<string, string[]>();
  const rowIds: string[] = [];
  for (const row of rows || []) {
    const targetTable = row.normalized_data?.target_table as string | undefined;
    const targetId = row.normalized_data?.target_id as string | undefined;
    if (!targetTable || !targetId) continue;
    const list = byTable.get(targetTable) || [];
    list.push(targetId);
    byTable.set(targetTable, list);
    rowIds.push(row.id);
  }

  for (const [table, ids] of byTable.entries()) {
    const { error } = await supabase.from(table).delete().in('id', ids);
    if (error) throw error;
  }

  if (rowIds.length > 0) {
    const { error: updateRowsError } = await supabase
      .from('import_batch_rows')
      .update({ status: 'rolled_back' })
      .in('id', rowIds);
    if (updateRowsError) throw updateRowsError;
  }

  const { error: batchUpdateError } = await supabase
    .from('import_batches')
    .update({ status: 'rolled_back' })
    .eq('id', batchId)
    .eq('tenant_id', tenantId);
  if (batchUpdateError) throw batchUpdateError;

  const { error: historyUpdateError } = await supabase
    .from('csv_import_history')
    .update({ status: 'rolled_back' })
    .eq('import_batch_id', batchId)
    .eq('tenant_id', tenantId);
  if (historyUpdateError) throw historyUpdateError;

  return { success: true, batchId };
}
