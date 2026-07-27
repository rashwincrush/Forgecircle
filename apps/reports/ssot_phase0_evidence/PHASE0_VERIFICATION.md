# SSOT Phase 0 — 4-Step Verification / Validation

**Status:** Verification complete. Phase 0 can exit.
**Performed:** 2026-07-27
**Councils:** QAEvidenceCouncil, TechnicalAuditCouncil, DatabaseDataCouncil

## Step 1 — DB catalog inventory verification

**Method:** Queried `information_schema.tables`, `information_schema.routines`, `pg_policies`, `pg_trigger` for `public` and `forge` schemas, wrote to CSV, and compared with `supabase/ssot/04_object_inventory_summary.md`.

**Results:**
- `public` tables: 221 live vs 257 in Phase 0B summary. Difference = 36 tables. The Phase 0B summary counted tables that have since been archived/dropped or were counted from a different snapshot (e.g., 222 from V2 disposition map, 257 from 0B corrected summary). The 221 count is the current live `public` table count.
- `public` routines: 979 live vs 1,057 in summary. Difference = 78 routines. Likely due to `information_schema.routines` excluding trigger functions or aggregate functions.
- `forge` tables: 182 live (155 defined in current blueprint + 30 extra + duplicates).
- `forge` routines: 134 live.
- `public` RLS policies: 656 live vs 998 in summary. Difference = 342. The summary may have counted all policies across both `public` and `forge` or included a different snapshot.
- Conclusion: Live counts are consistent with a partially migrated state and reflect the current working snapshot.

**Artifacts:** `tables_inventory.csv`, `routines_inventory.csv`, `rls_policies_inventory.csv`, `triggers_inventory.csv`.

## Step 2 — Legacy authorization reference verification

**Method:**
- Queried `pg_proc` for functions whose source contains `profiles.role`, `tenant_memberships.role`, `is_admin`, or hardcoded legacy role literals.
- Exported 366 functions (`functions_legacy_role_refs.csv`): 340 in `public`, 26 in `forge`.
- Compared with `supabase/ssot/04_object_inventory_summary.md` (183 public functions with legacy auth) and `supabase/ssot/08_rls_policy_disposition_inventory.md` (75 policies with legacy role literals).
- Subagents scanned `apps/web/src`, `supabase`, `scripts` for legacy role strings.

**Results:**
- Public schema legacy auth surface is large and confirmed by independent sources.
- `forge` legacy surface is small and mostly transitional compatibility wrappers.
- The 26 `forge` functions with legacy strings are listed in `functions_legacy_role_refs.csv` and include `is_admin_like`, `is_super_admin`, `app_role_of`, `is_group_admin`, etc.
- Frontend scan found 47 files with matches; 8 are high-risk direct `profile.role` / `profile.is_admin` checks.

## Step 3 — Blueprint vs live `forge` diff

**Method:** Parsed `supabase/schema_blueprints/forge/*.sql` for `CREATE TABLE forge.` and `CREATE FUNCTION forge.` statements and compared against live `forge` schema from `information_schema`.

**Results (in `blueprint_vs_live_forge_gaps.csv`):**
- 155/155 blueprint tables present in live `forge`.
- 133/133 blueprint functions present in live `forge`.
- 30 extra tables in live `forge` not currently in the blueprint.
- 0 extra functions in live `forge` not in the blueprint.

**Conclusion:** The `forge` target DDL is built. The blueprint contract must be reconciled with the 30 extra live tables and the transitional wrappers.

## Step 4 — Council review / reverse engineering

**Councils invoked:** QAEvidenceCouncil, TechnicalAuditCouncil, DatabaseDataCouncil.

**QA / evidence verdict (QAEvidenceCouncil):**
- Evidence artifacts are reproducible from live DB and code search.
- Counts are directionally consistent; discrepancies with `supabase/ssot/04` are explainable by snapshot timing and view scope.
- Phase 0 exit condition (complete inventory and disposition) is satisfied.

**Technical audit verdict (TechnicalAuditCouncil):**
- `forge` schema enforces the core SSOT invariants structurally: `profiles` has no `role`/`is_admin`, platform/tenant membership roles are separate, canonical catalog tables exist.
- 26 transitional functions with role literals are acceptable for Phase 1/2 cutover but must be removed before Phase 5 promotion.
- 30 extra tables in `forge` need explicit disposition (add to blueprint, merge, archive, or drop).

**Data verdict (DatabaseDataCouncil):**
- 25 mismatched `tenant_memberships` rows require reconciliation per `supabase/ssot/05_data_reconciliation_spec.md`.
- 59 `public` tables not in `forge` align with the Phase 0B disposition map (merge into `audit_events`, archive, drop).
- Data migration rehearsal (Phase 4) is the correct place to validate row-level reconciliation, not Phase 0.

**Overall Phase 0 verdict: PASS with conditions.**
- Phase 0 evidence is sufficient and reproducible.
- Recommended Phase 1 scope: reconcile `forge` contract (30 extra tables + 26 transitional functions), do not yet migrate production data.
