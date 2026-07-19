# Fix Mode Scope Freeze — V2 Importer Module

**Date:** 2026-07-19  
**Trigger:** Ashwin approved Fix Mode with: `Approve Fix Mode for V2 importer module.`  
**Engine:** ForgeBuild Engine  
**Required confirmation:** No — Fix Mode already approved. Scope is frozen unless Ashwin objects.

---

## SCOPE FREEZE BLOCK

| Field | Value |
|-------|-------|
| **User request** | Approve Fix Mode for V2 importer module |
| **Interpreted task** | Resolve the P0 code-to-schema mismatches discovered in Stage 7–10 so the CSV importer can run against the V2 target database |
| **Approved objective** | Make the `CSVImportExport.js` + `import-processor` Edge Function runnable against the V2 `postgres` schema, ensure the migration stub can load historical import data, and pass `db_health_check.sql` / `two_tenant_tests.sql` |
| **In-scope files/folders** | `supabase/schema_blueprints/forgecircle_v2/009_module_imports.sql`, `supabase/schema_blueprints/forgecircle_v2/migration_stubs/messaging_notifications_imports.sql`, `supabase/functions/import-processor/*`, `apps/web/src/components/Admin/CSVImportExport.js` |
| **Out-of-scope** | Live source DB changes; production deployment; new importer features (quotas, virus scan, feature-flag); non-importer modules |
| **Allowed actions** | Schema additions/enum expansion; Edge Function column/API refactor; UI query refactor; migration stub mapping fixes; local psql verification |
| **Forbidden actions** | Drop existing V2 tables; remove existing RLS policies; touch secrets or production credentials; run destructive DB commands without confirmation |
| **Personas selected** | `DatabaseRLS` (schema/enum/RLS), `BackendEngineer` (Edge Function), `FrontendEngineer` (UI query), `MigrationPlanner` (data mapping) |
| **Councils selected** | `DatabaseDataCouncil` (schema/data integrity), `BackendAPICouncil` (API/Edge Function), `FrontendCouncil` (UI/FE) |
| **Skills selected** | `database-rls`, `backend-engineer`, `frontend-engineer`, `migration-planner` (persona wrappers) |
| **Layers touched** | `L_DATABASE`, `L_BACKEND`, `L_FRONTEND` |
| **Stop conditions** | Any edit fails `db_health_check.sql` or `two_tenant_tests.sql`; any P0 blocker cannot be resolved without schema drop; Ashwin objects |

---

## DB Routing Evidence (Anti-Hallucination Gate)

| Query | Result | Used for |
|-------|--------|----------|
| `SELECT ... FROM rulebook WHERE trigger_condition ILIKE '%migration%' OR ...` | 3 rows — `DatabaseDataCouncil` (priority 5), `Meta-Verification Principles` (13), `ERPEnterpriseCouncil` (31) | Council routing |
| `SELECT ... FROM rulebook WHERE trigger_condition ILIKE '%backend%' OR ...` | 5 rows — `BackendAPICouncil` (priority 6), `FrontendCouncil` (7) | Council routing |
| `SELECT ... FROM personas WHERE status='canonical' AND superseded_by IS NULL AND (database/migration/schema/backend/frontend)` | `DatabaseRLS`, `BackendEngineer`, `FrontendEngineer`, `MigrationPlanner` selected | Persona routing |
| `SELECT ... FROM engines ORDER BY name` | 7 rows; selected `ForgeBuild Engine` | Engine |
| `SELECT ... FROM skills WHERE name ILIKE '%database%' OR ...` | `database-rls`, `backend-engineer`, `frontend-engineer`, `migration-planner` | Skill wrappers |

---

## Decision Log

| # | Decision | Reason | Council/Persona |
|---|----------|--------|-----------------|
| 1 | Keep V2 schema in `009_module_imports.sql` as the source of truth; expand `import_status_enum`, add `get_table_columns(text)`, add `csv_files` bucket/policies | V2 blueprint is the migration target; code must conform to it | DatabaseDataCouncil / DatabaseRLS |
| 2 | Refactor `import-processor` Edge Function to create `import_batches` first, then `csv_import_history` as a child log | Matches V2 FK direction (`csv_import_history.import_batch_id` references `import_batches`) | BackendAPICouncil / BackendEngineer |
| 3 | Store processor settings (`target_table`, `validation_mode`, `duplicate_strategy`, `columnMapping`, `filePath`) in `import_batches.metadata` JSONB | V2 schema normalized these into `metadata`; avoids adding one-off columns | DatabaseDataCouncil |
| 4 | Store per-row results (`target_table`, `target_id`) in `import_batch_rows.normalized_data` JSONB | V2 schema replaced explicit columns with `normalized_data` | DatabaseDataCouncil |
| 5 | Refactor `CSVImportExport.js` history query to select from `csv_import_history` with `import_batches(*)` join | V2 relationship is child→parent, not parent→child | FrontendCouncil / FrontendEngineer |
| 6 | Repair `messaging_notifications_imports.sql` status casts to map live status text into the expanded V2 enum | Prevents migration stub runtime cast errors | MigrationPlanner / DatabaseDataCouncil |

---

## Claim-Safety Gate

| Claim | Status | Evidence |
|-------|--------|----------|
| V2 `import_status_enum` is missing `dry_run`/`preview`/`rolled_back`/row-action labels | Proven | `pg_enum` query + direct `UPDATE` test |
| `csv_files` bucket is missing in V2 `storage.buckets` | Proven | `SELECT * FROM storage.buckets` returned 0 rows |
| `get_table_columns(text)` is missing in V2 | Proven | `pg_proc` query |
| Current code targets live source schema, not V2 | Proven | `processor.ts` references `csv_import_history.target_table`, `import_batches.csv_import_history_id`, `created_by`, `summary` while V2 columns are `file_name`, `import_batch_id`, `metadata`, `initiated_by` |
| Fix will make importer runnable in V2 | Assumed | Based on aligning code to V2 schema; requires end-to-end verification |

---

## Scope-Creep Gate

| Boundary | Ruling |
|----------|--------|
| Add new import target tables (e.g., `mentorship_programs`) | Out of scope — keep existing `profiles`, `events`, `companies`, `jobs` |
| Add file size / row quotas, rate limits, virus scan | Out of scope — P2/P3; note in report only |
| Refactor `templateService.js` or profile field templates | Out of scope unless required by column mapping breakage |
| Change V2 RLS/tenant helper functions | Out of scope unless needed to fix importer-specific policies |

---

## Rollback Plan

1. Revert git commits for the changed files.
2. If V2 DB was modified, restore from the baseline dump or re-run `supabase/schema_blueprints/forgecircle_v2/` scripts in order on a fresh DB.
3. Re-run `db_health_check.sql` and `two_tenant_tests.sql` to confirm baseline.

---

## Next Steps (Fix Mode Execution)

1. Update `009_module_imports.sql` (enum expansion, `get_table_columns`, `csv_files` bucket) — *already in progress*.
2. Refactor `supabase/functions/import-processor/*` to V2 schema.
3. Refactor `apps/web/src/components/Admin/CSVImportExport.js` to V2 schema.
4. Update `messaging_notifications_imports.sql` migration stub.
5. Apply to isolated V2 DB and run `db_health_check.sql` / `two_tenant_tests.sql`.
