# FADOS E2E Scenario Matrix — ForgeCircle Gate 3 Core Data Importer

**Run ID:** `2026-07-18-0140`  
**Scope:** End-to-end scenario mapping for the Gate 3 work order: login → navigate → upload → preview → dry-run → execute → verify → rollback.  
**Method:** Source-only reverse engineering and local non-secret runtime checks. No live E2E scenario execution performed.  
**Verifier persona council:** `@QAEngineer + @DebugDeep + @SecurityAudit + @ClaimSafety`

---

## ClaimSafety Checkpoint

| Category | Statement |
|----------|-----------|
| **Proven from source** | `CSVImportExport.js` is a three-step wizard (`steps` array, `CSVImportExport.js:345`) with `activeStep` 0-2; it does not reach a "processing result" or "rollback" step. |
| **Proven from source** | The only database write path in the UI is `handleSubmit` (`CSVImportExport.js:225-271`), which inserts one `csv_import_history` row and does not update target tables. |
| **Proven from source** | No Edge Function or RPC in `supabase/functions/` implements `process_csv`, `dry_run_import`, `execute_import`, or `rollback_import`. |
| **Proven from source** | `csv_import_history` has no `import_batches` or `import_batch_rows` foreign keys or related tables (`baseline_schema.sql:41988-42005`). |
| **Unverified** | Whether `/admin/csv` loads without runtime JS errors in a real browser and whether `get_table_columns` RPC is available to the admin role. |
| **Safety assertion** | No app code edited; no credentials, JWTs, or service-role keys are disclosed; no DB mutations performed during this run. |

---

## Scenario Matrix

| ID | Scenario | Preconditions | Steps | Expected Result | Actual Behavior (from source) | Status | Blocker | Evidence |
|----|----------|---------------|-------|-----------------|-------------------------------|--------|---------|----------|
| **S1** | Admin login | `.env.e2e.local` with `CANONICAL_TEST_PASSWORD` and canonical `alumniAdmin`/`superAdmin` accounts | Navigate to `/login?test-mode=1`, fill email/password, submit | Admin reaches dashboard | `_lifecycle-helpers.ts:17-31` performs login; `check-login.spec.ts:38-41` covers admin login. | **Would PASS** | None for login itself. | `apps/web/tests/e2e/_lifecycle-helpers.ts:17-31`, `apps/web/tests/e2e/check-login.spec.ts:38-41` |
| **S2** | Navigate to import page | Admin is logged in; `admin_console_enabled` feature flag is on | Goto `/admin/csv` | `/admin/csv` renders the CSV Import & Export wizard | `AdminRoutes.jsx:95` registers `/admin/csv` inside `isEnabled('admin_console_enabled')` with role guards. `CSVImportExport.js:347-355` bails if `!isAdmin`. | **Would PASS** (if feature flag & role OK) | Feature flag could be off; not verifiable without runtime. | `apps/web/src/routes/AdminRoutes.jsx:95`, `apps/web/src/components/Admin/CSVImportExport.js:347-355` |
| **S3** | Upload CSV file | On Step 1, valid `.csv` ≤ 5 MB | Click drop zone, select file | File accepted, preview parsed | `CSVImportExport.js:108-130` validates extension and `MAX_FILE_SIZE_MB=5`; `CSVImportExport.js:132-182` parses header + first 5 data rows with naive `split(',')`. | **Would PASS** for simple CSVs | Parser cannot handle quoted commas, CRLF, or BOM; would fail for real-world CSVs. | `apps/web/src/components/Admin/CSVImportExport.js:108-182` |
| **S4** | Preview parsed data | File uploaded | View Step 1 preview | First rows displayed with headers and sample cells | `CSVImportExport.js:543-605` renders preview table (`CSV Column`, `Preview`, `Database Field`). | **Would PASS** (limited) | Same parser limitations as S3. | `apps/web/src/components/Admin/CSVImportExport.js:543-605` |
| **S5** | Field mapping | Target table selected; `get_table_columns` RPC returns columns | Map each CSV column to a DB field in Step 2 | Mapping persisted in `columnMapping` state and `mapping_config` JSON | `CSVImportExport.js:218-223` updates state; `CSVImportExport.js:247-258` persists to `csv_import_history`. | **Would PASS** | No backend consumes `mapping_config`. | `apps/web/src/components/Admin/CSVImportExport.js:218-223`, `CSVImportExport.js:247-258` |
| **S6** | Dry-run validation | On Step 3, select `validationMode='preview'`, click Import Data | Run preview without writing target rows | Validation report shown; target table unchanged; history status `preview` | `CSVImportExport.js:253` writes `status='preview'`, but no validation logic or report generation exists. | **FAIL** | No backend processor to perform dry-run validation or produce a report. | `apps/web/src/components/Admin/CSVImportExport.js:225-271` |
| **S7** | Execute import | Mapping complete, validation mode `strict`/`lenient`, duplicate strategy chosen | Click Import Data | Target table rows inserted/updated; history status `success` | `handleSubmit` uploads file and inserts a `pending`/`preview` history row, then stops. No row insertion or status update to `success` occurs. | **FAIL** | Missing backend processor. | `apps/web/src/components/Admin/CSVImportExport.js:225-271` |
| **S8** | Verify target table rows | Import executed successfully | Query target table | Row count increased according to CSV data | No processor means no target row changes. | **FAIL** | Depends on S7. | N/A |
| **S9** | Duplicate handling | Import contains existing keys; strategy `skip`/`update`/`error` | Observe target table state | Strategy applied correctly | Strategy value is written to `duplicate_strategy` but never evaluated. UI value `error` is also invalid per DB `CHECK` constraint (`baseline_schema.sql:42003`). | **FAIL** | Missing processor + enum mismatch. | `apps/web/src/components/Admin/CSVImportExport.js:59-63`, `supabase/migrations/20241207_000000_baseline_schema.sql:42003-42004` |
| **S10** | Rollback import batch | A completed batch exists with inserted rows | Select batch, click Rollback | Inserted rows removed; history status `rolled_back` | No batch model, no rollback RPC, no UI control. | **FAIL** | Not implemented. | N/A |
| **S11** | Audit history | Import or export performed | Open history panel or query `csv_import_history` | Rows appear with metadata (filename, target_table, status, options) | `CSVImportExport.js:89-106` fetches history; `CSVImportExport.js:247-258` and `CSVExport.js:206-214` insert rows. | **PARTIAL PASS** | History is logged, but no per-row errors, batch id, or rollback events. | `apps/web/src/components/Admin/CSVImportExport.js:89-106`, `CSVImportExport.js:247-258`, `apps/web/src/components/Admin/CSVExport.js:206-214` |

---

## Scenario Flow Summary

```
S1 (login) → S2 (navigate) → S3 (upload) → S4 (preview) → S5 (mapping)
                                  ↓
                        S6 (dry-run) → FAIL
                        S7 (execute) → FAIL
                        S8 (verify)  → FAIL
                        S9 (duplicates) → FAIL
                        S10 (rollback) → FAIL
                        S11 (audit) → PARTIAL
```

**Critical path status:** The user can complete S1-S5, but the work-order requirements begin at S6 (dry-run) and none of those pass.

---

## E2E Blockers Requiring Action

1. **No backend processor** — the UI writes `csv_import_history` rows and never triggers data insertion/validation.  
2. **DB/UI enum mismatch** — `validation_mode='lenient'/'preview'` and `duplicate_strategy='error'` violate `CHECK` constraints.  
3. **No batch/error/rollback model** — required for S6, S9, S10.  
4. **CSV parser fragility** — naive `split(',')` will break real-world templates.
