# FADOS Hardening Plan — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0130  
**Scope:** spreadsheet-based importer for alumni, students, and employers (`CSVImportExport.js`, `CSVExport.js`, `public.csv_import_history`, `storage.csv_files`, related RLS/auth/CI).  
**Inputs:** `FADOS_DISCOVERY_REPORT.md`, `FADOS_MISSING_LAYERS_REPORT.md`, `FADOS_ENTERPRISE_GAP_REGISTER.md`, `FADOS_INVARIANT_LEDGER.md`.  
**Date:** 2026-07-18  
**Playbook:** `PART_2_REUSABLE_MODULE_HARDENING_PLAYBOOK.md` (Stages A–N)  
**Mode:** Report-only. No source files edited.

---

## 1. P0–P3 Gap Classification Table

### P0 — Critical blocker

| ID | Gap | Evidence | Impact |
|---|---|---|---|
| IMP-001 | No actual import/ETL engine. `CSVImportExport.js` uploads the file and inserts a `csv_import_history` row, but no Edge Function, cron, trigger, or RPC processes the file and writes target tables. | `CSVImportExport.js:225-271`; `supabase/functions` contains no `csv_import_history`/`process_csv`/`import` references; no `supabase/cron` directory (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Module cannot perform its primary function. |
| DISC-P0-2 | DB `CHECK` constraints reject the UI's `validation_mode` (`strict/lenient/preview`) and `duplicate_strategy` (`skip/update/error`) values. | `baseline_schema.sql:42003-42004`; `CSVImportExport.js:52-63` (`FADOS_DISCOVERY_REPORT.md`). | Non-default options cause a DB error on submit. |
| DISC-P0-3 | No dry-run validation backend for spreadsheet rows. Existing `admin_run_validation` checks orphan records, not CSV content. | `baseline:3742-3842` (`FADOS_DISCOVERY_REPORT.md`). | Cannot preview errors before committing data. |
| DISC-P0-4 | No batch / per-row tracking tables (`import_batches`, `import_batch_rows`, `import_errors`). | Absence in schema (`FADOS_DISCOVERY_REPORT.md`). | Cannot support batches, row-level error preview, or rollback. |
| DISC-P0-5 | `csv_import_history`, `csv_files`, and target tables (`companies`, `student_placement_profiles`, `mentee_profiles`, `mentor_profiles`) are not tenant-scoped. | `baseline:41988-42005`; no `tenant_id` in those tables (`FADOS_DISCOVERY_REPORT.md`). | Multi-tenant imports risk cross-tenant data leakage. |

### P1 — Major functional / role failure

| ID | Gap | Evidence | Impact |
|---|---|---|---|
| IMP-003 | `csv_files` storage policies call `public.is_site_admin(auth.uid())`, but the codebase registers a zero-argument `is_site_admin()` and a one-argument `is_admin(uuid)`. | `20260720_003000_fc039_040_p0_batch_fix.sql:47-70`; `baseline_schema.sql:22586` and `:22000` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Invalid policy expression; upload path may fail or be mis-authorized. |
| IMP-004 | `validation_mode` UI values (`strict/lenient/preview`) do not match DB `CHECK` constraint (`strict/skip_invalid`). | `CSVImportExport.js:52-56`; `baseline_schema.sql:42004` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | `preview`/`lenient` modes break on insert. |
| IMP-005 | `duplicate_strategy` UI values (`skip/update/error`) do not match DB `CHECK` constraint (`skip/update/insert_anyway`). | `CSVImportExport.js:59-63`; `baseline_schema.sql:42003` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | `error` mode breaks on insert. |
| IMP-002 | No per-import rollback, transaction boundary, or undo UI. A bad import cannot be reversed. | `CSVImportExport.js` (no rollback logic); no rollback RPC (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Data corruption cannot be undone without manual DB surgery. |
| IMP-017 | No automated test verifies real CSV upload or import processing. | `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts:300-303`; `.github/workflows/ci.yml:188-197` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Cannot verify correctness or safety. |
| DISC-P1-6 | Client-side CSV parser is naive (`split` on newline/comma). | `CSVImportExport.js:140-156` (`FADOS_DISCOVERY_REPORT.md`). | Will corrupt quoted fields, commas in names/companies, and multi-line cells. |
| DISC-P1-7 | `job_postings` is selected as target but is a view; inserts must target `jobs`. | `CSVImportExport.js:46`; `baseline:43384-43415` (`FADOS_DISCOVERY_REPORT.md`). | Import into `job_postings` would fail. |
| DISC-P1-8 | Duplicate detection relies only on existing unique indexes (`email`, `phone`); no matching logic for `student_id` or employer name normalization. | `baseline:53127`, `:53099`, `:47217` (`FADOS_DISCOVERY_REPORT.md`). | False negatives/positives; no strategy enforcement. |

### P2 — Important UX / lifecycle / test / coverage gap

| ID | Gap | Evidence | Impact |
|---|---|---|---|
| IMP-007 | CSV parsing does not handle quoted commas, escaped quotes, CRLF, or BOM. | `CSVImportExport.js:140`, `:147`, `:153`; `CSVExport.js:190-191` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Real-world CSV/Excel exports corrupt. |
| IMP-006 | `record_count` is set to the preview row count (max 5), not the actual file row count. | `CSVImportExport.js:252`; `:150-156` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | History record counts wrong for all files >5 rows. |
| IMP-008 | `public.get_table_columns(text)` is `SECURITY DEFINER`, granted `ALL` to `authenticated`, with no admin check. | `baseline_schema.sql:20316`; `:67171-67173`; `CSVImportExport.js:190` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Any authenticated user can enumerate public table schemas. |
| IMP-009 | Imported CSVs containing PII are previewed in the UI without masking or redaction. | `CSVImportExport.js:132-182`; `:559-585` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | On-screen PII exposure in admin sessions. |
| IMP-010 | Uploaded files are retained indefinitely in `csv_files` with no retention/lifecycle policy. | `20260720_003000_fc039_040_p0_batch_fix.sql:31-39` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Long-term storage of raw PII files. |
| IMP-011 | `csv_import_history` is not covered by `prevent_audit_modification()` immutability triggers. | `20260720_003000_fc039_040_p0_batch_fix.sql:85-127` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Import audit rows remain mutable. |
| IMP-012 | `csv_import_history` has only creator-scoped `SELECT`/`INSERT` policies; no admin-wide audit view. | `baseline_schema.sql:57700`; `:57906` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Admin cannot review another admin's import history. |
| IMP-013 | No production logging or metrics for imports. `logger.js` is a no-op in production. | `logger.js:20-152`; `CSVImportExport.js` uses `logger.error` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Production failures not captured centrally. |
| IMP-014 | No idempotency key, file checksum, or batch UUID. | `CSVImportExport.js:225-271` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Repeated submissions may duplicate storage/history. |
| IMP-015 | Storage upload and history insert are sequential with no compensation. | `CSVImportExport.js:236-260` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Orphan files if history insert fails. |
| IMP-016 | Importer gated only by global `admin_console_enabled`; no dedicated importer kill switch. | `AdminRoutes.jsx:87`; `sidebarNav.js:267` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Cannot disable importer alone if it fails. |
| IMP-018 | `supabase/config.toml` does not define the `csv_files` bucket. | `supabase/config.toml:103-106` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Local CLI reset may miss bucket. |
| IMP-019 | `README_ACTIVE_CHAIN.md` does not list `20260720_003000_fc039_040_p0_batch_fix.sql`. | `supabase/migrations/README_ACTIVE_CHAIN.md` active-chain table (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Migration may be skipped on fresh reset. |
| IMP-020 | No virus scan or content validation beyond extension/MIME. | `CSVImportExport.js:116-119`; `fileValidation.js` no CSV support (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Malicious files can be stored if named `.csv`. |
| IMP-021 | Dropzone not keyboard-focusable; hidden file input uses `display:none`. | `CSVImportExport.js:474-492` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Keyboard-only users blocked. |
| DISC-P2-9 | No saved import templates / reusable column mappings. | `CSVImportExport.js:71-72` (per-session state) (`FADOS_DISCOVERY_REPORT.md`). | Admins must re-map every upload. |
| DISC-P2-10 | No input normalization before insert (`email` lower, `phone` E.164, trim). | `baseline:2751` enforces lower email; UI does not normalize (`FADOS_DISCOVERY_REPORT.md`). | Validation failures and duplicate misses. |

### P3 — Polish / maintainability

| ID | Gap | Evidence | Impact |
|---|---|---|---|
| IMP-022 | `csv_import_history.user_id` and `target_table` have no FK or allowed-value checks. | `baseline_schema.sql:41988-42005` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Weak referential integrity. |
| IMP-023 | No separate `manage:imports` permission; import is bundled under `access:all`. | `authUtils.js:71-115`; `lib/permissions.js:1-28` (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Coarse-grained access control. |
| IMP-024 | No per-tenant/per-user upload quotas or cost alerts. | Source review (`FADOS_ENTERPRISE_GAP_REGISTER.md`). | Cost/risk unbounded. |
| DISC-P3-11 | Excel support configured in storage but rejected by UI. | `20260720:37`; `CSVImportExport.js:116-119` (`FADOS_DISCOVERY_REPORT.md`). | Spreadsheet requirement limited to CSV. |
| DISC-P3-12 | No advanced field transforms (split full name, parse dates, geocode locations). | Not present (`FADOS_DISCOVERY_REPORT.md`). | Manual mapping only. |

---

## 2. Staged Fix Sequence (Stages A–N)

| Stage | Playbook Step | Importer-Specific Objectives & Actions | Entry / Exit Criteria | Target Gaps |
|---|---|---|---|---|
| **A** | Module Discovery | Complete inventory of routes (`/admin/csv`), components (`CSVImportExport.js`, `CSVExport.js`), DB objects (`csv_import_history`, `csv_files`, target tables), RLS/RPC, tests, migrations. | **Entry:** hardening plan requested. **Exit:** four input reports in `.fados/runs/2026-07-18-0130/` accepted and this plan produced. | All (baseline understanding) |
| **B** | Role and state matrix | Define who can access the import route, storage, and history. Include guest, no-profile, pending, rejected, inactive, approved user, admin, super_admin, and placement_officer. Decide `manage:imports` permission boundary. | **Entry:** Stage A done. **Exit:** documented role/state matrix for the import module. | IMP-023, DISC-P1-8 |
| **C** | Field visibility matrix | Decide which CSV preview and history fields are masked per role (PII: email, phone, addresses). Define admin audit-view visibility and preview redaction defaults. | **Entry:** Stage B done. **Exit:** matrix approved; redaction rules defined. | IMP-009, IMP-012 |
| **D** | Static security/code checks | Grep `CSVImportExport.js` for broad selects, raw profile objects, unsafe logs; inspect `get_table_columns`, `csv_files` policies, `csv_import_history` RLS, `logger.js`. | **Entry:** Stage C done. **Exit:** list of confirmed security/RLS/code issues. | IMP-003, IMP-008, IMP-011, IMP-013, DISC-P0-5 |
| **E** | Security/RLS fix mode | Fix P0/P1 security/RLS gaps before UI polish: correct `csv_files` policy function, revoke `get_table_columns` from `authenticated`, add `csv_import_history` UPDATE/DELETE and immutability, tenant-scope history, mask PII preview, configure storage lifecycle, wire production logging. | **Entry:** Stage D findings confirmed. **Exit:** `db_health_check.sql` and static grep clean; role-based E2E pass. | IMP-003, IMP-008, IMP-009, IMP-010, IMP-011, IMP-012, IMP-013, DISC-P0-5 |
| **F** | Credentialed E2E setup | Add canonical test accounts: super_admin, admin, tenant admin, normal user, no-profile user, pending/rejected user. Provide `.env.e2e.example` placeholders; keep secrets in `.env.e2e.local` only. | **Entry:** Stage E security fixes merged. **Exit:** E2E env wired; tests fail clearly if env is missing. | IMP-017 |
| **G** | Role guard E2E | Verify `/admin/csv` route: guest/non-admin blocked, admin/super_admin allowed, direct URL bypass blocked, network payload safe, error message safe. | **Entry:** Stage F done. **Exit:** Playwright role-guard specs green. | IMP-023, UI-01 |
| **H** | Full interaction E2E | Test dropzone upload, file type/size rejection, column mapping, preview, validation mode, duplicate strategy, review step, history list, and view details. | **Entry:** Stage G done. **Exit:** all UI interaction specs green. | IMP-004, IMP-005, IMP-006, IMP-007, IMP-009, IMP-015, IMP-021, UI-02, UI-05 |
| **I** | Lifecycle E2E | Test full import lifecycle: upload → dry-run → validate errors → confirm → process → verify target rows → duplicate handling → rollback/undo → audit history. | **Entry:** Stage H done. **Exit:** end-to-end 100-row import, rollback, and audit specs green. | IMP-001, IMP-002, DISC-P0-2, DISC-P0-3, DISC-P0-4, DISC-P1-6, DISC-P1-7, DISC-P1-8 |
| **J** | DB/view/RPC cleanup | Create `import_batches`, `import_batch_rows`, `import_errors`; align `csv_import_history` CHECKs with UI; add `user_id` FK and `target_table` CHECK; resolve `job_postings`→`jobs` target; add `csv_files` to `config.toml`; update `README_ACTIVE_CHAIN`. | **Entry:** Stage I lifecycle proven. **Exit:** migration applied and verified; `db_health_check.sql` passes. | IMP-004, IMP-005, IMP-018, IMP-019, IMP-022, DISC-P0-3, DISC-P1-7, DB-02, DB-03 |
| **K** | Merge gate | Confirm branch, clean dirty tree, env files ignored, secrets grep clean, reports/migrations committed, build/tests pass. | **Entry:** Stages A–J done. **Exit:** PR merged to target branch; verdict `MODULE_MERGED_TO_TARGET_BRANCH_READY_FOR_STAGING_ACCEPTANCE`. | All |
| **L** | Staging acceptance | Build, E2E, manual role verification, feature checklist, DB verification, network privacy spot-check, rollback plan. | **Entry:** Stage K done. **Exit:** staging acceptance report signed; verdict `MODULE_STAGING_ACCEPTANCE_SIGNED_OFF_PRODUCTION_MAINTENANCE_READY`. | All |
| **M** | Production Phase 0 | Explicit approval, maintenance window, rollback owner, production project identity, migration file confirmed, staging report confirmed. **STOP if any missing.** | **Entry:** Stage L done. **Exit:** all Phase 0 gates met. | All |
| **N** | Production smoke verification | Read-only/smoke checks: DB state, route access, role access, network/API health, core import lifecycle if safe, logs/monitoring, 401/403/500 errors. | **Entry:** Stage M done. **Exit:** production smoke closure report; verdict `MODULE_PRODUCTION_SMOKE_VERIFIED_MONITORING_CLEAN`. | All |

---

## 3. Verdict Ladder Position

| Level | Pattern | Current State |
|---|---|---|
| 1 | `MODULE_DISCOVERY_STARTED` | **Completed** — discovery and hardening plan produced. |
| 2 | `MODULE_HAS_P0_SECURITY_RISK` | **Active** — tenant-scope gaps (`csv_import_history`/`csv_files`/target tables), PII preview exposure, and invalid `csv_files` storage-policy expression create security/tenant-isolation risk. |
| 3 | `MODULE_HAS_P1_WORKFLOW_RISK` | **Active** — no import engine, DB/UI enum mismatches, no rollback, and invalid policy call break workflow. |
| 4 | `MODULE_P0_FIXED_TESTS_PENDING` | Not reached — no fixes implemented. |
| 5 | `MODULE_SECURITY_FIXED_READY_FOR_STAGING_QA` | Not reached. |
| 6 | `MODULE_E2E_CREDENTIALS_READY` | Not reached. |
| 7 | `MODULE_E2E_AND_PRIVACY_SPOTCHECK_PASSED_READY_FOR_MERGE` | Not reached. |
| 8 | `MODULE_MERGED_TO_TARGET_BRANCH_READY_FOR_STAGING_ACCEPTANCE` | Not reached. |
| 9 | `MODULE_FULL_INTERACTION_QA_PASSED_STAGING_READY` | Not reached. |
| 10 | `MODULE_LIFECYCLE_CLOSED_STAGING_READY` | Not reached. |
| 11 | `MODULE_DB_CLEANUP_PASSED_STAGING_READY` | Not reached. |
| 12 | `MODULE_STAGING_ACCEPTANCE_SIGNED_OFF_PRODUCTION_MAINTENANCE_READY` | Not reached. |
| 13 | `MODULE_PRODUCTION_MAINTENANCE_PHASE0_READY_AWAITING_APPROVAL` | Not reached. |
| 14 | `MODULE_PRODUCTION_SMOKE_VERIFIED_MONITORING_CLEAN` | Not reached. |
| 15 | `MODULE_CLOSED_FOR_DEFINED_SCOPE` | Not reached. |

**Current ladder position:** **Level 2 — `MODULE_HAS_P0_SECURITY_RISK`** (with Level 3 `MODULE_HAS_P1_WORKFLOW_RISK` also present). The governing rung is Level 2 because P0 tenant/PII/security risks are unresolved. The module cannot advance to Level 4 until all P0 and P1 gaps are fixed and verified.

---

## 4. Do's and Don'ts Block (Importer-Specific)

### Do

- Build the backend import processor and batch/per-row tables before touching UI polish.
- Reconcile `validation_mode` and `duplicate_strategy` values between DB `CHECK` constraints and the UI before enabling non-default modes.
- Correct the `csv_files` storage-policy expression (`is_admin(auth.uid())` or zero-arg `is_site_admin()`) and verify live state before trusting uploads.
- Tenant-scope `csv_import_history`, `csv_files` metadata, and all target tables before multi-tenant imports are enabled.
- Mask PII in the CSV preview by default; reuse `supabase/functions/_shared/pii.ts` redaction helpers.
- Add an immutable `csv_import_history` trigger and an append-only status-transition log before processing begins.
- Generate a deterministic `batch_id` + file checksum and wrap upload + history insert in a compensating saga.
- Use a robust CSV/Excel parser (e.g., `papaparse` or `xlsx`) with BOM stripping; do not ship the current `split('\n')` parser.
- Run `supabase/scripts/db_health_check.sql` after every RLS/storage/function change.
- Add real CSV upload → dry-run → execute → rollback E2E tests before merging.

### Don't

- Do not claim the importer is complete, secure, enterprise-grade, or production-ready until all P0/P1 gaps are fixed and verified with E2E.
- Do not run migrations against production without a maintenance window, rollback owner, and confirmed staging acceptance report.
- Do not allow Excel upload in the UI until the parser and processor fully support XLSX.
- Do not leave raw PII CSV files in `csv_files` without a retention/lifecycle policy.
- Do not expose `get_table_columns` to `authenticated` or allow arbitrary `table_name` input.
- Do not update `csv_import_history.status` without an append-only audit trail.
- Do not skip E2E that uploads a real CSV and asserts target-table rows; mocks alone are insufficient.
- Do not rely solely on client-side validation for file type/size; add content/magic-byte checks.
- Do not use `service_role` to bypass RLS without documenting the exact function and audit controls.
- Do not merge without confirming `config.toml` and `README_ACTIVE_CHAIN.md` include the `csv_files` bucket and migration.

---

## 5. ClaimSafety Checkpoint

| Item | Value |
|---|---|
| **Status** | Hardening plan complete — evidence drawn from the four input reports; no live DB verification performed. |
| **Allowed claim** | The Gate 3 importer module has been audited, gaps classified P0–P3, and a staged A–N hardening plan with a fix queue has been produced. The UI shell exists and can upload/store CSVs and write `csv_import_history` rows. |
| **Forbidden claim** | The importer supports end-to-end CSV import, dry-run validation, duplicate resolution, batch rollback, tenant-scoped audit, or production-ready security. |
| **Next action** | Execute Stage B/E from the staged sequence: build role/field matrices, correct storage/RLS/function issues, then implement the import engine, batch tables, dry-run/execute endpoints, and E2E proof. Recommended council: `@SaaSArchitect + @DatabaseRLS + @QAEngineer + @ClaimSafety`. |
| **Gate tag** | `FADOS-G3-IMPORTER-HARDENING` |

---

*Generated by FADOS Hardening Plan skill. No source files were edited.*
