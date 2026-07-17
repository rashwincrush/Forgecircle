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

export interface CsvImportHistory {
  id: string;
  target_table: string;
  filename: string;
  validation_mode: ValidationMode;
  duplicate_strategy: DuplicateStrategy;
  mapping_config: Record<string, string> | null;
  tenant_id: string | null;
  user_id: string;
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
  summary: Summary;
  errors: ErrorItem[];
  previewRows: PreviewRow[];
}
