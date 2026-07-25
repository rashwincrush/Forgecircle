# SSOT Decision Record — ForgeCircle Schema Cutover

**Status:** Approved by Ashwin on 2026-07-26
**Project:** PROJ-FORGECIRCLE
**Mode:** Phase 0A — Discovery and evidence gathering. No target schema objects created yet.

## 1. The decision

ForgeCircle will adopt a **clean-schema → validated cutover → public-schema promotion** strategy.

A single application-owned schema (`forgecircle_ssot`) will be built to contain the complete ForgeCircle domain model — the only authoritative identity, membership, permission, entitlement, RLS, RPC, and audit logic. After staged data migration and full proof in an isolated environment, `forgecircle_ssot` will be promoted to `public` through an atomic schema rename. The old active schema becomes `public_legacy`, is read-only and inaccessible to application roles, and is dropped only after a defined burn-in period.

## 2. Schema roles (final)

| Schema | Role | Lifetime |
|---|---|---|
| `forgecircle_ssot` | Build schema — target application model | Temporary; renamed to `public` at cutover |
| `public` | Active application SSOT after promotion | Permanent |
| `public_legacy` | Old `public`, rollback-only, no app access | Temporary; dropped after burn-in |
| `auth`, `storage`, `realtime`, `cron`, `vault`, `extensions`, `net`, `graphql`, `graphql_public`, `supabase_functions`, `supabase_migrations`, `pgbouncer` | Supabase-managed infrastructure — **excluded from the move** | Permanent (Supabase-managed) |
| `archive`, `backup_exports` | Existing ForgeCircle-owned archive/backup schemas | Reviewed separately; not part of the active SSOT |

## 3. Current state of `forgecircle_ssot` (verified live 2026-07-26)

- Renamed from mixed-case `"Forgecircle_SSOT"` to lowercase `forgecircle_ssot`
- Owner: `postgres`
- ACL: `postgres=UC/postgres, service_role=U/postgres` (no `anon`, no `authenticated`, no `PUBLIC`)
- Default privileges: all revoked from `anon`/`authenticated`/`PUBLIC` for tables, functions, sequences
- Objects: 0 tables, 0 views, 0 functions, 0 sequences (empty — build-only)
- Comment records build-only status and promotion path

## 4. Non-negotiable SSOT invariants (the contract)

1. **Identity is distinct from authorization.** `profiles` stores identity, lifecycle, profile details, and default tenant preference. It must NOT contain an authorization-bearing global role. No `profiles.role`, no `profiles.is_admin` used for authorization, no `profiles.persona` used for authorization. `persona` may remain only as a non-security UX/profile classification.

2. **Platform and tenant authority are separate.** `platform_memberships` (user_id, platform_role, is_active, granted/revoked audit) and `tenant_memberships` (user_id, tenant_id, tenant_role, is_active, is_default, granted/revoked audit). No generic duplicate role column in either membership table.

3. **One canonical permission model.** `role_catalog`, `permission_catalog`, `role_permissions`, `feature_catalog`, `feature_permission_requirements`, `tenant_entitlements`, `package_features`. Function chain: current actor + active tenant → active platform/tenant memberships → canonical role catalog → canonical permission grants → tenant entitlement and feature requirement → allow/deny. `feature_role_permissions` must either be transformed into the canonical model or explicitly retained as a derived, non-authoritative projection.

4. **Every tenant-owned root has `tenant_id NOT NULL`.** All tenant-scoped domain roots must have an explicit, indexed FK to `tenants`. Child entities may derive tenant scope through a verified parent relationship only where direct `tenant_id` would be redundant. Each exception must be recorded in the disposition map and tested in the RLS suite.

5. **Only canonical authorization helpers decide access.** Protected RPCs, RLS policies, Edge Functions, and server-side admin paths must use: `get_app_context()`, `has_platform_permission(permission_key)`, `has_tenant_permission(tenant_id, permission_key)`, `can_access_feature(tenant_id, feature_key, action)`, `can_assign_tenant_role(tenant_id, target_role)`, `can_manage_platform_role(target_role)`. They must NOT directly evaluate `profiles.role`, `profiles.is_admin`, `tenant_memberships.role`, or hardcoded role arrays.

6. **Every authorization-relevant action is auditable.** Role grants, revocations, tenant selection changes, support access, entitlement changes, permission catalog changes, and privileged admin actions must create canonical immutable audit records.

7. **Legacy access is technically impossible after promotion.** The SSOT milestone is reached only when ALL of these are zero:
   - 0 active `public` objects contain `profiles.role`
   - 0 active `public` objects contain `tenant_memberships.role`
   - 0 RLS policies contain a direct legacy role check
   - 0 active protected functions contain a direct legacy role check
   - 0 Edge Functions authorize through `profile.role` or `is_admin`
   - 0 frontend access decisions read `profile.role`
   - 0 client route grants can bypass backend/RLS permission enforcement

## 5. Cutover transaction requirements

The atomic cutover transaction must include:
1. `ALTER SCHEMA public RENAME TO public_legacy;`
2. `ALTER SCHEMA forgecircle_ssot RENAME TO public;`
3. **Audited function `search_path` update** for every active target `SECURITY DEFINER` function: `forgecircle_ssot, pg_temp` → `public, pg_temp`. Do NOT remove hardened search paths. The safe final state is explicit: `SET search_path = public, pg_temp`.
4. Recreate Supabase Realtime publication membership for the promoted tables.
5. Update storage policies that reference `public.*` or `profiles.role`.
6. Update cron job commands that reference `public.*` functions.
7. Re-grant `USAGE` + table/function/sequence privileges to `authenticated`, `anon`, `service_role` on the promoted `public` schema.
8. Application must be in maintenance mode during the transaction.

## 6. Phase structure

| Phase | Objective | Exit gate |
|---|---|---|
| **0A** | Authorization-bearing + external-dependency inventory; legacy auth manifest; role mapping; reconciliation spec | All authorization-bearing objects classified; split-brain users reconciled |
| **0B** | Complete object disposition inventory (all 6,381 objects) | Every object classified: migrate/merge/archive/drop/compatibility-view/managed-externally |
| **B** | Build `forgecircle_ssot` target schema (DDL) | Schema compiles; RLS helpers work; two-tenant isolation tests pass |
| **C** | Data migration rehearsal (anonymized data) | Rehearsal passes with zero cross-tenant leaks |
| **D** | Production cutover (atomic rename) | All 7 zero-count gates pass; Ashwin sign-off |
| **E** | Burn-in + `public_legacy` drop | No rollback needed for defined burn-in period |

## 7. Manifest storage

All planning manifests live in the repository, NOT in `forgecircle_ssot`:
- `supabase/ssot/` — SQL-facing manifests (object inventory, disposition map, role mapping)
- `apps/reports/ssot/` — Report-facing manifests (legacy auth manifest, reconciliation, runbooks, evidence)

The `forgecircle_ssot` schema is reserved for the target application model only. No planning manifests, design notes, or temporary execution tracking tables belong there.

## 8. Forbidden shortcuts

- Do not copy all existing RLS policies into the target unchanged.
- Do not keep global `admin` / `super_admin` as tenant authority (they become tenant roles under `institute_owner`).
- Do not use permissive tenant-scope policies as the only tenant boundary.
- Do not trust denormalized `tenant_id` on child tables without parent consistency checks.
- Do not enable `multi_tenant_enabled` until Gate 2 passes.
- Do not default unknown roles to a privileged role. Unknown values must land in a migration exception queue and fail the release gate until resolved.
- Do not blindly sync `profiles.role` from membership data. Resolve each ambiguous case according to the approved canonical role mapping.

## 9. Founder decisions (recorded 2026-07-26)

Ashwin reviewed the Phase 0A handoff packet and issued the following binding decisions. These supersede any recommendations in the Phase 0A evidence files.

### Decision 1 — Platform ownership assignment

Do **not** automatically assign `institute_owner` to all `platform_owner` users. Build a **per-tenant ownership assignment review**. A `platform_owner` receives `institute_owner` only where they are the confirmed institutional owner of that specific tenant.

### Decision 2 — Placement officer → viewer mismatch cases

The two `placement_officer → viewer` records require **manual owner review**. Do not restore privileges and do not confirm downgrades automatically. Add both to the migration exception register with:
- required approver
- evidence source
- final `tenant_role` decision

### Decision 3 — Non-placement viewer mismatch cases

Review the `tenant_memberships.tenant_role` decision per record. Do **not** update `profiles.role` to match `tenant_role` and do **not** use `profiles.role` as a reconciliation target. `profiles.role` is a legacy field that will not exist in the SSOT target. Resolve ambiguous **tenant memberships**, not the legacy global role column.

### Decision 4 — `feature_role_permissions` table

Fold its valid rules into canonical `role_permissions` plus `feature_permission_requirements`. Do **not** preserve it as a second authoritative table. If a transition view is temporarily necessary, it must be read-only and generated solely from canonical tables.

### Decision 5 — `tenant_memberships.role` (text column)

The text `role` column is **absent from the SSOT target**. Rewrite its one dependent policy (`tenant_seat_pools_admin_update`) against `tenant_role` before promotion. No synchronized compatibility column in the target schema.

## 10. Phase 0A evidence corrections (required before Phase B)

Ashwin's audit of Phase 0A found four blockers that must be corrected in the evidence files:

1. **Mismatch count:** Change from "24 users" to the verified precise result: **25 active mismatched membership rows across 25 unique users in 1 tenant**. No user has more than one mismatched row.

2. **Auth trigger dependency:** `auth.users.on_auth_user_created → ensure_profile_for_new_user()` exists live. The function is SECURITY DEFINER with `search_path = public, pg_temp` and inserts into `public.profiles`. This is a real external dependency that must be in the manifest and rebuilt in the target schema. A zero count of text-qualified `public.*` references does not remove this dependency.

3. **Rollback runbook safety:** Do not restore writes at T+5 while claiming a simple schema-swap rollback remains safe for 30 minutes. Keep maintenance/read-only mode until acceptance gates complete. Either accept the promoted schema and restore writes, or roll back before writes resume. A later rollback after writes resume needs a separate, rehearsed reverse-delta recovery process — not only schema renames.

4. **Rehearsal-generated manifests:** Replace generic dynamic function `search_path` and realtime-publication SQL with a rehearsal-generated object manifest using schema-qualified function identities and an exact publication-membership diff.

## 11. Phase 0B entry criteria

Phase 0B may proceed as **read-only inventory and classification work only**. It must not start target DDL creation.

Before Phase B starts, require:

- [x] The report distinguishes 25 mismatched membership rows from unique affected users (done: 25 rows, 25 users, 1 tenant)
- [x] All 25 rows have a disposition: confirmed tenant role, confirmed legitimate multi-role identity, migration exception awaiting owner approval, or inactive/retired relationship
- [x] The two placement cases have explicit owner decisions (see Section 13 below)
- [x] A per-tenant institutional ownership matrix exists for every planned `institute_owner` assignment (see Section 13 below)
- [x] `feature_role_permissions` mapping is documented: source feature/action, source role, canonical permission, `feature_permission_requirements` row, migration outcome
- [x] The auth trigger, storage policies, realtime membership, cron jobs, and all Edge Functions have per-object dispositions
- [x] The rollback runbook is revised so no production writes can be silently lost
- [x] The per-object disposition inventory is complete for all active application objects — not merely counts

## 13. Founder migration decisions (recorded 2026-07-26, Phase 0B audit)

Ashwin issued the following binding migration decisions. These apply to the **target migration**, not to current production data. No live role updates are authorized by these decisions.

| Area | Decision |
|---|---|
| Confirmed founder accounts | Assign **`institute_owner` on both tenants**, including creating the missing Tenant B memberships in the target schema. |
| Unconfirmed `platform_owner` users | Preserve their **platform role**, but assign **no `institute_owner`** unless explicitly approved later. |
| Two placement test accounts | Seed as **`placement_officer`** in the target test tenant. |
| Sixteen medium-priority mismatches | Preserve the current **`tenant_memberships.tenant_role`** provisionally; record each as a migration exception pending review. Do not update `profiles.role`. |
| `feature_role_permissions` | Fold its rules into the canonical permission model and retire it from the target schema. |
| `tenant_memberships.role` | Do not include it in the target schema; use only `tenant_role`. |

**Confirmed founder accounts (receive `institute_owner` on both tenants):**
- `ashwin.r@forgecircle.edu`
- `ashwinproject2024@gmail.com`

**Unconfirmed `platform_owner` users (platform role only, no `institute_owner`):**
- `ashwinproject2024@gmail.com.old` (old email, likely deprecated)
- `krishna.m@forgecircle.edu`
- `narayan.i@forgecircle.edu`
- `shobha.d@forgecircle.edu`
- `uma.k@forgecircle.edu`
- `sa1.test@forgecircle.in` (test account)
- `sa2.test@forgecircle.in` (test account)
- `gate2.superadmin.b@test-tenant-b.local` (test account)
- `test+superadmin@forgecircle.dev` (test account)

**Two placement test accounts (seed as `placement_officer` in target test tenant):**
- `po1.test@forgecircle.in`
- `po2.test@forgecircle.in`

## 14. Tenant role hierarchy — APPROVED (Option 2)

**Decided by:** Ashwin on 2026-07-26
**Decision:** Option 2 — `institute_owner > tenant_admin > admin`

See `12_tenant_role_hierarchy_adr.md` for the full approved ADR.

### Approved role migrations (target-only)
- `tenant_memberships.tenant_role = 'super_admin'` → `tenant_admin`
- `tenant_memberships.tenant_role = 'admin'` → `admin` (preserved, NOT collapsed)
- `institute_owner` → `institute_owner` (unchanged)
- Legacy `profiles.role` is never an authority source
- `role_catalog` tenant `super_admin` → `tenant_admin`
- Legacy feature grants for `super_admin` → `tenant_admin`
- Legacy feature grants for `admin` → `admin`

### Permission-model rules
The target uses explicit permissions, NOT hierarchy comparisons:
```sql
has_tenant_permission(tenant_id, permission_key)
has_platform_permission(permission_key)
```

Role-bundling helpers (`is_admin_like`, `is_super_admin`, `fc_is_*`) are transitional analysis labels only. The target SSOT authorization contract uses explicit permission checks.

### Role-assignment policy matrix
| Assignor | May assign | May NOT assign |
|---|---|---|
| `institute_owner` | `tenant_admin`, `admin`, and lower | — |
| `tenant_admin` | `admin` and approved lower | `institute_owner`, `tenant_admin` |
| `admin` | Only explicitly permitted lower | `institute_owner`, `tenant_admin` |
| No tenant role | — | Any tenant role |
| Platform membership alone | — | Tenant ownership or any tenant role |

### Phase B authorization-contract migration order
Phase B begins with the authorization kernel, NOT with copying 217 "migrate as-is" tables or 695 "M-ASIS" functions:
1. Target enums and canonical role catalog
2. Canonical permission catalog and role-permission matrix
3. Explicit feature-permission requirements
4. Target platform and tenant membership tables
5. Canonical permission helper contract (`has_tenant_permission`, `has_platform_permission`)
6. Role-assignment hierarchy and audit rules
7. Two-tenant plus role-assignment test fixtures

## 12. Approval

**Ashwin (founder):** Approved Phase 0A direction 2026-07-26. Phase 0B read-only discovery approved. Phase B DDL construction and any live reconciliation updates NOT approved until evidence corrections are complete.
