# Handoff Packet — Authorization Model Canonicalization (P0–P6)

**Date:** 2026-07-28
**Project:** ForgeCircle (PROJ-FORGECIRCLE)
**Scope:** Eliminate legacy role-based authorization checks; establish canonical two-layer model (constituent role + membership/permission) as sole authz path.

---

## Executive Summary

Completed full canonicalization of the ForgeCircle authorization model across database (6 migrations) and frontend (3 files). All 21 db_health_check invariants PASS. Lint passes with 0 errors. The two-layer model is now enforced: `profiles.role` (constituent) for UI/data, `tenant_memberships.tenant_role` / `platform_memberships.platform_role` + `permission_catalog` for authz.

---

## Changes by Phase

### P0 — Drop Dead Profile Columns
- **Migration:** `20260728_000100_drop_dead_profile_columns.sql`
- Dropped `is_placement_officer`, `is_recruiter`, `persona` from `profiles`
- These were legacy capability flags replaced by `role_catalog` + `tenant_memberships`

### P1a — Rewrite Authz-Gating Functions (6 functions)
- **Migration:** `20260728_000200_canonicalize_authz_gating_functions.sql`
- Rewrote 6 functions to use canonical permission helpers:
  1. `fc_is_employer()` → `has_any_tenant_permission_for_user(uid, 'jobs.manage')`
  2. `fc_is_employer_approved(uid)` → `jobs.manage` + `fc_is_fully_approved`
  3. `is_employer_user(uid)` → `has_tenant_permission_for_user(uid, tenant, 'jobs.manage')`
  4. `app_can_manage_job_applications` → `jobs.manage` + approval + active/not-deleted
  5. `admin_delete_user_rpc(target)` → `is_platform_admin` OR `tenant.members.manage`; `is_super_admin` protection
  6. `admin_warn_user(...)` → `is_super_admin`/`is_platform_admin` target protection; `is_admin_like` for escalation notifications
- **Behavior change:** `admin_delete_user_rpc` requester gate narrows — plain 'admin' tenant role (no `tenant.members.manage`) can no longer delete users
- **Verified:** All 6 functions: `role_read=clean`, `canonical_use=canonical`, `anon_exec=false`, `auth_exec=true`

### P2 — Canonical Role Assignment Helpers
- **Migration:** `20260728_000300_canonical_assign_role_helpers.sql` + revoke-anon fix-up
- Added 2 canonical helpers:
  - `can_assign_tenant_role(tenant_id, target_role)` — encodes hierarchy rule (priority-based, institute_owner-only for top roles, fail-closed for unknown roles)
  - `can_manage_platform_role(target_role)` — platform_owner manages all; platform_admin manages lower-priority roles
- Refactored `assign_tenant_role` to delegate to `can_assign_tenant_role` (removed inline hierarchy checks)
- **Fix-up:** Revoked `anon, PUBLIC` EXECUTE on both helpers (CREATE grants PUBLIC by default — P22 lesson)
- **Verified:** Hierarchy logic test (4 assignors × 13 targets = 52 cases) — all verdicts match original behavior

### P3 — Disposition feature_role_permissions
- **Migration:** `disposition_feature_role_permissions` (table/column comments)
- Formally marked `feature_role_permissions` as NON-AUTHORITATIVE PROJECTION
- Findings: 105 rows, read by `can_access_feature` (active, as overlay after canonical entitlement check) and `authorize` (dead code — not invoked anywhere)
- 0 RLS policies reference it
- Added table comment documenting canonical authz path

### P4 — Frontend Canonicalization
- **AuthContext.js:**
  - Removed legacy `isPlacementStaff`, `checkSuperAdmin` imports from `roles.js`
  - Canonicalized `isSuperAdminFn` → `hasAnyPermission(SUPER_ADMIN_PERMISSIONS)` (was: `checkSuperAdmin(userRole)` role-string check)
  - Canonicalized `isPlacementStaffFn` → `hasAnyPermission(PLACEMENT_STAFF_PERMISSIONS)` (was: `isPlacementStaff(userRole)` role-string check)
  - Added `SUPER_ADMIN_PERMISSIONS` and `PLACEMENT_STAFF_PERMISSIONS` constants
- **changeUserRole.js:**
  - Rewrote from broken dead code (called non-existent `safe_change_user_role` RPC) to canonical two-path approach:
    - Constituent roles → update `profiles.role` directly
    - Authz roles → call `assign_tenant_role` RPC (P2)
  - Legacy role mapping: `super_admin` → `institute_owner`
  - Auto-resolves `tenantId` from session if not provided
- **apiHelpers.js:**
  - Fixed invalid role strings in `ADMIN_TENANT_ROLES`: removed `super_admin`, `tenant_owner` (not valid `tenant_role_enum` values)
  - Fixed `SUPER_ADMIN_TENANT_ROLES`: removed `super_admin`, `tenant_owner` — only `institute_owner` is valid

### P5 — Test Matrix Consolidation
- Consolidated `ssot_compliance_scan.sql` (13 checks) into `db_health_check.sql` (was 10 checks, now 21)
- New checks added: `legacy_profile_authz_columns`, `generic_membership_role_column`, `rls_with_legacy_role_read`, `storage_policy_with_legacy_role_read`, `security_definer_unsafe_search_path`, `tenant_root_nullable_tenant_id`, `public_legacy_app_accessible`, `get_app_context_uses_entitlements`, `can_access_feature_uses_canonical`, `legacy_role_functions_exist`, `feature_role_permissions_in_rls`
- Archived `ssot_compliance_scan.sql` → `ssot_compliance_scan.archived.sql`
- Updated AGENTS.md health check table (10 → 21 checks)

### P6 — Verification
- **db_health_check.sql:** 21/21 checks PASS
- **Lint:** 0 errors, 47 pre-existing warnings (no regressions)
- **Advisors:** Pre-existing issues only (security_definer_view, auth_users_exposed) — NOT related to this work

---

## Rollback Notes

| Phase | Rollback Action |
|-------|----------------|
| P0 | Restore columns: `ALTER TABLE profiles ADD COLUMN is_placement_officer boolean, ADD COLUMN is_recruiter boolean, ADD COLUMN persona text;` |
| P1a | Restore function bodies from `supabase/migrations_legacy_archived/20260728_000200_canonicalize_authz_gating_functions.sql` (reverse direction) or git history |
| P2 | Drop helpers: `DROP FUNCTION can_assign_tenant_role(uuid, text); DROP FUNCTION can_manage_platform_role(text);` — restore `assign_tenant_role` from git history |
| P3 | Remove table comment: `COMMENT ON TABLE feature_role_permissions IS NULL;` |
| P4 | Revert frontend files from git: `git checkout HEAD~1 -- apps/web/src/contexts/AuthContext.js apps/web/src/utils/changeUserRole.js apps/web/src/api/apiHelpers.js` |
| P5 | Restore: `mv supabase/scripts/ssot_compliance_scan.archived.sql supabase/scripts/ssot_compliance_scan.sql` — revert `db_health_check.sql` from git |

---

## Remaining Items (Future Work)

~~All future work items have been implemented. See "Future Work Implementation (FW1-FW6)" section below.~~

### Future Work Implementation (FW1-FW6) — Completed 2026-07-28

**FW1: `assign_platform_role` RPC**
- **Migration:** `20260728_000400_canonicalize_permission_path.sql`
- Added `assign_platform_role(target_user_id, new_role, assigned_tenant_id, reason)` RPC
- Uses `can_manage_platform_role` helper (P2) for hierarchy gate
- Deactivates existing platform memberships, inserts new one, logs to `role_assignment_log`
- Fixed anon exposure (P22 pattern — revoked anon/PUBLIC execute)
- Updated `PlatformUserManagement.jsx` to call `assign_platform_role` directly (was calling `changeUserRole` which routes to `assign_tenant_role`)

**FW2: Drop dead `authorize()` function**
- Dropped `authorize(text, uuid, uuid)` — was dead code, not called from frontend/edge/DB

**FW3: Rewrite `get_my_permissions` to use canonical catalog tables**
- **CRITICAL FIX:** `get_my_permissions` was reading legacy `permissions` (16 rows) and `roles` (12 rows) tables instead of canonical `permission_catalog` (65 rows) and `role_catalog` (16 rows)
- The frontend was receiving an incomplete permission list (16 vs 65 permissions)
- Rewrote to use `permission_catalog` + `role_catalog` + `role_permissions`
- Added `platform_admin` branch (gets platform-level perms only) and `implementation_officer` branch (merges platform + tenant perms)

**FW4: Drop dead `get_user_permissions` and `check_user_permission_bypass_rls`**
- Both functions had zero callers from frontend, edge functions, or other DB functions
- Dropped both

**FW5: Drop legacy `roles`/`permissions`/`user_roles` tables**
- **Migration:** `20260728_000500_drop_legacy_role_tables.sql`
- Rewrote `_is_admin(uid)` to delegate to canonical `app_is_admin_of(uid)` → `is_admin_like(uid)` (was using dynamic SQL to read `roles`/`user_roles`)
- Dropped 9 legacy functions: `assign_role_bypass_rls`, `assign_user_role`, `check_user_role_bypass_rls`, `get_role_by_name`, `get_role_id_by_name`, `get_roles`, `get_user_roles_bypass_rls`, `remove_role_bypass_rls`, `remove_user_role`
- Dropped `user_roles` table (6 rows, FK to roles, 1 RLS policy)
- Dropped `roles` table (12 rows)
- Dropped `permissions` table (16 rows)
- Added `legacy_tables_exist` health check (check #22)

**FW6: `roles.js` `super_admin` label cleanup**
- Removed `super_admin` from `TENANT_ROLES` (not a canonical `tenant_role_enum` value — it's a UI label)
- Added `tenant_admin` to `TENANT_ROLES` (was missing — canonical enum value)
- Created `UI_ROLE_ALIASES` export documenting that `super_admin` and `admin` are UI-only labels mapped from canonical roles via `mapCanonicalToUiRole`
- Updated `ROLE_OPTIONS` to use `institute_owner` instead of `super_admin` (canonical value)
- Updated `PlatformUserManagement.jsx` to use canonical platform role values (`platform_admin`, `platform_owner`, `implementation_officer`)
- Updated `roles.test.js` to use canonical role values
- `mapCanonicalToUiRole` kept as-is — admin components still use `=== 'super_admin'` for UI routing, which works because `getEffectiveRole` maps canonical roles to UI labels

---

## Files Modified

### Database (via MCP apply_migration)
- `supabase/migrations_legacy_archived/20260728_000100_drop_dead_profile_columns.sql`
- `supabase/migrations_legacy_archived/20260728_000200_canonicalize_authz_gating_functions.sql`
- `supabase/migrations_legacy_archived/20260728_000300_canonical_assign_role_helpers.sql`
- `supabase/migrations_legacy_archived/20260728_000400_canonicalize_permission_path.sql` (FW1-FW4)
- `supabase/migrations_legacy_archived/20260728_000500_drop_legacy_role_tables.sql` (FW5)
- `supabase/applied_migrations_log.sql` (appended 6 migration logs)

### Frontend
- `apps/web/src/contexts/AuthContext.js` (canonicalized isSuperAdmin/isPlacementStaff)
- `apps/web/src/utils/changeUserRole.js` (rewrote to use assign_tenant_role RPC)
- `apps/web/src/api/apiHelpers.js` (fixed invalid role enum values)
- `apps/web/src/utils/roles.js` (FW6: removed super_admin from TENANT_ROLES, added UI_ROLE_ALIASES)
- `apps/web/src/components/Admin/PlatformUserManagement.jsx` (FW1: uses assign_platform_role RPC, canonical role values)
- `apps/web/src/utils/__tests__/roles.test.js` (FW6: updated to canonical role values)

### Scripts & Docs
- `supabase/scripts/db_health_check.sql` (expanded from 10 to 22 checks)
- `supabase/scripts/ssot_compliance_scan.archived.sql` (archived — consolidated into health check)
- `AGENTS.md` (updated health check table)

---

## Verification Evidence

- db_health_check.sql: 22/22 PASS (run via execute_sql MCP, includes new `legacy_tables_exist` check)
- Lint: 0 errors, 47 pre-existing warnings (no regressions)
- Unit tests: 24/24 PASS (roles.test.js)
- Function grants: anon_exec=false, auth_exec=true on all modified/created functions
- Hierarchy logic: 52 test cases all match original assign_tenant_role behavior
- `get_my_permissions`: uses permission_catalog=true, role_catalog=true, no legacy tables=true
- `_is_admin`: delegates to app_is_admin_of=true, no legacy tables=true, anon_exec=false
- Legacy tables: roles, permissions, user_roles all dropped (verified via information_schema)
