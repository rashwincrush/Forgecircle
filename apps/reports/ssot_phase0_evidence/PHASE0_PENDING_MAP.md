# SSOT Phase 0 — Evidence Summary and Pending-Phase Map

**Status:** Phase 0 evidence gathering complete. Phase 0 verification complete (see PHASE0_VERIFICATION.md).
**Generated:** 2026-07-27
**Build schema:** `forge`
**Target promotion path:** `public` -> `public_legacy`, `forge` -> `public` (atomic rename at cutover)

## 1. Scope freeze (approved)

- In scope: read/inspect local DB, codebase, blueprints; create evidence artifacts in `apps/reports/ssot_phase0_evidence/`.
- Out of scope: production DDL/DML, secrets, cross-project work, applying migrations to production.
- Allowed: local psql, file edits to plans/reports, code fixes in local workspace.
- Forbidden: destructive public schema changes without explicit Ashwin approval.

## 2. Live DB inventory (verified)

| Object | `public` | `forge` | Notes |
|---|---|---|---|
| Tables | 221 | 182 | 59 public tables not in `forge` (mostly legacy audit/admin/log/disposition tables) |
| Views | 60 | 3 | |
| Functions/routines | 979 | 134 | 887 public routines not in `forge` |
| RLS policies | 656 | 486 | |
| Triggers | 344 | 45 | |
| Enums | 39 | - | shared per DB |
| Sequences | 6 | - | shared per DB |

Evidence files:
- `tables_inventory.csv`
- `routines_inventory.csv`
- `rls_policies_inventory.csv`
- `triggers_inventory.csv`
- `public_not_forge_tables.csv`
- `forge_not_public_tables.csv`
- `public_not_forge_routines.csv`
- `forge_not_public_routines.csv`
- `functions_legacy_role_refs.csv`
- `policies_legacy_role_refs.csv`

## 3. Legacy authorization surface

### Public schema (current active app schema)
- 183 functions with legacy auth references (`supabase/ssot/04_object_inventory_summary.md`).
- 75 RLS policies contain legacy role literals (`supabase/ssot/08_rls_policy_disposition_inventory.md`).
  - 16 REWRITE-DIRECT (`profiles.role`, `profiles.is_admin`, `tenant_memberships.role`)
  - 47 REWRITE-HELPER (`is_super_admin`, `is_admin_or_super_admin_or_service`, etc.)
  - 12 CANONICAL-VALID or other
- 17 policies with direct legacy role checks.
- 1 storage policy (`buckets_admin_write`) uses `profiles.role`.
- `profiles.role` / `profiles.is_admin` still exist and are actively checked.
- `tenant_memberships` has dual columns (`role` text + `tenant_role` enum) with 25 mismatched rows.

### `forge` schema (target build schema)
- 26 functions contain legacy role strings; many are compatibility wrappers.
- `forge.is_admin_like`, `forge.is_super_admin`, `forge.is_tenant_admin`, `forge.app_role_of` are transitional helpers that still reference role literals.
- 462 `forge` policies matched broad role-string search, but most are false positives from permission keys containing `admin`; semantic review still needed.
- `forge.profiles` has **no** `role`, `is_admin`, or `persona` columns — contract is structurally enforced.
- `forge.platform_memberships.platform_role` and `forge.tenant_memberships.tenant_role` are explicit and separate.

## 4. Target schema contract (`forge`) vs live `forge`

- `supabase/schema_blueprints/forge/` contains 155 `forge.` table definitions and 133 `forge.` function definitions.
- Live `forge` schema contains **all** 155 blueprint tables and **all** 133 blueprint functions.
- Live `forge` also contains 30 extra tables not in the current blueprint.
- File: `blueprint_vs_live_forge_gaps.csv`

This means the target DDL is largely built; the contract needs to be reconciled with the extra live tables and the transitional compatibility wrappers.

## 5. Application / Edge Function / script surface

- 47 frontend files contain legacy role references.
- 8 high-risk direct `profile.role` / `profile.is_admin` checks in components/pages.
- `apps/web/src/utils/roles.js`, `apps/web/src/utils/authUtils.js`, and `apps/web/src/components/Auth/ProtectedRoute.js` still use `BASE_PERMISSIONS` and role-string checks.
- 16 Edge Functions require rewrite to use canonical `is_platform_admin` / `has_tenant_permission` RPCs (`supabase/ssot/09_external_dependency_disposition.md`).
- Canonical seed scripts (`seed-local-canonical-accounts.js`, `seed-mentorship-e2e.js`) already create `forge` platform/tenant memberships and map legacy roles to canonical tenant roles.

## 6. External dependencies

- 1 auth trigger (`on_auth_user_created`) must be rebuilt and explicitly rebound at cutover.
- 1 storage policy (`buckets_admin_write`) must be rewritten.
- 14 Realtime publication members must be recreated after promotion.
- 26 cron jobs reference `public.*` functions; they will resolve correctly after schema rename if functions are rebuilt in `forge` first.

## 7. Pending phase map

| Phase | Objective | Estimate of remaining work | Exit gate |
|---|---|---|---|
| **0** | Evidence + contract | ~95% complete; verification + report in progress | Council-verified evidence packet |
| **1** | Complete `forge` target schema contract | Low DDL remaining; reconcile 30 extra tables and 26 transitional functions/wrappers | `forge` compiles; all `forge` objects free of `profiles.role` references; contract matches live |
| **2** | Application refactor | Frontend: 47 files; Edge Functions: 16 rewrites; scripts: clean legacy seeds | 0 frontend/Edge Function auth decisions read `profile.role` / `is_admin`; all use `forge` RPCs |
| **3** | Isolated proof | Build isolated env, load seed, run two-tenant RLS tests, `db_health_check.sql` adapted for `forge` | No cross-tenant leaks; all health checks pass |
| **4** | Data migration rehearsal | Reconcile 25 mismatched rows; migrate 200+ tenant-scoped tables; merge audit logs into `audit_events` | Rehearsal passes with zero cross-tenant leaks |
| **5** | Production cutover | Atomic schema rename; rebind auth trigger; rewrite storage policy; recreate Realtime publication; re-grant privileges | App in maintenance; 7 zero-count gates pass; Ashwin sign-off |
| **6** | Burn-in + drop `public_legacy` | Monitor rollback window; drop legacy schema after burn-in | No rollback needed for defined period |

## 8. Immediate next actions recommended

1. **Finalize Phase 0 verification** (this step): run the 4-step verification, produce council verdict, update this report.
2. **Phase 1A — reconcile `forge` contract**: decide disposition of 30 extra `forge` tables and 26 legacy functions; update `supabase/schema_blueprints/forge/` to match.
3. **Phase 2A — high-risk frontend cleanup**: rewrite 8 direct `profile.role` / `profile.is_admin` checks.
4. **Phase 2B — Edge Function cleanup**: rewrite 16 Edge Functions per `supabase/ssot/09_external_dependency_disposition.md`.

## 9. Zero-count gates before promotion

- 0 active `public` objects contain `profiles.role`
- 0 active `public` objects contain `tenant_memberships.role` (legacy `role` column)
- 0 RLS policies contain a direct legacy role check
- 0 active protected functions contain a direct legacy role check
- 0 Edge Functions authorize through `profile.role` or `is_admin`
- 0 frontend access decisions read `profile.role`
- 0 client route grants can bypass backend/RLS permission enforcement

