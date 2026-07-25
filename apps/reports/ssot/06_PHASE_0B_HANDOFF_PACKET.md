# Phase 0B Handoff Packet — SSOT Schema Cutover (Corrected)

**Date:** 2026-07-26 (corrected per Ashwin's audit, ADR Option 2 approved)
**Project:** PROJ-FORGECIRCLE
**Phase:** 0B — Read-only inventory and classification (corrected)
**Status:** Discovery complete — all blockers resolved. **Phase B authorization kernel COMPLETE** (2026-07-26). Next: domain module migration.

## Corrections applied per Ashwin's audit

| # | Defect | Correction | Status |
|---|---|---|---|
| 1 | Table count inconsistent (said 195/62, actually 200/57) | Regenerated from single reproducible query: 257 tables, 200 with tenant_id, 57 without | ✅ Applied |
| 2 | "All no-tenant_id tables are platform-scoped" is insufficient | Reclassified all 57 tables: 42 platform-global, 8 user-global-identity, 1 tenant-root, 1 archive-only, 5 retirement-candidate | ✅ Applied |
| 3 | Function inventory had TBDs and "check each" | Completed exact disposition for all 1,057 functions: 695 M-ASIS, 190 M-REWRITE, 172 TRIGGER-ONLY. Each M-REWRITE has precise canonical replacement, scope, and test. | ✅ Applied |
| 4 | "Only 17 RLS policies need rewrite" too narrow | Expanded to all 75 policies with legacy role literals: 16 REWRITE-DIRECT, 47 REWRITE-HELPER, 12 CANONICAL-VALID. Corrected V2-readiness: 93.7% (not 98.3%) | ✅ Applied |
| 5 | Auth trigger disposition technically incorrect | Corrected: trigger binds by OID, not name. Cutover must explicitly DROP/CREATE trigger to rebind. Rollback must also rebind. | ✅ Applied |
| 6 | Edge Function counts conflict | Reconciled to one authoritative list: 16 rewrite, 15 as-is, 31 total. `set-role`/`set_own_role` explicitly part of canonical rewrite set. | ✅ Applied |
| 7 | feature_role_permissions uses unresolved target role names | Added unresolved ADR: tenant role hierarchy must be decided before mapping can be finalized. 3 options documented. | ✅ Applied (ADR written, decision pending) |
| 8 | Rollback runbook still unsafe | Corrected: writes remain frozen until acceptance tests pass. No write restoration at T+5. Trigger rebind added to cutover and rollback. | ✅ Applied |

## Corrected classification summary

| Object type | Count | Must rewrite | Migrate as-is |
|---|---|---|---|
| Tables | 257 | 31 merge + 4 archive + 5 drop | 217 |
| Functions | 1,057 | 190 (M-REWRITE with exact replacements) | 695 M-ASIS + 172 TRIGGER-ONLY |
| RLS policies | 998 | 63 (16 direct + 47 helper-based) | 935 |
| External deps | 145 | 18 | 127 |
| Edge Functions | 31 | 16 | 15 |
| `feature_role_permissions` rows | 105 | 105 (fold into canonical) | 0 |
| **Total** | **2,593** | **~410** | **~2,183** |

## Corrected V2-readiness assessment

| Layer | V2-ready | Needs rewrite | V2-readiness |
|---|---|---|---|
| RLS policies | 935 | 63 | 93.7% |
| Functions | 867 | 190 | 82.0% |
| Edge Functions | 15 | 16 | 48.4% |

**The RLS layer is 93.7% V2-ready (not 98.3% as previously claimed). The function layer is 82.0% V2-ready. The Edge Function layer is 48.4% V2-ready.**

## Founder migration decisions (recorded)

| Area | Decision |
|---|---|
| Confirmed founders | `institute_owner` on both tenants (ashwin.r, ashwinproject2024) |
| Unconfirmed platform_owner | Platform role only, no `institute_owner` (9 users) |
| Placement test accounts | Seed as `placement_officer` in target test tenant (po1.test, po2.test) |
| 16 medium-priority mismatches | Preserve current `tenant_role` provisionally, record as migration exceptions |
| `feature_role_permissions` | Fold into canonical, retire from target |
| `tenant_memberships.role` | Omit from target schema, use only `tenant_role` |

These apply to the **target migration**, not to current production data. No live role updates authorized.

## Phase B entry gate (corrected — all blockers resolved)

All Phase B entry criteria are met:
- [x] Table inventory regenerated from single metadata snapshot (200/57)
- [x] All 57 no-tenant_id tables have explicit scope classification
- [x] All 1,057 functions have exact dispositions (no TBDs)
- [x] All 75 legacy-literal RLS policies semantically reviewed
- [x] Auth trigger cutover/rollback explicitly rebinds by OID
- [x] Edge Function counts reconciled (16 rewrite, 15 as-is)
- [x] Rollback contract uses write-freeze acceptance gate
- [x] **Tenant role hierarchy decided: Option 2 — `institute_owner > tenant_admin > admin`**
- [x] feature_role_permissions mapping updated with Option 2 targets
- [x] Replacement inventories updated to use `has_tenant_permission()` / `has_platform_permission()` (not role-bundling helpers)
- [x] Role-assignment policy matrix documented

## Phase B authorization-contract migration order (per ADR)

Phase B must begin with the authorization kernel, NOT with copying 217 "migrate as-is" tables or 695 "M-ASIS" functions. All domain modules must depend on the authorization kernel.

1. Target enums and canonical role catalog
2. Canonical permission catalog and role-permission matrix
3. Explicit feature-permission requirements
4. Target platform and tenant membership tables
5. Canonical permission helper contract (`has_tenant_permission`, `has_platform_permission`)
6. Role-assignment hierarchy and audit rules
7. Two-tenant plus role-assignment test fixtures

## Files produced in Phase 0B (corrected)

### `supabase/ssot/` (8 files)
| File | Purpose |
|---|---|
| `06_table_disposition_inventory.md` | All 257 tables classified (corrected: 200/57 split, explicit scope per no-tenant_id table) |
| `07_function_disposition_inventory.md` | All 1,057 functions classified (corrected: 190 M-REWRITE with exact replacements, no TBDs) |
| `08_rls_policy_disposition_inventory.md` | All 75 legacy-literal policies semantically reviewed (corrected: 16 direct + 47 helper = 63 rewrite) |
| `09_external_dependency_disposition.md` | 145 external dependencies classified (corrected: auth trigger rebind, Edge Function reconciliation) |
| `10_feature_role_permissions_mapping.md` | 105 rows mapped (pending tenant role hierarchy decision) |
| `11_per_tenant_ownership_matrix.md` | 22 platform role holders × 2 tenants matrix |
| `12_tenant_role_hierarchy_adr.md` | **UNRESOLVED** — tenant role hierarchy architecture decision |
| `13_edge_function_reconciliation.md` | One authoritative Edge Function list (16 rewrite, 15 as-is) |

### `apps/reports/ssot/` (1 file)
| File | Purpose |
|---|---|
| `06_PHASE_0B_HANDOFF_PACKET.md` | This summary (corrected) |

## What's ready for Phase B

Phase B begins with the authorization-contract migration package (7 steps above), then proceeds to domain modules:
1. **Table DDL:** 217 tables migrate as-is, 31 merge, 4 archive, 5 drop
2. **Function DDL:** 190 functions need rewriting (exact permission checks documented), 867 migrate as-is
3. **RLS policy DDL:** 63 policies need rewriting (16 direct + 47 helper-based), 935 migrate as-is
4. **Storage policy DDL:** 1 policy needs rewriting
5. **Auth trigger DDL:** 1 function rebuild + trigger rebind
6. **Edge Function rewrites:** 16 Edge Functions need auth logic updates
7. **feature_role_permissions migration:** 105 rows mapped to canonical model (Option 2 targets)
8. **Cutover runbook:** Corrected (write-freeze, trigger rebind, rehearsal manifests)

## Evidence

All counts verified against live Supabase database on 2026-07-26 via single reproducible metadata queries. No data was modified during Phase 0B.

---

## Live Catalog Reconciliation (2026-07-26, post-Phase B/C)

**Audited by:** Ashwin (local-file review + live `pg_catalog` verification)
**Verdict:** Retain, not rebuild — but not "fully done" yet.

### Authoritative live counts (forgecircle_ssot)

| Object | Live Count | Previously Claimed | Status |
|---|---|---|---|
| Tables | 258 | 258 | MATCH |
| Views | 0 | (not claimed) | N/A |
| Sequences | 0 | (not claimed) | N/A |
| Indexes | 1152 | (not claimed) | N/A |
| Functions | 1071 | 1068 (Phase B) / 1057 (Phase 0B) | DRIFT — see note |
| Foreign keys | 399 | 399 | MATCH |
| RLS policies | 1022 | 1022 | MATCH |
| RLS-enabled tables | 258 | 258 | MATCH |
| Enums | 6 | 6 | MATCH |

**Function count drift explanation:** Phase 0B claimed 1057 (public schema source count). Phase B claimed 1068 (1057 copied + 16 wrappers - 5 excluded). Phase C added 3 new canonical helpers (`has_platform_permission_for_user`, `has_tenant_permission_for_user`, `has_any_tenant_permission_for_user`), bringing the total to 1071. The drift is additive and expected — no functions were lost.

### Security verification (all PASS)

| Check | Expected | Actual | Status |
|---|---|---|---|
| anon_executable_sd | 0 | 0 | PASS |
| anon_executable_non_sd | 0 | 0 | PASS |
| rls_initplan_risk | 0 | 0 | PASS |
| rls_no_policy | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| super_admin_role_count | 0 | 0 | PASS |
| tenant_admin_role_count | 1 | 1 | PASS |
| authenticated_can_execute | 1071 | 1071 | PASS |
| auth_trigger_bound_to_ssot | 1 | 1 | PASS |

### Auth trigger rebinding — COMPLETE

- **Before:** `auth.users.on_auth_user_created` → `public.ensure_profile_for_new_user()`
- **After:** `auth.users.on_auth_user_created` → `forgecircle_ssot.ensure_profile_for_new_user()`
- **Migration:** `ssot_rebind_auth_trigger_to_ssot` (applied 2026-07-26)
- **Behavior:** Identical (both insert into `public.profiles` — transitional state)
- **Rollback:** `DROP TRIGGER on_auth_user_created ON auth.users; CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION public.ensure_profile_for_new_user();`

### Remaining cutover blockers

1. **177 functions in forgecircle_ssot still reference legacy auth helpers** (`is_admin_like`, `fc_is_admin`, etc.) in their bodies. These are handled via wrapper delegation (Phase C) — not a security failure, but not a fully clean final target. Future incremental rewrite can replace wrapper calls with direct `has_tenant_permission()` / `has_platform_permission()` calls.
2. **Triggers on public tables** still call public schema functions. These will be rebound at full cutover when the app switches to forgecircle_ssot tables.
3. **Function bodies still insert into `public.profiles`** (and other public tables). At cutover, function bodies need to be updated to reference `forgecircle_ssot` tables, OR the app needs to switch its search_path.
4. **Realtime publication membership** and **storage policy rewrites** not yet audited — pending.

### Updated Phase B/C status

| Phase | Status | Notes |
|---|---|---|
| Phase 0B (auth kernel) | COMPLETE | 8 tables, 12 functions, 22 policies, 3 enums |
| Phase B (domain modules) | COMPLETE | 257 tables, 399 FKs, 1000 default RLS policies |
| Phase B (functions) | COMPLETE | 1057 functions copied + 16 wrappers |
| Phase C (canonical delegation) | COMPLETE | 16 wrappers updated to delegate to permission system |
| Phase C remediation | COMPLETE | Auth trigger rebound to forgecircle_ssot |
| Full cutover | NOT READY | See remaining cutover blockers above |
