# Phase 0A Handoff Packet — SSOT Schema Cutover

**Date:** 2026-07-26 (corrected per Ashwin's audit)
**Project:** PROJ-FORGECIRCLE
**Phase:** 0A — Discovery and evidence gathering
**Status:** Complete with corrections — awaiting Ashwin's review of remaining items

## What was done

### 1. Guardrail migration applied (live DB)

The empty mixed-case schema `"Forgecircle_SSOT"` was:
- Renamed to lowercase `forgecircle_ssot`
- Locked down: revoked `anon`, `authenticated`, `PUBLIC` access
- Hardened: default privileges revoked for all future objects
- Granted `USAGE` only to `service_role` (migration tooling) and `postgres` (DDL owner)
- Commented with build-only status and promotion path

**Verified live (by Ashwin's audit):**
- Schema: `forgecircle_ssot` (lowercase, unquoted)
- Owner: `postgres`
- ACL: `postgres=UC/postgres, service_role=U/postgres`
- Objects: 0 (empty — build-only)
- `authenticated`: no USAGE
- `anon`: no USAGE

### 2. Complete object inventory (Track 2)

**6,380 objects** in `public` schema inventoried:

| Object type | Count |
|---|---|
| Tables | 257 |
| Views | 63 |
| Functions | 1,057 (886 SECURITY DEFINER, 895 with `search_path = public, pg_temp`) |
| Enums | 39 (4 role-related) |
| Sequences | 6 |
| Indexes | 1,150 |
| Constraints | 2,463 |
| RLS policies | 998 |
| Triggers | 347 |

### 3. Legacy authorization manifest (Track 1)

**Authorization surface mapped:**
- 183 functions with legacy auth references (178 reference `super_admin`, 31 reference `placement_officer`, 8 read `profiles.role` directly)
- 17 RLS policies with direct legacy role checks (must be rewritten)
- 1 storage policy with `profiles.role` reference
- 1 auth trigger (`on_auth_user_created → ensure_profile_for_new_user()`) — **corrected: this is a real dependency, not "0 references"**
- 90 frontend files with 395 `super_admin` references
- 31 Edge Functions (audit pending)
- 26 cron jobs (20 reference `public.*` functions)
- 14 realtime publication members

### 4. Role mapping matrix

Every legacy role label mapped to its canonical target (see `02_role_mapping_matrix.md`).

### 5. Split-brain reconciliation (corrected)

**25 active mismatched membership rows across 25 unique users in 1 tenant.** No user has more than one mismatched row.

| `profiles.role` | `tenant_role` | Rows | Users |
|---|---|---|---|
| alumni | viewer | 7 | 7 |
| student | viewer | 7 | 7 |
| alumni | employer | 4 | 4 |
| student | employer | 2 | 2 |
| employer | viewer | 2 | 2 |
| placement_officer | viewer | 2 | 2 |
| alumni | placement_officer | 1 | 1 |
| **Total** | | **25** | **25** |

**Per Ashwin's Decision 3:** Resolve ambiguous **tenant memberships**, not the legacy `profiles.role` column. Do not use `profiles.role` as a reconciliation target.

### 6. Cutover/rollback runbook (corrected)

Complete runbook written with:
- 10-step cutover sequence (atomic transaction with rehearsal-generated search_path manifests, realtime recreation, storage policy updates)
- **Corrected:** Writes remain frozen until ALL acceptance tests pass. No write restoration at T+5.
- Rollback is only safe while writes are frozen. A later rollback after writes resume needs a separate, rehearsed reverse-delta recovery process.
- 7 zero-count verification gates
- Rehearsal-generated object manifests (not generic dynamic SQL)

### 7. Data reconciliation specification

Pre-migration, post-migration, and cutover-day checks defined (see `05_data_reconciliation_spec.md`).

## Founder decisions (recorded 2026-07-26)

| Decision | Approved direction |
|---|---|
| **1. Platform ownership** | Review per tenant; assign `institute_owner` only where the person actually owns that tenant. Do not auto-assign to all `platform_owner` users. |
| **2. Placement → viewer mismatch** | Manual owner review. No automatic privilege restoration or downgrade. Add to migration exception register. |
| **3. Non-placement viewer mismatches** | Review memberships only. Do not mutate `profiles.role`. It is a legacy field that will not exist in the SSOT target. |
| **4. `feature_role_permissions`** | Fold into canonical `role_permissions` + `feature_permission_requirements`. Retire the table. No second authoritative source. |
| **5. `tenant_memberships.role` (text)** | Drop from SSOT target. Rewrite its one dependent policy against `tenant_role` before promotion. No synchronized compatibility column. |

## Phase 0A evidence corrections (applied per Ashwin's audit)

| Blocker | Correction | Status |
|---|---|---|
| 1. Mismatch count inconsistent (said 24, actually 25) | Changed to "25 active mismatched membership rows across 25 unique users in 1 tenant" | ✅ Applied |
| 2. "Do not mass-update `profiles.role`" contradicted SSOT design | Removed all `profiles.role` reconciliation options. Reconciliation target is `tenant_memberships.tenant_role` only. | ✅ Applied |
| 3. Auth trigger not in manifest | Added `on_auth_user_created → ensure_profile_for_new_user()` to external dependency manifest. Corrected "0 references" to "1 unqualified call to public.* function". | ✅ Applied |
| 4. Rollback runbook unsafe after T+5 | Rewrote runbook: writes remain frozen until acceptance gates complete. Rollback only safe while writes frozen. Rehearsal-generated manifests replace dynamic SQL. | ✅ Applied |

## Manifest files produced

### `supabase/ssot/` (SQL-facing)
| File | Purpose |
|---|---|
| `00_DECISION_RECORD.md` | The signed migration contract — 7 invariants, 5 founder decisions, 4 evidence corrections, Phase 0B entry criteria |
| `02_role_mapping_matrix.md` | Legacy-to-canonical role mapping, enum inventory, `super_admin` repositioning |
| `04_object_inventory_summary.md` | Complete object counts, authorization surface, external dependencies (corrected auth trigger count) |
| `05_data_reconciliation_spec.md` | Pre/post migration checks, two-tenant isolation test, exception register format |

### `apps/reports/ssot/` (Report-facing)
| File | Purpose |
|---|---|
| `00_PHASE_0A_HANDOFF_PACKET.md` | This summary (corrected) |
| `01_legacy_authorization_manifest.md` | Every object reading legacy role fields, with auth trigger section (corrected) |
| `02_legacy_auth_functions_full_list.md` | All 183 functions with legacy auth references (full table) |
| `03_split_brain_reconciliation.md` | 25 mismatched rows, 25 unique users, case-by-case adjudication (corrected) |
| `04_frontend_legacy_auth_manifest.md` | All 90 frontend files with `super_admin` references |
| `05_cutover_rollback_runbook.md` | Cutover + rollback procedures (corrected: no writes until gates pass, rehearsal manifests) |

## Phase 0B entry criteria (per Ashwin's directive)

Phase 0B may proceed now as **read-only inventory and classification work only**. No target DDL creation.

Before Phase B starts, require:

- [x] The report distinguishes 25 mismatched membership rows from unique affected users (25 rows, 25 users, 1 tenant)
- [ ] All 25 rows have a disposition: confirmed tenant role, confirmed legitimate multi-role identity, migration exception awaiting owner approval, or inactive/retired relationship
- [ ] The two placement cases have explicit owner decisions
- [ ] A per-tenant institutional ownership matrix exists for every planned `institute_owner` assignment
- [ ] `feature_role_permissions` mapping is documented: source feature/action, source role, canonical permission, `feature_permission_requirements` row, migration outcome
- [ ] The auth trigger, storage policies, realtime membership, cron jobs, and all Edge Functions have per-object dispositions
- [ ] The rollback runbook is revised so no production writes can be silently lost
- [ ] The per-object disposition inventory is complete for all active application objects — not merely counts

## What's NOT approved yet

- **Phase B DDL construction** — not approved until all Phase 0B entry criteria are met
- **Live reconciliation updates** — not approved until evidence corrections are complete and Ashwin adjudicates the 2 HIGH-PRIORITY placement cases

## Next steps (recommended order)

1. **Phase 0B read-only discovery** (approved): per-object disposition classification for all 6,380 objects
2. **Build per-tenant institutional ownership matrix** for `institute_owner` assignment
3. **Adjudicate the 2 HIGH-PRIORITY placement cases** (Ashwin's manual review)
4. **Document `feature_role_permissions` → canonical mapping**
5. **Per-object dispositions for auth trigger, storage policies, realtime, cron, Edge Functions**
6. **Phase B DDL construction** (after all entry criteria met and Ashwin approval)

## Evidence

All counts in this packet were verified against the live Supabase database on 2026-07-26 using direct SQL queries via the ForgeCircle MCP `execute_sql` tool. The mismatch count was re-verified during Ashwin's audit and confirmed as 25 rows / 25 unique users / 1 tenant. No counts are estimated or assumed.
