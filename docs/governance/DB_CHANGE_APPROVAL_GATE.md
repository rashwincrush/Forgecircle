# DB Change Approval Gate

**Status:** canonical draft  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `c744f2635e43c1f74bd3e279dca6263e0e038617`  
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

## 6. Current state

As of this commit, the boundary migration `20260627_000000_fix_placement_job_portal_boundary.sql` is at **Stage 2 (MIGRATION_PACKAGE_CREATED)**. It is blocked at **Stage 3 (TARGET_CONFIRMED)** because `Alumni-Standalone` and `Schoolsphere` are not yet classified in the target registry. No apply may proceed until Ashwin updates the registry and explicitly approves the apply.
