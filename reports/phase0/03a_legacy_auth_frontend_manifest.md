# Phase 0.3a — Frontend Legacy Authorization Reference Manifest

*Source: subagent scan of /Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src, generated 2026-07-26*

Based on a comprehensive scan of the frontend source, here is the structured report of legacy authorization references that must be eliminated before the forge/public SSOT cutover.

## Executive Summary

**Highest-Risk P0 Auth-Bearing References:**

1. **AuthContext.js (lines 1012, 1028)** - Uses `profile.role` as fallback for role determination and `profile.is_admin` for admin checks. This is the single most critical dependency as it's the central auth context consumed by the entire app.

2. **utils/authUtils.js (lines 75-174, 186-244)** - Contains `BASE_PERMISSIONS` hardcoded role-to-permission mapping and `derivePermissions()` function. This entire file is legacy and must be replaced with canonical permission checks from `get_my_permissions()`.

3. **ProtectedRoute.js (line 7, 22-23)** - Imports and uses `BASE_PERMISSIONS` for preview mode permission checks, creating a parallel permission system that bypasses the canonical forge/public schema.

4. **Multiple components using `isAdminLike()`, `checkAdmin()`, `checkSuperAdmin()`** - These utils/roles.js helpers perform role-based checks instead of permission-based checks, creating a bypass path around the canonical permission system.

**P1 Field Migration Issues:**
- **PlatformUserManagement.jsx (line 77)** and **InstitutionAdminPage.jsx (line 24)** query the old `tenant_memberships.role` field instead of the new `tenant_memberships.tenant_role` field.

## Detailed Findings Table

| File Path | Line Range | Code Context | Classification | Severity | Recommended Replacement |
|-----------|------------|--------------|----------------|----------|------------------------|
| **contexts/AuthContext.js** | 1012 | `if (profile?.role && isRole(profile.role)) return profile.role;` | AUTH | P0 | Remove fallback; use only `getEffectiveRole(appContext, active_tenant_id)` |
| **contexts/AuthContext.js** | 1028 | `const isAdmin = checkAdmin(userRole) \|\| !!profile?.is_admin;` | AUTH | P0 | Remove `profile?.is_admin` fallback; use `hasPermission('access:all')` or canonical admin check |
| **contexts/AuthContext.js** | 1036-1039 | `return derivePermissions(userRole, approvalFlags, isReadOnlyAccount);` | AUTH | P0 | Replace with `canonicalPermissions` from `get_my_permissions()` RPC |
| **utils/authUtils.js** | 75-174 | `export const BASE_PERMISSIONS = { alumni: [...], employer: [...], admin: [...], ... }` | AUTH | P0 | Remove entire file; use canonical permissions from forge schema |
| **utils/authUtils.js** | 186-244 | `export function derivePermissions(role, approvalFlags, isReadOnlyAccount)` | AUTH | P0 | Remove; use `get_my_permissions()` RPC via AuthContext |
| **components/Auth/ProtectedRoute.js** | 7 | `import { BASE_PERMISSIONS } from '../../contexts/AuthContext';` | AUTH | P0 | Remove import; use `hasPermission()` from AuthContext |
| **components/Auth/ProtectedRoute.js** | 22-23 | `const basePerms = BASE_PERMISSIONS[previewRole] \|\| [];` | AUTH | P0 | Use canonical permission check even in preview mode |
| **utils/roles.js** | 164-167 | `export const isAdminLike = (roleOrContext) => { ... }` | AUTH | P0 | Replace with `hasPermission('access:all')` or specific permission checks |
| **utils/roles.js** | 173-176 | `export const isAdmin = (roleOrContext) => { ... }` | AUTH | P0 | Replace with `hasPermission('platform.admin')` or tenant-specific admin permission |
| **utils/roles.js** | 178-181 | `export const isSuperAdmin = (roleOrContext) => { ... }` | AUTH | P0 | Replace with `hasPermission('platform.super_admin')` |
| **utils/roles.js** | 183-186 | `export const isEmployer = (roleOrContext) => ...` | AUTH | P1 | Replace with persona check or `hasPermission('jobs.post')` |
| **utils/roles.js** | 192-195 | `export const isPlacementStaff = (roleOrContext) => { ... }` | AUTH | P1 | Replace with `hasPermission('placement.manage')` |
| **components/Admin/PlatformUserManagement.jsx** | 77 | `.select('id, user_id, tenant_id, role, tenants(...)')` | DATA | P1 | Change `role` to `tenant_role` (new field) |
| **pages/InstitutionAdminPage.jsx** | 24 | `.select('id, role, is_active, is_default, ...')` | DATA | P1 | Change `role` to `tenant_role` (new field) |
| **components/Founder/TenantManagementPanel.jsx** | 349 | `.select('id, tenant_id, user_id, tenant_role, ...')` | DATA | P2 | Already using correct `tenant_role` field - no change needed |
| **components/Admin/AdminNotificationAnalytics.jsx** | 63 | `if (!profile \|\| (profile.role !== 'admin' && profile.role !== 'super_admin'))` | AUTH | P1 | Use `hasPermission('access:all')` or `isAdminLike` from AuthContext |
| **pages/Settings/NotificationSettings.jsx** | 323 | `const isAdmin = profile?.role === 'admin' \|\| profile?.role === 'super_admin';` | AUTH | P1 | Use `hasPermission('access:all')` |
| **components/Admin/SuperAdminPanel.js** | 214, 219, 230, 238, 243, 331, 337, 350, 354 | Multiple `admin.role === 'super_admin'` checks | DISPLAY | P1 | Use `hasPermission('platform.super_admin')` for auth, keep for display labels only |
| **components/Mentorship/panels/MentorshipProgramsPanel.jsx** | 26 | `const canCreate = profile?.role === 'admin' \|\| profile?.role === 'super_admin' \|\| profile?.is_mentor;` | AUTH | P1 | Use `hasPermission('mentorship.programs.create')` |
| **components/Admin/ContentApproval.js** | 58 | `const isSuperAdmin = profile?.role === 'super_admin';` | AUTH | P1 | Use `hasPermission('platform.super_admin')` |
| **components/Admin/AdminSettings.js** | 316-319 | Display logic based on `admin.role === 'super_admin'` | DISPLAY | P1 | Keep for UI labels, use permissions for auth gates |
| **components/Auth/Profile.js** | 27 | `import { isAdminLike } from '../../utils/roles';` | AUTH | P1 | Use `hasPermission('access:all')` from AuthContext |
| **components/Auth/Profile.js** | 213, 726, 789, 793, 807, 850, 1451, 1478, 1486, 1496 | Multiple `isAdminLikeRole` checks for form field visibility | AUTH | P1 | Use permission-based feature flags instead of role checks |
| **pages/PricingPage.js** | 7, 127 | `import { isAdminLike } from '../utils/roles';` and usage | AUTH | P1 | Use `hasPermission('access:all')` |
| **components/Directory/DirectoryPage.jsx** | 103 | `const { isAdmin, getUserRole } = useAuth();` | AUTH | P1 | Use `hasPermission('directory.view_all')` |
| **components/Directory/DirectoryPage.jsx** | 556, 762, 1022 | `role === 'employer'`, `role === 'student'` checks | DISPLAY | P2 | Map to persona labels for UI only |
| **components/Messages/ConversationList.js** | 88 | `thread.other_user_role === 'employer'` | DISPLAY | P2 | Use for display only; no auth impact |
| **components/Messages/ChatWindow.js** | 748, 755, 762, 784 | `other_user_role === 'employer'` checks | DISPLAY | P2 | Use for display/navigation only |
| **components/Groups/GroupDetail.js** | 265-283, 1955, 1975, 1983 | Group membership role checks (`role === 'admin'`, `role === 'moderator'`) | AUTH | P1 | These are group-specific roles, not profile roles - keep but verify they use group_memberships.role not profile.role |
| **utils/supabase.js** | 1468 | `if (prof?.role === 'employer')` | AUTH | P1 | Use permission check `hasPermission('jobs.post')` |
| **contexts/AuthContext.js** | 144, 203, 220, 303, 529, 572 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for profile data fetch; not used for auth decisions |
| **components/Auth/Profile.js** | 522, 827, 962 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for profile data fetch; not used for auth decisions |
| **api/news.js** | 538 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for tenant resolution; not used for auth |
| **services/avatar.js** | 141 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for tenant resolution; not used for auth |
| **services/profile.js** | 29, 45, 57, 80 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for profile CRUD; not used for auth |
| **components/Auth/ApprovalPendingScreen.jsx** | 34 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for approval status check; not used for auth |
| **components/Auth/RejectionPage.js** | 27 | `await supabase.rpc('get_my_profile_full')` | DATA | P2 | Keep for rejection reason; not used for auth |
| **utils/sentry.js** | 272 | `role: user.role` | DATA | P2 | Keep for error tracking context; not used for auth |
| **components/Onboarding/OnboardingWizard.jsx** | 139 | Comment about `profiles.role` update blocked by trigger | DATA | P2 | Remove comment after cutover |
| **components/Admin/users/UserTable.jsx** | 94, 357, 390-391 | `user.role` for display/badges | DISPLAY | P2 | Keep for UI labels; map from tenant_memberships.tenant_role |
| **components/Admin/users/UserDetailDrawer.jsx** | 105, 177-178, 193 | `user.role` for display | DISPLAY | P2 | Keep for UI labels; map from tenant_memberships.tenant_role |
| **components/Admin/users/AdminUsersPage.jsx** | 106 | `if (user.role !== 'alumni')` | DISPLAY | P2 | Keep for mentor status logic |
| **pages/GroupManage.jsx** | 423 | `ROLE_LABELS[user.role]` | DISPLAY | P2 | Keep for UI labels |
| **components/Admin/EditUserModal.js** | 42, 59 | `user.role` for role editing UI | DATA | P2 | Keep for admin role assignment UI |
| **components/shared/FeatureGate.jsx** | 22 | `import { PLACEMENT_STAFF_ROLES } from '../../utils/roles';` | AUTH | P1 | Replace with permission check `hasPermission('placement.manage')` |
| **hooks/useSidebarNavigation.js** | 21-22 | `import { isAdminLike, isPlacementStaff } from '../utils/roles';` | AUTH | P1 | Replace with permission checks for nav filtering |
| **hooks/useSidebarNavigation.js** | 44-48 | Role-based path blocking (`ctx.role === 'employer'`, etc.) | AUTH | P1 | Replace with permission-based nav filtering |
| **hooks/useApproval.js** | 3 | `import { isAdminLike } from '../utils/roles';` | AUTH | P1 | Use permission-based approval checks |
| **components/PermissionGate.js** | 40-46 | `hasAllPermissions`, `hasAnyPermission`, `hasPermission` calls | AUTH | P1 | Keep but ensure they use canonical permissions from AuthContext |
| **components/Events/EditEvent.js** | 68 | `const canEditEvents = hasPermission('events:create');` | AUTH | P2 | Already using permission system - verify it uses canonical permissions |
| **components/Events/EventsList.js** | 147 | `const canCreate = hasPermission('events:create')` | AUTH | P2 | Already using permission system - verify canonical |
| **pages/EventsPage.js** | 13 | `const canCreateEvents = hasPermission('events:create');` | AUTH | P2 | Already using permission system - verify canonical |
| **components/Events/CreateEvent.js** | 108 | `const canCreateEvents = hasPermission('events:create');` | AUTH | P2 | Already using permission system - verify canonical |
| **components/Groups/GroupsList.js** | 264 | `const canManageAllGroups = isAdmin \|\| hasPermission('manage:all_groups');` | AUTH | P1 | Remove `isAdmin` fallback; use permission only |
| **pages/GroupsPage.js** | 15 | `const hasGroupAccess = hasPermission('access:groups');` | AUTH | P2 | Already using permission system - verify canonical |
| **tests/e2e/_canonical-accounts.ts** | 16-25 | `role: 'super_admin'`, `role: 'alumni'`, etc. in test account definitions | TEST | P2 | Keep for test fixtures; update to use tenant_memberships.tenant_role if needed |
| **tests/e2e/profile/profile-seed.ts** | 25, 53, 81 | `role: 'alumni'`, `role: 'student'` in seed data | TEST | P2 | Keep for test data; update after schema cutover |
| **tests/e2e/mentorship/_helpers.ts** | 14-24 | Test account role definitions | TEST | P2 | Keep for test fixtures |
| **tests/e2e/help-feedback/_helpers.ts** | 14-19 | Test account role definitions | TEST | P2 | Keep for test fixtures |
| **tests/e2e/v2-pilot-login.spec.ts** | 14-19 | Test login cases with role expectations | TEST | P2 | Keep for E2E tests; update expected paths after cutover |
| **tests/e2e/visual-inconsistency/visual-consistency.spec.ts** | 19-26 | Page path expectations by role | TEST | P2 | Keep for visual tests; update after cutover |
| **tests/e2e/v2-pilot-matrix.spec.ts** | 486 | `.update({ role: 'admin' })` in test | TEST | P2 | Update to use `tenant_role` after cutover |

## Test Fixture Summary

**E2E Test Actors Defined by profile.role:**

| Test File | Account Keys | Role Values | Classification | Action Required |
|-----------|--------------|------------|----------------|-----------------|
| `_canonical-accounts.ts` | superAdmin, alumni, employer, student, alumniTwo, studentTwo, alumniAdmin, placementOfficer | super_admin, alumni, employer, student, admin, placement_officer | TEST | P2 - Update after schema cutover to use tenant_memberships.tenant_role |
| `profile/profile-seed.ts` | acmeAlumni, acmeStudent, betaAlumni | alumni, student | TEST | P2 - Update seed data to use new field |
| `mentorship/_helpers.ts` | studentMentee, alumniMentee, mentorPending, etc. | student, alumni, admin, super_admin, employer | TEST | P2 - Keep for test fixtures |
| `help-feedback/_helpers.ts` | approvedStudent, approvedAlumni, etc. | student, alumni, employer, admin, super_admin | TEST | P2 - Keep for test fixtures |
| `v2-pilot-login.spec.ts` | V2_LOGIN_CASES | super_admin, admin, placement_officer, alumni, student | TEST | P2 - Update expected redirect paths after cutover |

## Recommended Action Plan

### Phase 1: P0 Critical Auth Fixes (Before Cutover)
1. **Remove `BASE_PERMISSIONS` and `derivePermissions`** - Delete utils/authUtils.js or mark as deprecated
2. **Update AuthContext.js** - Remove `profile.role` and `profile.is_admin` fallbacks; rely solely on `get_app_context()` and `get_my_permissions()`
3. **Fix ProtectedRoute.js** - Remove `BASE_PERMISSIONS` import and usage in preview mode
4. **Replace role helpers with permission checks** - Systematically replace `isAdminLike()`, `isAdmin()`, `isSuperAdmin()` with `hasPermission()` calls

### Phase 2: P1 Field Migration (During Cutover)
1. **Update tenant_memberships queries** - Change `role` to `tenant_role` in PlatformUserManagement.jsx and InstitutionAdminPage.jsx
2. **Replace role-based auth gates** - Update components using `profile.role === 'admin'` to use `hasPermission()`
3. **Update sidebar navigation** - Replace role-based filtering with permission-based filtering

### Phase 3: P2 Display and Test Updates (After Cutover)
1. **Update display logic** - Keep role labels for UI but source from `tenant_memberships.tenant_role`
2. **Update E2E test fixtures** - Modify test account definitions and seed data to use new schema fields
3. **Remove legacy comments** - Clean up comments referencing old `profiles.role` behavior

### Files Requiring No Changes (Safe)
- `get_my_profile_full` RPC calls - These are for profile data retrieval, not auth decisions
- Group membership role checks - These use `group_memberships.role`, not `profile.role`
- Display-only role badges - Keep for UI labeling after mapping to new field
