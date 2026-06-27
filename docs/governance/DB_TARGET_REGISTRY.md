# DB Target Registry — Local Source of Truth

**Status:** canonical draft  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `c744f2635e43c1f74bd3e279dca6263e0e038617`  
**Date:** 2026-06-27  

## 1. Source-of-truth rule

The **local repository** is the single source of truth for:

- Which databases exist in the Alumni/ForgeCircle universe.
- What each database is allowed to be used for.
- Which migrations may be applied to each database.
- What approval is required before any mutation.

Runtime Supabase projects (cloud or local) are **downstream targets** only. The Supabase CLI link state and old discovery reports are **inspection inputs**, not authoritative classification. They do not override this registry.

MCP/CLI are execution and inspection tools only. They may read, they may not mutate, unless this registry and the approval gate explicitly authorize the mutation.

## 2. Target registry

| Environment | Project name | Project ref | Status | Allowed actions | Requires approval |
| ----------- | ------------ | ----------- | ------ | --------------- | ----------------- |
| LOCAL_DEV_DB | `forgecircle` (local Supabase stack) | local (`127.0.0.1:54322`) | ACTIVE | `supabase start/stop`, `supabase db reset`, `supabase migration up/down` (local only), local E2E seeding, local schema verification | No for local-only reset; yes before applying any migration that is not yet in the canonical migration chain |
| STAGING_DB | `Schoolsphere` | `aifrmxokkgqylwqhnnmx` | UNKNOWN / HISTORICAL | None until Ashwin reclassifies and confirms drift is resolved | **Yes** — explicit target confirmation and drift reconciliation required |
| PRODUCTION_DB | `Alumni-Standalone` | `sjksibkuxvduuuvakwqx` | UNKNOWN / REQUIRES RECLASSIFICATION | Read-only inspection (e.g., `supabase migration list`, `supabase projects list`) **only** | **Yes** — explicit production approval required before any mutation; do not treat as staging without written reclassification |
| UNKNOWN_OR_DISALLOWED | Any project not listed above | any | DISALLOWED | No DB mutation, no `supabase db push`, no direct SQL, no MCP mutation | N/A |

### Why Alumni-Standalone is not automatically classified as production

Older discovery reports (`RC_LOCAL_SUPABASE_VERIFICATION_REPORT_2026_06_24.md`, `DB_TARGET_SAFETY_GATE_*_2026_06_26.md`) label `Alumni-Standalone` as production and `Schoolsphere` as staging. However, Ashwin has instructed that the **local repo/system is the single source of truth**, and old reports must not be treated as current truth. Therefore, `Alumni-Standalone` remains in `UNKNOWN / REQUIRES RECLASSIFICATION` until Ashwin explicitly writes its classification into this registry.

### Why Schoolsphere is not automatically classified as staging

`Schoolsphere` was historically treated as staging, but it is **not currently linked** in the CLI, and no live verification of its current schema or purpose has been recorded in this registry. Until Ashwin confirms it is the active staging target and that migration drift is reconciled, it is `UNKNOWN / HISTORICAL` and may not be mutated.

## 3. Current classification summary

- `LOCAL_DEV_DB` (`forgecircle`): active and safe for local development and local-only E2E.
- `Schoolsphere`: **unknown / historical** — no mutation allowed.
- `Alumni-Standalone`: **unknown / requires reclassification** — read-only inspection only; no mutation allowed without explicit production or staging approval.

## 4. Hard rules

1. **No mutation on UNKNOWN targets.** Any database not explicitly classified in this registry is forbidden from receiving migrations, SQL, or `supabase db push`.
2. **No mutation on PRODUCTION without explicit production approval.** If `Alumni-Standalone` is later classified as production, it requires a separate production approval gate.
3. **No `supabase db push` unless Ashwin approves after a drift check.** Even on a confirmed target, broad `db push` is forbidden unless drift is documented and Ashwin approves the apply.
4. **Single-migration packages only.** Every apply must target exactly one migration file with a known SHA-256 hash, a verify SQL file, and a rollback SQL file.
5. **Every apply requires:**
   - target confirmation from this registry,
   - migration hash verification,
   - rollback note,
   - runtime verification (E2E or SQL verify).
6. **Local credentials are not recorded here.** This registry never stores passwords, API keys, service-role keys, JWTs, or connection strings. They live in local `.env` files and secure secret stores only.

## 5. Current boundary migration status

- **Source committed:** `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql`
- **Apply package valid:** `discovery/20260627_BOUNDARY_SINGLE_MIGRATION_APPLY_PACKAGE.md`
- **Hash verified:** `9e7ea69cdb40cf2d44716e5739f3e5df04e92ec9a036a60248c0df6e059e7f07`
- **Verify SQL:** `discovery/20260627_BOUNDARY_SINGLE_MIGRATION_VERIFY.sql`
- **Rollback SQL:** `discovery/20260627_BOUNDARY_SINGLE_MIGRATION_ROLLBACK.sql`
- **Runtime apply status:** **BLOCKED** until the target registry is approved by Ashwin and the target environment is confirmed.

## 6. How to update this registry

Only Ashwin may update the classification of `STAGING_DB`, `PRODUCTION_DB`, or add new environments. Updates must be committed to the repo with a `docs(governance):` commit and must reference the reason for reclassification (e.g., new project created, old project decommissioned, drift resolved).
