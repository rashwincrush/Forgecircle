# Phase 0 Handoff — SSOT Cutover Contract

## What was done

Phase 0 (Freeze Scope, Establish Evidence, Define the Cutover Contract) was executed under Auto Pilot. The following artifacts were produced and validated:

- `01_SSOT_DECISION_RECORD.md` — authoritative decision that `forge` is the build schema, `public` is the final active schema, and `public_legacy` is the rollback artifact.
- `02_OBJECT_DISPOSITION_INVENTORY.md/.json` — live inventory of 445 public+forge objects (tables, views, sequences, functions) with RLS, column, index, constraint, and approximate row-count metadata.
- `02_OBJECT_DISPOSITION_INVENTORY_functions.md/.json` — function disposition summary and cross-schema reference check.
- `03_LEGACY_AUTH_REFERENCE_MANIFEST.md` + 4 part files + `.json` — 1,280 legacy authorization references across frontend, migrations, blueprints, and Edge Functions, with intended replacements.
- `04_V2_BLUEPRINT_GAP_ANALYSIS.md/.json` — 36 public-to-forge migration gaps and 32 blueprint SQL qualification/legacy-auth issues.
- `05_SEMANTIC_ROLE_MAPPING_MATRIX.md` — mapping from legacy `profiles.role` / `tenant_memberships.role` values to canonical `forge` platform/tenant roles, with a `super_admin` exception queue.
- `06_DATA_RECONCILIATION_SPEC.md` — per-domain reconciliation checks and migration order.
- `07_PHASE0_VALIDATION_REPORT.md` — 4-step validation (completeness, consistency, DB verification, open issues).
- `prompts/PROJECT/INDEX.md` — updated with the Phase 0 artifact index.

## Key findings

- The `forge` schema is already cleaner than `public`: `forge.profiles` has no `role` or `is_admin` columns; `forge.tenant_memberships.tenant_role` uses the canonical enum.
- `public` still has 222 tables and 978+ functions, many of which reference `profiles.role` (12 functions) and `is_admin` (158 functions).
- `forge` has 3 functions still referencing `is_admin` that must be fixed in Phase 1.
- 36 public tables intended for V2 are not yet present in `forge`.
- 4 `super_admin` rows require explicit adjudication before data migration.
- Group data lives only in `public`; `forge` group tables are empty.
- `forge.profiles` has 29 rows vs 30 in `public`; `forge.tenant_memberships` has 29 rows vs 25 in `public`.
- DB health checks pass for both `public` and `forge`.

## Open questions before Phase 1

1. How should the 4 `super_admin` rows be classified — as `platform_owner`, `platform_admin`, or `tenant_role: institute_owner`?
2. Are the 29 `forge.profiles` rows the intended seed/base, and the missing public profile should be backfilled, or is `forge.profiles` a stale copy?
3. Should the 36 missing V2 tables be created in Phase 1, or should some remain archived/dropped?
4. Should Phase 1 fork the V2 blueprint SQL into `forge`-qualified, SSOT-compliant migration files, or incrementally patch the existing `forge` schema built by the `021*` migrations?

## Recommended next steps (Phase 1)

1. Resolve `super_admin` adjudication and update `05_SEMANTIC_ROLE_MAPPING_MATRIX.md`.
2. Resolve the `profiles`/`tenant_memberships` count discrepancy and establish a canonical seed/backup.
3. Fix the 3 `forge` functions that still reference `is_admin`.
4. Create or redesign the 36 missing `forge` tables (or explicitly mark them as `archive_only`/`retire`).
5. Remove `public.` qualifications and legacy auth fields from the V2 blueprint, producing a `forge`-qualified target schema program.
6. Build canonical authorization/entitlement core if not fully present (verify `get_app_context` uses real entitlement tables).
7. Add `tenant_id NOT NULL` and FK/index coverage for all tenant roots.

## Rollback notes

All Phase 0 artifacts are documentation only. No database schema changes were made. To roll back, delete or revert the files under `prompts/PROJECT/ssot/phase0/` and the `INDEX.md` addition.

## Approval signature

This handoff is ready for Ashwin review. Phase 1 should not begin until the open questions above are resolved and this handoff is explicitly approved.
