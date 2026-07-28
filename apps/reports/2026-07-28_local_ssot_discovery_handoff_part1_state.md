# ForgeCircle SSOT Deep Discovery — Local Environment State

**Date:** 2026-07-28  
**Project:** PROJ-FORGECIRCLE / ForgeCircle  
**Mode:** Discovery (read-only — no edits made)  
**Auditor:** Devin, routed via `forge-router` (V1-native) + `GapHunter`, `DatabaseRLS`, `BackendEngineer`, `AuditOrchestrator`, `ModuleWalkerOS`  
**Scope:** Local Supabase Postgres (`postgresql://postgres:postgres@127.0.0.1:54322/postgres`), repo `supabase/`, `apps/web/`, and existing SSOT reports.

---

## 1. Scope Freeze Block

| Field | Value |
|---|---|
| User request | "So, how is the condition of the new schema, the new database which is SSOT, is there any other migrations left, can you do a deep audit and discovery on that? Use all required personas, check the legacy database and also the new one, and give me all the gaps. Use gap hunter and all backend-related, database-related things, and how it supports B2F to see if all the backend gates and everything that is in the new schema is mapped to the front-end." |
| Interpreted task | Independent deep discovery of the ForgeCircle SSOT schema state, migration completeness, legacy-vs-new gaps, and backend-to-frontend (B2F) mapping. |
| Approved objective | Produce an evidence-based gap register and handoff packet for the SSOT cutover without editing files. |
| In-scope files/folders | `supabase/` (migrations, scripts, schema_blueprints, ssot), `apps/web/src/` (api, hooks, contexts, utils, components), `apps/reports/` (existing SSOT reports), local Supabase DB at `127.0.0.1:54322`. |
| Out-of-scope | Production Supabase remote (no credentials in session), other projects, Penpot template modification, secrets exposure. |
| Allowed actions | Read, grep, exec (psql, build/lint commands), report writing. |
| Forbidden actions | DB writes/migrations, deployments, secret access, cross-project queries. |
| Task classification | app_type: web_saas; lifecycle_phase: qa; decision_category: audit; risk_level: 3; lens: database/backend; touches_production: false; touches_secrets: false; requested_action: inspect. |

---

## 2. Methodology

1. **Repo archaeology:** Read `AGENTS.md`, `.forge/project.yaml`, `supabase/migrations/README_ACTIVE_CHAIN.md`, `supabase/ssot/*`, `supabase/schema_blueprints/forge/*`, and existing `apps/reports/2026-07-28*` SSOT artifacts.  
2. **Live DB inspection:** psql queries against `127.0.0.1:54322/postgres`.  
3. **Health check execution:** Ran `supabase/scripts/db_health_check.sql` against local `public` schema with `db_health.target_schema = 'public'`.  
4. **Function/policy source inspection:** `pg_get_functiondef`, `pg_policies`, `information_schema.columns`.  
5. **Frontend surface sampling:** `apps/web/src/hooks/useFeatureAccess.js`, `usePermissions.js`, `useFeatureFlag.js`, `AuthContext.js`, `acl.ts`, `capabilityAdapter.js`, `apiHelpers.js`, and feature manifests.  
6. **Cross-reference:** Compared local DB findings against the SSOT target blueprint (`supabase/schema_blueprints/forge/`) and the `applied_migrations_log.sql` audit trail.

---

## 3. Executive Summary

**The local Supabase database is NOT in the SSOT cutover state.**

- Only one application schema exists: `public`.
- There is no `forgecircle_ssot`, `forge`, or `public_legacy` schema.
- `public` still contains the legacy authorization surface:
  - `profiles.is_admin` (legacy authz column)
  - `profiles.role` (legacy `app_role_enum` authz column)
  - `tenant_memberships.role` (generic role column — the SSOT expects `tenant_role`)
  - `roles`, `permissions`, `user_roles` legacy tables still exist
  - `feature_role_permissions` still exists; canonical `feature_permission_requirements` is missing
  - `role_catalog` and `permission_catalog` canonical tables are **missing**
  - `can_access_feature()` still reads `profiles.role`/`tenant_memberships.role` and hardcodes `('admin','super_admin')` strings
  - `is_admin_like()` still does a hardcoded `profiles.role IN (...)` check
- The SSOT canonical helper contract is **not present locally**:
  - `has_tenant_permission`, `has_platform_permission`, `get_app_context`, `can_assign_tenant_role`, `can_manage_platform_role`, `assign_tenant_role`, `transfer_tenant_ownership` all return **0 rows**.
- `db_health_check.sql` (24 checks) returns **13 FAIL / 11 PASS** against local `public`.

**Contradiction with repository reports:** `applied_migrations_log.sql` and several `apps/reports/2026-07-28*` files assert that Phase B (auth kernel build in `forgecircle_ssot`), Phase D (schema rename to `public`/`public_legacy`), and Phase 6 (gap closure, dropping `profiles.role`/`is_admin`) are complete and passing. The **local runtime environment does not reflect this**. This means either (a) the cutover was applied to production but never to the local dev DB, or (b) the local DB was reset/recreated after the cutover work was captured in files.

---

## 4. Local Database Health Check Results

Command:

```bash
psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" <<'EOF'
SET db_health.target_schema = 'public';
\i '/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/scripts/db_health_check.sql'
EOF
```

| # | Check | Expected | Actual | Status |
|---|-------|----------|--------|--------|
| 1 | `anon_executable_non_sd` | 0 | 1 | **FAIL** |
| 2 | `anon_executable_sd` | 0 | 9 | **FAIL** |
| 3 | `auth_rls_initplan` | 0 | 20 | **FAIL** |
| 4 | `can_access_feature_uses_canonical` | 1 | 1 | PASS |
| 5 | `can_assign_tenant_role_exists` | 1 | 0 | **FAIL** |
| 6 | `can_manage_platform_role_exists` | 1 | 0 | **FAIL** |
| 7 | `duplicate_index` | 0 | 3 | **FAIL** |
| 8 | `feature_role_permissions_in_rls` | 0 | 0 | PASS |
| 9 | `for_all_missing_using` | 0 | 0 | PASS |
| 10 | `generic_membership_role_column` | 0 | 1 | **FAIL** |
| 11 | `get_app_context_uses_entitlements` | 1 | 0 | **FAIL** |
| 12 | `is_admin_like_uses_canonical_perms` | 1 | 0 | **FAIL** |
| 13 | `legacy_profile_authz_columns` | 0 | 1 | **FAIL** |
| 14 | `legacy_role_functions_exist` | 0 | 1 | **FAIL** |
| 15 | `legacy_tables_exist` | 0 | 3 | **FAIL** |
| 16 | `multiple_permissive` | ≤54 | 52 | PASS |
| 17 | `no_primary_key` | 0 | 0 | PASS |
| 18 | `public_legacy_app_accessible` | 0 | 0 | PASS |
| 19 | `rls_enabled_no_policy` | 0 | 0 | PASS |
| 20 | `rls_with_legacy_role_read` | 0 | 16 | **FAIL** |
| 21 | `security_definer_unsafe_search_path` | 0 | 168 | **FAIL** |
| 22 | `storage_policy_with_legacy_role_read` | 0 | 0 | PASS |
| 23 | `tenant_root_nullable_tenant_id` | 0 | 0 | PASS |
| 24 | `unindexed_fk` | 0 | 0 | PASS |

**Score:** 11/24 PASS, 13/24 FAIL.

The local DB fails the SSOT readiness gate on every authorization-related invariant except `can_access_feature_uses_canonical` (which checks a regex in the function body — the local `can_access_feature` does reference `feature_catalog` but still falls back to legacy role strings).

---

## 5. Schema Inventory — Local vs. SSOT Target

### 5.1 Schemas present

```text
_realtime, archive, auth, backup_exports, cron, extensions, graphql,
graphql_public, net, public, realtime, storage, supabase_functions,
supabase_migrations, vault
```

**Missing:** `forgecircle_ssot`, `forge`, `public_legacy`.

### 5.2 Public schema counts

| Object type | Count |
|-------------|-------|
| Tables (`pg_tables`) | 223 |
| Functions (`pg_proc` kind = `f`) | 987 |
| RLS policies (`pg_policies`) | 664 |

### 5.3 Critical authz tables — local state

| Table | Exists | Notes |
|-------|--------|-------|
| `role_catalog` | **NO** | Canonical SSOT role registry missing |
| `permission_catalog` | **NO** | Canonical SSOT permission registry missing |
| `feature_permission_requirements` | **NO** | Canonical feature→permission mapping missing |
| `feature_role_permissions` | YES | Legacy mapping still present |
| `roles` | YES | Legacy role table still present |
| `permissions` | YES | Legacy permission table still present |
| `user_roles` | YES | Legacy user→role assignment table still present |
| `role_permissions` | YES | 3 columns (`role_id`, `permission_id`, `created_at`) — orphan without catalogs? |
| `tenant_entitlements` | YES | Phase 2 entitlement table present |
| `tenant_memberships` | YES | Has `role` text column (generic) — SSOT expects `tenant_role` |
| `platform_memberships` | YES | Present |
| `feature_catalog` | YES | Present |
| `tenant_customizations` | YES | Present |
| `tenants` | YES | Present |

### 5.4 Critical authz functions — local state

| Function | Exists in `public` | Local behavior |
|----------|-------------------|----------------|
| `can_access_feature(text, text)` | YES | Legacy/transitional: reads `profiles.role`, `tenant_memberships.role`, hardcodes `('admin','super_admin')` bypass, checks `feature_flags` and `feature_role_permissions` |
| `is_admin_like()` | YES | Legacy: `SELECT p.role IN ('admin','super_admin','placement_officer') FROM profiles p WHERE p.id = auth.uid()` |
| `is_admin_like(uuid)` | YES | (not inspected line-by-line, but expected to mirror above) |
| `current_tenant_id()` | YES | Phase 0.5 helper present |
| `is_tenant_admin()` | YES | Present |
| `get_my_profile_full()` | YES | Present |
| `get_app_context()` | **NO** | Missing |
| `has_tenant_permission(...)` | **NO** | Missing |
| `has_platform_permission(...)` | **NO** | Missing |
| `has_any_tenant_permission(...)` | **NO** | Missing |
| `can_assign_tenant_role(...)` | **NO** | Missing |
| `can_manage_platform_role(...)` | **NO** | Missing |
| `assign_tenant_role(...)` | **NO** | Missing |
| `transfer_tenant_ownership(...)` | **NO** | Missing |
| `authorize(...)` | **NO** | Legacy version already dropped; not replaced by canonical |

### 5.5 Legacy functions still present

```text
admin_set_user_role_legacy
assign_role_bypass_rls
check_user_permission_bypass_rls
get_role_by_name
get_role_id_by_name
get_roles
get_user_permissions
get_user_roles_bypass_rls
remove_role_bypass_rls
remove_user_role
```

These are exactly the functions reported as dropped in `2026-07-28_authz_canonicalization_handoff.md` §P4/P5.

### 5.6 Profiles table — legacy authz columns still present

Local `public.profiles` still has:
- `is_admin` boolean
- `role` USER-DEFINED (`app_role_enum`)
- `primary_role` text (this is the new constituent-role column)

The SSOT invariants require `profiles.is_admin` and `profiles.role` (as an authz column) to be removed. `primary_role` should remain as a non-authoritative UI/data label.

### 5.7 RLS policies reading legacy roles

`rls_with_legacy_role_read` = 16. Examples from `pg_policies`:

- `blocked_user_actions_log.admin_read_blocked_actions`: `profiles.is_admin = true`
- `contact_submissions.*_super`: `p.role = 'super_admin'::app_role_enum`
- `csv_import_history.*`: `is_admin(( SELECT auth.uid() AS uid))`
- `data_validation_runs.admin_manage_validation_runs`: `profiles.is_admin = true`
- `email_rate_limits_admin_all`, `email_suppression_*`: `profiles.role = ANY (ARRAY['admin','super_admin'])`
- `event_feedback` delete: `profiles.is_admin = true`
- `event_groups_admin_write`: `profiles.role IN ('admin','super_admin')`

Full list saved in discovery notes; 193 matching rows in `pg_policies` when including helper wrappers like `app_is_admin_of`, `is_admin_or_super_admin_or_service`, `fc_is_*`.

### 5.8 SECURITY DEFINER unsafe search_path

`security_definer_unsafe_search_path` = 168. This means 168 SD functions in `public` do **not** set an explicit `search_path` (or set an unsafe one like `public` only). In a schema-rename cutover this is a privilege-escalation risk.

---

## 6. Contradictions with Repository Reports

The following repository artifacts claim the SSOT cutover is complete. Local verification contradicts them:

| Report | Claim | Local Reality |
|--------|-------|---------------|
| `apps/reports/ssot/09_PHASE_D_CUTOVER_COMPLETION_REPORT.md` | `public` = former `forgecircle_ssot`, `public_legacy` = former `public`, cutover verified 2026-07-27 | Only `public` exists; no `forgecircle_ssot` or `public_legacy` |
| `apps/reports/SSOT_MIGRATION_HANDOFF_2026-07-28.md` | 3 of 4 epics DONE; `profiles.role`/`is_admin` dropped; `db_health_check` 10/10 PASS | `profiles.role`/`is_admin` present; health check 13/24 FAIL |
| `apps/reports/2026-07-28_ssot_gap_closure_completion_verdict.md` | 9/9 gaps CLOSED, `db_health_check` 8/8 PASS, `profiles.role`/`is_admin` dropped | Direct opposite locally |
| `apps/reports/2026-07-28_authz_canonicalization_handoff.md` | `roles`/`permissions`/`user_roles` dropped; `get_my_permissions` canonical; `db_health_check` 21/21 PASS | Legacy tables present; canonical helpers missing; health check FAIL |
| `supabase/applied_migrations_log.sql` lines 15231–16295 | Phase B auth kernel built in `forgecircle_ssot`; Phase D cutover renamed schemas; grants relocked | No `forgecircle_ssot` schema; legacy objects still in `public` |

**Most likely explanation:** The cutover and gap-closure work was applied to a production/staging project via Supabase MCP and captured in the log/reports, but the **local `supabase start` Postgres was not refreshed** or was reset afterwards. The repo files are ahead of the local DB.

---

## 7. Migration Inventory and Remaining Work

### 7.1 Active migration chain (`supabase/migrations/`)

`README_ACTIVE_CHAIN.md` documents 21 migration steps, of which 18 are marked **Archived** (copied back for fresh resets) and 3 baseline files remain "Active". The directory currently contains:

- 14 strange duplicate files with no extension (`20260704_000003_fc`, `20260704_000003_fc_p`, `...p3_email_e2e`, etc.) — likely artifact/placeholder noise.
- 18 real `.sql` files from `20260710_000002_fc_p05_tenant_rls_foundation.sql` through `20260718_012100_fc_gate2_self_serve_rpcs_security_fix.sql`.

These files cover Phase 0.5–Gate 2. They do **not** include:
- Phase B auth kernel build (`supabase/schema_blueprints/forge/000_bootstrap_core.sql` and related)
- Phase D cutover (`supabase/migration_artifacts/cutover.sql`)
- Phase 6 / FW1-FW6 gap-closure migrations (`supabase/migrations_legacy_archived/20260728_*`)
- The `20260728_235000_fix_pii_function_anon_execute` PII fix (only in `applied_migrations_log.sql`)

### 7.2 Archived migrations (`supabase/migrations_legacy_archived/`)

286 files. The recent `20260728_*` series includes the Phase 6 / FW1-FW6 canonicalization work:

```text
20260728_000001_add_admin_console_to_institute_owner.sql
20260728_000100_drop_dead_profile_columns.sql
20260728_000200_canonicalize_authz_gating_functions.sql
20260728_000300_canonical_assign_role_helpers.sql
20260728_000400_canonicalize_permission_path.sql
20260728_000500_drop_legacy_role_tables.sql
20260728_160000_b2f_profiles_with_roles.sql
20260728_170000_security_view_invoker_lockdown.sql
20260728_180000_b2f_layer2b_3_rpcs.sql
20260728_190000_b2f_layer2b_2_rpcs.sql
20260728_200000_b2f_profiles_with_roles_reconcile.sql
20260728_210000_b2f_layer2a_consent_connection_reconcile.sql
20260728_235000_fix_pii_function_anon_execute.sql
```

These are **not** in the active `supabase/migrations/` folder. For a fresh local reset, the `README_ACTIVE_CHAIN.md` notes that archived migrations 4–21 must be copied back. The Phase 6 `20260728_*` migrations are not in the README at all — they post-date the active chain.

### 7.3 Schema blueprints (`supabase/schema_blueprints/forge/`)

`BUILD_ORDER.md` lists 72 sequential SQL files that build the canonical `forge` schema from scratch. This is the target SSOT. The local DB has **none** of these applied (no `forge` schema).

### 7.4 Applied migrations log

`supabase/applied_migrations_log.sql` (809 KB) is a production audit trail. It contains the Phase B build and Phase D cutover SQL. It is **not** a runnable migration chain for local reset; it is a concatenated log.

---

## 8. Root Cause Summary (Local)

1. **No SSOT schema promotion happened locally.** `public` is still the original legacy schema.
2. **Phase B auth kernel is missing.** No `role_catalog`, `permission_catalog`, `feature_permission_requirements`, and no canonical helper functions.
3. **Phase 0.5–4 transitional objects are partially present** (`tenant_memberships`, `tenant_entitlements`, `feature_catalog`, `role_permissions`, `current_tenant_id`, `can_access_feature` transitional) but they reference legacy tables/columns.
4. **Legacy authz surface is intact locally** (`profiles.is_admin`, `profiles.role`, `tenant_memberships.role`, `roles`/`permissions`/`user_roles`, legacy functions, legacy RLS policies).
5. **Reports/log are out of sync with local runtime.** They describe a production state that has not been replicated to the dev container.

---

(Part 2 contains the detailed Gap Register and B2F mapping. Part 3 contains the Migrations Remaining, Next Steps, and Rollback notes.)
