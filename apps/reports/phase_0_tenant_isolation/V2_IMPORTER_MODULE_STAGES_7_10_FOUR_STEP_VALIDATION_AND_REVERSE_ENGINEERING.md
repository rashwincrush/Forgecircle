# V2 Importer Module — Stages 7–10 Four-Step Validation & Reverse Engineering

**Date:** 2026-07-19  
**Scope:** CSV importer (`CSVImportExport.js`, `import-processor` Edge Function, `csv_import_history` / `import_batches` / `import_batch_rows` / `csv_files` / `get_table_columns`)  
**Environment:** Local V2 target (`postgres` on `127.0.0.1:54322`) + live source (`forgecircle_live`)  
**Interpretation:** Continuing the Stage 6 migration-stub validation with a code-to-schema reverse-engineering pass for the importer module. If you meant the ForgeRouter Gate 3 autopilot instead, reply and I will switch context.

---

## Stage 7 — Invariant Ledger (Schema-to-Code Invariants)

### Reverse Engineering

The importer has three layers:

1. **UI:** `apps/web/src/components/Admin/CSVImportExport.js`  
   - Calls `supabase.rpc('get_table_columns', { table_name })` to build the mapping dropdown.  
   - Calls `supabase.functions.invoke('import-processor', ...)` for `dry-run`, `execute`, and `rollback`.  
   - Reads/writes `csv_import_history` and `import_batches` to render history and status.  
   - Uploads to `storage.from('csv_files')`.

2. **Edge Function:** `supabase/functions/import-processor/`  
   - `index.ts` authenticates admin, resolves tenant, creates/reads `csv_import_history`, writes `import_batches` / `import_batch_rows`, updates status.  
   - `processor.ts` downloads CSV from `csv_files`, parses with PapaParse, validates rows, detects duplicates, writes target tables, supports rollback.  

3. **Database:**  
   - **Live source (`forgecircle_live`):** `csv_import_history` has `target_table`, `filename`, `validation_mode`, `duplicate_strategy`, `mapping_config`, `batch_id`, `record_count`, etc. `import_batches` has `csv_import_history_id`, `created_by`, `summary`, `status` as free text.  
   - **V2 target (`postgres`):** `csv_import_history` has `file_name`, `file_size_bytes`, `row_count`, `import_batch_id`, `status` enum. `import_batches` has `module_key`, `source`, `original_filename`, `file_url`, `metadata`, `initiated_by`, `started_at`, `completed_at`, etc.  

The code was built against the **live source schema**, not the V2 target schema. The migration stubs map data, but the app/processor code will fail against V2 until it is updated.

### Four-Step Validation

| Criterion | Score | Reason |
|-----------|-------|--------|
| **Source Credibility (SC)** | 85 | Evidence is direct source code and live/V2 catalog queries. Live DB is a schema snapshot with no rows; V2 DB has seed rows. No runtime end-to-end test was run. |
| **Data Accuracy (DA)** | 35 | Multiple hard schema mismatches between the current importer code and the V2 target schema. The V2 `import_status_enum` is also missing labels used by the code and live data. |
| **Alignment with Purpose (AP)** | 45 | The module is intended to import CSVs in V2, but the current code cannot run against the V2 schema as-is. |
| **Alignment with System (AS)** | 60 | V2 RLS/tenant policies exist for `csv_import_history`/`import_batches`/`import_batch_rows`, but the function/bucket dependencies (`get_table_columns`, `csv_files`) are missing or misaligned. |

### Findings (P0/P1/P2)

| # | Invariant | Expected | Actual | Severity |
|---|-----------|----------|--------|----------|
| INV-7.1 | `csv_import_history` columns must support the fields the UI/processor write (`target_table`, `validation_mode`, `duplicate_strategy`, `mapping_config`, `batch_id`) | Present | Missing in V2 | **P0** |
| INV-7.2 | `import_batches` columns must match processor inserts (`csv_import_history_id`, `created_by`, `summary`) | Present | V2 uses `module_key`, `source`, `initiated_by`, `metadata` | **P0** |
| INV-7.3 | `import_status_enum` must include every status the code/live data use | `pending, validating, processing, completed, failed, cancelled` + `dry_run, preview, rolled_back` | Only `pending, validating, processing, completed, failed, cancelled` | **P0** |
| INV-7.4 | `get_table_columns(text)` RPC must exist and be callable in V2 | Present | Missing in V2 | **P0** |
| INV-7.5 | `storage.csv_files` bucket and policies must exist in V2 | Present | Bucket missing in `postgres` (`storage.buckets` empty) | **P0** |
| INV-7.6 | `csv_import_history` must have a `target_table` allowed-value check or enum | `target_table` column + CHECK/enum | V2 column missing | **P0** |

---

## Stage 8 — Hardening Plan (Code-to-Schema Alignment)

### Reverse Engineering

The current importer pipeline is wired to the **live source schema**:

```
CSVImportExport.js
  ├─ rpc('get_table_columns', { table_name })
  ├─ storage.from('csv_files').upload(path, file)
  └─ functions.invoke('import-processor', { action, filePath, targetTable,
       columnMapping, validationMode, duplicateStrategy })

import-processor/index.ts
  ├─ getAuthenticatedAdmin(req)
  ├─ resolveTenantId(user.id)
  ├─ insert into csv_import_history (user_id, filename, target_table,
  │   validation_mode, duplicate_strategy, mapping_config, tenant_id, status)
  └─ processImport(...) or rollbackBatch(...)

import-processor/processor.ts
  ├─ downloadCsv from storage.csv_files
  ├─ parseCsv with PapaParse
  ├─ validateRow / buildColumnMapping / makeKey
  ├─ loadExistingMap (tenant-scoped)
  ├─ insert/update target tables (tenant-scoped)
  ├─ insert import_batches (csv_import_history_id, created_by, summary)
  ├─ insert import_batch_rows (batch_id, raw_data, status, ...)
  └─ update csv_import_history set batch_id, status, validation_summary
```

V2 target schema breaks this pipeline in five places:

1. `get_table_columns` does not exist in V2.
2. `csv_files` bucket does not exist in V2.
3. `csv_import_history` in V2 does not have `filename`, `target_table`, `validation_mode`, `duplicate_strategy`, `mapping_config`, `batch_id`.
4. `import_batches` in V2 does not have `csv_import_history_id`, `created_by`, `summary`; instead it has `module_key`, `source`, `original_filename`, `file_url`, `metadata`, `initiated_by`.
5. `import_status_enum` is too narrow.

### Four-Step Validation

| Criterion | Score | Reason |
|-----------|-------|--------|
| **SC** | 80 | Source code, schema catalog, and a targeted insert test prove the enum mismatch. |
| **DA** | 30 | The code-to-schema mapping is incorrect for V2. The migration stub also casts live `status` values to an enum that does not contain them. |
| **AP** | 40 | A hardened importer module must be runnable in V2; currently it is not. |
| **AS** | 55 | V2 RLS/tenant framework is in place, but the importer-specific schema and RPC/bucket dependencies are missing. |

### Hardening Actions Required

| # | Action | Priority | Evidence |
|---|--------|----------|----------|
| H-8.1 | Redesign `csv_import_history` V2 columns to include `target_table`, `validation_mode`, `duplicate_strategy`, `mapping_config`, `batch_id` (or split into `import_batches`) | P0 | <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/CSVImportExport.js" />, <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/functions/import-processor/types.ts" /> |
| H-8.2 | Redesign `import_batches` V2 columns to match processor output (`csv_import_history_id`, `created_by`, `summary`) OR update processor/UI to use V2 columns (`initiated_by`, `metadata`) | P0 | <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/functions/import-processor/processor.ts" lines="371-384" />, V2 catalog |
| H-8.3 | Expand `import_status_enum` to include `dry_run`, `preview`, `rolled_back`, `inserted`, `updated`, `skipped`, `duplicate`, `error` or split status semantics across `import_batches` and `import_batch_rows` | P0 | Test: `UPDATE import_batches SET status='dry_run'` fails with `invalid input value for enum import_status_enum` |
| H-8.4 | Add `get_table_columns(text)` to V2 or update UI to fetch columns from a new allow-list endpoint | P0 | Function missing in V2 `pg_proc`; UI calls it at <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/CSVImportExport.js" lines="236-255" /> |
| H-8.5 | Create `csv_files` bucket and storage policies in V2 or update `config.toml` and seed SQL | P0 | `storage.buckets` has no `csv_files` in V2; `config.toml` declares it but current `postgres` DB does not. |
| H-8.6 | Add a module-entitlement check in `import-processor` (`fc_tenant_module_enabled(tenant_id, 'imports')`) | P1 | Processor bypasses V2 RLS and does not check module flag. |
| H-8.7 | Wrap batch writes in a transaction or compensating saga to avoid partial imports | P1 | `processor.ts` issues sequential `insert`/`update` calls with no `BEGIN/COMMIT`. |
| H-8.8 | Delete storage object if `csv_import_history` insert fails | P2 | `CSVImportExport.js` uploads first, inserts history second; no compensation. |
| H-8.9 | Add `bulk_import_enabled` feature flag instead of relying only on `admin_console_enabled` | P2 | UI route gated by `admin_console_enabled`. |
| H-8.10 | Add per-tenant/per-user upload quotas and rate limits | P2/P3 | Not implemented. |

---

## Stage 9 — Fix Queue (Prioritized Migration Remediation)

### Reverse Engineering

Fixes must happen in this order because later steps depend on earlier ones:

1. **Schema alignment** — V2 tables/RPC/bucket must match what the code uses, or the code must be rewritten for V2.  
2. **Data migration stub repair** — `messaging_notifications_imports.sql` must cast/map statuses without hitting the missing enum labels.  
3. **Code alignment** — `CSVImportExport.js` and `import-processor` must target V2 column names.  
4. **End-to-end validation** — dry-run, execute, rollback in V2 with synthetic CSVs.  
5. **RLS/tenant/module-entitlement verification** — run `db_health_check.sql` + `two_tenant_tests.sql` after all changes.

### Four-Step Validation

| Criterion | Score | Reason |
|-----------|-------|--------|
| **SC** | 75 | Reverse-engineered from code dependencies and V2 schema. Some gaps are inferred from the V2_DATA_MIGRATION_MAP. |
| **DA** | 40 | The fix order is sound, but several P0 items are prerequisites; the module cannot be partially migrated without them. |
| **AP** | 50 | Directly supports the goal of a runnable V2 importer module. |
| **AS** | 60 | Aligns with the V2 tenant/RLS/module framework but requires schema changes in the V2 blueprint. |

### Fix Queue

| # | Fix | Priority | Blocker For |
|---|-----|----------|-------------|
| F-9.1 | Expand `import_status_enum` or replace `import_batches.status`/`import_batch_rows.status` with a wider enum/text + CHECK | P0 | Any `import_batches`/`import_batch_rows` insert with `dry_run`/`preview`/`rolled_back`/row action statuses |
| F-9.2 | Add `get_table_columns(text)` to V2 | P0 | Column-mapping UI in V2 |
| F-9.3 | Create `storage.csv_files` bucket + policies in V2 (via blueprint or seed) | P0 | File upload in V2 |
| F-9.4 | Align `csv_import_history` V2 schema with processor/UI (`target_table`, `validation_mode`, `duplicate_strategy`, `mapping_config`, `batch_id`/`import_batch_id`) | P0 | Processor `processImport` history update and UI history query |
| F-9.5 | Align `import_batches` V2 schema with processor/UI OR refactor processor to use V2 columns | P0 | Batch insert and rollback |
| F-9.6 | Repair `messaging_notifications_imports.sql` status casts for rows with non-enum labels | P0 | Data load from live to V2 |
| F-9.7 | Add `fc_tenant_module_enabled` check to `import-processor` | P1 | Module-gated multi-tenant behavior |
| F-9.8 | Add transaction/compensation around batch writes | P1 | Data integrity during partial failures |
| F-9.9 | Add `bulk_import_enabled` feature flag | P2 | Safe rollout controls |
| F-9.10 | Add upload/import quotas and rate limits | P2/P3 | Cost/abuse controls |

---

## Stage 10 — Approval Gate

### Verdict

**BLOCKED — P0 schema alignment required before Fix Mode.**

The Stage 6 migration stubs moved table rows, but the importer module is not yet executable in V2. The current `CSVImportExport.js` + `import-processor` are wired to the live source schema and will fail against the V2 target because of missing columns, missing enum labels, missing RPC, and missing storage bucket.

### Four-Step Validation Summary

| Stage | SC | DA | AP | AS | Average |
|-------|:--:|:--:|:--:|:--:|:-------:|
| 7 Invariant Ledger | 85 | 35 | 45 | 60 | 56 |
| 8 Hardening Plan | 80 | 30 | 40 | 55 | 51 |
| 9 Fix Queue | 75 | 40 | 50 | 60 | 56 |
| **Overall** | **80** | **35** | **45** | **58** | **54.5** |

### Conditions to Lift the Block

1. F-9.1 through F-9.6 are designed/approved (schema + data migration stub fixes).
2. A synthetic end-to-end import (`dry-run` → `execute` → `rollback`) passes in the isolated V2 environment.
3. `db_health_check.sql` and `two_tenant_tests.sql` pass after the fixes.

### Required Approval

To proceed to Fix Mode for the importer module, reply with exactly:

```text
Approve Fix Mode for V2 importer module.
```

Any other message will be treated as a pause / not approved.

---

## Evidence Log

- V2 `import_status_enum` labels: `pending`, `validating`, `processing`, `completed`, `failed`, `cancelled`.
- Insert test: `UPDATE import_batches SET status='dry_run'` fails with `invalid input value for enum import_status_enum: "dry_run"`.
- V2 `csv_import_history` columns: `id`, `user_id`, `tenant_id`, `file_name`, `file_size_bytes`, `row_count`, `status`, `import_batch_id`, `created_at`, `updated_at`.
- Live `csv_import_history` columns include `target_table`, `validation_mode`, `duplicate_strategy`, `mapping_config`, `batch_id`, `filename`, `record_count`.
- V2 `import_batches` columns include `module_key`, `source`, `original_filename`, `file_url`, `metadata`, `initiated_by`, `started_at`, `completed_at`.
- Live `import_batches` columns include `csv_import_history_id`, `created_by`, `summary`.
- `get_table_columns` exists in live, missing in V2.
- `storage.csv_files` bucket missing in V2 `storage.buckets`.
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/functions/import-processor/processor.ts" /> and <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/CSVImportExport.js" /> use the live schema.
