# DB Change Approval Gate

**Status:** canonical draft  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `ee3fbd79eeba77cf0ae3c19bda128c03e7e6b2b4`  
**Date:** 2026-06-27  

## 1. DB change lifecycle

Every database change must pass through the following stages. Skipping a stage is forbidden unless the stage is explicitly marked as not applicable for a local-only development change.

| Stage | Name | Owner | Definition | Exit criteria |
| ----- | ---- | ----- | ---------- | ------------- |
| 1 | SOURCE_COMMITTED | Developer | Migration SQL is committed to `supabase/migrations/` with a timestamp prefix and clear name. | File exists in repo, passes `shasum -a 256`, and is reviewed. |
| 2 | MIGRATION_PACKAGE_CREATED | Developer | Apply package contains: migration SQL, verify SQL, rollback SQL, and apply runbook. | `discovery/*_APPLY_PACKAGE.md`, `*_VERIFY.sql`, `*_ROLLBACK.sql` exist and are reviewed. |
| 3 | TARGET_CONFIRMED | Ashwin / DRI | Target environment is confirmed against `docs/governance/DB_TARGET_REGISTRY.md`. | Target is classified as `LOCAL_DEV_DB`, `STAGING_DB`, or `PRODUCTION_DB` (not UNKNOWN). |
| 4 | APPLY_APPROVED | Ashwin | Ashwin explicitly approves applying this exact migration to the confirmed target in this run. | Written approval in chat or commit/PR note. |
| 5 | APPLIED_TO_TEST | Executor | Migration is applied to a non-production target (local dev or confirmed staging). | Apply command succeeds; verify SQL runs. |
| 6 | RUNTIME_VERIFIED | QA / Executor | E2E or SQL verification proves the migration behaves as expected. | All relevant E2E tests pass or verify SQL returns expected results. |
| 7 | PRODUCTION_APPROVED | Ashwin | Ashwin explicitly approves applying to production. | Written production approval. |
| 8 | APPLIED_TO_PRODUCTION | Executor | Migration is applied to the confirmed production target using the single-migration method. | Apply command succeeds; verify SQL runs. |
| 9 | PRODUCTION_VERIFIED | QA / Executor | Production runtime is verified (smoke tests, monitors, verify SQL). | No regressions detected. |

## 2. Forbidden shortcuts

The following actions are **never allowed** without an explicit written exception from Ashwin:

1. **No broad `supabase db push`**. `db push` applies all pending local migrations. It may only be used after a documented drift check and Ashwin approval.
2. **No applying old migrations**. Only the migration currently in the approved apply package may be applied.
3. **No applying untracked migrations**. Any SQL not committed to the repo and hashed is forbidden.
4. **No relying on old reports alone**. `discovery/` reports are historical context, not approval. The target registry and this gate are the only authorities.
5. **No MCP mutation without approval**. Supabase MCP may only be used for mutation if Ashwin explicitly says "MCP mutation allowed" and the target is confirmed.
6. **No direct SQL on unknown or production targets**. Direct SQL is only allowed on confirmed local dev or confirmed staging after approval.
7. **No applying to a target based only on CLI link state**. CLI link state changes. The target registry is the source of truth.
8. **No skipping verify/rollback**. Every apply must have a verify SQL and a rollback plan.

## 3. Approval gate checklist

Before any apply, the executor must confirm:

- [ ] Migration file is committed and hash matches the expected value in the apply package.
- [ ] Verify SQL exists and is reviewed.
- [ ] Rollback SQL exists and is reviewed.
- [ ] Target environment is confirmed in `DB_TARGET_REGISTRY.md` (not UNKNOWN).
- [ ] Ashwin has explicitly approved applying this exact migration to this exact target in this run.
- [ ] No secrets will be printed in command output or logs.
- [ ] Apply method is single-migration (not `supabase db push`) unless drift check and approval exist.
- [ ] E2E or SQL verification will be run immediately after apply.

## 4. Emergency rollback policy

If an applied migration causes a regression:

1. Stop further applies immediately.
2. Run the rollback SQL for that migration on the affected target.
3. Notify Ashwin and document the incident in `discovery/` with a rollback report.
4. Update `DB_TARGET_REGISTRY.md` if the target classification needs to change.
5. Do not re-apply until the root cause is fixed and a new approval gate is completed.

## 5. Local development exception

For `LOCAL_DEV_DB` (`forgecircle` local stack):

- `supabase db reset` is allowed for local development because it resets the local database only.
- Applying a single migration to local dev still requires the migration package and verification, but does not require a separate Ashwin approval unless the migration is not yet in the canonical migration chain.
- Local credentials must never be committed.

## 6. Current applied validation migrations

### 6.1 Placement ↔ Job Portal boundary migration

| Stage | Status |
| ----- | ------ |
| 1 — SOURCE_COMMITTED | ✅ Complete |
| 2 — MIGRATION_PACKAGE_CREATED | ✅ Complete |
| 3 — TARGET_CONFIRMED | ✅ Complete — `Alumni-Standalone` confirmed as `PRIMARY_VALIDATION_DB` |
| 4 — APPLY_APPROVED | ✅ Complete — Ashwin approved apply to `PRIMARY_VALIDATION_DB` |
| 5 — APPLIED_TO_TEST / validation DB | ✅ Complete — applied via `supabase db query --linked --file` |
| 6 — RUNTIME_VERIFIED | ✅ Complete — boundary E2E `placement-job-portal-boundary.spec.ts` passed 2/2; jobs regression passed 16, skipped 30 |
| 7 — PRODUCTION_APPROVED | ⛔ Not applicable — `PRODUCTION_DB` is `NOT_CONFIGURED` |
| 8 — APPLIED_TO_PRODUCTION | ⛔ Not applicable — `PRODUCTION_DB` is `NOT_CONFIGURED` |
| 9 — PRODUCTION_VERIFIED | ⛔ Not applicable — `PRODUCTION_DB` is `NOT_CONFIGURED` |

- **Source:** `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql`
- **Hash:** `9e7ea69cdb40cf2d44716e5739f3e5df04e92ec9a036a60248c0df6e059e7f07`
- **Target:** `PRIMARY_VALIDATION_DB` (`Alumni-Standalone`, ref `sjksibkuxvduuuvakwqx`)
- **Apply method:** `supabase db query --linked --file <migration>` (no `supabase db push`)
- **Status:** `BOUNDARY_RUNTIME_PROVEN_ON_PRIMARY_VALIDATION_DB`

### 6.2 Legacy `search_jobs_with_education` overload cleanup

| Stage | Status |
| ----- | ------ |
| 1 — SOURCE_COMMITTED | ✅ Complete |
| 2 — MIGRATION_PACKAGE_CREATED | ✅ Complete |
| 3 — TARGET_CONFIRMED | ✅ Complete — `Alumni-Standalone` confirmed as `PRIMARY_VALIDATION_DB` |
| 4 — APPLY_APPROVED | ✅ Complete — Ashwin approved apply to `PRIMARY_VALIDATION_DB` |
| 5 — APPLIED_TO_TEST / validation DB | ✅ Complete — applied via `supabase db query --linked --file` |
| 6 — RUNTIME_VERIFIED | ✅ Complete — verify SQL confirmed 1 overload, 1 boundary-aware, 0 legacy; boundary E2E passed 2/2; jobs regression passed 16, skipped 30 |
| 7 — PRODUCTION_APPROVED | ⛔ Not applicable — `PRODUCTION_DB` is `NOT_CONFIGURED` |
| 8 — APPLIED_TO_PRODUCTION | ⛔ Not applicable — `PRODUCTION_DB` is `NOT_CONFIGURED` |
| 9 — PRODUCTION_VERIFIED | ⛔ Not applicable — `PRODUCTION_DB` is `NOT_CONFIGURED` |

- **Source:** `supabase/migrations/20260627_020000_cleanup_search_jobs_with_education_overloads.sql`
- **Hash:** `ce70129a790a296e9e5c4b1bfb10089e6453c96ff3682f133d141ef94ae23af6`
- **Target:** `PRIMARY_VALIDATION_DB` (`Alumni-Standalone`, ref `sjksibkuxvduuuvakwqx`)
- **Apply method:** `supabase db query --linked --file <migration>` (no `supabase db push`)
- **Status:** `ALL_SEARCH_JOB_OVERLOADS_BOUNDARY_SAFE_ON_PRIMARY_VALIDATION_DB`

### 6.3 Migration ledger caveat

The cleanup migration file (`20260627_020000_cleanup_search_jobs_with_education_overloads.sql`) maps to the same Supabase migration-ledger version `20260627` as the boundary migration. The boundary migration already occupied that ledger slot, so the cleanup SQL was applied directly via `supabase db query`. The cleanup is **not separately visible** as a distinct `supabase migration list` entry. Local governance docs and this gate are the authoritative evidence of the direct single-SQL apply. Do not misclaim separate ledger tracking.
