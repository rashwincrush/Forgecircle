# DB Target Registry — Local Source of Truth

**Status:** canonical draft  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `286e4d6572f15d3e2256bcdb9c8893abd445245e`  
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

| Environment | Project name | Project ref | Classification | Allowed actions | Approval required |
| ----------- | ------------ | ----------- | -------------- | --------------- | ----------------- |
| LOCAL_DEV_DB | `forgecircle` (local Supabase stack) | local (`127.0.0.1:54322`) | ACTIVE_LOCAL | `supabase start/stop`, `supabase db reset`, `supabase migration up/down` (local only), local E2E seeding, local schema verification | No for local-only reset; **yes** before applying any migration that is not yet in the canonical migration chain |
| PRIMARY_VALIDATION_DB | `Alumni-Standalone` | `sjksibkuxvduuuvakwqx` | ACTIVE_REMOTE_VALIDATION / APPLY_REQUIRES_APPROVAL | Read-only inspection only unless Ashwin explicitly approves a single, hash-verified migration apply. No broad `supabase db push`. No multi-migration apply. | **Yes** for every apply — explicit target + single-migration approval required |
| STAGING_DB | not currently assigned | — | NOT_CONFIGURED | None | N/A until Ashwin assigns an active staging target |
| PRODUCTION_DB | not currently assigned | — | NOT_CONFIGURED | None | N/A until Ashwin explicitly creates/confirms a production target |
| HISTORICAL_OR_DISABLED | `Schoolsphere` | `aifrmxokkgqylwqhnnmx` | HISTORICAL / DO_NOT_USE_FOR_ALUMNI_BOUNDARY_APPLY | None for this Alumni/ForgeCircle apply flow. No migration apply, no SQL, no `supabase db push`, no MCP mutation. | N/A — blocked until Ashwin reactivates and reclassifies it |
| UNKNOWN_OR_DISALLOWED | Any project not listed above | any | DISALLOWED | No DB mutation, no `supabase db push`, no direct SQL, no MCP mutation | N/A |

### Why Alumni-Standalone is classified as validation only, not production

Older discovery reports (`RC_LOCAL_SUPABASE_VERIFICATION_REPORT_2026_06_24.md`, `DB_TARGET_SAFETY_GATE_*_2026_06_26.md`) label `Alumni-Standalone` as production and `Schoolsphere` as staging. However, Ashwin has instructed that the **local repo/system is the single source of truth**, and old reports must not be treated as current truth. `Alumni-Standalone` is now the active remote validation target, but every apply still requires explicit approval. It is **not** production-cleared unless Ashwin explicitly reclassifies it here.

### Why Schoolsphere is classified as historical / do-not-use for this app

`Schoolsphere` was historically treated as staging, but it is **not currently linked** in the CLI for the Alumni/ForgeCircle apply flow, and Ashwin has not confirmed it as an active target. It is therefore `HISTORICAL / DO_NOT_USE_FOR_ALUMNI_BOUNDARY_APPLY` and may not be mutated for this app unless Ashwin reactivates it in this registry.

## 3. Current classification summary

- `LOCAL_DEV_DB` (`forgecircle`): active and safe for local development and local-only E2E.
- `PRIMARY_VALIDATION_DB` (`Alumni-Standalone`): active remote validation target only. Apply is allowed only after explicit Ashwin approval for a single, hash-verified migration.
- `STAGING_DB`: not currently assigned.
- `PRODUCTION_DB`: not currently assigned / not configured.
- `Schoolsphere`: historical / do-not-use for this Alumni/ForgeCircle apply flow. No mutation allowed.

## 4. Current decision

- Ashwin's current source-of-truth decision is recorded in this registry:
  - The local repo/system is the single source of truth.
  - Supabase/MCP/CLI/runtime DBs are downstream targets only.
  - `Alumni-Standalone` is the only remote Supabase project currently allowed as a validation target for this app's migration apply flow, and only if Ashwin approves each individual apply.
  - `Schoolsphere` must not be used for this Alumni/ForgeCircle apply flow unless Ashwin later reactivates it in this registry.
  - No database is called production-ready or production-cleared until Ashwin explicitly creates or confirms a production target in this registry.

## 5. Hard rules

1. **No mutation on UNKNOWN targets.** Any database not explicitly classified in this registry is forbidden from receiving migrations, SQL, or `supabase db push`.
2. **No mutation on PRODUCTION without explicit production target classification.** `PRODUCTION_DB` is `NOT_CONFIGURED`. If it is later configured, it requires a separate production approval gate and explicit classification in this registry.
3. **No `supabase db push` unless Ashwin approves after a drift check.** Even on a confirmed target, broad `db push` is forbidden unless drift is documented and Ashwin approves the apply.
4. **Single-migration packages only.** Every apply must target exactly one migration file with a known SHA-256 hash, a verify SQL file, and a rollback SQL file.
5. **Every apply requires:**
   - target confirmation from this registry,
   - migration hash verification,
   - rollback note,
   - runtime verification (E2E or SQL verify).
6. **Local credentials are not recorded here.** This registry never stores passwords, API keys, service-role keys, JWTs, or connection strings. They live in local `.env` files and secure secret stores only.

## 6. Forbidden actions

The following actions are forbidden unless this registry explicitly authorizes them and Ashwin approves:

- `supabase db push` to any remote project.
- Broad or multi-migration apply on any remote target.
- Any mutation (SQL, migration, MCP, CLI) on an `UNKNOWN` or `DISALLOWED` target.
- Any production apply without a confirmed `PRODUCTION_DB` classification in this registry.
- Any MCP mutation without explicit Ashwin approval for the specific target and migration.
- Using `Schoolsphere` for the Alumni/ForgeCircle boundary migration or any apply flow while it remains `HISTORICAL / DO_NOT_USE_FOR_ALUMNI_BOUNDARY_APPLY`.

## 7. Current boundary migration status

- **Source migration:** `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql`
- **Stage 2 (registry + source-of-truth):** complete with this registry update.
- **Stage 3 (target classification):** `PRIMARY_VALIDATION_DB` can now be set to `Alumni-Standalone` as a result of this registry update. The target is classified, but no apply has occurred yet.
- **Stage 4 (runtime apply):** still **BLOCKED** until Ashwin explicitly approves the single-migration apply to `Alumni-Standalone`.

## 8. How to update this registry

Only Ashwin may update the classification of `STAGING_DB`, `PRODUCTION_DB`, `PRIMARY_VALIDATION_DB`, `HISTORICAL_OR_DISABLED`, or add new environments. Updates must be committed to the repo with a `docs(governance):` commit and must reference the reason for reclassification (e.g., new project created, old project decommissioned, drift resolved, explicit production target confirmed).
