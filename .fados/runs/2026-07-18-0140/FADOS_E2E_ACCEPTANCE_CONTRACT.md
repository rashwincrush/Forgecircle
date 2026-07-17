# FADOS E2E Acceptance Contract — ForgeCircle Gate 3 Core Data Importer

**Run ID:** `2026-07-18-0140`  
**Scope:** ForgeCircle Gate 3 — spreadsheet-based importer for alumni, students, and employers.  
**Work order capabilities:** spreadsheet templates, field mapping, dry-run validation, error preview, duplicate handling, import batches, rollback, audit history.  
**Method:** Source review + non-secret local validation (`pnpm lint`, `pnpm build`, `npx playwright test --list`) from the `fados-e2e-proof` skill. No live E2E test execution was performed.  
**Verifier persona council:** `@QAEngineer + @DebugDeep + @SecurityAudit + @ClaimSafety`

---

## ClaimSafety Checkpoint

| Category | Statement |
|----------|-----------|
| **Proven from source** | The importer is an upload-and-log UI shell. `CSVImportExport.js:225-271` uploads the raw file to `storage.csv_files` and inserts one row into `public.csv_import_history`, then stops. No backend processor (Edge Function, RPC, queue worker, or cron) exists in the repo. |
| **Proven from source** | `/admin/csv` is guarded by `AdminRoutes.jsx:95` inside an `admin_console_enabled` feature-flag block, `ProtectedRoute allowRoles=['admin','super_admin']`, `AdminGate`, and an in-component `!isAdmin` block (`CSVImportExport.js:347-355`). |
| **Proven from source** | The DB `csv_import_history` table supports only `validation_mode IN ('strict','skip_invalid')` and `duplicate_strategy IN ('skip','update','insert_anyway')` (`baseline_schema.sql:42003-42004`), while the UI exposes `lenient`/`preview` and `error` options (`CSVImportExport.js:52-63`). These non-default UI values will violate `CHECK` constraints. |
| **Proven from source** | There are no tables for `import_batches`, `import_batch_rows`, `import_errors`, or `rollback_import_batch`, and no Edge Function named `process_csv`, `dry_run_import`, `execute_import`, or `rollback_import` in `supabase/functions/` (directory listing checked). |
| **Proven from source** | `supabase/config.toml` only declares an `images` bucket; it does not declare `csv_files` (`config.toml` storage section). `supabase/types/database.types.ts:1785-1826` also omits the `validation_mode`, `duplicate_strategy`, and `validation_summary` columns that `baseline_schema.sql:42000-42002` defines. |
| **Unverified** | Whether the `20260720_003000_fc039_040_p0_batch_fix.sql` migration has been applied to the live Supabase project and whether the `csv_files` bucket is present in storage. |
| **Safety assertion** | No application source code, migrations, RLS, or config were edited. No secrets, tokens, or credentials are printed in this report. No destructive DB operations were run. |

---

## Gate 3 Acceptance Contract

| Capability | Acceptance Criterion (user-facing) | Source Evidence | E2E Proof Needed | Current Status |
|------------|------------------------------------|-----------------|------------------|----------------|
| **1. Spreadsheet templates** | Admin can download a CSV template that matches the selected target table and required columns. | `CSVExport.js:23-114` defines `customHeaders` per table, but there is no explicit "template download" button. `CSVImportExport.js:42-47` lists `SUPPORTED_TABLES` matching `CSVExport.js`. | E2E: click template/export button and assert downloaded file contains expected headers. | **FAIL** — no dedicated template download UI; only full export exists. |
| **2. Field mapping** | Admin selects a target table, and the UI displays CSV columns side-by-side with DB columns; mapping choices are persisted and used at import time. | `CSVImportExport.js:184-216` fetches table columns via `get_table_columns` RPC; `CSVImportExport.js:218-223` stores mapping; `CSVImportExport.js:543-605` renders mapping UI; `CSVImportExport.js:247-258` persists `mapping_config` to `csv_import_history`. | E2E: upload CSV, select table, assert mapping dropdowns populated, save mapping, assert `mapping_config` JSON saved. | **PARTIAL PASS** — UI exists and persists config, but the config is never consumed by a processor. |
| **3. Dry-run validation** | Admin can choose "Preview Only" and see a validation report without modifying target table rows. | `CSVImportExport.js:52-56` defines a `preview` validation mode; `CSVImportExport.js:253` writes `status: validationMode === 'preview' ? 'preview' : 'pending'`. There is no validation report computation in the UI. | E2E: select preview mode, submit, assert no target table rows changed and a validation summary is shown. | **FAIL** — UI writes `status='preview'` to history but performs no validation and returns no report. |
| **4. Error preview** | If validation fails, the UI lists per-row/field errors before the admin confirms the import. | No error aggregation or per-row error UI exists in `CSVImportExport.js`. `error_details` column exists in schema but is never populated by the component. | E2E: upload invalid CSV, assert error preview panel visible with specific row/field messages. | **FAIL** — not implemented. |
| **5. Duplicate handling** | Admin chooses `skip`/`update`/`error`; the import engine respects the choice on conflict. | `CSVImportExport.js:59-63` exposes `skip`/`update`/`error`; `CSVImportExport.js:257` persists `duplicate_strategy` to history. Schema `CHECK` constraint allows `skip`/`update`/`insert_anyway` only (`baseline_schema.sql:42003`). | E2E: import duplicate rows with each strategy and assert target table state. | **FAIL** — strategy is stored but never executed; UI `error` value also violates DB constraint. |
| **6. Import batches** | Imports are grouped into batches; admin can view batch progress, success/failure counts, and per-batch status. | No `import_batches` or `import_batch_rows` table exists. `csv_import_history` has one row per file upload, no batch grouping (`baseline_schema.sql:41988-42005`). | E2E: submit import, assert batch id created and progress visible. | **FAIL** — no batch model or processor. |
| **7. Rollback** | Admin can roll back an import batch, removing or reverting inserted rows. | No rollback RPC, Edge Function, or UI control exists. | E2E: import data, click rollback, assert target table rows reverted and history status updated. | **FAIL** — not implemented. |
| **8. Audit history** | All import/export actions are recorded with who, when, filename, target table, status, and options. | `CSVImportExport.js:89-106` fetches from `csv_import_history`; `CSVImportExport.js:247-258` logs uploads; `CSVExport.js:206-214` logs exports. | E2E: perform import/export, assert history rows appear with correct metadata. | **PARTIAL PASS** — history rows are created, but no per-batch errors or rollback events exist. |

---

## Verdict

**Gate 3 cannot be accepted from an E2E perspective.** The UI shell renders and can upload a file, but none of the work-order capabilities (dry-run, error preview, duplicate execution, batches, rollback) have a backend implementation. Additionally, the UI's `validation_mode` and `duplicate_strategy` options are inconsistent with the database `CHECK` constraints, which will cause insert failures when non-default options are selected.

---

## Next Actions

1. **Fix DB/UI enum mismatch:** align `CSVImportExport.js:52-63` with `baseline_schema.sql:42003-42004` (or update the schema).  
2. **Build backend processor:** create an Edge Function / RPC that reads the uploaded file from `storage.csv_files`, validates rows, applies duplicate strategy, writes target table rows, and updates `csv_import_history.status`.  
3. **Add batch/error/rollback tables and APIs** before the acceptance contract can pass.  
4. **Re-run this E2E proof** with a live or local Supabase stack after the backend exists.
