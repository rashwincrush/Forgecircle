# ForgeCircle SSOT Deep Discovery — Remaining Migrations, Plan & Rollback

**Date:** 2026-07-28  
**Project:** PROJ-FORGECIRCLE / ForgeCircle  
**Companion files:** Part 1 (State), Part 2 (Gap Register & B2F)

---

## 1. Migrations Left to Reach SSOT on Local

The local DB is missing the entire canonical authorization kernel and the cutover. The shortest safe path is:

### Phase B — Build `forgecircle_ssot` (or `forge`) authorization kernel

Apply the canonical target schema in an isolated build schema:

1. `supabase/schema_blueprints/forge/000_bootstrap_core.sql`
   - Create schema `forge` (or `forgecircle_ssot`)
   - Create enums: `tenant_role_enum`, `platform_role_enum`, `tenant_status_enum`
   - Create canonical tables: `role_catalog`, `permission_catalog`, `role_permissions`, `feature_catalog`, `feature_permission_requirements`, `tenants`, `platform_memberships`, `tenant_memberships`, `role_assignment_log`, `audit_events`
   - Create canonical functions: `current_tenant_id`, `has_tenant_permission`, `has_platform_permission`, `has_any_tenant_permission`, `get_user_tenant_role`, `get_user_platform_role`, `is_service_role`, `get_role_priority`
2. `supabase/schema_blueprints/forge/000_catalog_seed.sql`
   - Seed 16 roles, 65 permissions, 108 role-permission grants, 13 features × 25 feature-permission requirements
3. `supabase/schema_blueprints/forge/000_rls_baseline.sql`
   - RLS policies on canonical auth tables
4. Role-assignment helpers (`016e_set_own_role.sql` / Phase 6 equivalents)
   - `assign_tenant_role`, `revoke_tenant_role`, `transfer_tenant_ownership`, `can_assign_tenant_role`, `can_manage_platform_role`
5. `get_app_context()` and `can_access_feature()` canonical rewrites
   - Must derive from `tenant_entitlements` → `package_features` → `feature_catalog` and `role_permissions`

### Phase C — Data migration rehearsal

6. `supabase/migration_artifacts/forge_data_migration.sql`
   - Backfill `platform_memberships`, `tenant_memberships`, `tenant_entitlements` from legacy `profiles`/`roles`/`user_roles`
   - Reconcile ambiguous `placement_officer → viewer` cases per Ashwin Decision 2
   - Populate `role_assignment_log` audit trail

### Phase D — Atomic cutover

7. `supabase/migration_artifacts/cutover.sql`
   - `ALTER SCHEMA public RENAME TO public_legacy;`
   - `ALTER SCHEMA forge RENAME TO public;`
   - Update 1,042+ function `search_path` to `public, auth, extensions, pg_temp`
   - Recreate `storage` RLS policies
   - Re-point `supabase_realtime` publication
   - Re-lock grants: `USAGE` on `public` for `anon`/`authenticated`/`service_role`; `EXECUTE` on functions for `authenticated`/`service_role` only; revoke from `anon`/`PUBLIC`

### Phase 6 — Gap closure / FW1-FW6

8. Apply the archived `20260728_*` migrations from `supabase/migrations_legacy_archived/`:
   - `20260728_000100_drop_dead_profile_columns.sql` — drop `profiles.is_admin` / `is_placement_officer` / `is_recruiter` / `persona`
   - `20260728_000200_canonicalize_authz_gating_functions.sql` — rewrite `fc_is_*`, `is_employer_user`, etc.
   - `20260728_000300_canonical_assign_role_helpers.sql` — add `can_assign_tenant_role`, `can_manage_platform_role`
   - `20260728_000400_canonicalize_permission_path.sql` — add `assign_platform_role`
   - `20260728_000500_drop_legacy_role_tables.sql` — drop `roles`, `permissions`, `user_roles`
   - `20260728_235000_fix_pii_function_anon_execute.sql` — PII anon revoke

### Post-cutover validation

9. `supabase/scripts/db_health_check.sql` → all 24 checks PASS
10. `supabase/scripts/two_tenant_isolation_tests.sql` → all groups PASS
11. `supabase/scripts/canonical_helper_tests.sql` → all groups PASS
12. `supabase/scripts/role_permission_matrix_tests.sql` → all groups PASS
13. `supabase gen types typescript --local > supabase/types/database.types.ts`
14. `pnpm lint`, `pnpm test`, `pnpm build` in `apps/web`
15. Full E2E with `CANONICAL_TEST_PASSWORD` and `SUPABASE_SERVICE_ROLE_KEY`

---

## 2. Recommended Execution Plan (Two Options)

### Option A — Nuke-and-rebuild local (fastest, lowest blast radius)

**Use when:** local data is disposable.

1. `supabase stop && supabase start` (fresh Postgres).
2. Build `forge` schema from `supabase/schema_blueprints/forge/BUILD_ORDER.md` **or** apply a consolidated SSOT seed/migration.
3. Run data migration from `forge_data_migration.sql` (anonymized subset if desired).
4. Run cutover.
5. Verify with health checks and E2E.

**Pros:** Clean, reproducible, matches the blueprint.  
**Cons:** Loses any local dev/test data.

### Option B — Incremental migration on top of current `public`

**Use when:** local data must be preserved.

1. Create `forgecircle_ssot` schema.
2. Run the Phase B auth kernel build there.
3. Backfill memberships/entitlements from existing `public` tables.
4. Rename schemas.
5. Apply Phase 6 cleanup (drop legacy columns/tables/functions).
6. Verify.

**Pros:** Preserves data.  
**Cons:** Higher risk of orphan objects, broken views, and RLS policy drift; requires careful pre-flight checks (object references, view dependencies, cron jobs, realtime pub, storage policies).

### Recommended choice

**Option A for local dev.** The current `public` schema is a hybrid legacy state with 223 tables, 987 functions, and 664 policies. Incrementally patching it is error-prone and less reproducible than a clean build + cutover. The blueprints already exist.

---

## 3. Pre-Flight Checklist Before Any Cutover

Before running Phase D (schema rename) locally or in production, verify:

- [ ] All `public` functions that will move to the new `public` have explicit safe `search_path` (`public, auth, extensions, pg_temp`).
- [ ] No `public` function contains hardcoded `forgecircle_ssot.` or `forge.` qualifiers that would break after rename.
- [ ] No `public` view references legacy `profiles.role`/`is_admin`.
- [ ] Storage policies on `storage.objects`/`storage.buckets` use only `public.*` references.
- [ ] `supabase_realtime` publication lists only tables that will exist in the new `public` schema.
- [ ] `cron` jobs reference only functions in the new `public` schema.
- [ ] `Edge Functions` and `apps/web` have **zero** `.schema('forge')` or `schema: 'forge'` references.
- [ ] `anon` and `PUBLIC` have `EXECUTE` revoked on all non-public functions.
- [ ] `db_health_check.sql` (with the status-logic fix for existential checks) returns 24/24 PASS.
- [ ] Two-tenant isolation tests pass.
- [ ] Full `pnpm build`, `pnpm test`, E2E smoke pass.

---

## 4. Specific Migration Files to Apply (Local)

| Order | File / Source | Purpose | Estimated Size |
|-------|---------------|---------|----------------|
| 1 | `supabase/schema_blueprints/forge/000_bootstrap_core.sql` | Auth kernel schema/objects | ~8,000 lines |
| 2 | `supabase/schema_blueprints/forge/000_catalog_seed.sql` | Seed catalogs | medium |
| 3 | `supabase/schema_blueprints/forge/000_rls_baseline.sql` | Core RLS | medium |
| 4–71 | `supabase/schema_blueprints/forge/001_*` through `021l_*` | Domain modules, indexes, compat functions, RPCs | large |
| 72 | `supabase/schema_blueprints/forge/028_forge_grants.sql` | Final grants | small |
| 73 | `supabase/migration_artifacts/forge_data_migration.sql` | Data migration | medium |
| 74 | `supabase/migration_artifacts/cutover.sql` | Schema rename | small |
| 75 | `supabase/migrations_legacy_archived/20260727_153500_update_function_search_paths.sql` | Search-path reset | large |
| 76 | `supabase/migrations_legacy_archived/20260727_153600_recreate_storage_policies_after_cutover.sql` | Storage RLS | medium |
| 77 | `supabase/migrations_legacy_archived/20260727_153700_update_realtime_publication_after_cutover.sql` | Realtime | small |
| 78 | `supabase/migrations_legacy_archived/20260727_153800_relock_grants_after_cutover.sql` | Grants | small |
| 79 | `supabase/migrations_legacy_archived/20260728_000100_drop_dead_profile_columns.sql` | Drop legacy columns | small |
| 80 | `supabase/migrations_legacy_archived/20260728_000200_canonicalize_authz_gating_functions.sql` | Canonicalize helpers | medium |
| 81 | `supabase/migrations_legacy_archived/20260728_000300_canonical_assign_role_helpers.sql` | Assignment helpers | small |
| 82 | `supabase/migrations_legacy_archived/20260728_000400_canonicalize_permission_path.sql` | Platform role assignment | small |
| 83 | `supabase/migrations_legacy_archived/20260728_000500_drop_legacy_role_tables.sql` | Drop legacy tables | small |
| 84 | `supabase/migrations_legacy_archived/20260728_235000_fix_pii_function_anon_execute.sql` | PII anon revoke | tiny |

**Note:** The `supabase/migrations/` active chain does **not** contain the Phase 6 or cutover migrations. They are only in `migrations_legacy_archived/` or `migration_artifacts/`.

---

## 5. Rollback Notes

### From local `public` (legacy) to a clean pre-SSOT baseline

```bash
supabase stop && supabase start
# Then replay the canonical build + cutover
```

### From a completed Phase D cutover back to legacy

```sql
-- Only if public_legacy exists and is unlocked
ALTER SCHEMA public RENAME TO forgecircle_ssot;
ALTER SCHEMA public_legacy RENAME TO public;
-- Restore function search_paths to legacy
-- Re-point storage policies, realtime, grants
```

### From individual Phase 6 changes

Each `20260728_*` archived migration has a corresponding `_rollback.sql` for some files (check `migrations_legacy_archived/`). For others, reverse the operations manually or restore from `git`:

```bash
git checkout HEAD -- supabase/scripts/db_health_check.sql
# or the specific file to roll back
```

---

## 6. Contradiction Resolution — What to Trust

| Source | Trust Level | Reason |
|--------|-------------|--------|
| Local `psql` / `pg_catalog` | **Highest** | Direct inspection of the running DB |
| `supabase/scripts/db_health_check.sql` | **High** | Source-of-truth verification script (with the `actual <= expected` caveat) |
| `supabase/applied_migrations_log.sql` | **Medium** | Production audit trail; not necessarily applied locally |
| `apps/reports/2026-07-28*` | **Medium–Low** | Generated reports that claim completion; inconsistent with local runtime |
| `supabase/migrations/README_ACTIVE_CHAIN.md` | **Medium** | Describes intended state but may be stale vs. Phase 6 work |

**Action:** Treat the repository reports as a *target specification* and the local DB as the *actual state*. Do not assume production matches the reports without independent verification.

---

## 7. Immediate Next Steps (Proposed)

1. **Confirm environment target:** Decide whether this discovery should fix the local dev DB, a staging branch, or production. Do not proceed with writes until the target is confirmed.
2. **Fix `db_health_check.sql` status logic:** Change existential checks to `actual = expected` before relying on it as a gate.
3. **Reproduce SSOT locally:** Run `supabase db reset` and apply the canonical build order + cutover + Phase 6 migrations.
4. **Run full verification:** `db_health_check.sql`, two-tenant tests, canonical helper tests, role-permission matrix tests, `pnpm build`, `pnpm test`, E2E smoke.
5. **Regenerate types:** `supabase gen types typescript --local` after local schema is canonical.
6. **Commit and archive:** Per the locked migration workflow, archive applied files to `migrations_legacy_archived/` and update `applied_migrations_log.sql`.
7. **Frontend canonical sweep:** Continue replacing `super_admin`/`admin` string checks with `capabilityAdapter.js` helpers once the canonical backend is stable.

---

## 8. Handoff Summary

- **Local DB state:** Legacy `public` schema; not SSOT.
- **SSOT artifacts in repo:** Blueprints, migration files, and reports exist and are largely coherent.
- **Biggest gaps:** Missing canonical auth kernel (`role_catalog`, `permission_catalog`, canonical helpers), missing `forge`/`forgecircle_ssot`/`public_legacy` schemas, legacy authz columns/tables/functions still present, 16+ legacy RLS policies.
- **Migrations left:** Full Phase B build → Phase C data migration → Phase D cutover → Phase 6 gap closure. The `migrations/` active chain is incomplete; use `schema_blueprints/forge/` + `migration_artifacts/` + `migrations_legacy_archived/20260727-20260728` files.
- **B2F status:** Frontend is partially refactored for canonical permissions but the local backend cannot support it. 8 of 9 capability areas have backend gaps.
- **Risk:** High environment drift. Do not treat reports as proof of local/production state; verify with `pg_catalog` and `db_health_check.sql`.

**Recommendation:** Enter Fix Mode with a clean local rebuild (Option A) as the first milestone, then validate against the full test matrix.

---

*Generated with [Devin](https://devin.ai)*
