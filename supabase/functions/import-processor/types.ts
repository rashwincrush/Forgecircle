// Type definitions for the CSV import processor Edge Function.

export type ImportAction = 'dry-run' | 'execute' | 'rollback';

export type ValidationMode = 'strict' | 'lenient' | 'preview';
export type DuplicateStrategy = 'skip' | 'update' | 'error';

export interface ImportRequest {
  action: ImportAction;
  filePath?: string;
  targetTable?: string;
  columnMapping?: Record<string, string>;
  validationMode?: ValidationMode;
  duplicateStrategy?: DuplicateStrategy;
  csvImportHistoryId?: string;
  batchId?: string;
}

// V2 csv_import_history is a user-visible log; the job details live on import_batches.
export interface CsvImportHistory {
  id: string;
  user_id: string;
  tenant_id: string;
  file_name: string | null;
  file_size_bytes: number | null;
  row_count: number | null;
  status: string;
  import_batch_id: string | null;
  created_at: string;
  updated_at: string;
}

// V2 import_batches is the job root. Processor settings and summary are stored in metadata.
export interface ImportBatch {
  id: string;
  tenant_id: string;
  module_key: string;
  source: string;
  original_filename: string | null;
  file_url: string | null;
  status: string;
  row_count: number | null;
  processed_count: number;
  success_count: number;
  error_count: number;
  metadata: Record<string, unknown>;
  initiated_by: string | null;
  started_at: string | null;
  completed_at: string | null;
  created_at: string;
  updated_at: string;
}

// Convenience shape for metadata the processor reads/writes.
export interface ImportBatchMetadata {
  targetTable?: string;
  validationMode?: ValidationMode;
  duplicateStrategy?: DuplicateStrategy;
  columnMapping?: Record<string, string>;
  filePath?: string;
  validationSummary?: Summary;
  errorDetails?: string;
}

export interface RowResult {
  sourceRowIndex: number;
  raw: Record<string, string>;
  mapped: Record<string, unknown>;
  key: string | null;
  existingId: string | null;
  isDuplicate: boolean;
  valid: boolean;
  errorMessage: string;
  predictedAction: 'inserted' | 'updated' | 'skipped' | 'duplicate' | 'error';
  finalStatus: 'pending' | 'inserted' | 'updated' | 'skipped' | 'duplicate' | 'error' | 'preview';
  targetId: string | null;
}

export interface Summary {
  total: number;
  valid: number;
  invalid: number;
  duplicates: number;
  inserted: number;
  updated: number;
  skipped: number;
}

export interface PreviewRow {
  raw: Record<string, string>;
  mapped: Record<string, unknown>;
  status: string;
}

export interface ErrorItem {
  row: number;
  message: string;
}

export interface ProcessResult {
  success: boolean;
  batchId: string;
  historyId?: string;
  summary: Summary;
  errors: ErrorItem[];
  previewRows: PreviewRow[];
}
