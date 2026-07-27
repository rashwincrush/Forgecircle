# SSOT RCA Corrective Actions — Handoff Packet

**Date:** 2026-07-28  
**Commit:** `bb4633a4` on `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`  
**Jira:** [CIRCLE-819](https://forgeashsworkspace-43851024.atlassian.net/browse/CIRCLE-819) (comment added)  

## What was done

1. **Production compliance scan restored to 100% PASS**  
   - `supabase/scripts/ssot_compliance_scan.sql` passes all 13 checks.  
   - Legacy role functions `derive_legacy_role` and `admin_set_user_role_legacy` dropped from `public` and archived to `supabase/migrations_legacy_archived/20260728_150000_drop_legacy_role_functions.sql`.  
   - Legacy role functions now exist only in `public_legacy`.

2. **Frontend route refactor**  
   - Removed `allowRoles={...}` from 87 route definitions in `apps/web/src/routes`.  
   - `ProtectedRoute.js` is now permission-driven: `requiredPermission` is the production access gate; `requireAdmin`/`isSuperAdminOnly` are translated to canonical permission checks.  
   - `RequireGroupAdmin.jsx` checks canonical permissions (`admin.console.access`, `tenant.content.moderate`, `platform.tenants.manage`) instead of `isAdminLike`.

3. **Object disposition inventory**  
   - Auto-generated from `pg_catalog` and split per the Large Task Splitting Rule into 10 markdown parts:  
     - 8 table/view disposition files (326 objects)  
     - 1 function disposition file (1,042 objects)  
   - Generator SQL: `supabase/scripts/object_disposition_inventory_generator.sql`  
   - Location: `apps/reports/ssot_phase0/object_disposition_inventory_part*.md`

4. **Migration artifacts**  
   - `supabase/migration_artifacts/forge_schema.sql` (68,658 lines, dumped from linked production)  
   - `supabase/migration_artifacts/forge_data_migration.sql`  
   - `supabase/migration_artifacts/forge_validation.sql`  
   - `supabase/migration_artifacts/cutover.sql`  
   - `supabase/migration_artifacts/rollback.sql`

5. **E2E fixtures**  
   - `apps/web/tests/e2e/_canonical-accounts.ts` now models `tenant_memberships`, `platform_memberships`, and `tenant_entitlements` in addition to legacy `role` labels.

6. **Database types**  
   - `apps/web/database.types.ts` regenerated from the production `public` schema.

7. **Validation**  
   - `pnpm build` passes.  
   - `pnpm lint` passes (0 errors, 46 warnings within `--max-warnings 50`).  
   - Pre-existing `no-console` errors in `PostJob.js` were removed.

## Honest gaps / next steps

- **86 remaining `isAdminLike` call sites** across UI components and hooks still use role-based checks for rendering and feature-flag tier bypass. These are UI convenience only — backend RLS and protected RPCs remain the security authority — but they should be migrated to canonical permission checks for full 0% deviation.
- **Full E2E suite not executed** because `CANONICAL_TEST_PASSWORD` / `SUPABASE_SERVICE_ROLE_KEY` are not available in this session. Individual fixtures compile and the build is green.
- **Isolated `forge` schema build/rehearsal (Phase 3/4)** is documented in the migration artifacts but was not executed against a separate environment in this run.
- **database.types.ts** diff is large because the generator reordered/reformatted the file; no manual type changes were made.

## How to verify

```bash
cd apps/web
pnpm build
pnpm lint
cd ../..
# Run compliance scan against production via MCP execute_sql or psql
psql $SUPABASE_DB_URL -f supabase/scripts/ssot_compliance_scan.sql
```

## Rollback

- Database: apply `supabase/migrations_legacy_archived/20260728_150000_drop_legacy_role_functions.sql` in reverse to restore functions (not recommended in production).  
- Code: revert commit `bb4633a4`.

---

Generated with [Devin](https://devin.ai)
