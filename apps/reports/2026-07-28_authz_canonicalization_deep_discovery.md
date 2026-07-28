# Deep Discovery — Authorization Model Canonicalization (Post-FW1-FW6)

**Date:** 2026-07-28  
**Project:** ForgeCircle (PROJ-FORGECIRCLE)  
**Scope:** Independent verification of the FW1-FW6 authz canonicalization work described in `2026-07-28_authz_canonicalization_handoff.md`.

---

## Verification Summary

| Check | Method | Result |
|-------|--------|--------|
| Legacy tables dropped (`roles`, `permissions`, `user_roles`) | `pg_tables` query via `execute_sql` | **Confirmed dropped** |
| Legacy functions dropped (`authorize`, `get_user_permissions`, `check_user_permission_bypass_rls`, etc.) | `pg_proc` query via `execute_sql` | **Confirmed dropped** |
| `get_my_permissions` canonical | Source inspection via `pg_get_functiondef` | **Canonical (uses `permission_catalog`, `role_catalog`, `role_permissions`)** |
| `assign_platform_role` exists / not anon-executable | `pg_proc` + `has_function_privilege` | **Exists, not anon-executable** |
| `is_admin_like` canonical | Source inspection | **Both overloads use canonical permission helpers** |
| RLS policies reference `feature_role_permissions` | `pg_policies` regex | **0 references** |
| RLS policies read `profiles.role`/`profiles.is_admin` for authz | `pg_policies` regex | **0 references** |
| Web lint | `pnpm lint` | **0 errors, 48 warnings (no regression)** |
| Web build | `pnpm build` | **PASS** |
| `roles.js` unit test | `pnpm test roles` | **FAIL** (`Cannot find module '../roles'`) |

---

## Critical Discovery: `roles.js` Is Gone, `roles.test.js` Is Broken

The previous handoff packet claims FW6 cleaned up `roles.js` and that **24/24 unit tests pass**. Deep discovery found the opposite:

- `roles.js` **no longer exists** in the repo. It was deleted and split into:
  - `apps/web/src/utils/roleLabels.js`
  - `apps/web/src/utils/roleIdentity.js`
  - `apps/web/src/utils/roleRouting.js`
  - `apps/web/src/utils/capabilityAdapter.js`
  - `apps/web/src/utils/legacyPermissionAdapter.js`

- `apps/web/src/utils/__tests__/roles.test.js` still imports from `'../roles'` and uses legacy role-string predicates (`isAdminLike`, `isAdmin`, `isSuperAdmin`, etc.).

- Running `pnpm test roles` fails immediately:

```
Cannot find module '../roles' from 'src/utils/__tests__/roles.test.js'
```

**Impact:** CI/test gate is broken. The previous "24/24 tests PASS" claim is not verifiable against the current file tree.

---

## P0 Findings (Fix Before Merge/Deploy)

### P0-1: Broken Unit Test (`roles.test.js`)
- **Issue:** Test imports a deleted module.
- **Evidence:** `pnpm test roles` fails.
- **Action:** Delete or rewrite `roles.test.js` to test the split modules (`capabilityAdapter.js`, `roleLabels.js`, `roleIdentity.js`, `roleRouting.js`).

### P0-2: Stale `database.types.ts` Still Defines Dropped Tables/Functions
- **Issue:** `supabase/types/database.types.ts` still contains type definitions for `roles`, `permissions`, `user_roles`, `get_roles`, `get_user_permissions`, `get_role_id_by_name`, etc.
- **Evidence:** Grep shows `23612: permissions: { ... }`, `28169: roles: { ... }`, `33250: user_roles: { ... }`, `44012: get_role_id_by_name`, `44127: get_user_permissions`.
- **Action:** Regenerate `database.types.ts` from the live Supabase schema (`supabase gen types typescript --project-id ... > supabase/types/database.types.ts`) so TypeScript and future code do not reference ghost tables/functions.

### P0-3: `PlatformUserManagement.jsx` Still Gates by Role-String `super_admin`
- **Issue:** The page uses `currentRole === 'super_admin'` to decide whether a user can assign platform roles, instead of canonical permission checks.
- **Evidence:**
  - `const isSuperAdmin = currentRole === 'super_admin';` <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PlatformUserManagement.jsx" lines="39-39" />
  - `disabled={processing || !foundUser || !isSuperAdmin}` <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PlatformUserManagement.jsx" lines="250-250" />
  - `{!isSuperAdmin && (<p>Only super admins can assign platform roles.</p>)}` <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PlatformUserManagement.jsx" lines="268-270" />
- **Risk:** A platform admin or implementation officer with the correct permission (`platform.tenants.manage` / `platform.users.invite`) could be blocked; conversely, a user with only the UI label `super_admin` could be allowed.
- **Action:** Replace `currentRole === 'super_admin'` with `canPerformSuperAdminActions(appContext)` from `capabilityAdapter.js`.

---

## P1 Findings (Should Fix Soon)

### P1-1: `super_admin` String Still Used for UI Gating in Multiple Components
- **Issue:** `super_admin` is a **UI label**, not a canonical `tenant_role_enum` value. Several components still gate behavior with `userRole === 'super_admin'`:
  - `SuperAdminPanel.js`: `const isSuperAdmin = currentRole === 'super_admin';`
  - `AdminSettings.js`: `const isSuperAdmin = userRole === 'super_admin';`
  - `useSidebarNavigation.js`: `group.superAdminOnly && ctx.role !== 'super_admin'`
  - `JobListingsPage.js`, `JobDetails.js`, `GroupDetail.js`, `ClarificationModal.js`, etc.
- **Risk:** These are UI-only gating decisions, not backend security (RLS/RPCs are canonical), but they create inconsistent UX and drift from the canonical two-layer model.
- **Action:** Audit each usage and migrate to either `canPerformSuperAdminActions()` or `hasAnyPermission()`.

### P1-2: `changeUserRole.js` Still Accepts `super_admin` as a Valid Input
- **Issue:** `changeUserRole` maps `super_admin` → `institute_owner` for the `assign_tenant_role` RPC, which is correct legacy compatibility. However, the frontend comment says `super_admin` is a "legacy UI label" and should not flow through tenant authz.
- **Risk:** Callers can still pass `super_admin`, relying on the mapping. If the mapping is removed later, the flow breaks.
- **Action:** Document or restrict `changeUserRole` to canonical tenant roles only, and require callers to use `assign_platform_role` for platform-level `super_admin` promotion.

### P1-3: `db_health_check.sql` Missing `legacy_tables_exist` Check
- **Issue:** The previous handoff claims check #22 is `legacy_tables_exist`. The actual `supabase/scripts/db_health_check.sql` has 22 checks and check #22 is `can_manage_platform_role_exists`.
- **Risk:** There is no automated CI gate verifying that the legacy `roles`, `permissions`, `user_roles` tables remain dropped.
- **Action:** Add a `legacy_tables_exist` check (expected 0) to `db_health_check.sql`.

### P1-4: `db_health_check.sql` Uses `actual <= expected` for Existence Checks
- **Issue:** The script's final `status` expression is `CASE WHEN actual <= expected THEN 'PASS' ELSE 'FAIL' END`. For checks that expect exactly `1` (e.g., `is_admin_like_uses_canonical_perms`, `get_app_context_uses_entitlements`, `can_manage_platform_role_exists`), an `actual` of `0` incorrectly reports `PASS` because `0 <= 1`.
- **Risk:** False PASS on missing canonical functions, masking regressions.
- **Evidence:** The `is_admin_like` query in this discovery returned one row with `actual = 0` and status `PASS` because of this logic.
- **Action:** Change the status logic to `actual = expected` for checks that must match an exact count, or split existential checks into their own `actual = expected` branch.

---

## P2 Findings (Worth Tracking)

### P2-1: `is_admin_like()` No-Arg Overload Uses `has_platform_permission`, Not `has_platform_permission_for_user`
- **Observation:** Both `is_admin_like()` overloads are canonical, but the no-arg version calls `has_platform_permission('platform.tenants.manage')` while the `uuid` version calls `has_platform_permission_for_user(uid, 'platform.tenants.manage')`.
- **Note:** This is why the discovery query using regex `has_platform_permission_for_user` returned two rows (one `actual = 0`, one `actual = 1`). The no-arg version is still canonical; the health check regex is too narrow, not the function.

### P2-2: `assign_platform_role` Called Without `p_assigned_tenant_id` / `p_reason`
- **Observation:** `PlatformUserManagement.jsx` calls `assign_platform_role({ p_target_user_id, p_new_role })`. The function has defaults for `p_assigned_tenant_id` and `p_reason`, so it works, but tenant context and audit reason are missing.
- **Action:** Optionally pass the active tenant ID and a reason string for better audit trail.

---

## Recommendations (Ranked)

1. **Fix `roles.test.js` first.** Either delete it or rewrite it against `capabilityAdapter.js` and the role split modules.
2. **Regenerate `database.types.ts`** from the live Supabase schema.
3. **Fix `PlatformUserManagement.jsx` gating** to use `canPerformSuperAdminActions(appContext)`.
4. **Add `legacy_tables_exist` check** to `db_health_check.sql`.
5. **Fix `db_health_check.sql` status logic** for existential checks (`actual = expected`).
6. **Run a wider `super_admin` string-removal sweep** across `apps/web/src` to align UI gating with canonical permissions.

---

## Evidence Artifacts

- DB verification query result: legacy tables/functions dropped, canonical `get_my_permissions` and `assign_platform_role` confirmed.
- Lint: `✖ 48 problems (0 errors, 48 warnings)`.
- Build: `✓ built in 1m 11s`.
- Test: `Test suite failed to run — Cannot find module '../roles'`.

---

## Post-Handoff Fix Run (2026-07-28)

### Status of Deep Discovery Findings

| Finding | Status | Notes |
|---------|--------|-------|
| `roles.test.js` broken | **FIXED** | Rewritten to test split modules. Added `tenant_admin` → `/admin-dashboard` mapping in `roleRouting.js`. |
| Stale `database.types.ts` | **FIXED** | Regenerated `supabase/types/database.types.ts` from linked project. Dropped table/function types removed. |
| `PlatformUserManagement.jsx` role-string gate | **FIXED** | Now uses `canPerformSuperAdminActions({ permissions })`. |
| `SuperAdminPanel.js` role-string gate | **FIXED** | Uses `useAuth().isSuperAdmin()`. |
| `AdminSettings.js` role-string gate | **FIXED** | Uses `useAuth().isSuperAdmin()` for super-admin gating; retains `userRole` for legacy `allowedRoles` tab config. |
| `useSidebarNavigation.js` superAdminOnly | **FIXED** | Uses `canPerformSuperAdminActions({ permissions })`. |
| `CreateGroup.js` undefined `userRole` | **FIXED** | Uses `isSiteAdminByPerms(permissions)` from `acl.ts`. |
| `db_health_check.sql` missing `legacy_tables_exist` + status logic | **FIXED** | Added check #23 and switched existential checks to `actual = expected`. |

### Verification After Fixes

- `pnpm lint` → **0 errors**, 49 warnings
- `pnpm test` → **7/7 suites PASS, 192/192 tests PASS**
- `pnpm build` → **PASS**
- Targeted DB health query (`legacy_tables_exist`, canonical function existence, canonical source checks) → **7/7 PASS**

### Remaining (Frontend Display / Legacy Path Blocks Only)

- `useSidebarNavigation.js` Alumni Giving path block still uses role strings.
- `SuperAdminPanel.js` display badge still checks `admin.role === 'super_admin'`.
- `AdminSettings.js` tab `allowedRoles` arrays still use UI role labels.
- `JobListingsPage.js`, `JobDetails.js`, `GroupDetail.js`, `TenantManagementPanel.jsx`, `changeUserRole.js` still contain `super_admin` strings for display/legacy compatibility.
- These are **not backend security gates** — RLS and canonical RPCs remain authoritative. A separate frontend canonicalization sweep is recommended.

Full fix details: <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/reports/2026-07-28_authz_canonicalization_fix_handoff.md" />

---

*Generated by Deep Discovery audit. Fix mode completed on 2026-07-28.*
