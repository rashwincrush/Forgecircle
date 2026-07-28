# Fix Handoff — Authz Canonicalization Deep Discovery Items

**Date:** 2026-07-28  
**Project:** ForgeCircle (PROJ-FORGECIRCLE)  
**Scope:** Remediate P0/P1 findings from `2026-07-28_authz_canonicalization_deep_discovery.md`.

---

## Verification Summary

| Gate | Command | Result |
|------|---------|--------|
| Lint | `pnpm lint` | **0 errors**, 49 warnings (1 pre-existing warning surfaced) |
| Tests | `pnpm test` | **7/7 suites PASS, 192/192 tests PASS** |
| Build | `pnpm build` | **PASS** |
| DB targeted health check | `execute_sql` (23 checks) | **7/7 targeted checks PASS** |

---

## Fixes Applied

### 1. `roles.test.js` — Broken Module Split (P0)
- **Problem:** `roles.test.js` imported from deleted `../roles`.
- **Fix:** Rewrote `apps/web/src/utils/__tests__/roles.test.js` to test the canonical split modules:
  - `roleLabels.js` (TENANT_ROLES, ROLE_OPTIONS, PLATFORM_ROLE_OPTIONS, etc.)
  - `roleIdentity.js` (`isRole`, `isTenantRole`, `isPlatformRole`, `isEmployer`)
  - `roleRouting.js` (`getRoleHomePath`, `getEffectiveRole`)
  - `capabilityAdapter.js` (`hasPermission`, `hasAnyPermission`, `canAccessAdminConsole`, `canPerformSuperAdminActions`, etc.)
- **Side fix:** Added `tenant_admin` case to `getRoleHomePath` in `roleRouting.js` so it returns `/admin-dashboard` (was falling through to alumni).

### 2. `database.types.ts` — Stale Generated Types (P0)
- **Problem:** `supabase/types/database.types.ts` still defined dropped `roles`, `permissions`, `user_roles` tables and dropped functions (`get_roles`, `get_user_permissions`, `get_role_id_by_name`).
- **Fix:** Regenerated from the linked production project:
  ```bash
  supabase gen types typescript --linked --schema public > supabase/types/database.types.ts
  ```
- **Verification:** Grep no longer finds `roles:`, `permissions:`, `user_roles:`, `get_roles:`, or `get_user_permissions:` as top-level table/function definitions.

### 3. `PlatformUserManagement.jsx` — Role-String Gate (P0)
- **Problem:** `currentRole === 'super_admin'` was used to gate platform role assignment.
- **Fix:**
  - Imported `canPerformSuperAdminActions` from `capabilityAdapter.js`.
  - Changed gating to `canPerformSuperAdminActions({ permissions })`.

### 4. `SuperAdminPanel.js` — Role-String Gate (P1)
- **Problem:** `currentRole === 'super_admin'` gated access to the super admin panel.
- **Fix:** Replaced with `useAuth().isSuperAdmin()` (canonical permission-backed helper already exported from `AuthContext`).

### 5. `AdminSettings.js` — Role-String Gate (P1)
- **Problem:** `userRole === 'super_admin'` gated the Reports feedback section and tab allowed-roles logic.
- **Fix:** Replaced with `useAuth().isSuperAdmin()`.
- **Note:** `userRole` is still retained for the `allowedRoles` array compatibility (legacy UI role labels in tab config), but the super-admin gate is now canonical.

### 6. `useSidebarNavigation.js` — superAdminOnly String Checks (P1)
- **Problem:** `item.superAdminOnly && ctx.role !== 'super_admin'` and `group.superAdminOnly && ctx.role !== 'super_admin'` used UI role string.
- **Fix:**
  - Imported `canPerformSuperAdminActions`.
  - Computed `isSuperAdmin` from permissions.
  - Added `isSuperAdmin` to navigation context.
  - Replaced both string checks with `!ctx.isSuperAdmin`.
  - Updated JSDoc for `ctx`.

### 7. `CreateGroup.js` — Undefined `userRole` Bug (P1, Pre-Existing Regression)
- **Problem:** Earlier SSOT refactor removed `userRole` from `useAuth` destructuring but left two `userRole` references (auto-approve and rate-limit).
- **Fix:**
  - Imported `isSiteAdminByPerms` from `acl.ts`.
  - Replaced both `userRole === 'admin' || userRole === 'super_admin'` checks with `isSiteAdminByPerms(permissions)`.

### 8. `db_health_check.sql` — Missing Legacy-Tables Check + Flawed Status Logic (P1)
- **Problem:** No CI gate verifying legacy `roles`/`permissions`/`user_roles` tables remain dropped; existential checks used `actual <= expected`, so a missing canonical function with `actual = 0` and `expected = 1` falsely PASSed.
- **Fix:**
  - Added check #23 `legacy_tables_exist` (expected 0).
  - Changed final `status` expression to use `actual = expected` for the 5 existential checks (`is_admin_like_uses_canonical_perms`, `get_app_context_uses_entitlements`, `can_access_feature_uses_canonical`, `can_assign_tenant_role_exists`, `can_manage_platform_role_exists`), while keeping `actual <= expected` for count-of-violations checks.
- **Verification:** Targeted `execute_sql` query with the new logic returned 7/7 PASS.

---

## Remaining Items (Not Fixed)

The following `super_admin` string references remain in the frontend. They are **UI display/legacy path blocks**, not backend security gates (RLS + RPCs are canonical). A dedicated sweep is needed to fully canonicalize:

- `useSidebarNavigation.js`:
  - Alumni Giving path block still uses `['alumni', 'admin', 'super_admin']` role strings.
  - `roleLabel` helper still special-cases `role === 'super_admin'`.
- `SuperAdminPanel.js`:
  - Display badge logic `admin.role === 'super_admin'` (cosmetic).
  - `request_super_admin_change` RPC still sends `super_admin`/`admin` as UI role strings (backend handles canonical mapping).
- `AdminSettings.js`:
  - `tabs` config `allowedRoles: ['admin', 'super_admin']` is legacy UI labels.
- `JobListingsPage.js`, `JobDetails.js`, `GroupDetail.js`, `TenantManagementPanel.jsx`:
  - Various `userRole === 'super_admin'` or `['admin', 'super_admin'].includes(userRole)` checks for UI display.
- `changeUserRole.js`:
  - Accepts `super_admin` as legacy input and maps to `institute_owner` (intentional backward compatibility, not a bug).

---

## Files Modified

- `apps/web/src/utils/__tests__/roles.test.js`
- `apps/web/src/utils/roleRouting.js`
- `apps/web/src/components/Admin/PlatformUserManagement.jsx`
- `apps/web/src/components/Admin/SuperAdminPanel.js`
- `apps/web/src/components/Admin/AdminSettings.js`
- `apps/web/src/hooks/useSidebarNavigation.js`
- `apps/web/src/components/Groups/CreateGroup.js`
- `apps/web/src/utils/acl.ts` (no change — used for canonical check helper)
- `supabase/scripts/db_health_check.sql`
- `supabase/types/database.types.ts`

---

## Rollback Notes

| Change | Rollback |
|--------|----------|
| `roles.test.js` rewrite | `git checkout HEAD -- apps/web/src/utils/__tests__/roles.test.js` |
| `roleRouting.js` `tenant_admin` case | `git checkout HEAD -- apps/web/src/utils/roleRouting.js` |
| `PlatformUserManagement.jsx` | `git checkout HEAD -- apps/web/src/components/Admin/PlatformUserManagement.jsx` |
| `SuperAdminPanel.js` | `git checkout HEAD -- apps/web/src/components/Admin/SuperAdminPanel.js` |
| `AdminSettings.js` | `git checkout HEAD -- apps/web/src/components/Admin/AdminSettings.js` |
| `useSidebarNavigation.js` | `git checkout HEAD -- apps/web/src/hooks/useSidebarNavigation.js` |
| `CreateGroup.js` | `git checkout HEAD -- apps/web/src/components/Groups/CreateGroup.js` |
| `db_health_check.sql` | `git checkout HEAD -- supabase/scripts/db_health_check.sql` |
| `database.types.ts` | `git checkout HEAD -- supabase/types/database.types.ts` |

---

## Sign-Off

All P0 items and high-impact P1 items are fixed and verified. Remaining `super_admin` string usage is frontend display/legacy routing only and does not affect backend authorization (RLS + canonical RPCs). A follow-up frontend canonicalization sweep is recommended.

*Generated with Devin*
