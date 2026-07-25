# Frontend Legacy Authorization Manifest

**Generated:** 2026-07-26
**Purpose:** Every frontend file that reads `profiles.role`, uses `super_admin`/`admin` for access decisions, or has hardcoded role arrays. These must be eliminated for SSOT Invariant #7 (gates 5-7).

## Summary

| Metric | Count |
|---|---|
| Files referencing `super_admin` | **90** |
| Total `super_admin` references | **395** |
| Files referencing `institute_owner` or `tenant_owner` | **1** (only `roles.js` which was partially updated) |
| `AuthContext.js` calls to `get_app_context()` | **0** |
| `AuthContext.js` calls to `get_my_permissions()` | **0** |
| `AuthContext.js` references to `platform_role`/`tenant_role` | **0** |

## Critical files (must be rewritten for V2)

### 1. `contexts/AuthContext.js` — THE critical holdout

**Current behavior:**
- Calls `get_my_profile_full()` (returns `profiles` row only)
- Reads `profile.role` as the single source of truth for role
- `getUserRole()` returns `profile.role || user.user_metadata.role || 'alumni'`
- `isAdmin = userRole === 'admin' || userRole === 'super_admin' || !!profile?.is_admin`
- `derivePermissions(userRole, approvalFlags, isReadOnlyAccount)` uses client-side `BASE_PERMISSIONS`
- Never calls `get_app_context()` or `get_my_permissions()`

**Required change:**
- Call `get_app_context()` alongside `get_my_profile_full()`
- Store `platform_role` and `tenant_role` in context
- Use `tenant_role` for tenant-scoped decisions, `platform_role` for platform-scoped decisions
- Replace `derivePermissions()` with `get_my_permissions()` RPC result
- Keep `profiles.role` only as a fallback/identity field, not for authorization

### 2. `utils/roles.js` — partially V2-ready

**Current behavior:**
- `ROLE_LABELS` — 6 V1 roles only (no `institute_owner`, no platform roles)
- `ROLE_OPTIONS` — 6 V1 roles only
- `isAdminLike(r)` — checks `admin || super_admin || placement_officer` (no `institute_owner`)
- `isAdmin(role)` — checks `admin || super_admin` (no `institute_owner`)
- `isRole(v)` — validates against 6 V1 roles only
- `isPlacementStaff(role)` — checks `admin || super_admin || placement_officer`
- `PLACEMENT_STAFF_ROLES` — `['admin', 'super_admin', 'placement_officer']`
- `getRoleHomePath(role)` — **PARTIALLY V2-READY** — handles `{platform_role, tenant_role, persona}` objects and includes `platform_owner`, `platform_admin`, `implementation_officer`, `institute_owner`

**Required change:**
- Add `institute_owner` to `ROLE_LABELS`, `ROLE_OPTIONS`, `isAdminLike`, `isAdmin`, `isRole`, `isPlacementStaff`, `PLACEMENT_STAFF_ROLES`
- Add platform roles (`platform_owner`, `platform_admin`, `implementation_officer`) to `isRole` or create separate `isPlatformRole()` validator

### 3. `utils/authUtils.js` — hardcoded V1 permissions

**Current behavior:**
- `BASE_PERMISSIONS` — hardcoded map for 6 V1 roles (`alumni`, `employer`, `admin`, `super_admin`, `student`, `placement_officer`)
- `derivePermissions(role, approvalFlags, isReadOnlyAccount)` — looks up `BASE_PERMISSIONS[role]`
- No `institute_owner` in `BASE_PERMISSIONS`
- No platform roles in `BASE_PERMISSIONS`

**Required change:**
- Replace with `get_my_permissions()` RPC call (returns V2 permissions from `role_permissions` table)
- Keep `BASE_PERMISSIONS` as offline fallback only

### 4. `components/Admin/SuperAdminPanel.js` — 21 references

**Current behavior:**
- Two-person approval workflow for `super_admin` role changes
- MFA (AAL2) enforcement for super_admin role changes
- Calls `request_super_admin_change` / `approve_super_admin_change` RPCs
- Hard-gated to `currentRole === 'super_admin'`

**Required change:**
- Rename to `PlatformRoleManagementPanel.jsx`
- Gate to `platform_owner` / `platform_admin` (not `super_admin`)
- Create separate `TenantRoleManagementPanel.jsx` for `institute_owner` to manage tenant roles

### 5. `routes/AdminRoutes.jsx` — 37 references

**Current behavior:**
- 7 routes gated to `['super_admin']` only (platform-level routes)
- 20+ routes gated to `['admin', 'super_admin']` (tenant-level routes)

**Required change:**
- Platform-level routes → `['platform_owner', 'platform_admin']`
- Tenant-level routes → `['institute_owner', 'super_admin', 'admin']`
- Placement routes → add `institute_owner`

### 6. `components/Founder/FounderCockpit.jsx` — 5 references

**Current behavior:**
- Hard-gated to `currentRole !== 'super_admin'` → access denied

**Required change:**
- Gate to `platform_owner` only

### 7. `utils/supabase.js` — 6 references

**Current behavior:**
- 5 functions marked "super_admin only": `assignTenantEntitlement`, `revokeTenantEntitlement`, `updatePackageFeatureMapping`, `removePackageFeatureMapping`, `createPackage`

**Required change:**
- These are platform-level functions → gate to `platform_owner` / `platform_admin` / `billing_admin`

### 8. `api/privacy.js` — 5 references

**Current behavior:**
- `requireAdminRole()` — checks `admin || super_admin`
- `requireSuperAdmin()` — checks `super_admin` only

**Required change:**
- Split: tenant privacy → `institute_owner` + `super_admin`; platform privacy → `platform_owner`

### 9. `components/Auth/ProtectedRoute.js` — 6 references

**Current behavior:**
- `isSuperAdminOnly` check blocks preview mode
- Admin/super_admin bypass approval checks
- 2FA enforcement for admin/super_admin

**Required change:**
- Add `institute_owner` to approval bypass and 2FA enforcement
- Add `platform_owner` / `platform_admin` to 2FA enforcement

### 10. `components/Admin/PlatformUserManagement.jsx` — 4 references

**Current behavior:**
- `PLATFORM_ROLES = ['admin', 'super_admin']` (hardcoded, wrong)
- `TENANT_ROLES = ['admin', 'coordinator', 'viewer', 'member']` (hardcoded, wrong — `coordinator` doesn't exist)

**Required change:**
- Read from `role_catalog WHERE is_platform_role = true` and `role_catalog WHERE is_tenant_role = true`

## All 90 files (by reference count)

| File | `super_admin` refs |
|---|---|
| `routes/AdminRoutes.jsx` | 37 |
| `components/Admin/SuperAdminPanel.js` | 21 |
| `components/Jobs/JobListingsPage.js` | 14 |
| `utils/roles.js` | 10 |
| `utils/__tests__/roles.test.js` | 10 |
| `contexts/AuthContext.js` | 8 |
| `routes/JobsRoutes.jsx` | 8 |
| `utils/supabase.js` | 6 |
| `utils/changeUserRole.js` | 8 |
| `hooks/useSidebarNavigation.js` | 6 |
| `components/Auth/ProtectedRoute.js` | 6 |
| `api/privacy.js` | 5 |
| `components/Founder/FounderCockpit.jsx` | 5 |
| `components/Founder/personas.config.js` | 22 |
| `components/Admin/AdminSettings.js` | 11 |
| `routes/PlacementRoutes.jsx` | 15 |
| `routes/AlumniRoutes.jsx` | 10 |
| `routes/DashboardRoutes.jsx` | 7 |
| `components/Admin/users/AdminUsersPage.jsx` | 6 |
| `contexts/ViewAsRoleContext.jsx` | 6 |
| `api/groups.js` | 5 |
| `components/Mentorship/AdminMentorApprovals.js` | 5 |
| `components/Groups/CreateGroup.js` | 3 |
| `components/Admin/PlatformUserManagement.jsx` | 4 |
| `components/Groups/GroupDetail.js` | 4 |
| `components/Admin/users/UserTable.jsx` | 3 |
| `components/Admin/users/UserDetailDrawer.jsx` | 3 |
| `components/Admin/PackageBuilder.jsx` | 2 |
| `components/Admin/FeatureCoverageConsole.jsx` | 2 |
| `components/Layout/DevRoleSwitcher.jsx` | 2 |
| `pages/AdminGroupsPage.jsx` | 3 |
| `components/shared/ViewAsRoleSelector.jsx` | 2 |
| `components/Mentorship/MentorshipTabs.jsx` | 2 |
| `components/Layout/Header.js` | 2 |
| `routes/EventsRoutes.jsx` | 2 |
| `routes/GroupsRoutes.jsx` | 2 |
| `routes/ProfileRoutes.jsx` | 1 |
| `navigation/sidebarNav.js` | 1 |
| `components/Mentorship/MentorshipHub.jsx` | 1 |
| `hooks/useFeatureFlag.js` | 1 |
| `routes/MessagingRoutes.jsx` | 1 |
| `components/Layout/V3Sidebar.jsx` | 1 |
| `components/Jobs/PostJob.js` | 1 |
| `components/Jobs/JobDetails.js` | 1 |
| `components/Events/CreateEvent.js` | 1 |
| `components/Admin/FeatureFlagToggle.jsx` | 1 |
| `components/Mentorship/panels/MentorshipProgramsPanel.jsx` | 1 |
| `components/Mentorship/panels/MentorshipHomePanel.jsx` | 1 |
| `components/Admin/ContentApproval.js` | 1 |
| `components/Admin/placement/AdminCompaniesPage.jsx` | 1 |
| `components/Admin/OutcomeEvidenceCenterPage.jsx` | 1 |
| `components/Admin/AppSettings.js` | 1 |
| `components/Admin/EditUserModal.js` | 1 |
| `components/Admin/PaymentVerificationQueue.jsx` | 1 |
| `api/admin.js` | 1 |
| `api/payments.js` | 1 |
| `api/warnings.js` | 1 |
| `api/emailTemplates.js` | 1 |
| `api/news.js` | 1 |
| `api/campaigns.js` | 1 |
| `pages/Settings/NotificationSettings.jsx` | 1 |
| `components/Messages/ChatWindow.js` | 1 |
| `components/Founder/LanguageAdminPanel.jsx` | 1 |
| `components/PWA/PWAMetaManager.jsx` | 1 |
| `components/PWA/__tests__/pwa-manifests.test.js` | 1 |
| `components/Admin/PermissionMatrixViewer.jsx` | 1 |
| `components/shared/ViewAsRoleBanner.jsx` | 1 |
| `pages/SupportReportsDashboard.jsx` | 1 |
| `pages/MyContributionsPage.js` | 1 |
| `pages/AlumniGivingPage.js` | 1 |
| `pages/AlumniGivingItemDetailPage.js` | 1 |
| `pages/GroupsPage.js` | 1 |
| `components/Groups/GroupCampaignsTab.jsx` | 1 |
| `components/Mentorship/MentorshipProgramsPanel.jsx` | 1 |
| `utils/emailService.js` | 1 |
| (10 more files with 1 reference each) | 10 |

## Verification grep commands (for Invariant #7 gates 5-7)

```bash
# Gate 5: 0 Edge Functions authorize through profile.role or is_admin
grep -r "profile.role\|profiles.role\|is_admin\|is_admin_like" supabase/functions/ --include="*.ts" --include="*.js"
# Expected: 0 matches (excluding _shared utilities and comments)

# Gate 6: 0 frontend access decisions read profile.role
grep -r "profile\.role\|profiles\.role" apps/web/src/ --include="*.js" --include="*.jsx" --include="*.ts" --include="*.tsx"
# Expected: 0 matches (excluding types, comments, and display-only references)

# Gate 7: 0 client route grants can bypass backend/RLS permission enforcement
# This requires manual audit of every ProtectedRoute allowRoles array
# to confirm each has a corresponding RLS policy or RPC guard
```
