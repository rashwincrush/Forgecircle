# FADOS Contradiction Ledger — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0138  
**Scope:** Cross-check the previous FADOS discovery/missing-layers findings against the actual source code and flag contradictions, partially verified claims, and unverified assumptions.  
**Method:** Source-only comparison. No live DB queries.  
**Verifier persona council:** `@ClaimSafety + @DebugDeep + @DatabaseRLS + @SecurityAudit`  

---

## ClaimSafety Checkpoint

- **Contradictions** are claims from prior FADOS artifacts or the current work-order prompt that are directly refuted by source code.
- **Partial / unverified** are claims that cannot be fully confirmed from source alone (e.g., live DB state, migration applied status).
- **Confirmed** are prior findings that this reverse-engineering pass reproduced from source.
- All entries cite the **exact source file and line number** that supports the rebuttal or confirmation.

---

## A. Direct Contradictions

| ID | Prior Claim | Prior Source | Actual Source Evidence | Status | Explanation / Impact | Severity |
|----|-------------|--------------|------------------------|--------|----------------------|----------|
| C-01 | The `csv_files` storage policies use `public.is_admin(auth.uid())` as the admin guard. | `supabase/applied_migrations_log.sql:1112` — "Storage policies: admin-only upload/read/delete via `is_admin(auth.uid())`" | `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql:49,59,69` contains `public.is_site_admin(auth.uid())` | **CONTRADICTED** | The remediation log describes a different function name than the migration source. The one-argument function that exists is `public.is_admin(uuid)` (`baseline_schema.sql:22000`), not `is_site_admin(uuid)`. | P1 |
| C-02 | `public.is_site_admin()` is the admin guard used in `csv_files` policies. | `supabase/migrations/20260720_003000_fc039_040_p0_batch_fix.sql:49,59,69` | `supabase/migrations/20241207_000000_baseline_schema.sql:22586-22597` defines `is_site_admin()` with **zero** parameters. | **CONTRADICTED** | The migration calls `is_site_admin(auth.uid())` with one argument, but the baseline schema only registers a zero-argument variant. A one-argument `is_admin(uuid)` exists, but no one-argument `is_site_admin(uuid)` is present in source. | P1 |
| C-03 | `csv_import_history` RLS has only `SELECT` and `INSERT` policies, but `20260720` grants `UPDATE`/`DELETE` to `authenticated`. | `FADOS_DISCOVERY_REPORT.md` finding 9; `FADOS_INVARIANT_LEDGER.md` DB-07 | `baseline_schema.sql:57697-57906` lists only `SELECT` and `INSERT` policies. `20260720:78` says `GRANT SELECT, INSERT, UPDATE, DELETE ... TO authenticated`. | **PARTIAL CONTRADICTION** | The grant exists, but the lack of `UPDATE`/`DELETE` RLS policies means `authenticated` cannot actually update or delete rows (RLS default deny without a permissive policy). This is a mismatch between grants and policies, not a functional capability. | P1 |
| C-04 | The relevant `AdminGate.js` is located at `apps/web/src/components/Auth/AdminGate.js`. | Current work-order prompt; `FADOS_MISSING_LAYERS_REPORT.md` context list | The file does **not** exist at that path. The actual file is `apps/web/src/components/Admin/AdminGate.js` (`AdminGate.js:1-21`). | **CONTRADICTED (path error)** | The prompt and some prior context cite the wrong directory. The `Auth/` directory does not contain `AdminGate.js`. | Low / Documentation |
| C-05 | `20260720` migration revoked `anon` privileges on `csv_import_history` and now grants `SELECT/INSERT/UPDATE/DELETE` to `authenticated`. | `supabase/applied_migrations_log.sql:1114-1116` | `baseline_schema.sql:71525-71527` already grants `ALL` on `csv_import_history` to `authenticated` and `service_role`, and `SELECT` to `anon`. | **PARTIAL CONTRADICTION** | The baseline grants already gave `authenticated` full table privileges. The `20260720` migration's `REVOKE ALL ... FROM anon` and `GRANT SELECT, INSERT, UPDATE, DELETE` to `authenticated` is a narrowing only if the baseline has not been re-run afterwards; the two files create a potential ordering/drift issue. | P2 |

---

## B. Prior Findings Confirmed by This Reverse-Engineering Pass

| ID | Prior Finding | Prior Source | Confirming Evidence | Verdict |
|----|---------------|--------------|---------------------|---------|
| V-01 | No backend import/ETL engine exists. | `FADOS_DISCOVERY_REPORT.md` finding 15; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-001; `FADOS_INVARIANT_LEDGER.md` DB-13 | `CSVImportExport.js:225-271` ends after upload + history insert. `grep` across `supabase/functions` and `supabase/migrations` found no `process_csv`, `execute_import`, `dry_run_import`, or `rollback_import_batch`. | **CONFIRMED** |
| V-02 | `validation_mode` UI values (`strict/lenient/preview`) do not match DB `CHECK` constraint (`strict/skip_invalid`). | `FADOS_DISCOVERY_REPORT.md` finding 11; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-004; `FADOS_INVARIANT_LEDGER.md` DB-04 | `CSVImportExport.js:52-56` vs `baseline_schema.sql:42004` | **CONFIRMED** |
| V-03 | `duplicate_strategy` UI values (`skip/update/error`) do not match DB `CHECK` constraint (`skip/update/insert_anyway`). | `FADOS_DISCOVERY_REPORT.md` finding 12; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-005; `FADOS_INVARIANT_LEDGER.md` DB-05 | `CSVImportExport.js:59-63` vs `baseline_schema.sql:42003` | **CONFIRMED** |
| V-04 | `record_count` is the preview count capped at 5, not the actual file row count. | `FADOS_DISCOVERY_REPORT.md` finding 6; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-006; `FADOS_INVARIANT_LEDGER.md` DB-11 | `CSVImportExport.js:150-156` and `:252` | **CONFIRMED** |
| V-05 | CSV parsing is naive (`split('\n')`/`split(',')`) and does not handle quoted commas, escaped quotes, CRLF, or BOM. | `FADOS_DISCOVERY_REPORT.md` finding 5; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-007; `FADOS_INVARIANT_LEDGER.md` DB-07 (parser quality) | `CSVImportExport.js:140-153`; `CSVExport.js:190-191` (BOM) | **CONFIRMED** |
| V-06 | `job_postings` is a view, not a table, so the importer cannot insert into it. | `FADOS_DISCOVERY_REPORT.md` finding 14; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-010 | `CSVImportExport.js:46` and `baseline_schema.sql:43384-43415` | **CONFIRMED** |
| V-07 | `csv_files` bucket allows Excel MIMEs but UI only accepts `.csv`. | `FADOS_DISCOVERY_REPORT.md` finding 7; `FADOS_INVARIANT_LEDGER.md` DB-10 | `20260720:37` vs `CSVImportExport.js:116-119` and `accept=".csv"` (`CSVImportExport.js:488`) | **CONFIRMED** |
| V-08 | `csv_import_history` is not covered by `prevent_audit_modification()` immutability triggers. | `FADOS_DISCOVERY_REPORT.md` finding 9; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-011; `FADOS_INVARIANT_LEDGER.md` DB-06 | `20260720:85-127` adds triggers to 4 audit tables, not `csv_import_history` | **CONFIRMED** |
| V-09 | `public.get_table_columns(text)` is granted to `authenticated` with no admin check. | `FADOS_DISCOVERY_REPORT.md` finding 13; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-008; `FADOS_INVARIANT_LEDGER.md` DB-08 | `baseline_schema.sql:20316-20335` and `:67171-67173` | **CONFIRMED** |
| V-10 | `csv_import_history` has no `tenant_id` column and is not tenant-scoped. | `FADOS_DISCOVERY_REPORT.md` finding 10; `FADOS_HARDENING_PLAN.md` DISC-P0-5 | `baseline_schema.sql:41988-42005`; `database.types.ts:1785-1826` | **CONFIRMED** |
| V-11 | `csv_files` bucket is not declared in `supabase/config.toml`. | `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-018; `FADOS_HARDENING_PLAN.md` IMP-018 | `config.toml:103-106` only lists `images` | **CONFIRMED** |
| V-12 | `README_ACTIVE_CHAIN.md` does not list `20260720_003000_fc039_040_p0_batch_fix.sql`. | `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-019; `FADOS_HARDENING_PLAN.md` IMP-019 | `README_ACTIVE_CHAIN.md:13-35` | **CONFIRMED** |
| V-13 | `csv_import_history.user_id` has no foreign key to `profiles.id`. | `FADOS_INVARIANT_LEDGER.md` DB-02 | `baseline_schema.sql:41988-42005` and `database.types.ts:1825` (`Relationships: []`) | **CONFIRMED** |
| V-14 | No `import_batches`, `import_batch_rows`, or `import_errors` tables exist. | `FADOS_DISCOVERY_REPORT.md` finding 16; `FADOS_ENTERPRISE_GAP_REGISTER.md` IMP-001/IMP-002 | grep across `baseline_schema.sql` returned no matches | **CONFIRMED** |

---

## C. Unverified or Assumption-Based Claims

| ID | Claim | Source | Why It Is Unverified | Risk |
|----|-------|--------|----------------------|------|
| U-01 | The `20260720_003000_fc039_040_p0_batch_fix.sql` migration has been applied to the live Supabase project. | `FADOS_DISCOVERY_REPORT.md`, `FADOS_APPROVAL_GATE.md` | No runtime/live DB query was performed. The `README_ACTIVE_CHAIN` does not list it, creating doubt about local-reset status. | High — if not applied, `csv_files` bucket does not exist. |
| U-02 | The `csv_files` storage policies are currently valid and use the intended admin guard. | `FADOS_DISCOVERY_REPORT.md` finding 4 | The migration source uses `is_site_admin(auth.uid())`, which does not match the zero-arg function in baseline. Whether Postgres accepted this (e.g., via a live one-arg overload or a different applied migration) is unknown. | High — upload may fail or be mis-authorized. |
| U-03 | `multi_tenant_enabled` is `false` in production. | `README_ACTIVE_CHAIN.md:64` | We did not query `feature_flags` or the live DB. | Medium — tenant-scoping assumptions depend on this flag. |
| U-04 | `csv_import_history` grants after `20260720` are exactly `SELECT/INSERT/UPDATE/DELETE` for `authenticated` and `ALL` for `service_role`. | `20260720:76-79` | The baseline already grants `ALL` to `authenticated`. The actual effective grants depend on apply order and whether `baseline_schema.sql` was re-run. | Medium |
| U-05 | `admin_console_enabled` feature flag is currently enabled in production. | `AdminRoutes.jsx:87` | Feature flags are runtime data; source only shows the check, not the value. | Low/Medium — route may be disabled in prod if flag is off. |
| U-06 | The archived E2E spec path (`tests_archive/...`) still reflects the current test location. | Current work-order prompt | `tests_archive` is an archived directory; active tests may live elsewhere. We used the path as given. | Low |

---

## D. New Findings Not Highlighted in Prior FADOS Reports

| ID | Finding | Evidence | Implication |
|----|---------|----------|-------------|
| N-01 | The one-argument admin helper that does exist in baseline is `public.is_admin(uuid)`, not `public.is_site_admin(uuid)`. | `baseline_schema.sql:22000-22005` | If the storage-policy expression is truly `is_site_admin(auth.uid())` and the migration was applied, the policy creation may have failed or a non-source function may exist in the live DB. |
| N-02 | `AdminGate.js` is in `components/Admin/`, not `components/Auth/`. | `find_file_by_name` and `read` of `apps/web/src/components/Admin/AdminGate.js` | Prior prompt/report context used the wrong path. This is a documentation path correction, not a functional issue. |
| N-03 | `CSVExport.js` logs exports to `csv_import_history` with `status: 'success'` and `action_type: 'export'`, but `csv_import_history.status` has no `CHECK` constraint restricting values. | `CSVExport.js:207-214` vs `baseline_schema.sql:41995` | Export statuses use a different value set than import statuses; this is allowed by the schema but could confuse status-chip rendering (`CSVImportExport.js:332-343` only maps `pending`/`success`/`failed`). |

---

## E. Overall Cross-Check Verdict

The prior FADOS discovery artifacts are **broadly accurate** in their functional and security findings. The most important contradictions are:

1. The remediation log says `is_admin(auth.uid())` while the migration source says `is_site_admin(auth.uid())`, and the baseline schema only provides a zero-arg `is_site_admin()`.
2. The baseline `csv_import_history` grants already gave `authenticated` `ALL`, making the `20260720` grant change a potential no-op or ordering-dependent drift.
3. The `AdminGate.js` path was mis-cited in the prompt and some prior context.

No prior finding reversed the core conclusion: the Gate 3 importer is an **upload-only UI shell** without a backend processing engine.
