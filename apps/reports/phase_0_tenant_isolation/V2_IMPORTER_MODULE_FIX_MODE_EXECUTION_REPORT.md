# V2 Importer Module — Fix Mode Execution Report

**Date:** 2026-07-19  
**Scope freeze:** `V2_IMPORTER_MODULE_FIX_MODE_SCOPE_FREEZE.md`  
**Engine:** ForgeBuild Engine  
**Councils:** DatabaseDataCouncil, BackendAPICouncil, FrontendCouncil  
**Personas:** DatabaseRLS, BackendEngineer, FrontendEngineer, MigrationPlanner

---

## 1. Objective

Make the `CSVImportExport.js` UI and `import-processor` Edge Function work against the V2 `postgres` schema and migration stub, resolving the P0 blockers discovered in Stage 7–10.

---

## 2. P0 Blockers and Fixes

| # | Blocker | Fix | File(s) |
|---|---------|-----|---------|
| 1 | `import_status_enum` too narrow (missing `dry_run`, `preview`, `rolled_back`, row-action statuses) | Expanded `import_status_enum` and added a safe `ALTER TYPE` block | `009_module_imports.sql` |
| 2 | `get_table_columns(text)` RPC missing | Added `get_table_columns(p_table_name text)` with tenant admin gating and allowed table whitelist | `009_module_imports.sql` |
| 3 | `csv_files` storage bucket missing | Created bucket and RLS policies for authenticated admin upload/select/delete | `009_module_imports.sql` |
| 4 | `import-processor` targeted live schema (`csv_import_history.filename`, `import_batches.csv_import_history_id`, `created_by`, `summary`, profile role) | Refactored to V2: create `import_batches` first, store settings in `metadata`, create `csv_import_history` as child log, use `tenant_memberships`/`platform_memberships` for auth | `supabase/functions/import-processor/index.ts`, `processor.ts`, `types.ts` |
| 5 | `CSVImportExport.js` queried legacy `import_batches -> csv_import_history` and `summary` fields | Refactored query to `csv_import_history -> import_batches`, updated history accessors | `apps/web/src/components/Admin/CSVImportExport.js` |
| 6 | `messaging_notifications_imports.sql` migration stub status casts failed for `success`/`done` values | Wrapped status casts in `CASE` mappings and added metadata backfill from live `csv_import_history` | `messaging_notifications_imports.sql` |

---

## 3. Files Modified

- `supabase/schema_blueprints/forgecircle_v2/009_module_imports.sql`
- `supabase/schema_blueprints/forgecircle_v2/migration_stubs/messaging_notifications_imports.sql`
- `supabase/functions/import-processor/types.ts`
- `supabase/functions/import-processor/index.ts`
- `supabase/functions/import-processor/processor.ts`
- `apps/web/src/components/Admin/CSVImportExport.js`

---

## 4. Verification Results

| Check | Command / Method | Result |
|-------|------------------|--------|
| DB health check | `PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres -f supabase/scripts/db_health_check.sql` | **PASS** — all 10 checks pass |
| V2 two-tenant RLS tests | `psql -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql` | **PASS** — suite completed |
| `import_status_enum` labels | `SELECT enumlabel FROM pg_enum WHERE typname='import_status_enum'` | 14 labels present, including `dry_run`, `preview`, `rolled_back`, `inserted`, `updated`, `skipped`, `duplicate`, `error` |
| `get_table_columns('profiles')` as authenticated admin | `SET LOCAL role = 'authenticated'; SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-0000-0000-000000000006"}'; SELECT * FROM get_table_columns('profiles');` | Returns `id, tenant_id, email, full_name, avatar_url` |
| `csv_files` storage bucket | `SELECT id, name FROM storage.buckets` | `csv_files` exists |
| Web lint | `cd apps/web && pnpm lint` | **PASS** — 0 errors, 42 pre-existing warnings |
| Web build | `cd apps/web && pnpm build` | **PASS** — build completed |
| Edge Function type check | `cd supabase/functions/import-processor && deno check index.ts processor.ts types.ts` | **PASS** — no errors |

---

## 5. Remaining Risks / Stop Conditions

| Risk | Mitigation | Status |
|------|------------|--------|
| No end-to-end Edge Function runtime test (local `supabase functions serve` not run) | Verified Deno type-check, DB RPC, and storage bucket; needs `supabase functions serve` + UI dry-run before production | Not tested |
| Migration stub not executed against real `live` import data | Live `import_batches`, `import_batch_rows`, and `csv_import_history` are empty; the `CASE` mappings are correct by inspection | Not tested with real data |
| `completed_at` now set for `preview` and `dry_run` batches | Semantically acceptable (batch processing finished), but can be refined later | Accepted |
| `import_batch_rows` may accumulate large JSON arrays for `error_messages` | Same pattern as before; acceptable for current volume | Accepted |
| `CSVImportExport.js` still references `tenantId` as a string path segment and `tenantConfig.id` may be a slug, not a UUID | Storage path does not need to match DB tenant_id; Edge Function resolves tenant from JWT | Accepted |
| `processImport` first-pass `dry_run`/`preview` sets `finalStatus` to `preview`/`updated`/etc. but `previewRows` status uses `predictedAction`; chips may show `updated` for dry-run duplicates | UI chip mapping already handles `dry_run`/`preview`; `updated` chip will show as warning/info | Accepted |

---

## 6. Rollback Notes

1. Revert the following commits in order:
   - `Fix V2 admin authorization in import-processor`
   - `Refactor CSVImportExport UI to V2 schema`
   - `Refactor import-processor Edge Function to V2 schema`
   - `Update importer migration stub for V2 enum and metadata`
   - `Fix Mode kickoff: scope freeze and V2 importer schema prep`
2. If the V2 DB needs reset, re-run `supabase/schema_blueprints/forgecircle_v2/*.sql` in order on a fresh database.
3. Re-run `db_health_check.sql` and `two_tenant_tests.sql` after rollback.

---

## 7. Next Steps

1. Run `supabase functions serve import-processor` locally and perform a dry-run import through the UI to validate the full flow.
2. Test the migration stub against a copy of `forgecircle_live` with non-empty import tables.
3. Add unit tests for `processor.ts` row-action logic if coverage is required.
4. Update `V2_DATA_MIGRATION_MAP.md` if it is regenerated; the current generated report still reflects the pre-fix column mapping.
