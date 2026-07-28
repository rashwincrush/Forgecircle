# SSOT Deep Discovery & 100% Plan

## Executive Summary

The SSOT RPC migration is **not 76% missing because the code is wrong**. It is missing because the **active `supabase/migrations/` chain is a partial snapshot**, while the full canonical schema exists in `supabase/migration_artifacts/forge_schema_legacy_20260728.sql`, `supabase/main_schema.sql`, and the legacy/pre-canonical archives. The two days of fixes were applied manually and archived, but never consolidated back into the reset-reproducible migration chain.

- **272 RPCs are referenced by the frontend but missing from a fresh `supabase db reset`.**
- **271 of those 272 (99.6%) already have SQL definitions in the repo.** Only `create_job_safe` is genuinely missing.
- The fix is to **port the 271 recoverable RPCs into the active migration chain** and then clean up the `contract-index.json` / `rpcs.test.js` false positive.

## Why This Happened

1. **Manual cutover + archive workflow.** The AGENTS.md Phase D cutover (2026-07-27/28) was done by hand (`ALTER SCHEMA ... RENAME`, apply Phase 6 gap-closure scripts from `migrations_legacy_archived/`). Those scripts were then archived, not added to `supabase/migrations/`.
2. **Active chain is a 14k-line subset.** `20260728000000_canonical_public_baseline_pre.sql` is a pg_dump snapshot with only **148 functions**. It contains the V2 tables/authz core but not the module RPC surface.
3. **Full canonical dumps are not in the active chain.** The complete schema lives in `forge_schema_legacy_20260728.sql` (1,042 functions) and the pre-canonical `20241207_000000_baseline_schema.sql` (844 functions), but `supabase db reset` never runs them.
4. **Tests give a false green signal.** `rpcs.test.js` checks names against `contract-index.json` (1,153 stale entries), not `pg_proc`. It passes while the live DB is 76% empty.
5. **Fixes were added as small migrations.** Each bug fix (security question RPCs, profile columns, `get_app_context`) went in as a tiny active migration. The baseline never caught up, so coverage stayed at ~23%.

## Evidence

| Source | Functions | Status |
|---|---|---|
| `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql` | 148 | Active reset baseline — incomplete |
| `supabase/migrations/20260728000001_canonical_public_baseline_post.sql` | 0 | Active reset cleanup |
| `supabase/migration_artifacts/forge_schema_legacy_20260728.sql` | 1,042 | Full old canonical dump (renamed from `forge_schema.sql`) |
| `supabase/migrations_legacy_archived/pre_canonical_active_chain/20241207_000000_baseline_schema.sql` | 844 | Pre-canonical production baseline |
| `supabase/main_schema.sql` | 990 | Full dump with `archive`/`backup_exports` extras; missing some V2 functions like `get_app_context` |
| `supabase/schema_blueprints/forge/` (72 files) | 104 | Modular target DDL; covers core but not all module RPCs |
| Live DB after `supabase db reset` | 164 | Only active chain applied |

### Missing RPC recoverability

- **Total missing:** 272
- **Found in legacy/canonical files:** 271
- **Not found anywhere:** `create_job_safe`
- **Primary source breakdown:**
  - `pre_canonical_active_chain/20241207_000000_baseline_schema.sql`: 183
  - `main_schema.sql`: 44
  - `forge_schema_legacy_20260728.sql`: 23
  - `applied_migrations_log.sql`: 14
  - `migrations_legacy/` files: 7

## Plan to 100%

### Phase 0 — Stop the bleeding (1–2 hours)

1. **Freeze manual migration archiving** until the reset path is green.
2. **Make `rpcs.test.js` meaningful**:
   - Replace the JSON check with a `pg_proc` query (or a `contract-index.json` regenerated from the DB after each reset).
   - This prevents the false-positive green signal.
3. **Verify the local Docker/Supabase stack** stays running during the work.

### Phase 1 — Consolidate the missing RPCs into the active chain (1 day)

**Goal:** `supabase db reset` produces a DB where all 355 frontend-referenced RPCs exist.

**Recommended approach:** create a new active migration that ports the 271 missing functions from the best canonical source.

1. **Generate the migration automatically.** Use `scripts/map_missing_rpcs.py` (already created) plus a new extraction script that:
   - Reads `apps/reports/2026-07-29_missing_rpc_source_map.json`.
   - For each missing RPC, pulls the `CREATE OR REPLACE FUNCTION ... $$;` block from the primary source file.
   - Transforms quoted identifiers (`"public"."foo"` → `public.foo`) for readability.
   - Appends `SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';` if the function has an unsafe or missing `search_path` (passes `db_health_check`).
2. **Hand-author `create_job_safe`.** It is the only missing function with no source. Look at how `api/jobs.js` / `services/jobService.js` call it and the existing `create_job_validated` / `create_job_alert` definitions to write a stub.
3. **Create the migration:** `supabase/migrations/20260729000000_module_rpcs_consolidation.sql`.
4. **Run `supabase db reset`.** It will fail on some functions because the active baseline V2 tables differ from the legacy dumps. Collect errors and fix in follow-up migrations or in the consolidation file.
5. **Iterate** until `psql` count of public functions reaches ~990+ and the coverage script reports 100%.

**Alternative (if the consolidation migration is too brittle):** replace `20260728000000_canonical_public_baseline_pre.sql` with a sanitized `forge_schema_legacy_20260728.sql` or `main_schema.sql` dump, drop the `archive`/`backup_exports` schemas, and re-apply the V2 fix migrations (`03`–`08`) as `CREATE OR REPLACE`. This is a bigger diff but gets a complete baseline in one shot.

### Phase 2 — Re-apply V2 canonical fixes on top (2–4 hours)

Ensure the consolidation does not regress the fixes already in the active chain:

- `20260728000003_feature_entitlement_surface.sql` (`can_access_feature`, `get_feature_flags`, `get_entitled_features`)
- `20260728000004_profile_canonical_columns.sql`
- `20260728000005_priority_module_rpc_surface.sql`
- `20260728000006_fix_get_app_context.sql`
- `20260728000007_profile_functional_rpc_surface.sql`
- `20260728000008_profile_student_id.sql`

Keep these as `CREATE OR REPLACE` migrations after the consolidation so they override any older versions of the same functions.

### Phase 3 — Validate the reset path (2–4 hours)

1. **Run `supabase db reset`** fresh.
2. **Run `scripts/compute_rpc_coverage.js`** — should report `355/355 present` (100%).
3. **Run `supabase/scripts/db_health_check.sql`** — should pass 24/24.
4. **Regenerate `contract-index.json`** from `pg_proc` so `rpcs.test.js` is meaningful.
5. **Run `pnpm test`** (unit) and fix any `rpcs.test.js` failures.
6. **Run `pnpm lint` and `pnpm build`.**

### Phase 4 — E2E burn-down (1–2 days, depends on module count)

Run the E2E smoke tests in priority order:

1. `profile-functional.spec.ts` (already green; confirm it stays green).
2. `v2-pilot-pages-smoke.spec.ts` (unblocks groups/events/jobs/directory/admin users; needs ~15 RPCs).
3. Module-specific E2E specs: jobs, mentorship, events, admin, directory, messaging, etc.

For each failing spec, identify the missing/incompatible RPC and patch the consolidation or add a targeted migration.

### Phase 5 — Lock the process (1 day)

1. **Update `supabase/migrations/README_ACTIVE_CHAIN.md`**: document the new active chain and that the canonical baseline is now complete.
2. **Update `AGENTS.md`**: remove the warning that "a fresh `supabase db reset` still will not reproduce it automatically."
3. **Archive obsolete files**: move the old `20260728000000_canonical_public_baseline_pre.sql` / `post.sql` to `migrations_legacy_archived/` if they are replaced.
4. **Add a CI gate** that regenerates `contract-index.json` from the DB or runs `rpcs.test.js` against `pg_proc`.
5. **Commit the new baseline + consolidation migration** and produce a final handoff packet.

## Immediate Next Steps (what I can do now)

1. Build the extraction script and generate `20260729000000_module_rpcs_consolidation.sql`.
2. Run `supabase db reset` and fix the first batch of function-creation errors.
3. Update `rpcs.test.js` to verify against the live DB.

## Risks

- **Function/table mismatch.** Some legacy functions reference columns that changed in the V2 active baseline. Reset will throw `column does not exist` errors; these must be reconciled one by one.
- **Unsafe search_path.** Legacy functions may not set `search_path`. We need to add safe search paths to pass `db_health_check`.
- **Duplicate/conflicting overloads.** Functions like `get_my_posted_jobs` have multiple overloads in legacy files. We must pick the overload the frontend expects.
- **Stale contract test.** `rpcs.test.js` / `contract-index.json` must be fixed first or they will mislead during the burn-down.
- **Docker daemon flakiness.** The local stack stopped during idle time. We need it stable for repeated `db reset` cycles.

## Artifacts

- `apps/reports/2026-07-29_rpc_ssot_coverage.md` — coverage report and missing list.
- `apps/reports/2026-07-29_missing_rpc_source_map.csv` — mapping of each missing RPC to its source file.
- `scripts/map_missing_rpcs.py` — generator for the source map.
- `scripts/compute_rpc_coverage.js` — live DB coverage measurement.
