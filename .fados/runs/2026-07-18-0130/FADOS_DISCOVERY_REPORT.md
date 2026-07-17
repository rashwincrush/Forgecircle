# FADOS Discovery Report — Gate 3 Core Importer

**Scope:** spreadsheet-based importer for alumni, students, and employers. Required capabilities: field mapping, dry-run validation, error preview, duplicate handling, import batches, rollback, and audit history.

**Date:** 2026-07-18

**Run folder:** `.fados/runs/2026-07-18-0130/`

**Discovery mode:** Read-only. No source files edited.

---

## Context Evidence Packet

Files and schema sections inspected for this report:

- `apps/web/src/components/Admin/CSVImportExport.js` (full)
- `apps/web/src/components/Admin/CSVExport.js` (full)
- `apps/web/src/utils/csv.js` (full)
- `apps/web/src/routes/AdminRoutes.jsx` (route table)
- `apps/web/src/contexts/TenantContext.js` (tenant resolution)
- `apps/web/src/hooks/useDataValidation.js` + `apps/web/src/components/Admin/DataTools.jsx` (existing validation UI)
- `apps/web/src/utils/__tests__/fileValidation.test.js`
- `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts`
- `supabase/migrations/20241207_000000_baseline_schema.sql` (relevant CREATE TABLE / POLICY / FUNCTION / INDEX sections)
- `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql` (csv_files bucket + csv_import_history grants)
- `supabase/migrations/20260717_120100_p1_storage_buckets_reproducible.sql`
- `supabase/migrations_legacy_archived/20260718_002017_fc_gate1_p0_hardening.sql` (current_tenant_id / is_tenant_admin / profiles.tenant_id)
- `supabase/applied_migrations_log.sql` (Gate 1 tenant resolver section)
- `supabase/migrations/README_ACTIVE_CHAIN.md` (active migration chain + verification notes)
- `supabase/types/database.types.ts` (profiles, csv_import_history sections)

All citations below use **line numbers from the files listed above**.

---

## System Map

| Layer | Component | File / Object | Role in Gate 3 |
|---|---|---|---|
| UI | CSV Import & Export wizard | `apps/web/src/components/Admin/CSVImportExport.js` | Upload, column mapping, preview, validation/duplicate options, history display |
| UI | CSV Export only | `apps/web/src/components/Admin/CSVExport.js` | Exports profiles/events/companies/jobs to CSV |
| Routing | `/admin/csv` | `apps/web/src/routes/AdminRoutes.jsx:95` | Admin/super_admin + `admin_console_enabled` gate |
| Client utils | `downloadCSV` | `apps/web/src/utils/csv.js` | Blob-based CSV download helper |
| Storage | `csv_files` bucket | `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql:31-70` | Private 10 MB bucket for uploaded CSVs/Excel files |
| DB audit/log | `csv_import_history` | `supabase/migrations/20241207_000000_baseline_schema.sql:41988-42005` | One row per upload/export attempt |
| DB validation | `data_validation_runs` + `admin_run_validation` | `baseline:42058-42068`, `baseline:3742-3842` | Generic orphan-record validation runs (not CSV import validation) |
| DB people | `profiles` | `baseline:2615-2777` | Single table for alumni/students/employers via `role` enum |
| DB student extras | `student_placement_profiles` | `baseline:45457-45468` | CGPA, backlogs, certifications |
| DB mentee extras | `mentee_profiles` | `baseline:43424-43436` | Mentee-specific attributes |
| DB mentor extras | `mentor_profiles` | `baseline:43622-43635` | Mentor-specific attributes |
| DB employer | `companies` + `company_team_members` | `baseline:41799-41818`, `baseline:41827-41840` | Company profile and user membership |
| DB jobs | `jobs` / `job_postings` view | `baseline:43384-43415` (view), `baseline:60853` (jobs RLS) | `CSVImportExport` lists `job_postings` as target |
| Tenanting | `current_tenant_id()`, `is_tenant_admin()`, `profiles.tenant_id` | `migrations_legacy_archived/20260718_002017_fc_gate1_p0_hardening.sql:45-138` | Per-tenant profile scoping |
| Auth/RLS | `is_site_admin()`, `app_is_admin()` | `baseline:22586-22598`, `baseline:4623-4657` | Admin checks used in storage and table policies |

---

## Evidence Classification Table

| # | Finding | Status | Source | Notes |
|---|---|---|---|---|
| 1 | CSV import UI shell exists (`/admin/csv`) with table select, file dropzone, column mapping, validation mode, duplicate strategy, and import-history panel | **PROVEN** | `CSVImportExport.js:1-713`; `AdminRoutes.jsx:95` | See `SUPPORTED_TABLES` at `:42-47`, `VALIDATION_MODES` `:52-56`, `DUPLICATE_STRATEGIES` `:59-63`, stepper `:345` |
| 2 | CSV export UI exists | **PROVEN** | `CSVExport.js:1-320` | Exports `profiles`, `events`, `companies`, `job_postings`, `mentorship_requests`, `group_posts` |
| 3 | File upload stores the raw file in Supabase Storage `csv_files` bucket, then inserts a `csv_import_history` row | **PROVEN** | `CSVImportExport.js:225-271` | `supabase.storage.from('csv_files').upload(...)` then `supabase.from('csv_import_history').insert(...)` |
| 4 | `csv_files` storage bucket exists (created by P0 fix), private, 10 MB, with admin-only upload/read/delete RLS policies | **PROVEN** | `20260720_003000_fc039_040_p0_batch_fix.sql:31-70` | Allowed MIME types include `text/csv` **and** `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` (`:37`) |
| 5 | CSV parsing is performed in the browser with `FileReader` and a naive `split('\n')` / `split(',')` parser | **PROVEN** | `CSVImportExport.js:132-181` | Does **not** handle quoted commas, embedded newlines, or multi-line fields |
| 6 | UI rejects non-`.csv` extensions and files > 5 MB | **PROVEN** | `CSVImportExport.js:108-130` | `!file.name.toLowerCase().endsWith('.csv')` and `MAX_FILE_SIZE_MB = 5` |
| 7 | `csv_files` bucket permits Excel files but the UI only accepts `.csv` | **CONTRADICTED** | `20260720_003000_fc039_040_p0_batch_fix.sql:37`; `CSVImportExport.js:116-119` | Storage config allows XLSX; UI `accept=".csv"` and extension check reject it |
| 8 | `csv_import_history` table exists with `status`, `mapping_config`, `validation_mode`, `duplicate_strategy`, `validation_summary`, `error_details` | **PROVEN** | `baseline:41988-42005` | `mapping_config` and `validation_summary` are `jsonb` |
| 9 | `csv_import_history` RLS is enabled with only `FOR SELECT` (creator) and `FOR INSERT` (creator) policies | **PROVEN** | `baseline:59416`; `baseline:57700`, `baseline:57906` | No UPDATE/DELETE policy despite `20260720:78` granting UPDATE/DELETE to `authenticated` |
| 10 | `csv_import_history` has no `tenant_id` column and is not tenant-scoped | **PROVEN** | `baseline:41988-42005` | Import history will be visible only via `user_id`, not tenant; cross-tenant history leakage risk for admins |
| 11 | `chk_validation_mode` allows only `strict` / `skip_invalid`, but the UI offers `strict` / `lenient` / `preview` | **CONTRADICTED** | `baseline:42004`; `CSVImportExport.js:52-56` | Any `validation_mode` other than `strict` or `skip_invalid` will fail the DB check |
| 12 | `chk_duplicate_strategy` allows `skip` / `update` / `insert_anyway`, but the UI offers `skip` / `update` / `error` | **CONTRADICTED** | `baseline:42003`; `CSVImportExport.js:59-63` | `error` is not a valid DB value; insertion will fail when selected |
| 13 | Column mapping is populated by calling `get_table_columns(table_name)` RPC and filtered to exclude `id`, `created_at`, `updated_at` | **PROVEN** | `CSVImportExport.js:184-206`; `baseline:20316-20335` | User maps CSV index → `column_name` stored in `mapping_config` |
| 14 | `SUPPORTED_TABLES` lists `job_postings`, but the actual table is `jobs`; `job_postings` is a `CREATE OR REPLACE VIEW` | **PROVEN** | `CSVImportExport.js:46`; `baseline:43384-43415` | Importer cannot insert directly into `job_postings` view; must target `jobs` table |
| 15 | No backend import executor, queue, or Edge Function that reads the uploaded CSV and inserts rows into target tables | **PROVEN** (absence) | Search of `supabase/functions/`, `apps/web/src/api/`, `apps/web/src/services/` | `CSVImportExport.js` stops at file upload + history row insertion |
| 16 | No `import_batches`, `import_batch_rows`, `import_errors`, or per-row outcome table exists | **PROVEN** (absence) | `baseline` schema; `applied_migrations_log.sql` | Only `csv_import_history` tracks the whole-file attempt |
| 17 | `profiles` schema is a single table with `role` enum (`student`/`alumni`/`employer`/`admin`/`super_admin`/`mentor`) and fields for all personas | **PROVEN** | `baseline:2615-2777`; `baseline:2774-2777` (role check) | Key mappable fields: `email`, `first_name`, `last_name`, `full_name`, `phone`, `student_id`, `graduation_year`, `batch`, `batch_year`, `degree`, `degree_program`, `department`, `company_name`, `current_job_title`, `industry`, `location*`, `bio`, `linkedin_url`, `skills`, `interests`, `social_links`, `role`, `approval_status`, `is_employer` |
| 18 | `student_placement_profiles` holds CGPA, backlog status, certifications | **PROVEN** | `baseline:45457-45468` | Must be joined/inserted separately from `profiles` |
| 19 | `companies` holds employer/company data with `is_deleted` soft-delete and `verification_status`/`relationship_status` | **PROVEN** | `baseline:41799-41818` | `name` is `UNIQUE` (`baseline:47217`) |
| 20 | `company_team_members` links a `user_id` to a `company_id` with role/permissions | **PROVEN** | `baseline:41827-41840` | Unique on `(company_id, user_id)` (`baseline:47233`) |
| 21 | `profiles.email` is unique (`lower(email)`) and `profiles.phone` is unique where not null | **PROVEN** | `baseline:53127`, `baseline:53162`, `baseline:53099` | Natural keys for duplicate detection |
| 22 | No unique constraint or index on `profiles.student_id`, `roll_number`, or `employee_id`; `student_id` is free-text | **PROVEN** (absence) | `baseline:2650` (column); unique index grep returned none | Duplicate detection cannot rely on `student_id` today |
| 23 | No dedicated import duplicate-resolution logic; only the `duplicate_strategy` value is persisted | **PROVEN** | `CSVImportExport.js:59-63`, `CSVImportExport.js:247-258` | No code reads the strategy and applies `skip`/`update`/`error` to rows |
| 24 | `profiles` is tenant-scoped via `tenant_id` column and `profiles_tenant_scope` RESTRICTIVE RLS | **PROVEN** | `migrations_legacy_archived/20260718_002017_fc_gate1_p0_hardening.sql:123-138`, `:326-327` | Trigger `trg_profiles_set_tenant_id` (`:96-111`) sets default tenant on insert |
| 25 | `current_tenant_id()` and `is_tenant_admin()` drive tenant resolution | **PROVEN** | `migrations_legacy_archived/20260718_002017_fc_gate1_p0_hardening.sql:45-89` | `multi_tenant_enabled` feature flag controls tenant resolution |
| 26 | `companies`, `student_placement_profiles`, `mentee_profiles`, `mentor_profiles` have no `tenant_id` or tenant RLS | **PROVEN** (absence) | `baseline:41799-41818`, `baseline:43424-43436`, `baseline:43622-43635`, `baseline:45457-45468` | Bulk imports into these tables are not tenant-isolated |
| 27 | `profiles` supports soft-delete (`is_deleted`, `deleted_at`, `deleted_by`) and row versioning (`version` + `profiles_version_increment` trigger) | **PROVEN** | `baseline:2698-2700`, `baseline:2730`; `baseline:53576`; `admin_soft_delete_user`: `baseline:4011-4015` | Could be leveraged for rollback if a per-batch audit is added |
| 28 | Audit immutability triggers protect `activity_events`, `activity_log`, `admin_actions`, `profile_approval_audit` from UPDATE/DELETE | **PROVEN** | `20260720_003000_fc039_040_p0_batch_fix.sql:85-124` | `csv_import_history` is **not** covered by an immutability trigger |
| 29 | `data_validation_runs` + `admin_run_validation` are generic orphan-record checks, not CSV dry-run validators | **PROVEN** | `baseline:3742-3842` | Checks orphan RSVPs, applications, group members, missing titles/emails |
| 30 | Archived E2E tests cover only UI visibility, role gating, and client-side file-type rejection; real upload/import is skipped | **PROVEN** | `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts:185-302` | `:300` explicitly skips real upload/import |
| 31 | No active unit or E2E tests exercise CSV import execution, dry-run, duplicate handling, batch tracking, or rollback | **NOT TESTED** | `apps/web/src/utils/__tests__/*`, `apps/web/tests/e2e/*` | Only generic `fileValidation.test.js` touches upload validation (magic bytes for images) |
| 32 | `supabase/types/database.types.ts` is stale: no `profiles.tenant_id` and no `data_validation_runs` type | **PROVEN** | `database.types.ts:4648-4846` (profiles); grep for `data_validation_runs` returned none | Type regeneration recommended before building import UI |

---

## Gap Matrix (P0–P3)

| Priority | Gap | Evidence | Impact |
|---|---|---|---|
| **P0** | No backend import executor: the UI uploads a file and writes `csv_import_history`, but no code parses the CSV and inserts/updates target rows. | `CSVImportExport.js:225-271`; no matching function in `supabase/functions` or `apps/web/src/api` | Feature does not actually import data. |
| **P0** | DB check constraints reject the UI’s `validation_mode` and `duplicate_strategy` values. | `baseline:42003-42004`; `CSVImportExport.js:52-63` | Any non-default option will cause a DB error on submit. |
| **P0** | No dry-run validation backend for spreadsheet rows. Existing `admin_run_validation` validates orphan records, not CSV content. | `baseline:3742-3842` | Cannot preview errors before committing. |
| **P0** | No batch / per-row tracking table (`import_batches`, `import_batch_rows`, `import_errors`). | Absence in schema | Cannot support batches, row-level error preview, or rollback. |
| **P0** | `csv_import_history`, `csv_files`, and supporting tables (`companies`, `student_placement_profiles`, etc.) are not tenant-scoped. | `baseline:41988-42005`; no `tenant_id` in those tables | Multi-tenant imports risk cross-tenant data leakage. |
| **P1** | Client-side CSV parser is naive (`split` on newline/comma). | `CSVImportExport.js:140-156` | Will corrupt quoted fields, commas in names/companies, and multi-line cells. |
| **P1** | `job_postings` is selected as target but is a view; inserts must target `jobs`. | `CSVImportExport.js:46`; `baseline:43384-43415` | Import into `job_postings` would fail. |
| **P1** | `csv_import_history` RLS has no UPDATE/DELETE policy, so status updates from the app are denied. | `baseline:57700`, `baseline:57906`; `baseline:59416` | Import status cannot be progressed by the app unless `service_role` is used. |
| **P1** | Duplicate detection relies only on existing unique indexes (`email`, `phone`); no matching logic for `student_id` or employer name normalization. | `baseline:53127`, `baseline:53099`, `baseline:47217` | False negatives/positives likely; no strategy enforcement. |
| **P1** | No test coverage for real import execution or rollback. | `tests_archive/.../admin-impersonation-csv-import.spec.ts:300` | Cannot verify correctness or safety. |
| **P2** | No saved import templates / reusable column mappings. | `CSVImportExport.js:71-72` (per-session state) | Admins must re-map every upload. |
| **P2** | No progress/batch-size handling for large spreadsheets. | UI has single `CircularProgress` only | Large imports will block UI and may timeout. |
| **P2** | No input normalization before insert (`email` lower, `phone` E.164, trim). | `baseline:2751` enforces lower email, but UI does not normalize | Validation failures and duplicate misses likely. |
| **P3** | Excel support is configured in storage but rejected by the UI. | `20260720:37`; `CSVImportExport.js:116-119` | Spreadsheet requirement currently limited to CSV. |
| **P3** | No advanced field transforms (split full name, parse dates, geocode locations). | Not present | Manual mapping only, no derived fields. |

---

## ClaimSafety Checkpoint

| Item | Value |
|---|---|
| **Status** | Discovery Complete — Gate 3 Importer |
| **Allowed claim** | A CSV upload/history UI shell exists at `/admin/csv`, stores files in the `csv_files` Supabase bucket, logs attempts to `csv_import_history`, and lets admins map CSV columns to `profiles`, `events`, `companies`, or `job_postings` columns. Generic data-validation (`admin_run_validation`) and tenant-scoped `profiles` RLS are present. |
| **Forbidden claim** | The system currently supports end-to-end spreadsheet import with dry-run validation, per-row error preview, duplicate resolution, import batches, rollback, tenant-scoped audit history, or tested import flows. |
| **Next action** | Design Gate 3 importer backend before UI edits: create `import_batches`/`import_batch_rows`/`import_errors` tables, a tenant-scoped `csv_import_history`, an RPC or Edge Function to parse/validate/dry-run/insert in batches, duplicate-resolution logic, and per-row error reporting. Reconcile `validation_mode`/`duplicate_strategy` enums between UI and DB. |
| **Gate tag** | `FADOS-G3-IMPORTER` |

---

## Recommended Next Skill

**`@SaaSArchitect` + `@DatabaseRLS` + `@ClaimSafety`**

Use `@SaaSArchitect` to draft the Gate 3 importer architecture and RPC contract (batch table schema, dry-run flow, duplicate-resolution rules, rollback strategy). Have `@DatabaseRLS` review tenant scoping for `csv_import_history`, `csv_files`, and all target tables. Run the result through `@ClaimSafety` before implementation to ensure the allowed/forbidden claims are respected and no production-ready claims are made without evidence.
