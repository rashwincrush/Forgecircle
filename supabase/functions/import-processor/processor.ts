// CSV import processing logic: parse, validate, detect duplicates, write target rows.

import Papa from 'https://esm.sh/papaparse@5.4.1';
import type {
  CsvImportHistory,
  DuplicateStrategy,
  ErrorItem,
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

const DEFAULT_TENANT_ID = '00000000-0000-0000-0000-000000000001';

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
  tenantId: string
): Promise<string | null> {
  const candidates = [
    `${tenantId}/${fileName}`,
    fileName,
  ];

  for (const path of candidates) {
    try {
      const { error } = await supabase.storage.from('csv_files').download(path);
      if (!error) return path;
    } catch {
      // try next candidate
    }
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

export async function processImport(
  supabase: SupabaseClient,
  user: AuthUser,
  tenantId: string,
  history: CsvImportHistory,
  action: 'dry-run' | 'execute',
  filePath: string
): Promise<ProcessResult> {
  const targetTable = history.target_table === 'job_postings' ? 'jobs' : history.target_table;
  const validationMode: ValidationMode = history.validation_mode || 'strict';
  const duplicateStrategy: DuplicateStrategy = history.duplicate_strategy || 'skip';

  const text = await downloadCsv(supabase, filePath);
  const { fields, data } = parseCsv(text);

  const fieldMap = buildColumnMapping(targetTable, fields, history.mapping_config);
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

  // Persist batch and rows.
  const batchStatus = validationMode === 'preview'
    ? 'preview'
    : action === 'dry-run'
    ? 'dry_run'
    : shouldFail
    ? 'failed'
    : 'completed';

  const { data: batch, error: batchError } = await supabase
    .from('import_batches')
    .insert({
      csv_import_history_id: history.id,
      tenant_id: tenantId,
      created_by: user.id,
      status: batchStatus === 'completed' ? 'pending' : batchStatus,
      summary: {},
    })
    .select('id')
    .single();
  if (batchError || !batch) {
    throw new Error(`failed to create import batch: ${batchError?.message || 'unknown'}`);
  }

  const batchRows = rowResults.map((row) => ({
    batch_id: batch.id,
    tenant_id: tenantId,
    source_row_index: row.sourceRowIndex,
    raw_data: row.raw,
    status: row.finalStatus,
    error_message: row.errorMessage || null,
    target_table: targetTable,
    target_id: row.targetId,
  }));

  if (batchRows.length > 0) {
    const { error: rowsError } = await supabase.from('import_batch_rows').insert(batchRows);
    if (rowsError) throw rowsError;
  }

  const { error: batchUpdateError } = await supabase
    .from('import_batches')
    .update({ status: batchStatus, summary: summary as unknown as Record<string, unknown> })
    .eq('id', batch.id);
  if (batchUpdateError) throw batchUpdateError;

  const csvStatus = validationMode === 'preview'
    ? 'preview'
    : action === 'dry-run'
    ? 'dry_run'
    : shouldFail
    ? 'failed'
    : 'completed';

  const { error: historyUpdateError } = await supabase
    .from('csv_import_history')
    .update({
      batch_id: batch.id,
      tenant_id: tenantId,
      status: csvStatus,
      validation_summary: summary as unknown as Record<string, unknown>,
    })
    .eq('id', history.id);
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
    .select('id,tenant_id,created_by,status')
    .eq('id', batchId)
    .single();
  if (batchError || !batch) {
    throw new Error('batch not found');
  }
  if (batch.tenant_id && batch.tenant_id !== tenantId) {
    throw new Error('batch belongs to a different tenant');
  }
  if (batch.created_by !== user.id) {
    // Admin may rollback any batch; otherwise only creator.
    const { data: profile } = await supabase
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single();
    const role = profile?.role;
    if (role !== 'admin' && role !== 'super_admin') {
      throw new Error('not authorized to rollback this batch');
    }
  }

  const { data: rows, error: rowsError } = await supabase
    .from('import_batch_rows')
    .select('id,target_table,target_id,status')
    .eq('batch_id', batchId)
    .in('status', ['inserted', 'updated'])
    .not('target_id', 'is', null)
    .not('target_table', 'is', null);
  if (rowsError) throw rowsError;

  const byTable = new Map<string, string[]>();
  for (const row of rows || []) {
    const list = byTable.get(row.target_table) || [];
    list.push(row.target_id);
    byTable.set(row.target_table, list);
  }

  for (const [table, ids] of byTable.entries()) {
    const { error } = await supabase.from(table).delete().in('id', ids);
    if (error) throw error;
  }

  const rowIds = (rows || []).map((r: { id: string }) => r.id);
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
    .eq('id', batchId);
  if (batchUpdateError) throw batchUpdateError;

  return { success: true, batchId };
}
