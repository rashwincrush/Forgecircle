# FADOS UI Code → Data Trace Matrix — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0138  
**Scope:** Trace every significant UI action in the Gate 3 importer to its source code location, the state/data it touches, the Supabase object/table it writes to or reads from, and the relevant RLS/policy/function.  
**Method:** Source-only reverse engineering. No live DB queries.  
**Verifier persona council:** `@DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer`  

---

## ClaimSafety Checkpoint

- **Proven traces:** Each row below cites the exact source line(s) and the target Supabase object.
- **Inferred traces:** Rows marked "Inferred" indicate where the UI intends to write data but the actual backend processing is missing (e.g., no processor writes `profiles` rows).
- **Unverified runtime traces:** Whether the `csv_files` upload succeeds, whether `csv_import_history` inserts pass RLS, and whether policies are valid in the live DB are not verified.

---

## Trace Matrix

| # | UI Surface / User Action | React Component & Lines | Local State / Handler | Supabase / DB Call | Target Object / Table / Policy | Notes |
|---|--------------------------|--------------------------|-----------------------|--------------------|-------------------------------|-------|
| 1 | Open `/admin/csv` route | `AdminRoutes.jsx:95` | `isEnabled('admin_console_enabled')` | N/A | Route renders only if `admin_console_enabled` flag true (`AdminRoutes.jsx:87`) | Feature-flag gate |
| 2 | Route role/permission check | `AdminRoutes.jsx:95` | `allowRoles`, `requiredPermission` | N/A | `ProtectedRoute allowRoles=['admin','super_admin'] requiredPermission="access:all"` | Two additional gates |
| 3 | `ProtectedRoute` admin check | `ProtectedRoute.js:67-69` | `requireAdmin` | N/A | `isAdminLike(effectiveRole)` from `utils/roles.js:30` | Redirects to `/access-denied` |
| 4 | `ProtectedRoute` permission check | `ProtectedRoute.js:87-91` | `requiredPermission`, `isSuperAdminOnly` | N/A | `effectiveHasPermission(requiredPermission)` | Falls through if `access:all` |
| 5 | `AdminGate` final role gate | `AdminGate.js:11-16` | `getUserRole()` | N/A | Only `admin`/`super_admin` allowed; `placement_officer` excluded | Comment at `:7-9` |
| 6 | `isAdmin` derivation | `AuthContext.js:976` | `userRole`, `profile.is_admin` | N/A | `userRole === 'admin' \|\| 'super_admin' \|\| !!profile?.is_admin` | Used by component |
| 7 | `getUserRole` role resolution | `AuthContext.js:962-974` | `profile.role` | N/A | Defaults to `alumni` | Source of truth for role |
| 8 | Feature flag resolution | `useFeatureFlag.js:27-111` | `featureFlags`, `entitledFeatures`, `accessEnabled` | `supabase.rpc('can_access_feature', { p_feature_key: flag, p_action: 'view' })` | `public.feature_flags` + `public.tenant_feature_flags` + `feature_catalog` | DB feature flags are source of truth (`useFeatureFlag.js:17`) |
| 9 | Component-level admin guard | `CSVImportExport.js:347-355` | `isAdmin` from `useAuth()` | N/A | Renders warning if not admin | Redundant with route gates |
| 10 | Click/drop file dropzone | `CSVImportExport.js:474-492` | `onClick` opens hidden `<input type="file" accept=".csv">` | N/A | `<input>` is `display:none`; dropzone is a `Box` | A11y concern |
| 11 | File select handler | `CSVImportExport.js:108-130` | `handleFileChange` | N/A | Validates `.csv` extension and 5 MB size (`MAX_FILE_SIZE_MB = 5`, `:49`) | No magic-byte check |
| 12 | CSV preview parse | `CSVImportExport.js:132-182` | `parseCSVPreview` | `FileReader.readAsText(file)` | Local state `previewData = { header, dataRows }` | Splits on `\n` then `,`; trims edge quotes; max 5 data rows (`:150-156`) |
| 13 | Preview row cap | `CSVImportExport.js:150-156` | `dataRows` | N/A | `for i=1..Math.min(lines.length, 6)` | Only first 5 data rows used for preview |
| 14 | Initialize column mapping | `CSVImportExport.js:160-165` | `initialMapping` | N/A | `header.forEach((col, index) => initialMapping[index] = '')` | Each CSV column starts unmapped |
| 15 | Target table selection | `CSVImportExport.js:208-216` | `handleTableChange` | N/A | Sets `selectedTable` then `fetchTableColumns(tableName)` | `SUPPORTED_TABLES` limited to 4 options |
| 16 | Fetch table columns | `CSVImportExport.js:184-206` | `fetchTableColumns` | `supabase.rpc('get_table_columns', { table_name: tableName })` | `public.get_table_columns(text)` (baseline_schema.sql:20316-20335) | Filters out `id`, `created_at`, `updated_at` (`:195-197`) |
| 17 | `get_table_columns` function | `baseline_schema.sql:20316-20335` | N/A | Reads `information_schema.columns` | Returns columns for any `public.` table name supplied | SECURITY DEFINER; granted to `authenticated` (`:67171-67173`) |
| 18 | Column mapping change | `CSVImportExport.js:218-223` | `handleColumnMappingChange` | N/A | Updates `columnMapping` state | Maps CSV index → `column_name` |
| 19 | Mapping preview table | `CSVImportExport.js:559-585` | `previewData.header`, `columnMapping` | N/A | Renders CSV column, first preview cell, and selected DB field | PII visible in preview |
| 20 | Step 0 "Next" button | `CSVImportExport.js:531-538` | `setActiveStep(1)` | N/A | Disabled until `selectedFile` and `selectedTable` set | Moves to mapping step |
| 21 | Step 1 "Next" button | `CSVImportExport.js:596-602` | `setActiveStep(2)` | N/A | Disabled until at least one column mapped | Moves to review step |
| 22 | Validation mode selector | `CSVImportExport.js:621-639` | `validationMode` state (`:80`) | N/A | Options `strict`, `lenient`, `preview` (`VALIDATION_MODES :52-56`) | DB allows `strict`/`skip_invalid` only |
| 23 | Duplicate strategy selector | `CSVImportExport.js:644-659` | `duplicateStrategy` state (`:81`) | N/A | Options `skip`, `update`, `error` (`DUPLICATE_STRATEGIES :59-63`) | DB allows `skip`/`update`/`insert_anyway` only |
| 24 | Review screen summary | `CSVImportExport.js:615-618` | `selectedFile`, `selectedTable`, `columnMapping` | N/A | Shows file name, target table, mapped count | No actual row-level validation output |
| 25 | Import submit | `CSVImportExport.js:225-271` | `handleSubmit` | 1. `supabase.storage.from('csv_files').upload(...)` 2. `supabase.from('csv_import_history').insert(...)` | `storage.csv_files` then `public.csv_import_history` | No compensation if history insert fails |
| 26 | File path generation | `CSVImportExport.js:232-234` | `fileName = ${Date.now()}_${Math.random().toString(36).substring(2,15)}.${ext}` | N/A | `filePath = fileName` | No user/org prefix; not idempotent |
| 27 | Storage upload | `CSVImportExport.js:236-242` | `cacheControl: '3600', upsert: false` | `storage.from('csv_files').upload(filePath, selectedFile, ...)` | `storage.objects` policy `csv_files_upload_admin` (`20260720:43-50`) | Policy uses `public.is_site_admin(auth.uid())` |
| 28 | Storage policy expression | `20260720:49` | N/A | N/A | `WITH CHECK (bucket_id = 'csv_files' AND public.is_site_admin(auth.uid()))` | `is_site_admin()` is zero-arg in baseline_schema.sql:22586 |
| 29 | `csv_files` bucket config | `20260720:31-38` | N/A | `INSERT INTO storage.buckets` | `id='csv_files', public=false, file_size_limit=10485760, allowed_mime_types=[text/csv, .xls, .xlsx]` | Not present in `config.toml:103-106` |
| 30 | `csv_import_history` insert | `CSVImportExport.js:247-258` | `user_id`, `filename`, `record_count`, `status`, `target_table`, `mapping_config`, `validation_mode`, `duplicate_strategy` | `supabase.from('csv_import_history').insert([{...}])` | `public.csv_import_history` | `record_count` is preview count (`:252`) |
| 31 | `record_count` value | `CSVImportExport.js:252` | `previewData.dataRows.length` | N/A | Stored in `record_count` | Capped at 5; not actual file row count |
| 32 | `status` value on insert | `CSVImportExport.js:253` | `validationMode === 'preview' ? 'preview' : 'pending'` | N/A | `csv_import_history.status` | `status` is `text` default `pending` (`baseline_schema.sql:41995`) |
| 33 | `mapping_config` value | `CSVImportExport.js:255` | `columnMapping` object | N/A | `csv_import_history.mapping_config` jsonb | JSON object `{csvIndex: dbColumn, ...}` |
| 34 | `validation_mode` insert | `CSVImportExport.js:256` | `validationMode` state | N/A | `csv_import_history.validation_mode` | CHECK allows `strict`/`skip_invalid` (`baseline_schema.sql:42004`) |
| 35 | `duplicate_strategy` insert | `CSVImportExport.js:257` | `duplicateStrategy` state | N/A | `csv_import_history.duplicate_strategy` | CHECK allows `skip`/`update`/`insert_anyway` (`baseline_schema.sql:42003`) |
| 36 | `csv_import_history` RLS insert policy | `baseline_schema.sql:57903-57906` | N/A | N/A | `WITH CHECK (auth.uid() = user_id)` | Only creator can insert |
| 37 | `csv_import_history` RLS select policy | `baseline_schema.sql:57697-57700` | N/A | N/A | `USING (auth.uid() = user_id)` | Only creator can see |
| 38 | `csv_import_history` table grants | `baseline_schema.sql:71525-71527` | N/A | N/A | `GRANT SELECT TO anon; GRANT ALL TO authenticated; GRANT ALL TO service_role` | Migration `20260720:76-79` revokes anon and narrows authenticated, but baseline and migration together create a conflict if not applied in order |
| 39 | No target-table insert | N/A | N/A | None found | No processor writes `profiles`/`events`/`companies`/`jobs` | Confirmed by grep across `supabase/functions` and baseline for `process_csv`/`execute_import`/`dry_run_import` |
| 40 | History panel fetch | `CSVImportExport.js:89-106` | `fetchImportHistory` | `supabase.from('csv_import_history').select('*').order('created_at', { ascending: false })` | `public.csv_import_history` with creator-only RLS | Rendered in `CSVImportExport.js:406-458` |
| 41 | History table columns | `CSVImportExport.js:418-426` | `importHistory` array | N/A | Renders File Name, Target Table, Date, Status, Records, Actions | View Details icon is non-functional (`:438-440`) |
| 42 | Status chip rendering | `CSVImportExport.js:332-343` | `getStatusChip(status)` | N/A | `pending` → warning chip, `success` → success, `failed` → error | Other status values render plain chip |
| 43 | Export table list | `CSVExport.js:23-114` | `SUPPORTED_TABLES` | N/A | Includes `profiles`, `events`, `companies`, `job_postings`, `mentorship_requests`, `group_posts` | `job_postings` is a view; export `select('*')` works through the view |
| 44 | Export button click | `CSVExport.js:122-224` | `handleExport(tableName)` | `supabase.from(tableName).select('*')` | `public.{tableName}` | If table is empty, sets error and returns (`:140-144`) |
| 45 | Export CSV construction | `CSVExport.js:146-178` | `dataKeys`, `headerRow`, `dataRows` | N/A | Quote-escapes strings and wraps in quotes; converts objects to JSON; formats dates | Uses UTF-8 BOM (`:190-191`) |
| 46 | Export download | `CSVExport.js:186-199` | `fileName` includes timestamp | `Blob([BOM + csvContent])`, `URL.createObjectURL`, `<a download>` | Local browser download | No server-side export endpoint |
| 47 | Export audit log | `CSVExport.js:206-214` | `action_type: 'export'` | `supabase.from('csv_import_history').insert(...)` | `public.csv_import_history` | Logs export action with `status: 'success'` |
| 48 | `csv_import_history` type | `supabase/types/database.types.ts:1785-1826` | N/A | N/A | `csv_import_history` Row/Insert/Update types; `Relationships: []` | No FK relationships in generated types |
| 49 | `csv_import_history` constraints | `baseline_schema.sql:41988-42005` | N/A | N/A | `chk_validation_mode`, `chk_duplicate_strategy`, PK on `id`, no FK on `user_id` | `user_id` is `uuid NOT NULL` without REFERENCES |
| 50 | `csv_import_history` update trigger | `baseline_schema.sql:54798-54801` | N/A | N/A | `update_csv_import_history_updated_at` before update | Does **not** block update; `prevent_audit_modification` not attached |
| 51 | `prevent_audit_modification` function | `20260720:86-100` | N/A | `RAISE EXCEPTION` on UPDATE/DELETE | Reusable guard | Attached to 4 audit tables, not `csv_import_history` (`20260720:105-124`) |
| 52 | `csv_files` read policy | `20260720:54-60` | N/A | N/A | `USING (bucket_id = 'csv_files' AND public.is_site_admin(auth.uid()))` | Same signature concern as upload |
| 53 | `csv_files` delete policy | `20260720:64-70` | N/A | N/A | `USING (bucket_id = 'csv_files' AND public.is_site_admin(auth.uid()))` | No UI uses delete |
| 54 | `fileValidation.js` utility | `apps/web/src/utils/fileValidation.js:14-94` | `MAGIC_BYTES` | `FileReader.readAsArrayBuffer` | N/A | Supports JPEG/PNG/GIF/WebP/PDF only; not invoked by CSV importer |
| 55 | `logger.js` production no-op | `apps/web/src/utils/logger.js:100-120` | `noop` | N/A | All logger methods are no-ops in production | Import errors are not sent to Sentry/LogRocket/Datadog |
| 56 | CI E2E coverage | `.github/workflows/ci.yml:188-197` | N/A | `npx playwright test ...` | Runs cross-module smoke list | Does **not** include any CSV import test |
| 57 | Archived E2E CSV import | `tests_archive/.../admin-impersonation-csv-import.spec.ts:300-303` | N/A | skipped test | N/A | "CSV import submit performs real upload (out of scope)" |
| 58 | `config.toml` storage | `supabase/config.toml:103-106` | `[storage.buckets.images]` | N/A | `images` bucket only | `csv_files` is not declared; local `supabase db reset` may miss it |
| 59 | `README_ACTIVE_CHAIN.md` | `supabase/migrations/README_ACTIVE_CHAIN.md:13-35` | Active chain table | N/A | Lists 21 migrations | `20260720_003000_fc039_040_p0_batch_fix.sql` is not listed |
| 60 | `applied_migrations_log.sql` | `supabase/applied_migrations_log.sql:1111-1117` | Remediation notes | N/A | Claims storage policies use `is_admin(auth.uid())` | Contradicts actual migration source (`20260720:49`) |

---

## Summary Observations

- The trace matrix shows a **complete front-end loop** (select → preview → map → options → upload → history row) but **no back-end trace** from the uploaded file to the target tables.
- Every write to `public.csv_import_history` includes the UI's `validation_mode` and `duplicate_strategy` strings, but the DB `CHECK` constraints reject some of those strings, so non-default options would fail at insert.
- The only data the importer writes to Supabase are (a) a raw file object in `storage.csv_files` and (b) a metadata row in `public.csv_import_history`.
- History visibility is strictly creator-scoped through RLS; there is no trace enabling admin/super_admin audit review.
