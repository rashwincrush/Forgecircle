# FADOS Reverse Engineering Report — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0138  
**Scope:** ForgeCircle Gate 3 — spreadsheet-based importer for alumni, students, and employers. Required capabilities per the work order: spreadsheet templates, field mapping, dry-run validation, error preview, duplicate handling, import batches, rollback, and audit history.  
**Method:** Source-only reverse engineering following the `fados-reverse-engineering` skill. Read UI code, route/auth layers, Supabase baseline schema, the `20260720_003000_fc039_040_p0_batch_fix.sql` migration, `config.toml`, `README_ACTIVE_CHAIN.md`, CI, archived E2E spec, and the previous FADOS run artifacts. No source files were edited; no live database queries were executed.  
**Verifier persona council:** `@DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer`  

---

## ClaimSafety Checkpoint

| Category | Statement |
|----------|-----------|
| **Proven from source** | `CSVImportExport.js` is an upload-and-log shell; it stores the raw file in `storage.csv_files` and inserts one row into `public.csv_import_history`, then stops. No backend processor exists in the repo. |
| **Proven from source** | `CSVImportExport.js` parses CSV in the browser with `FileReader.readAsText()` and `split('\n')`/`split(',')` with simple quote stripping. It does **not** strip BOM, handle quoted commas, escaped quotes, or CRLF. |
| **Proven from source** | `csv_import_history` is constrained to `validation_mode IN ('strict','skip_invalid')` and `duplicate_strategy IN ('skip','update','insert_anyway')`; the UI offers `strict/lenient/preview` and `skip/update/error`, so non-default UI values will violate the DB `CHECK` constraints. |
| **Proven from source** | `/admin/csv` is guarded by the `admin_console_enabled` feature flag, `ProtectedRoute` `allowRoles=['admin','super_admin']` with `requiredPermission="access:all"`, `AdminGate`, and an in-component `isAdmin` check. |
| **Proven negative** | No tables named `import_batches`, `import_batch_rows`, or `import_errors` exist in `supabase/migrations/20241207_000000_baseline_schema.sql`. No RPC or Edge Function named `process_csv`, `dry_run_import`, `execute_import`, or `rollback_import_batch` exists in `supabase/functions` or in the schema. |
| **Proven negative** | `supabase/config.toml` only defines an `images` bucket (`config.toml:103-106`); it does **not** define `csv_files`. `README_ACTIVE_CHAIN.md` does not list `20260720_003000_fc039_040_p0_batch_fix.sql`. |
| **Contradiction** | The `20260720_003000_fc039_040_p0_batch_fix.sql` migration uses `public.is_site_admin(auth.uid())` in `storage.objects` policies, but `is_site_admin()` is declared with zero arguments in `baseline_schema.sql:22586-22597`. `applied_migrations_log.sql:1112` claims the policies use `is_admin(auth.uid())`. These three sources do not agree. |
| **Unverified** | Whether the `20260720` migration has actually been applied to the live Supabase project and whether `csv_files` bucket/policies are currently valid in storage. |
| **Unverified** | Whether `multi_tenant_enabled` is `true` or `false` in production; the README says it is currently `false` (`README_ACTIVE_CHAIN.md:64`). |

---

## Source Inventory

| # | File | Key Lines / Sections | Purpose |
|---|------|----------------------|---------|
| 1 | `apps/web/src/components/Admin/CSVImportExport.js` | `1-713` | Import/export wizard, upload, preview, mapping, options, history panel. |
| 2 | `apps/web/src/components/Admin/CSVExport.js` | `1-320` | Export-only UI, download helper, history row logging for exports. |
| 3 | `apps/web/src/routes/AdminRoutes.jsx` | `81-116` | `/admin/csv` route registration inside `admin_console_enabled` gate. |
| 4 | `apps/web/src/components/Auth/ProtectedRoute.js` | `10-91` | Auth, role, permission, and approval/onboarding gating. |
| 5 | `apps/web/src/components/Admin/AdminGate.js` | `11-16` | Admin/super_admin only gate for admin console routes. |
| 6 | `apps/web/src/contexts/AuthContext.js` | `962-998` | `getUserRole`, `isAdmin`, `isAdminLike`, `isAdminFn`, `isSuperAdminFn` derivation. |
| 7 | `apps/web/src/hooks/useFeatureFlag.js` | `27-111`, `124-212` | `useFeatureFlag` and `useFeatureFlagChecker` hooks used by `AdminRoutes`. |
| 8 | `apps/web/src/utils/csv.js` | `1-15` | Client-side CSV download utility used by other parts of the app. |
| 9 | `apps/web/src/utils/fileValidation.js` | `1-94` | Magic-byte image/PDF validator; no CSV signatures. |
| 10 | `apps/web/src/utils/logger.js` | `1-176` | Logger that is a no-op in production. |
| 11 | `supabase/migrations/20241207_000000_baseline_schema.sql` | `198-211`, `2615-2794`, `41985-42005`, `43384-43415`, `47213-47233`, `52292-53163`, `54798-54801`, `57697-57906`, `59416`, `67171-67173`, `71525-71527` | Baseline schema: enums, `profiles`, `csv_import_history`, `job_postings` view, constraints/indexes, triggers, RLS policies, grants. |
| 12 | `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql` | `31-127` | `csv_files` bucket, storage policies, `csv_import_history` grant changes, immutability triggers. |
| 13 | `supabase/applied_migrations_log.sql` | `1107-1125` | Remediation log for the 20260720 batch. |
| 14 | `supabase/config.toml` | `94-107` | Storage configuration; only `images` bucket is declared. |
| 15 | `supabase/migrations/README_ACTIVE_CHAIN.md` | `1-35` | Active migration list; `20260720` migration is absent. |
| 16 | `supabase/types/database.types.ts` | `1785-1826` | Supabase-generated TypeScript type for `csv_import_history` (no relationships). |
| 17 | `.github/workflows/ci.yml` | `1-260` | CI pipeline; no CSV import E2E or unit tests. |
| 18 | `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts` | `1-303` | Archived E2E spec; explicitly skips real upload/import. |
| 19 | `.fados/runs/2026-07-18-0130/FADOS_DISCOVERY_REPORT.md` | `1-136` | Prior FADOS discovery. |
| 20 | `.fados/runs/2026-07-18-0130/FADOS_ENTERPRISE_GAP_REGISTER.md` | `1-44` | Prior enterprise gap register. |
| 21 | `.fados/runs/2026-07-18-0130/FADOS_INVARIANT_LEDGER.md` | `1-93` | Prior invariant ledger. |
| 22 | `.fados/runs/2026-07-18-0130/FADOS_MISSING_LAYERS_REPORT.md` | `1-214` | Prior missing-layers report. |
| 23 | `.fados/runs/2026-07-18-0130/FADOS_HARDENING_PLAN.md` | `1-158` | Prior hardening plan. |
| 24 | `.fados/runs/2026-07-18-0130/FADOS_FIX_QUEUE.md` | `1-66` | Prior prioritized fix queue. |
| 25 | `.fados/runs/2026-07-18-0130/FADOS_APPROVAL_GATE.md` | `1-38` | Prior approval gate. |

---

## 1. Reverse-Engineered Narrative

### 1.1 What the importer actually does

The Gate 3 importer is a **React UI shell** (`CSVImportExport.js`) wrapped by admin-only route guards. The real data-import engine is **missing** in the repository.

1. **Route access.** The `/admin/csv` route is registered in `AdminRoutes.jsx:95` inside an `{isEnabled('admin_console_enabled') && (...)}` block (`AdminRoutes.jsx:87`). It uses `ProtectedRoute` with `allowRoles={['admin','super_admin']}` and `requiredPermission="access:all"`, then `AdminGate`, then an `ErrorBoundary`. `AdminGate.js:11-16` only allows `admin` or `super_admin`. `ProtectedRoute.js:67-69` enforces `requireAdmin`, and `ProtectedRoute.js:87-91` enforces `requiredPermission`/`isSuperAdminOnly`.
2. **Auth derivation.** `AuthContext.js:962-974` derives `userRole` from `profile.role` (with fallbacks), and `AuthContext.js:976` sets `isAdmin = userRole === 'admin' || userRole === 'super_admin' || !!profile?.is_admin`. The component itself also bails out if `!isAdmin` (`CSVImportExport.js:347-355`).
3. **File selection and validation.** `CSVImportExport.js:108-130` accepts the first file from the `<input type="file">`, checks that `file.name.toLowerCase().endsWith('.csv')`, and that size is ≤ 5 MB (`MAX_FILE_SIZE_MB = 5`, `CSVImportExport.js:49`). There is no content/MIME/magic-byte validation for CSV.
4. **Client-side preview.** `CSVImportExport.js:132-182` reads the entire file as text, splits on `\n`, then splits each line on `,` and trims quotes with `/^"|"$/g`. It keeps only rows `1..5` (`Math.min(lines.length, 6)`) and stores them in `previewData`. It does not strip UTF-8 BOM, handle embedded commas, escaped quotes, or CRLF.
5. **Target table and column mapping.** `SUPPORTED_TABLES` at `CSVImportExport.js:42-47` lists `profiles`, `events`, `companies`, `job_postings`. `handleTableChange` (`CSVImportExport.js:208-216`) calls `fetchTableColumns`, which invokes `supabase.rpc('get_table_columns', { table_name: tableName })` (`CSVImportExport.js:190`). It filters out `id`, `created_at`, `updated_at` (`CSVImportExport.js:195-197`). `handleColumnMappingChange` (`CSVImportExport.js:218-223`) stores `{ csvColIndex: dbColumn }` in `columnMapping`.
6. **Validation and duplicate options.** `VALIDATION_MODES` (`CSVImportExport.js:52-56`) are `strict`, `lenient`, `preview`. `DUPLICATE_STRATEGIES` (`CSVImportExport.js:59-63`) are `skip`, `update`, `error`. These are rendered as Select controls in the review step (`CSVImportExport.js:621-663`). The selected values are written directly into the `csv_import_history` row.
7. **Upload and history insert.** `handleSubmit` (`CSVImportExport.js:225-271`) generates a random file name with `Date.now()` and `Math.random()` (`CSVImportExport.js:232-234`), uploads to `supabase.storage.from('csv_files').upload(filePath, selectedFile, { cacheControl: '3600', upsert: false })` (`CSVImportExport.js:236-242`), and then inserts one row into `public.csv_import_history` (`CSVImportExport.js:247-258`) containing `user_id`, `filename`, `record_count`, `status`, `target_table`, `mapping_config`, `validation_mode`, and `duplicate_strategy`.
8. **What happens after insert.** Nothing. There is no Edge Function, cron, trigger, or RPC in the repo that reads the uploaded file from `csv_files` and inserts/updates the target table. `supabase/functions` contains 27 Edge Functions but none related to CSV processing (`find_file_by_name` and `grep` both returned zero matches).
9. **Export side.** `CSVExport.js:122-224` calls `supabase.from(tableName).select('*')`, builds a CSV string with quote escaping and a UTF-8 BOM, triggers a download, and logs the export in `csv_import_history` with `action_type: 'export'` (`CSVExport.js:207-214`).
10. **History panel.** `fetchImportHistory` (`CSVImportExport.js:89-106`) selects `*` from `csv_import_history` ordered by `created_at` and renders rows with status chips. Because the RLS policy is `auth.uid() = user_id` (`baseline_schema.sql:57700`), a user can only see their own history rows.

### 1.2 What the database actually stores

- `csv_import_history` is created in `baseline_schema.sql:41988-42005`. Columns include `id` (uuid PK), `created_at`, `updated_at`, `user_id`, `filename`, `record_count`, `status` (default `pending`), `target_table`, `error_details`, `mapping_config` (jsonb), `action_type`, `validation_mode` (default `strict`), `duplicate_strategy` (default `skip`), `validation_summary` (jsonb default `{}`).
- `CHECK` constraints: `chk_duplicate_strategy` allows `skip`, `update`, `insert_anyway` (`baseline_schema.sql:42003`); `chk_validation_mode` allows `strict`, `skip_invalid` (`baseline_schema.sql:42004`).
- RLS is enabled (`baseline_schema.sql:59416`) with only two policies: `Import history visible to creator` for `SELECT` (`baseline_schema.sql:57697-57700`) and `User can insert import history` for `INSERT` (`baseline_schema.sql:57903-57906`).
- `csv_import_history` has `idx_csv_import_history_user` on `user_id` (`baseline_schema.sql:49603-49606`) and an `update_csv_import_history_updated_at` trigger (`baseline_schema.sql:54798-54801`).
- `csv_import_history.user_id` has **no foreign key** to `profiles.id` and `target_table` has no `CHECK` or enum (`database.types.ts:1785-1826`, `Relationships: []`).

### 1.3 Storage bucket and policies

- The `20260720_003000_fc039_040_p0_batch_fix.sql` migration creates the `csv_files` bucket as private, 10 MB, with MIME types `text/csv`, `application/vnd.ms-excel`, and `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` (`20260720:31-38`).
- It creates three `storage.objects` policies (`csv_files_upload_admin`, `csv_files_read_admin`, `csv_files_delete_admin`) with `WITH CHECK / USING (bucket_id = 'csv_files' AND public.is_site_admin(auth.uid()))` (`20260720:43-70`).
- `public.is_site_admin()` is declared in `baseline_schema.sql:22586-22597` as `RETURNS boolean` with **zero** parameters. Calling `is_site_admin(auth.uid())` with one argument would not match this signature. The one-argument admin helpers that exist are `public.is_admin(uuid)` (`baseline_schema.sql:22000`), `public.is_admin_like(uuid)` (`baseline_schema.sql:22030`), and `public.is_super_admin(uuid)` (`baseline_schema.sql:22625`).
- `public.is_site_admin()` itself checks `profiles.is_admin = true OR role IN ('admin','super_admin')` for `auth.uid()`.

### 1.4 Column-enumeration RPC

- `public.get_table_columns(text)` is declared in `baseline_schema.sql:20316-20335` as `SECURITY DEFINER`. It queries `information_schema.columns` for `table_schema = 'public' AND table_name = table_name`, returning `column_name`, `data_type`, `is_nullable`, `column_default` for **any** caller-supplied public table name.
- Grants at `baseline_schema.sql:67171-67173` give `ALL` to `authenticated` and `service_role`. There is no admin/role check inside the function.

---

## 2. Key Findings

| ID | Finding | Evidence | Severity |
|----|---------|----------|----------|
| RE-01 | **No backend import engine exists.** The UI uploads a file and writes a history row, but no code reads the file and inserts/updates `profiles`/`events`/`companies`/`jobs`. | `CSVImportExport.js:225-271`; `supabase/functions` grep; no `process_csv`/`import` matches | P0 |
| RE-02 | **DB `CHECK` constraints reject the UI's non-default validation/duplicate values.** `lenient`/`preview` and `error` are not allowed by `csv_import_history` constraints. | `CSVImportExport.js:52-63`; `baseline_schema.sql:42003-42004` | P0 |
| RE-03 | **`record_count` is wrong for files > 5 data rows.** It stores `previewData.dataRows.length`, which is capped at 5. | `CSVImportExport.js:150-156`, `:252` | P2 |
| RE-04 | **CSV parser is naive and will corrupt real-world files.** `split('\n')`/`split(',')` does not handle quoted commas, escaped quotes, CRLF, or BOM. `CSVExport.js` emits a BOM (`CSVExport.js:190-191`), which would break re-import. | `CSVImportExport.js:140-153`; `CSVExport.js:190-191` | P1 |
| RE-05 | **`job_postings` is a view, not a table.** `CSVImportExport.js` lists it as an import target, but inserts must go to the `jobs` table. | `CSVImportExport.js:46`; `baseline_schema.sql:43384-43415` | P1 |
| RE-06 | **Storage policy expression may be invalid.** `public.is_site_admin(auth.uid())` is used, but `is_site_admin()` takes no arguments in the baseline schema. | `20260720:49,59,69`; `baseline_schema.sql:22586-22597` | P1 |
| RE-07 | **`get_table_columns(text)` exposes public schema to any authenticated user.** No admin check and granted to `authenticated`. | `baseline_schema.sql:20316-20335`, `:67171-67173`; `CSVImportExport.js:190` | P2 |
| RE-08 | **`csv_import_history` rows are only visible to their creator.** No super_admin/admin-wide policy. | `baseline_schema.sql:57700` | P2 |
| RE-09 | **No `import_batches`, `import_batch_rows`, or `import_errors` tables.** Batch, row-level error, and rollback primitives are absent. | grep across `baseline_schema.sql` | P0 |
| RE-10 | **`csv_files` bucket is not declared in `config.toml`.** Only `images` bucket is configured. | `config.toml:103-106` | P2 |
| RE-11 | **`README_ACTIVE_CHAIN.md` omits `20260720_003000_fc039_040_p0_batch_fix.sql`.** | `README_ACTIVE_CHAIN.md` active-chain table | P2 |
| RE-12 | **No CI test exercises real upload/import.** The archived E2E spec explicitly skips real uploads; current CI `.github/workflows/ci.yml` runs a cross-module smoke list that does not include CSV import. | `tests_archive/.../admin-impersonation-csv-import.spec.ts:300-303`; `.github/workflows/ci.yml:188-197` | P1 |

---

## 3. Cross-Check Against Prior FADOS Findings

The prior FADOS run (2026-07-18-0130) correctly identified the majority of the above issues. This reverse-engineering pass confirms:

- **Confirmed:** importer is a UI shell with no backend processor (`FADOS_DISCOVERY_REPORT.md` finding 15, `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-001).
- **Confirmed:** `validation_mode` and `duplicate_strategy` UI/DB mismatch (`FADOS_DISCOVERY_REPORT.md` findings 11-12, `FADOS_INVARIANT_LEDGER.md` DB-04/DB-05).
- **Confirmed:** `record_count` is the preview count capped at 5 (`FADOS_DISCOVERY_REPORT.md` finding 6, `FADOS_INVARIANT_LEDGER.md` DB-11).
- **Confirmed:** `csv_files` bucket allows Excel MIMEs while the UI rejects Excel (`FADOS_DISCOVERY_REPORT.md` finding 7, `FADOS_INVARIANT_LEDGER.md` DB-10).
- **Confirmed:** `csv_import_history` is not covered by `prevent_audit_modification()` immutability triggers (`FADOS_DISCOVERY_REPORT.md` finding 9, `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-011).
- **Confirmed:** `get_table_columns` is over-permissive (`FADOS_DISCOVERY_REPORT.md` finding 13, `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-008).

The detailed contradiction ledger is in `FADOS_CONTRADICTION_LEDGER.md`.

---

## 4. Verdict

The Gate 3 core data importer module is **not functionally complete**. The UI implements file selection, preview, column mapping, and option selection, but there is no engine to process the uploaded file, no dry-run backend, no duplicate-resolution logic, no batch/row tracking, and no rollback. Multiple DB/UI invariants are misaligned, and at least one storage-policy expression is internally inconsistent with the registered function signature. The module cannot safely perform bulk alumni/student/employer imports as specified.

**Recommended next step:** Do not approve Fix Mode until the contradiction ledger and inferred-system spec are reviewed. If approval is granted, begin with the P0 fix queue: build the backend processor, reconcile `validation_mode`/`duplicate_strategy` constraints, create batch/row/error tables, and resolve the `csv_files` storage-policy signature issue.
