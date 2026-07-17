# FADOS Fix Queue — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0130  
**Scope:** spreadsheet-based importer for alumni, students, and employers.  
**Inputs:** `FADOS_DISCOVERY_REPORT.md`, `FADOS_MISSING_LAYERS_REPORT.md`, `FADOS_ENTERPRISE_GAP_REGISTER.md`, `FADOS_INVARIANT_LEDGER.md`.  
**Ordering:** P0 first, then P1, P2, P3.  
**Mode:** Report-only. No source files edited.

---

| # | Description | Files / Objects Affected | Test Required | Risk Classification | Estimated Effort |
|---|---|---|---|---|---|
| **P0** |
| 1 | Build the backend import/ETL engine (Edge Function or service-role RPC) that reads a file from `storage.csv_files`, parses rows, applies column mapping, validates, handles duplicates, and inserts/updates target tables in idempotent batches. | New `supabase/functions/import-processor/` or RPC; `CSVImportExport.js:225-271` (invoke processor); `csv_import_history` status flow. | Unit tests for parser, validator, duplicate resolver, and batch inserter; E2E upload 100-row CSV and verify rows appear in `profiles`/`companies`/`events`/`jobs` with correct `batch_id`. | P0 — Data integrity / functional | Large (5–7 days) |
| 2 | Create batch/per-row tracking schema: `import_batches`, `import_batch_rows`, `import_errors`, linked to `csv_import_history` via `batch_id`. | `supabase/migrations/`; `csv_import_history`; new tables. | `db_health_check.sql`; E2E batch lifecycle and row-level error reports. | P0 — Audit / rollback | Large (3–4 days) |
| 3 | Reconcile `validation_mode` and `duplicate_strategy` DB `CHECK` constraints with the UI values (`strict/lenient/preview` and `skip/update/error`). | `baseline_schema.sql:42003-42004` (or new migration); `CSVImportExport.js:52-63`. | Unit test `csv_import_history` insert for each UI value; E2E selects each mode. | P0 — Data integrity | Small (0.5–1 day) |
| 4 | Build `dry_run_import(batch_id)` endpoint/RPC that returns a full validation report (errors, duplicates, row counts) before any target table is modified. | New RPC/Edge Function; `CSVImportExport.js` preview/review step; `import_errors` table. | E2E dry-run with malformed/duplicate CSV and assert error/duplicate preview. | P0 — Functional / safety | Large (3–4 days) |
| 5 | Tenant-scope `csv_import_history`, `csv_files` metadata, and target tables (`companies`, `student_placement_profiles`, `mentee_profiles`, `mentor_profiles`) with `tenant_id` and RLS policies. | `baseline_schema.sql:41988-42005` (or migrations); target table schemas and RLS; `CSVImportExport.js` upload path. | `db_health_check.sql`; E2E cross-tenant import denial and tenant-scoped history visibility. | P0 — Security / tenant isolation | Large (4–6 days) |
| **P1** |
| 6 | Implement per-import rollback with `rollback_import_batch(batch_id)` RPC and an undo UI action. | `CSVImportExport.js`; new `import_batches` table; target tables; `csv_import_history` status. | E2E import a file, click undo, and verify target-table rows are removed while other data remains. | P1 — Resilience / data integrity | Medium (2–3 days) |
| 7 | Correct `csv_files` storage-policy expression from `public.is_site_admin(auth.uid())` to a valid signature (`public.is_admin(auth.uid())` or zero-arg `is_site_admin()`), then verify live DB state. | `20260720_003000_fc039_040_p0_batch_fix.sql:47-70`; `storage.objects` policies. | `db_health_check.sql`; `SELECT pg_policies` and `pg_proc` confirm exact function signature. | P1 — Security / RLS | Small (0.5–1 day) |
| 8 | Add `csv_import_history` UPDATE/DELETE policy for the processor/service role and an append-only audit/immability trigger. | `baseline_schema.sql:57700` and `:57906`; `20260720_003000_fc039_040_p0_batch_fix.sql:85-127` (extend immutability). | Attempt `UPDATE`/`DELETE` on `csv_import_history` as `authenticated` and `service_role`; expect rejection/allow per role. | P1 — Audit / security | Small (1 day) |
| 9 | Implement duplicate resolution logic with configurable keys (email, phone, name+batch, company name normalization) inside the processor. | Import processor; `duplicate_strategy` handling. | Unit/E2E with duplicate rows; verify `skip`/`update`/`error` behaviors. | P1 — Data integrity | Medium (2–3 days) |
| 10 | Resolve `job_postings` target: UI and processor must write to the `jobs` table, not the `job_postings` view. | `CSVImportExport.js:46`; processor target mapping. | E2E import into jobs target succeeds. | P1 — Data integrity | Small (0.5 day) |
| 11 | Replace the naive `split('\n')`/`split(',')` CSV parser with a robust library (PapaParse/XLSX) that strips BOM and handles quoted commas, escaped quotes, and CRLF. | `CSVImportExport.js:132-182`; `apps/web/src/utils/csv.js`; `CSVExport.js:190-191`. | Unit tests with `"Last, First"`, `"It""s"`, CRLF, and UTF-8 BOM; E2E re-import an exported CSV. | P1/P2 — Data integrity | Medium (2 days) |
| 12 | Add real CSV upload → dry-run → execute → rollback E2E tests and wire them into CI. | `.github/workflows/ci.yml:188-197`; new `tests/e2e/admin-csv-import.spec.ts`. | CI passes with the new E2E suite. | P1 — Coverage / quality | Medium (2–3 days) |
| **P2** |
| 13 | Store the actual file row count in `csv_import_history.record_count`; keep preview count in a separate `preview_row_count` if needed. | `CSVImportExport.js:252` and `:150-156`; processor. | E2E upload 50-row file and verify `record_count = 50`. | P2 — Data quality | Small (0.5 day) |
| 14 | Restrict `public.get_table_columns(text)` to admin/service_role and allow-list only importable tables. | `baseline_schema.sql:20316` and `:67171-67173`; `CSVImportExport.js:190` (call path). | `db_health_check.sql`; attempt to call `get_table_columns` as non-admin and expect denial. | P2 — Security / information disclosure | Small (1 day) |
| 15 | Mask PII in CSV preview and mapping preview by default using existing redaction helpers. | `CSVImportExport.js:132-182` and `:559-585`; `supabase/functions/_shared/pii.ts`. | Visual audit: preview a CSV with email/phone and confirm masking by default. | P2 — Privacy / PII | Small (1 day) |
| 16 | Configure a Supabase storage lifecycle or cron job to delete processed raw CSVs from `csv_files` after a configurable retention period. | `20260720_003000_fc039_040_p0_batch_fix.sql:31-39`; Supabase lifecycle/cron. | SQL/object listing: files older than N days are removed. | P2 — Privacy / PII | Small (1 day) |
| 17 | Add an admin-wide SELECT policy or admin RPC so super_admin/admin can review all `csv_import_history` rows. | `baseline_schema.sql:57700`; `CSVImportExport.js` history panel. | UI test: super_admin sees all histories; admin sees own unless policy changed. | P2 — Audit / permissions | Small (0.5 day) |
| 18 | Integrate production logging/metrics (Sentry/LogRocket/Datadog) and emit PII-safe structured logs for imports. | `logger.js:20-152`; `CSVImportExport.js`; processor. | Production smoke test: trigger an import error and confirm it appears in the observability tool. | P2 — Observability | Medium (2 days) |
| 19 | Add deterministic `batch_id` (UUID v5 from user+filename+checksum+timestamp), file checksum, and a compensating saga so failed history inserts clean up the storage object. | `CSVImportExport.js:225-271`; storage path generator. | E2E: submit same file twice → single `csv_import_history` row; unit/E2E mock failing insert → storage object removed. | P2 — Resilience | Medium (2 days) |
| 20 | Add dedicated `csv_import_enabled`/`bulk_import_enabled` feature flag and gate the route, nav item, and upload handler. | `AdminRoutes.jsx:87`; `sidebarNav.js:267`; feature flag table. | Feature-flag E2E: disable flag and confirm route returns "Feature Unavailable". | P2 — Release safety | Small (1 day) |
| 21 | Add `[storage.buckets.csv_files]` to `supabase/config.toml` with size/MIME limits matching the migration. | `supabase/config.toml:103-106`. | Fresh `supabase db reset` then `supabase storage list` shows `csv_files` with correct policies. | P2 — Environment parity | Small (0.5 day) |
| 22 | Update `README_ACTIVE_CHAIN.md` to list `20260720_003000_fc039_040_p0_batch_fix.sql` and its verification result. | `supabase/migrations/README_ACTIVE_CHAIN.md`. | Code review. | P2 — Documentation / parity | Small (0.25 day) |
| 23 | Add content/magic-byte validation for CSV/Excel uploads before storage. | `CSVImportExport.js:116-119`; `fileValidation.js` or new Edge Function. | Pen-test: attempt to upload a `.csv` file containing non-text or executable payload and verify rejection. | P2 — Security / integrity | Medium (1–2 days) |
| 24 | Make the file dropzone keyboard-focusable (`tabIndex`, `role="button"`, `onKeyDown`) and switch the hidden file input to `sr-only`. | `CSVImportExport.js:474-492`. | axe-core / keyboard-only test. | P2 — Accessibility | Small (0.5 day) |
| 25 | Add saved import templates / reusable column mappings. | `CSVImportExport.js:71-72` (per-session state); new `import_templates` table. | E2E: select a saved mapping and reuse it on a new upload. | P2 — UX | Medium (2 days) |
| 26 | Add input normalization (lower `email`, E.164 `phone`, trim strings) before validation and insert. | Processor; optional pre-validation in `CSVImportExport.js`. | Unit/E2E with mixed-case emails and varied phone formats. | P2 — Data quality | Small (1 day) |
| 27 | Add server-side streaming/chunked parsing and progress handling for large files. | Processor; `CSVImportExport.js` progress UI. | Load test with 10 MB / 10,000-row file. | P2 — Performance / resilience | Medium (2–3 days) |
| **P3** |
| 28 | Add `REFERENCES public.profiles(id)` on `csv_import_history.user_id` and a `CHECK` constraint or enum for `target_table`. | `baseline_schema.sql:41988-42005` (or new migration). | `db_health_check.sql`. | P3 — Referential integrity | Small (0.5 day) |
| 29 | Add `manage:imports` permission to the permissions matrix and gate the import route with it. | `authUtils.js:71-115`; `lib/permissions.js:1-28`; `AdminRoutes.jsx`. | Unit test for `derivePermissions('admin')` includes `manage:imports`. | P3 — Permissions granularity | Small (1 day) |
| 30 | Add per-tenant and per-user upload/import quotas and cost alerts. | Processor; tenant settings table. | Load test with oversized file and verify quota/throttling error. | P3 — Cost / rate limits | Medium (2 days) |
| 31 | Align Excel support: either enable `.xlsx` in the UI and parser or remove Excel MIME types from the `csv_files` bucket. | `CSVImportExport.js:116-119` and `:488`; `20260720:37` bucket MIME list. | E2E upload `.xlsx` if enabled; otherwise verify `.xlsx` is rejected consistently. | P3 — Feature parity | Medium (2–3 days) |
| 32 | Add advanced field transforms (split full name, parse dates, geocode locations). | Processor mapping layer. | Unit tests for each transform. | P3 — UX | Medium (2 days) |

---

## Queue Summary

| Priority | Count | Focus |
|---|---|---|
| P0 | 5 | Import engine, dry-run, batch tracking, DB/UI enum alignment, tenant scoping. |
| P1 | 7 | Rollback, storage policy, audit immutability, duplicate resolution, target table fix, CSV parser, real E2E. |
| P2 | 17 | Parser edge cases, PII, logging, idempotency, feature flags, config parity, a11y, quotas, templates, normalization, streaming. |
| P3 | 5 | FK/CHECK, permissions, quotas, Excel, field transforms. |

**Recommended execution start:** Items 1–5 (P0) in parallel where possible, then 6–12 (P1), then 13–27 (P2), then 28–32 (P3).  
**Required verification after each stage:** `db_health_check.sql`, lint/build, unit tests, role-based E2E, network privacy spot-check.

---

*Generated by FADOS Fix Queue skill. No source files were edited.*
