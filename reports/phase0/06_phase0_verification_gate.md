# Phase 0 — 4-Step Verification / Reverse-Engineering Gate

## Run date

2026-07-26

## Step 1 — Artifact completeness

| Required Phase 0 artifact | File | Exists | Notes |
|---|---|---|---|
| SSOT decision record | `reports/phase0/01_ssot_decision_record.md` | yes | Signed schema contract, invariants, cutover checklist |
| DB object disposition inventory | `reports/phase0/02a_db_overview.md` | yes | High-level schema metrics |
|  | `reports/phase0/02b_tables_public.md`, `02b_tables_forge.md` | yes | Per-schema table/view summaries |
|  | `reports/phase0/02c_columns_public.md`, `02c_columns_forge.md` | yes | Per-schema column catalogs |
|  | `reports/phase0/02d_types_and_enums.md` – `02k_publications.md` | yes | Types, functions, RLS, indexes, constraints, grants, triggers, publications |
| Legacy authorization manifest — frontend | `reports/phase0/03a_legacy_auth_frontend_manifest.md` | yes | 50+ references classified P0–P2 |
| Legacy authorization manifest — backend | `reports/phase0/03b_legacy_auth_backend_manifest.md` | yes | 50+ SQL/Edge Function references classified P0–P2 |
| Canonical role mapping matrix | `reports/phase0/04_role_mapping_matrix_and_v2_gap_analysis.md` | yes | Legacy → canonical role mapping + V2/forge gap analysis |
| Data reconciliation specification | `reports/phase0/05_data_reconciliation_specification.md` | yes | Table/column transformations, exception handling, count queries |

**Step 1 result: PASS.** All Phase 0 deliverables are present and cover the SSOT evidence surface.

## Step 2 — Cross-reference consistency (reverse engineering)

### 2a DB inventory vs live database

| Check | Live DB | Inventory | Match |
|---|---|---|---|
| `public` tables+views | 282 | 282 | yes |
| `forge` tables+views | 94 | 94 | yes |
| `public` functions/procedures | 979 | 979 | yes |
| `forge` functions/procedures | 29 | 29 | yes |
| `public` RLS policies | 658 | 658 | yes |
| `forge` RLS policies | 284 | 284 | yes |

### 2b Canonical role enums vs role mapping matrix

Live `forge` enums (verified by direct `pg_type`/`pg_enum` query):

- `forge.platform_role_enum`: `{platform_owner, platform_admin, implementation_officer}`
- `forge.tenant_role_enum`: `{institute_owner, tenant_admin, admin, moderator, staff, placement_officer, faculty, student, alumni, employer, recruiter, mentor, viewer}`

The role mapping matrix in `04_role_mapping_matrix_and_v2_gap_analysis.md` enumerates the same canonical values and flags the V2 naming differences (`tenant_owner` vs `institute_owner`, `member` vs `viewer`, etc.). **Match: yes, with documented exceptions.**

### 2c Manifest vs code — spot checks

| Reference | Manifest claim | Verification | Result |
|---|---|---|---|
| `AuthContext.js` `profile.role` fallback | P0 auth in `03a` line 1012 | Grep confirms `if (profile?.role && isRole(profile.role)) return profile.role;` | confirmed |
| `utils/authUtils.js` `BASE_PERMISSIONS` | P0 auth in `03a` lines 75-174 | File contains hardcoded role→permission map | confirmed |
| `main_schema.sql` `is_admin_like` | 29 usages, P0 | `grep -c is_admin_like main_schema.sql` returned 29 | confirmed |
| `profiles.role` / `profile.role` in JS/TS | 5 files in `03a`/`03b` | `grep -R "profiles\.role\|profile\.role" apps/web/src supabase/functions` returned exactly the 5 listed files | confirmed |
| `get_app_context` in `forge` | No `feature_entitlements` or `feature_role_permissions` | Grep in `000_bootstrap_core.sql` returned 0 matches | confirmed |
| Edge Functions auth | 16 already migrated per `03b` | `supabase/functions` contains 28 function dirs; 5 contain `profile.role` strings (mostly comments / safe `set-role` and `admin-invite-user` allowlists) | consistent with manifest |

### 2d `forge` schema absence of legacy authorization columns

Direct `information_schema` query confirms `forge.profiles` has no `role`, `is_admin`, or `persona` columns; `forge.tenant_memberships` uses `tenant_role` and `forge.platform_memberships` uses `platform_role`. **Result: PASS for forge target.**

### Step 2 result: PASS with documented exceptions

The inventory and manifests are internally consistent with the live database and source code. Discrepancies (V2 vs forge naming, missing modules 001–005) are documented.

## Step 3 — Gap and exception consolidation

All known blockers and exceptions are explicitly captured in the Phase 0 artifacts:

| # | Exception / Gap | Owner / Decision Needed | Reference |
|---|---|---|---|
| 1 | `AuthContext.js` still reads `profile.role` and `profile.is_admin` | Frontend refactor owner | `03a` P0 |
| 2 | `utils/authUtils.js` `BASE_PERMISSIONS` and `derivePermissions` hardcode role→permission map | Frontend refactor owner | `03a` P0 |
| 3 | `ProtectedRoute.js` uses `BASE_PERMISSIONS` for preview mode | Frontend refactor owner | `03a` P0 |
| 4 | `main_schema.sql` `is_admin_like()` used in 29 places | Backend/RLS rewrite owner | `03b` P0 |
| 5 | `main_schema.sql` `is_super_admin()`, `is_tenant_admin()`, `app_is_admin_of()`, `fc_is_*()` wrappers | Backend/RLS rewrite owner | `03b` P0 |
| 6 | 15+ RLS policies use hardcoded `profiles.role` arrays | Backend/RLS rewrite owner | `03b` P0 |
| 7 | `public.feature_role_permissions` used by `can_access_feature()` | Backend/RLS rewrite owner | `03b` P0 |
| 8 | `tenant_memberships.role` (generic) still referenced in `applied_migrations_log.sql` and legacy functions | Backend/RLS rewrite owner | `03b` P0 |
| 9 | `supabase/functions/import-processor/validators.ts` lists legacy CSV columns `is_admin`, `role` | Edge Function / import owner | `03b` P1 |
| 10 | `super_admin` dual-hat mapping: `tenant_admin` + `platform_admin` | Ashwin / product | `04` ambiguous |
| 11 | Role enum naming: `institute_owner` vs `tenant_owner`, `viewer` vs `member` | Ashwin / product | `04` ambiguous |
| 12 | Missing tenant roles: `placement_admin`, `alumni_admin`, `content_moderator` | Ashwin / product | `04` ambiguous |
| 13 | Missing platform roles: `support_admin`, `billing_admin`, `auditor` | Ashwin / product | `04` ambiguous |
| 14 | Extra forge tenant roles (`staff`, `faculty`, `recruiter`) not in V2 | Ashwin / product | `04` canonical-extra |
| 15 | Modules 001–005 (`forge` base tables for groups/events/jobs) incomplete | Schema owner | `04` gap |
| 16 | 1 `public.profiles` row (`alumni.dual@forgecircle.in`) has no matching `auth.users` row | Data migration owner | `05` exception |
| 17 | 2 `public.notifications` rows skipped because `recipient_id` not in `forge.profiles` | Data migration owner | `05` exception |
| 18 | `db_health_check.sql` reports pre-existing `public` schema failures (`anon_executable_non_sd`, `auth_rls_initplan`) | Legacy baseline owner | `01` known deviation |

**Step 3 result: PASS.** No hidden exceptions; all gaps are enumerated and assigned to a domain owner or product decision.

## Step 4 — Gate verdict

| Gate criterion | Verdict |
|---|---|
| Phase 0 evidence package is complete and internally consistent | PASS |
| Live DB and code match the disposition inventory and manifests | PASS |
| All known legacy authorization references are catalogued with severity and replacement path | PASS |
| All ambiguous product/security decisions are flagged for explicit approval | PASS — flagged for Ashwin |
| No undocumented P0 auth-bearing path remains in the target `forge` schema | PASS |

### Overall Phase 0 verdict: **CONDITIONALLY COMPLETE**

Phase 0 evidence is assembled and verified. The project may proceed to **Phase 1 — Complete the forge Target Schema Contract** under the following constraints:

1. **No production cutover may occur** until Ashwin resolves the role enum and `super_admin` dual-hat decisions in `04_role_mapping_matrix_and_v2_gap_analysis.md`.
2. **Phase 1 must include** completing modules 001–005 (`forge` base tables) and retiring the legacy public-schema authorization helpers identified in `03b`.
3. **Phase 2 must include** the P0 frontend rewrites in `AuthContext.js`, `utils/authUtils.js`, and `ProtectedRoute.js` from `03a`.
4. The data reconciliation scripts (`supabase/scripts/rehearsal_public_to_forge_core.sql` and `rehearsal_public_to_forge_modules_006_012.sql`) are provisional and must be regenerated from the final role mapping and schema before production use.

### Required decisions before Phase 5 (cutover)

- [ ] `super_admin` → `tenant_admin` + `platform_admin` dual-hat, split, or retire?
- [ ] Canonical tenant owner role: `institute_owner` or `tenant_owner`?
- [ ] Canonical read-only tenant member: `viewer` or `member`?
- [ ] Add `placement_admin`, `alumni_admin`, `content_moderator` tenant roles?
- [ ] Add `support_admin`, `billing_admin`, `auditor` platform roles?
- [ ] Keep or retire `staff`, `faculty`, `recruiter` tenant roles?

---

### Verification evidence commands (for audit)

```bash
# Live table counts
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres \
  -c "SELECT 'public' as schema, count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type IN ('BASE TABLE','VIEW') UNION ALL SELECT 'forge', count(*) FROM information_schema.tables WHERE table_schema='forge' AND table_type IN ('BASE TABLE','VIEW');"

# Forge enums
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres \
  -c "SELECT t.typname, array_agg(e.enumlabel ORDER BY e.enumsortorder) FROM pg_type t JOIN pg_namespace n ON n.oid=t.typnamespace LEFT JOIN pg_enum e ON e.enumtypid=t.oid WHERE n.nspname='forge' AND t.typtype='e' GROUP BY t.typname ORDER BY t.typname;"

# Legacy auth references in JS/TS
find apps/web/src supabase/functions -type f \( -name '*.js' -o -name '*.jsx' -o -name '*.ts' -o -name '*.tsx' \) -print0 | xargs -0 grep -l "profile\.role\|profiles\.role"

# is_admin_like usage count
grep -c "is_admin_like" supabase/main_schema.sql
```
