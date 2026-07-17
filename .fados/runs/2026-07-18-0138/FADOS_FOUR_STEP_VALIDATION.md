# FADOS Four-Step Validation — ForgeCircle Gate 3 Core Data Importer

**Run ID:** 2026-07-18-0138  
**Scope:** Apply the Notion QA Pipeline four-step validation criteria to every Gate 3 work-order task/artifact and every FADOS run artifact produced so far.  
**Criteria (from Notion QA Pipeline):**

1. **Source credibility (SC)** — Is the claim/implementation backed by authoritative source (code, schema, migrations, tests, CI, config)?
2. **Data accuracy (DA)** — Does the implementation or artifact match the actual data model and code behavior?
3. **Alignment with purpose (AP)** — Does it satisfy the Gate 3 work-order intent for that capability?
4. **Alignment with overall system (AS)** — Does it fit the auth/RLS/feature-flag/multi-tenant/CI architecture without creating conflicts?

**Pass threshold:** ≥ 70% average across the four criteria.  
**Scoring:** Each criterion 0–100. Overall = arithmetic mean.  
**Verifier persona council:** `@FounderCEO + @SaaSArchitect + @SecurityAudit + @QAEngineer`  

---

## ClaimSafety Checkpoint

- Scores are **judgment calls** based on source-code inspection, not runtime verification.
- **Proven:** Each score is tied to a specific source file/line referenced in the "Evidence" column.
- **Unverified:** Live DB state, migration-applied status, and production feature-flag values are not verified and may change the scores.
- The overall verdict for the Gate 3 **module** is **FAIL**; the FADOS **artifacts** pass validation as documentation.

---

## Part A — Gate 3 Work-Order Tasks

| # | Task / Capability | SC | DA | AP | AS | Overall | Verdict | Evidence / Notes |
|---|-------------------|----|----|----|----|---------|---------|------------------|
| G3-01 | **Spreadsheet templates for alumni/students/employers** | 70 | 50 | 20 | 50 | **48** | ❌ FAIL | `CSVImportExport.js:42-47` hardcodes a generic `SUPPORTED_TABLES` list. There are no persona-specific templates, no template registry, and no saved mappings. |
| G3-02 | **Field mapping** | 95 | 80 | 85 | 85 | **86** | ✅ PASS | `CSVImportExport.js:184-223` and `:559-585` implement CSV-column-to-DB-column mapping via `get_table_columns` (`CSVImportExport.js:190`). Deductions for no mapping validation and no saved templates. |
| G3-03 | **Dry-run validation** | 30 | 20 | 20 | 30 | **25** | ❌ FAIL | `validation_mode` selector exists (`CSVImportExport.js:52-56,621-639`), but there is no `dry_run_import` RPC/Edge Function and no per-row validation engine. `validation_summary` remains `{}` on insert (`CSVImportExport.js:247-258`). |
| G3-04 | **Error preview** | 40 | 30 | 30 | 40 | **35** | ❌ FAIL | Only the first 5 data rows are previewed (`CSVImportExport.js:150-156,559-585`). `error_details` is only set on thrown exceptions (`CSVImportExport.js:265-267`); `validation_summary` is not populated. No per-row error report. |
| G3-05 | **Duplicate handling** | 50 | 30 | 25 | 40 | **36** | ❌ FAIL | UI offers `skip/update/error` (`CSVImportExport.js:59-63,644-659`), but the DB `CHECK` rejects `error` (`baseline_schema.sql:42003`) and no duplicate-resolution logic exists in code. |
| G3-06 | **Import batches** | 10 | 10 | 10 | 20 | **13** | ❌ FAIL | No `import_batches`, `import_batch_rows`, or `import_errors` tables; no batch UUID or processor. Confirmed by grep across `supabase/`. |
| G3-07 | **Rollback** | 10 | 10 | 10 | 10 | **10** | ❌ FAIL | No `rollback_import_batch` RPC, no staging table, no undo UI. `CSVImportExport.js` only writes history rows. |
| G3-08 | **Audit history** | 85 | 60 | 55 | 60 | **65** | ❌ FAIL | `csv_import_history` records upload/export metadata (`baseline_schema.sql:41988-42005`; `CSVImportExport.js:247-258`; `CSVExport.js:206-214`). Deductions for missing row-level outcomes, no immutability trigger (`20260720:105-124` excludes it), creator-only RLS with no admin view, and no FK on `user_id`. |

### Part A Summary

- **Passed:** 1 / 8 (Field mapping only)
- **Failed:** 7 / 8
- **Average overall score:** `(48 + 86 + 25 + 35 + 36 + 13 + 10 + 65) / 8 = 318 / 8 = 39.75%`
- **Verdict:** The Gate 3 importer module **does not meet** the 70% four-step validation threshold. It is an upload-only UI shell lacking the backend engine, dry-run, duplicate resolution, batches, rollback, and complete audit capabilities required by the work order.

---

## Part B — FADOS Run Artifacts (2026-07-18-0130)

| # | Artifact | SC | DA | AP | AS | Overall | Verdict | Evidence / Notes |
|---|----------|----|----|----|----|---------|---------|------------------|
| F-01 | `FADOS_AUTOPILOT_SESSION_LOG.md` | 95 | 95 | 90 | 90 | **93** | ✅ PASS | Accurately documents run start, discovery, hardening, fix queue, and approval-gate pause. Self-referential and consistent with folder contents. |
| F-02 | `FADOS_DISCOVERY_REPORT.md` | 90 | 85 | 85 | 85 | **86** | ✅ PASS | Correctly identifies the upload-only UI shell, DB/UI constraint mismatches, missing processor, and `csv_files`/RLS issues. Minor path error (`Auth/AdminGate.js` vs `Admin/AdminGate.js`) noted in contradiction ledger. |
| F-03 | `FADOS_MISSING_LAYERS_REPORT.md` | 90 | 88 | 85 | 85 | **87** | ✅ PASS | Aligns with source on missing engine, schema gaps, RLS, privacy, CI, and config parity. Cites exact files and line numbers. |
| F-04 | `FADOS_ENTERPRISE_GAP_REGISTER.md` | 90 | 88 | 85 | 85 | **87** | ✅ PASS | Enterprise-prioritized gaps are well-sourced and actionable. IMP-003 wording around `is_site_admin`/`is_admin` is functionally correct but could be clearer; see contradiction ledger. |
| F-05 | `FADOS_INVARIANT_LEDGER.md` | 90 | 85 | 82 | 85 | **86** | ✅ PASS | Invariant classifications (HOLDS / FAILS / MISSING / PARTIAL) match the source. DB-04/DB-05/DB-08/DB-09/DB-11 findings are confirmed. |
| F-06 | `FADOS_HARDENING_PLAN.md` | 85 | 85 | 82 | 84 | **84** | ✅ PASS | P0–P3 classification follows from the gap register and discovery. Priorities are consistent with enterprise impact. |
| F-07 | `FADOS_FIX_QUEUE.md` | 85 | 85 | 85 | 84 | **85** | ✅ PASS | Queue is ordered, has test requirements, risk classification, and effort estimates. Items map cleanly to source findings. |
| F-08 | `FADOS_APPROVAL_GATE.md` | 95 | 95 | 90 | 90 | **93** | ✅ PASS | Correctly summarizes completed stages, P0 fix queue, risks, and required approval phrase. |

### Part B Summary

- **Passed:** 8 / 8
- **Failed:** 0 / 8
- **Average overall score:** `(93 + 86 + 87 + 87 + 86 + 84 + 85 + 93) / 8 = 701 / 8 = 87.6%`
- **Verdict:** The FADOS run artifacts are **valid and trustworthy** as source-code-based documentation. They accurately reflect the state of the Gate 3 importer and the required fix path.

---

## Part C — Cross-Cutting Validations

| Cross-Cutting Area | SC | DA | AP | AS | Overall | Verdict | Notes |
|--------------------|----|----|----|----|---------|---------|-------|
| **Route & Auth gating** | 95 | 90 | 90 | 85 | **90** | ✅ PASS | `/admin/csv` is protected by feature flag + `ProtectedRoute` + `AdminGate` + in-component `isAdmin` (`AdminRoutes.jsx:87-95`, `ProtectedRoute.js:10-91`, `AdminGate.js:11-16`, `AuthContext.js:962-998`). |
| **Storage bucket & policies** | 80 | 45 | 60 | 50 | **59** | ❌ FAIL | Bucket created in migration (`20260720:31-38`) but not in `config.toml` (`config.toml:103-106`), not in `README_ACTIVE_CHAIN`, and policy expression `is_site_admin(auth.uid())` does not match the zero-arg baseline function (`baseline_schema.sql:22586-22597`). |
| **CSV parsing robustness** | 90 | 40 | 35 | 40 | **51** | ❌ FAIL | Naive `split('\n')`/`split(',')` with simple quote strip (`CSVImportExport.js:140-153`); no BOM/CRLF/quoted-comma/escaped-quote handling. `CSVExport.js:190-191` adds BOM, making re-import fragile. |
| **Target-table correctness** | 90 | 55 | 50 | 55 | **63** | ❌ FAIL | UI lists `job_postings` as target (`CSVImportExport.js:46`), but it is a view (`baseline_schema.sql:43384-43415`); no processor exists to write to `jobs` or other target tables. |
| **PII / Privacy handling** | 60 | 35 | 30 | 40 | **41** | ❌ FAIL | Raw CSV preview shows PII (`CSVImportExport.js:559-585`); no masking. Raw files retained indefinitely (`20260720:31-39`). `supabase/functions/_shared/pii.ts` exists but is not used by the importer. |
| **CI / Test coverage** | 85 | 80 | 75 | 70 | **78** | ✅ PASS (barely) | CI runs lint/build/unit/E2E/security/db-health (`ci.yml:1-260`), but no CSV import E2E test is included. Archived spec explicitly skips real upload (`tests_archive/.../admin-impersonation-csv-import.spec.ts:300-303`). Scores 78 because the pipeline exists but lacks import-specific coverage. |

---

## Part D — Overall Module & FADOS Verdict

| Item | Average Score | Verdict |
|------|---------------|---------|
| Gate 3 work-order tasks | **39.8%** | ❌ FAIL — module is not functionally complete. |
| FADOS run artifacts | **87.6%** | ✅ PASS — documentation is accurate and useful. |
| Cross-cutting areas | **58.5%** | ❌ FAIL — auth gating and CI exist, but storage, parsing, target-table, and privacy areas fail. |

### Executive Four-Step Conclusion

- **Source credibility:** Strong for artifacts; strong for the UI shell and schema; weak for unverified runtime DB state.
- **Data accuracy:** The source accurately shows an incomplete module with DB/UI mismatches. Prior FADOS reports captured this correctly.
- **Alignment with purpose:** The Gate 3 importer does **not** fulfill its stated purpose of spreadsheet-based import with dry-run, error preview, duplicate handling, batches, rollback, and audit history.
- **Alignment with overall system:** The UI fits the admin route/auth model, but the storage policies, `get_table_columns` grants, `csv_import_history` RLS, and missing processor create security and functional gaps that conflict with enterprise readiness.

**Final recommendation:** Do not approve Fix Mode until the contradiction ledger is reviewed. If approved, begin with the P0 fix queue: build the backend processor, reconcile DB `CHECK` constraints, create batch/row/error tables, fix storage-policy signature, and add `csv_files` to `config.toml` / active chain.
