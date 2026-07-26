# Phase 0 Validation Report — SSOT Cutover Contract

## Validation Date

2026-07-27

## Scope

Validate the Phase 0 artifacts for the ForgeCircle clean-schema → validated cutover → public-schema promotion strategy.

## 1. Completeness Check

| Artifact | File | Status |
|----------|------|--------|
| SSOT decision record | `01_SSOT_DECISION_RECORD.md` | present |
| Object disposition inventory (tables/views/seqs) | `02_OBJECT_DISPOSITION_INVENTORY.md` + `.json` | present |
| Function disposition summary | `02_OBJECT_DISPOSITION_INVENTORY_functions.md` + `.json` | present |
| Legacy authorization reference manifest | `03_LEGACY_AUTH_REFERENCE_MANIFEST.md` + parts + `.json` | present |
| V2 blueprint gap analysis | `04_V2_BLUEPRINT_GAP_ANALYSIS.md` + `.json` | present |
| Semantic role mapping matrix | `05_SEMANTIC_ROLE_MAPPING_MATRIX.md` | present |
| Data reconciliation specification | `06_DATA_RECONCILIATION_SPEC.md` | present |
| Project index updated | `prompts/PROJECT/INDEX.md` | updated |

## 2. Consistency Check

| Check | Expected | Actual | Verdict |
|-------|----------|--------|---------|
| V2 README states blueprint is design-only and not directly deployable | stated in README | yes | pass |
| Decision record defines `forge` → `public` → `public_legacy` | yes | yes | pass |
| Decision record excludes Supabase-managed schemas | yes | yes | pass |
| Object disposition categories map to SSOT taxonomy | `migrate_redesigned`, `merge`, `archive_only`, `retire`, `replace_with_canonical_projection`, `create_canonical`, `tbd` | mapped from V2 `migrate`/`merge`/`archive`/`drop`/`compatibility view` | pass (with notes) |
| Role mapping only uses `forge.tenant_role_enum` and `forge.platform_role_enum` values | yes | yes | pass |
| Data reconciliation spec migration order follows dependency order | yes | yes | pass |

## 3. Database Verification / Reverse Engineering

### 3.1 Schema object scale

| Schema | Tables | Functions | RLS-enabled tables |
|--------|--------|-----------|--------------------|
| public | 222 | 978+ | 221 |
| forge | ~135 | 133 | ~124 |

### 3.2 Legacy authorization in live schema

| Check | public | forge | Verdict |
|-------|--------|-------|---------|
| Functions referencing `profiles.role` | 12 | 0 | public must be rebuilt |
| Functions referencing `is_admin` | 158 | 3 | public must be rebuilt; 3 forge functions need fix |
| Functions referencing `tenant_memberships.role` | 0 | 0 | pass |
| `profiles` table has `role` column | yes | no | forge target compliant |
| `profiles` table has `is_admin` column | yes | no | forge target compliant |
| `tenant_memberships` has `tenant_role` enum | n/a | yes, all valid | pass |

### 3.3 Data reconciliation baseline

| Table | public | forge | Discrepancy |
|-------|--------|-------|-------------|
| profiles | 30 | 29 | `acfa594d-bae2-464a-85fc-473d57a262d9` missing in forge |
| tenant_memberships | 25 | 29 | forge has 4 extra rows |
| platform_memberships | N/A | 2 | public has no platform_memberships table |
| tenants | 1 | 2 | public has one default tenant; forge has two |
| groups | 6 | 0 | group data only in public |

### 3.4 DB health check

| Target Schema | Result |
|---------------|--------|
| public | all 10 checks PASS |
| forge | all 10 checks PASS |

## 4. Open Issues / Exception Queue

1. **Role adjudication**: 4 `super_admin` rows (2 in `public.profiles`, 2 in `public.tenant_memberships`) need explicit mapping to `platform_role` or `tenant_role`.
2. **Data drift**: `forge.profiles` is missing one public profile; `forge.tenant_memberships` has 4 extra rows. Root cause to be resolved during Phase 1/2 data migration.
3. **Forge functions still reference `is_admin`**: `forge.list_groups_for_current_user`, `forge.list_groups_for_current_user_paged`, `forge.set_group_admin_only_posts`.
4. **Public functions with legacy role checks**: 12 functions reference `profiles.role`; 158 reference `is_admin`. These cannot survive promotion.
5. **Migration gaps**: 36 public tables intended for `forge` are missing from `forge` (per V2 map and live DB comparison).
6. **Blueprint issues**: 32 occurrences in V2 blueprint SQL files of `public.` qualification or legacy auth fields.
7. **Frontend auth manifest**: 1,280 legacy authorization matches across frontend, migrations, blueprints, and Edge Functions.

## 5. Exit Gate Assessment

Phase 0 produced the required contract, inventory, manifest, mapping, and reconciliation spec. The artifacts are consistent with the live DB and the V2 blueprint. However, Phase 0 itself does not eliminate legacy authority; it documents the scope. The following must be resolved before Phase 1 build begins:

- [ ] Ashwin approval of the SSOT decision record and role mapping matrix (especially `super_admin` adjudication).
- [ ] Resolution of the `forge.profiles` / `forge.tenant_memberships` count discrepancy.
- [ ] Confirmation that the 36 missing `forge` tables will be created in Phase 1 or explicitly excluded.

Until then, Phase 0 is **documented and validated but not closed**.
