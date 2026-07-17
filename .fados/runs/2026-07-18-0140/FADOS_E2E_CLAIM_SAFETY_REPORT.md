# FADOS E2E ClaimSafety Report — ForgeCircle Gate 3 Core Data Importer

**Run ID:** `2026-07-18-0140`  
**Scope:** Safety audit of every claim made in the E2E proof for Gate 3.  
**Method:** Source review + local validation. No live DB queries or full E2E runs.  
**Verifier persona council:** `@QAEngineer + @DebugDeep + @SecurityAudit + @ClaimSafety`

---

## ClaimSafety Checkpoint

| Category | Statement |
|----------|-----------|
| **Safety rule compliance** | No application source code, migrations, RLS policies, or config files were edited during this run. |
| **Secret handling** | No passwords, JWTs, anon keys, service-role keys, or other credentials are printed in any artifact. The existence of `.env.e2e.local` files is noted only at the path level. |
| **DB safety** | No destructive or mutating DB operations were executed. `pnpm lint`, `pnpm build`, and `npx playwright test --list` are read-only / local. |
| **Evidence-before-confidence** | Every "FAIL" / "not implemented" claim is backed by a specific file and line range. No feature is declared complete without verification. |
| **Contradictions flagged** | The prompt context stated no `.env.e2e.local` / `.env.local` files were present; this run found both `apps/web/.env.e2e.local` and root `.env.e2e.local`. They were not used for live E2E. |

---

## Claim Inventory

| # | Claim | Evidence Level | Source / Runtime | Status | Notes |
|---|-------|----------------|------------------|--------|-------|
| 1 | Gate 3 importer has a backend processor that validates, inserts, and updates target table rows. | **Proven negative** | Source: `CSVImportExport.js:225-271` performs upload + `csv_import_history` insert only. No `supabase/functions/*` file implements `process_csv`, `execute_import`, etc. | **FALSE** | The work order requires a processor; none exists. |
| 2 | The importer UI supports three validation modes (`strict`, `lenient`, `preview`) and three duplicate strategies (`skip`, `update`, `error`). | **Proven from source (UI)** | `CSVImportExport.js:52-63` defines these options. | **PARTIALLY TRUE** | UI exposes them, but `baseline_schema.sql:42003-42004` rejects `lenient`, `preview`, and `error`. |
| 3 | The database will accept all UI-selected validation and duplicate options. | **Proven negative** | `baseline_schema.sql:42003-42004` `CHECK` constraints allow only `validation_mode IN ('strict','skip_invalid')` and `duplicate_strategy IN ('skip','update','insert_anyway')`. | **FALSE** | Non-default UI selections will fail at insert time. |
| 4 | The `/admin/csv` route is restricted to admin/super_admin. | **Proven from source** | `AdminRoutes.jsx:95` uses `ProtectedRoute allowRoles=['admin','super_admin']` + `AdminGate`; `CSVImportExport.js:347-355` checks `isAdmin`. | **TRUE** | Multiple layers enforce admin access. |
| 5 | The CSV parser handles quoted commas, CRLF, and BOM. | **Proven negative** | `CSVImportExport.js:132-182` splits on `\n` and `,` and strips only leading/trailing quotes with `/^"|"$/g`. | **FALSE** | Real-world CSVs with embedded commas or CRLF will mis-parse. |
| 6 | Imports are grouped into batches with progress tracking. | **Proven negative** | No `import_batches` or `import_batch_rows` table exists in `baseline_schema.sql` or `migrations_legacy/20251212000000_spec_af_implementation.sql`. | **FALSE** | No batch model exists. |
| 7 | Rollback is supported. | **Proven negative** | No rollback RPC, Edge Function, or UI control exists. | **FALSE** | Not implemented. |
| 8 | Audit history records every import/export. | **Proven from source** | `CSVImportExport.js:247-258` inserts a row on upload; `CSVExport.js:206-214` inserts on export; `CSVImportExport.js:89-106` fetches history. | **PARTIALLY TRUE** | History rows are written, but there are no per-row error or rollback events. |
| 9 | The project has an E2E test that exercises the importer end-to-end. | **Proven negative** | `tests_archive/apps/web/tests/e2e/admin-impersonation-csv-import.spec.ts` is archived and explicitly avoids real upload/import. No `tests/e2e/*csv*import*` spec exists in `apps/web/tests/e2e`. | **FALSE** | No active E2E coverage for Gate 3. |
| 10 | `pnpm lint`, `pnpm build`, and `npx playwright test --list` succeed. | **Proven from runtime** | Commands executed in `apps/web/` with exit codes `0`. | **TRUE** | Build emits `build/index.html`; Playwright lists 101 tests. |
| 11 | The live Supabase-backed E2E is safe to run without extra isolation. | **Unverified / BLOCKED** | `.env.e2e.local` exists, but `global-setup.ts` runs seeds with service-role keys and the import test would mutate `csv_import_history` and `storage.csv_files`. | **BLOCKED** | Needs isolated test project or local Supabase stack with cleanup. |
| 12 | `csv_import_history` type definitions match the schema. | **Proven negative / contradiction** | `baseline_schema.sql:42000-42002` defines `validation_mode`, `duplicate_strategy`, `validation_summary`; `supabase/types/database.types.ts:1785-1826` omits them. | **FALSE** | Generated types are stale relative to baseline schema. |
| 13 | `supabase/config.toml` declares the `csv_files` storage bucket. | **Proven negative** | `config.toml` storage section lists only an `images` bucket. | **FALSE** | The 20260720 migration creates `csv_files` but `config.toml` does not. |

---

## Safety Risk Register

| Risk | Severity | Evidence | Mitigation in This Run |
|------|----------|----------|------------------------|
| Running full E2E would mutate live DB (seeds + upload + history insert) | High | `global-setup.ts:49-66` runs auth seed scripts; `CSVImportExport.js:236-258` uploads file and inserts row. | Did not run `npx playwright test`. |
| Printing service-role keys in reports | High | `.env.e2e.local` contains service-role key variables. | No values printed; only file paths noted. |
| Editing app code or config | Medium | User constraint forbids it. | No source files edited; only `.fados/runs/2026-07-18-0140/*` created. |
| False claim of Gate 3 completion | Medium | UI exists but backend does not. | All "complete" claims are qualified with source evidence and explicit blockers. |

---

## Red Flags

1. **Backend gap is the single P0 blocker:** the UI can upload a file, but no processor reads it, validates it, or writes target rows.  
2. **Schema mismatch is a P1 landmine:** selecting `lenient`, `preview`, or `error` in the UI will produce a `csv_import_history` insert error instead of an import result.  
3. **Stale generated types:** `database.types.ts` does not match `baseline_schema.sql` for `csv_import_history`, which will cause TypeScript/Supabase client confusion.  
4. **No storage bucket in `config.toml`:** if the 20260720 migration has not been applied, `storage.from('csv_files').upload(...)` (`CSVImportExport.js:236-242`) will fail at runtime.  
5. **No active E2E coverage:** the only CSV-import-related E2E spec is archived and deliberately skips real import behavior.

---

## Final ClaimSafety Verdict

**Gate 3 is not safe to accept.** The UI shell passes lint/build and the test harness loads, but the work-order functionality (dry-run, error preview, duplicate execution, batches, rollback) is not implemented. Claims that the importer is "working" or "ready" would be unsafe and unsupported by evidence. The next step is backend implementation, followed by a full E2E re-run in an isolated environment.
