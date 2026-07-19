# V2 Admin UI + Permission Alignment Report

## 1. Executive Summary

The ForgeCircle V2 tenant-isolation model is built on two role enums:

- **platform_role_enum**: `platform_owner`, `platform_admin`, `implementation_admin`, `support_admin`, `billing_admin`, `auditor`
- **tenant_role_enum**: `tenant_owner`, `tenant_admin`, `placement_admin`, `placement_officer`, `alumni_admin`, `content_moderator`, `employer`, `mentor`, `alumni`, `student`, `member`

The legacy role strings `admin` and `super_admin` are deprecated and the V2 `public.profiles` table **no longer contains a `role` column** (verified against local Postgres). The current Admin UI, route guards, and permission utilities are still hard-coded to the legacy role strings and to `profile.role`. As a result:

1. **No V2 user can access any `/admin/*` route** except by accident (auth metadata fallback), and most `/admin` pages will simply break because they query or filter on `profiles.role`.
2. **Tenant-scoped admin pages never pass `tenant_id`** to Supabase queries, relying entirely on RLS for isolation. Where policies are not aligned with platform roles, platform admins will see no data or the wrong tenant's data.
3. **Role-based UI toggles** (delete buttons, hard-delete actions, super-admin panels, reports tabs) are keyed to `profile.role === 'super_admin'` and therefore silently hide or expose for V2 users.
4. **The `changeUserRole` utility and several admin RPCs** still target the `live` schema / legacy `profiles.role` mechanism and are incompatible with the `platform_memberships` / `tenant_memberships` split.

This report inventories the Admin UI routes, components, legacy role strings, hard-coded role references, missing tenant filters, and the minimum V2 roles each page should require. **No source code was changed** for this report.

---

## 2. Scope & Evidence

- **Local DB inspected**: `127.0.0.1:54322 / postgres / supabase_admin`
- **Enum labels confirmed** from `pg_type`/`pg_enum` for `platform_role_enum` and `tenant_role_enum`.
- **Schema confirmed**: `public.profiles` has `tenant_id`, `lifecycle_status`, `is_deleted`, `default_tenant_id`, but **no `role` column**.
- **Source inspected**:
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/AdminRoutes.jsx`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/PlacementRoutes.jsx`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/**/*.{js,jsx}`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/ProtectedRoute.js`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roles.js`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/authUtils.js`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/changeUserRole.js`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/App.js`
  - `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/TenantContext.js`

---

## 3. Admin Route Inventory

### 3.1 Core admin console (`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/AdminRoutes.jsx`)

All routes below are wrapped with `<ProtectedRoute allowRoles={['admin','super_admin']} requiredPermission="access:all">` and `<AdminGate>` unless noted.

| Route | Component | Current `requiredPermission` / notes |
|-------|-----------|-------------------------------------|
| `/admin/worklist` | `AdminWorklistPage` | `access:all` |
| `/admin/analytics` | `Analytics` | `access:all` |
| `/admin/users` | `AdminUsersPage` | `access:all` |
| `/admin/activity-logs` | `ActivityLogs` | `access:all` (calls `get_activity_logs`) |
| `/admin/settings` | `AdminSettings` | `access:all` (multi-tab; `AdminSettings.js:336-431`) |
| `/admin/invites` | `InviteUsersPageNew` | `access:all` |
| `/admin/csv` | `CSVImportExport` | `access:all` |
| `/admin/profile-template/:discipline` | `ProfileTemplatePreview` | `access:all` |
| `/admin/data-tools` | `DataTools` | `access:all` |
| `/admin/events/:id/feedback` | `EventFeedbackReport` | `access:all` |
| `/admin/mentor-approvals` | `AdminMentorApprovals` | `access:all` |
| `/admin/verify` | `DataVerificationDashboard` | `access:all` |
| `/admin/groups` | `AdminGroupsPage` | `access:all` |
| `/admin/email-templates` | `EmailTemplateManager` | `access:all` |
| `/admin/email-templates/new` | `EmailTemplateEditor` | `access:all` |
| `/admin/email-templates/:id` | `EmailTemplateEditor` | `access:all` |
| `/admin/payments` | `PaymentVerificationQueue` | `access:all` |
| `/admin/campaigns` | `CampaignReviewQueue` | `access:all` |
| `/admin/alumni-giving` | `AdminAlumniGivingPage` | `access:all` |
| `/admin/alumni-giving/verification` | `AdminAlumniGivingPage` | `access:all` |
| `/admin/notifications` | `AdminNotificationAnalytics` | `access:all` |
| `/admin/insights` | `AdminNarrativeCard` | `access:all` |
| `/admin/news` | `AdminNewsPage` | `access:all` |
| `/admin/breach` | `AdminBreachWorkflow` | `access:all` |
| `/admin/super-admin` | `SuperAdminPanel` | `allowRoles=['super_admin']`, `manage_settings` |
| `/admin/platform-users` | `PlatformUserManagement` | `allowRoles=['super_admin']`, `manage_settings` |
| `/admin/feature-coverage` | `FeatureCoverageConsole` | `allowRoles=['super_admin']`, `manage_settings` |
| `/admin/packages` | `PackageManagementConsole` | `allowRoles=['super_admin']`, `manage_settings` |
| `/admin/package-builder` | `PackageBuilder` | `allowRoles=['super_admin']`, `manage_settings` |
| `/admin/reports` | `SupportReportsDashboard` | `access:all` (gated by `content_reports_enabled`) |
| `/admin/messaging` | `<Navigate to="/admin/reports" />` | redirect |
| `/admin/feedback` | `<Navigate to="/admin/reports" />` | redirect |
| `/admin/support` | `AdminSupportQueue` | `allowRoles=['super_admin']` (gated by `support_assistant_enabled`) |
| `/admin/support/:ticketId` | `AdminSupportTicketDetail` | `allowRoles=['super_admin']` |
| `/admin/*` | `AdminCatchAll` | redirect to `/dashboard` |
| `/founder-cockpit` | `FounderCockpit` | `allowRoles=['super_admin']`, `manage_settings` |

### 3.2 Placement admin routes (`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/PlacementRoutes.jsx`)

All placement routes use `allowRoles={['admin','super_admin','placement_officer']}`.

| Route | Component | Required permission |
|-------|-----------|---------------------|
| `/admin/companies` | `AdminCompaniesPage` | `manage:company_crm` |
| `/admin/companies/new` | `AdminCompanyCreatePage` | `manage:company_crm` |
| `/admin/companies/:id` | `AdminCompanyDetailPage` | `manage:company_crm` |
| `/admin/companies/:id/edit` | `AdminCompanyEditPage` | `manage:company_crm` |
| `/admin/placement-drives` | `AdminPlacementDrivesPage` | `manage:placement_drives` |
| `/admin/placement-drives/new` | `AdminPlacementDriveCreatePage` | `manage:placement_drives` |
| `/admin/placement-drives/:id` | `AdminPlacementDriveDetailPage` | `manage:placement_drives` |
| `/admin/placement-drives/:id/edit` | `AdminPlacementDriveEditPage` | `manage:placement_drives` |
| `/admin/placement-drives/:id/jobs/new` | `AdminPlacementDriveCreateJobPage` | `manage:placement_drives` |
| `/admin/placement-drives/:id/link-jobs` | `AdminPlacementDriveLinkJobsPage` | `manage:placement_drives` |
| `/admin/placement-reports/:id` | `AdminPlacementReportsPage` | `view:placement_reports` |
| `/admin/placement-referrals` | `AdminReferralImpactPage` | `manage:placement_drives` |
| `/admin/placement-audit-trail` | `AdminPlacementAuditTrailPage` | `view:placement_reports` |
| `/admin/outcomes` | `OutcomeEvidenceCenterPage` | `view:placement_reports` (tier bypass) |
| `/admin/placement-drives/:id/eligibility` | `DriveTabRedirect` | redirect |
| `/admin/placement-drives/:id/applicants` | `DriveTabRedirect` | redirect |
| `/admin/placement-drives/:id/interviews` | `DriveTabRedirect` | redirect |
| `/admin/placement-drives/:id/offers` | `DriveTabRedirect` | redirect |
| `/admin/placement-drives/:id/reports` | `DriveTabRedirect` | redirect |

### 3.3 Institution route (`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/App.js:165`)

| Route | Component | Guard |
|-------|-----------|-------|
| `/admin/institution` | `InstitutionAdminPage` | **None** (not wrapped in `ProtectedRoute`). Internal check only verifies `user` exists and `tenant` is set. |

---

## 4. Role Matrix (Route → Minimum V2 Role)

**Legend**: `tenant` = any tenant-scoped admin role for the current tenant; `platform` = any platform-scoped role. Where a page is split by tab, the most restrictive tenant role is shown and the platform role is the global fallback.

| Route / Page | Minimum tenant role | Minimum platform role | Notes |
|--------------|---------------------|-----------------------|-------|
| `/admin/institution` | `tenant_owner` / `tenant_admin` | `platform_admin` | Institution self-serve page. No role guard. |
| `/admin/worklist` | `tenant_admin` | `platform_admin` | Work queue for approvals. |
| `/admin/analytics` | `tenant_admin` / `alumni_admin` | `platform_admin` | Cross-tenant analytics should be platform-only. |
| `/admin/users` | `tenant_admin` | `platform_admin` | User management per tenant. |
| `/admin/activity-logs` | `tenant_admin` | `platform_admin` / `auditor` | Audit logs; auditor read-only. |
| `/admin/settings` | `tenant_admin` (Content/News/Email/Mentors/Users tabs) | `platform_owner` / `platform_admin` (System/App/Super tabs) | Tab-level gating required. |
| `/admin/invites` | `tenant_admin` | `platform_admin` | Invite users into tenant. |
| `/admin/csv` | `tenant_admin` | `platform_admin` | Bulk import/export. |
| `/admin/profile-template/:discipline` | `tenant_admin` / `content_moderator` | `platform_admin` | Profile template preview. |
| `/admin/data-tools` | `tenant_admin` | `platform_admin` / `implementation_admin` | Data validation & integrity. |
| `/admin/events/:id/feedback` | `tenant_admin` / `content_moderator` | `platform_admin` | Event feedback per tenant. |
| `/admin/mentor-approvals` | `tenant_admin` / `alumni_admin` | `platform_admin` | Mentor approvals. |
| `/admin/verify` | `tenant_admin` | `platform_admin` / `implementation_admin` | Data verification dashboard. |
| `/admin/groups` | `tenant_admin` / `content_moderator` | `platform_admin` | Group moderation. |
| `/admin/email-templates` | `tenant_admin` / `content_moderator` | `platform_admin` | Tenant-branded email templates. |
| `/admin/payments` | `tenant_owner` | `billing_admin` / `platform_admin` | Payment verification. |
| `/admin/campaigns` | `tenant_admin` / `alumni_admin` | `platform_admin` | Campaign review. |
| `/admin/alumni-giving` | `tenant_admin` / `alumni_admin` | `platform_admin` | Alumni giving / contributions. |
| `/admin/notifications` | `tenant_admin` | `platform_admin` | Notification analytics. |
| `/admin/insights` | `tenant_admin` / `alumni_admin` | `platform_admin` | Institutional insights. |
| `/admin/news` | `tenant_admin` / `content_moderator` | `platform_admin` | News / announcements. |
| `/admin/breach` | `tenant_owner` | `platform_owner` / `platform_admin` / `support_admin` | Breach workflow; sensitive. |
| `/admin/reports` | `tenant_admin` | `platform_admin` / `support_admin` / `auditor` | Content / messaging reports. |
| `/admin/support` | — | `support_admin` with active session, or `platform_admin` | Support ticket queue. |
| `/admin/support/:ticketId` | — | `support_admin` with active session, or `platform_admin` | Support ticket detail. |
| `/admin/super-admin` | — | `platform_owner` / `platform_admin` | Role / access control. |
| `/admin/platform-users` | — | `platform_owner` / `platform_admin` | Add / remove platform users and tenant memberships. |
| `/admin/feature-coverage` | — | `platform_owner` / `platform_admin` | Feature catalog. |
| `/admin/packages` | — | `platform_owner` / `platform_admin` (read: `billing_admin`) | Package / entitlement management. |
| `/admin/package-builder` | — | `platform_owner` / `platform_admin` | Build packages. |
| `/founder-cockpit` | — | `platform_owner` | Internal founder QA tool. |
| `/admin/companies` and sub-routes | `placement_admin` / `placement_officer` | `platform_admin` | CRM for placement drives. |
| `/admin/placement-drives` and sub-routes | `placement_admin` / `placement_officer` | `platform_admin` | Placement drive management. |
| `/admin/placement-reports/:id` | `placement_admin` / `placement_officer` | `platform_admin` | Placement reports. |
| `/admin/placement-referrals` | `placement_admin` / `placement_officer` | `platform_admin` | Referral impact. |
| `/admin/placement-audit-trail` | `placement_admin` / `placement_officer` / `auditor` | `platform_admin` | Audit trail. |
| `/admin/outcomes` | `placement_admin` / `placement_officer` / `alumni_admin` | `platform_admin` | Outcome evidence center. |

---

## 5. Legacy Role String Inventory & Replacement Mapping

### 5.1 `profiles.role` is removed

The V2 `public.profiles` table has **no `role` column**. Any code that reads `profile.role`, filters `.eq('role', ...)` on `profiles`, or selects `role` from `profiles` is broken.

Affected patterns:

| File | Lines | Legacy pattern | Evidence / V2 replacement |
|------|-------|----------------|---------------------------|
| `contexts/AuthContext.js` | 962-974 | `getUserRole()` falls back to `profile.role` and `user.user_metadata.role` | Resolve effective role from `platform_memberships` + `tenant_memberships` for the current tenant (`current_tenant_id()`). |
| `components/Admin/SuperAdminPanel.js` | 31-34, 84-87 | `supabase.from('profiles').select('..., role').or('role.eq.admin,role.eq.super_admin')` | Query `platform_memberships` and `tenant_memberships` joined to `profiles`. |
| `components/Admin/AdminSettings.js` | 144-148, 198-201 | Same `profiles.role` filter | Join `platform_memberships` / `tenant_memberships`. |
| `components/Admin/PlatformUserManagement.jsx` | 44-48, 90-94 | `supabase.from('profiles').select('..., role')` and `.eq('email', ...)` | Use `auth.users` email + membership tables; `profiles` no longer has role. |
| `components/Admin/AdminUsersPage.jsx` | 40-42, 77, 119-120, 879 | `role === 'super_admin'`, `filters.role === 'admin'`, `u.role` | Use `tenant_memberships.role` / `platform_memberships.role`; update filter values to V2 enum labels. |
| `components/Admin/AdminNarrativeCard.jsx` | 115-120 | `.eq('role', 'alumni')`, `.eq('role', 'student')` on `profiles` | Join `tenant_memberships` or use `tenant_memberships.role`. |
| `components/Admin/users/UserTable.jsx` | 17-24, 30-31, 46-47 | Hard-coded legacy role labels and badge classes | Update `ROLE_LABELS` and `getRoleBadgeClass` to V2 roles. |
| `components/Admin/users/UserDetailDrawer.jsx` | 8-16, 20-21, 41-42 | Same legacy role labels | Same replacement. |
| `components/Admin/users/UserFiltersBar.jsx` | 5-12 | `ROLE_OPTIONS` with legacy values | Replace with V2 role values. |
| `components/Admin/AdminNotificationAnalytics.jsx` | 63 | `profile.role !== 'admin' && profile.role !== 'super_admin'` | Use membership roles or `isAdminLike()` / `isTenantAdmin()`. |
| `components/Admin/ContentApproval.js` | 58 | `profile?.role === 'super_admin'` | Use platform / tenant admin helper. |
| `utils/changeUserRole.js` | 4, 38-44, 59 | `ALLOWED_ROLES` legacy and `.eq('role','super_admin')` | Manage memberships via V2 RPCs (`add_tenant_member`, `add_platform_membership` etc.). |

### 5.2 Route guards still use `admin` / `super_admin`

| File | Lines | Legacy strings | V2 replacement |
|------|-------|----------------|----------------|
| `routes/AdminRoutes.jsx` | 91-119 | `allowRoles={['admin', 'super_admin']}` | Replace with permission slugs (`access:all`, `manage:tenant`, etc.) or `isAdminLike()` that understands V2. |
| `routes/AdminRoutes.jsx` | 113-117 | `allowRoles={['super_admin']}` | `platform_owner` / `platform_admin` permission check. |
| `routes/AdminRoutes.jsx` | 142-143, 157 | `allowRoles={['super_admin']}` | `support_admin` with session, or `platform_owner` / `platform_admin`. |
| `routes/PlacementRoutes.jsx` | 61-85 | `allowRoles={['admin','super_admin','placement_officer']}` | `placement_admin` / `placement_officer` or `isAdminLike()`. |
| `components/Admin/AdminGate.js` | 14-16 | `role === 'admin' \|\| role === 'super_admin'` | Replace with `isAdminLike()` that includes V2 tenant / platform admin roles. |
| `components/Auth/ProtectedRoute.js` | 11, 67-68, 87-88 | `isSuperAdminOnly`, `allowRoles=['admin','super_admin']`, `effectiveRole !== 'super_admin'` | Use permission-based checks and V2 role helpers. |
| `App.js` | 87-88, 107 | `profile?.role` / `user?.user_metadata?.role` | Resolve from memberships; `getRoleHomePath` must support V2. |
| `utils/roles.js` | 4-58 | `ROLE_LABELS`, `ROLE_OPTIONS`, `isAdminLike`, `isAdmin`, `isPlacementStaff` all use legacy strings | Update to V2 enums and helpers: `isPlatformAdmin`, `isTenantAdmin`, `isPlacementAdminOrOfficer`. |
| `utils/authUtils.js` | 71-140 | `BASE_PERMISSIONS` keyed by `admin`, `super_admin`, `placement_officer` | Re-key with V2 roles or move to permission matrix. |

### 5.3 Hard-coded `user.role` / `getUserRole()` string comparisons in components

| File | Lines | Issue | V2 fix |
|------|-------|-------|--------|
| `components/Admin/SuperAdminPanel.js` | 38, 52-53, 147-218, 242-245 | `currentRole === 'super_admin'`, `role === 'super_admin'`, `role === 'admin'` comparisons | Check `platform_memberships.role IN ('platform_owner','platform_admin')`. |
| `components/Admin/AdminSettings.js` | 38, 165-166, 292-296, 333, 343, 420, 428 | `isSuperAdmin = getUserRole() === 'super_admin'`, `allowedRoles: ['admin','super_admin']` | Use `isPlatformAdmin()` / `isTenantAdmin()`; tab-level permission gating. |
| `components/Admin/PlatformUserManagement.jsx` | 9-17, 30-38 | `PLATFORM_ROLES` and `TENANT_ROLES` arrays use legacy `admin`/`super_admin`/`coordinator`/`viewer` | Replace with `platform_role_enum` and `tenant_role_enum`. |
| `components/Admin/FeatureCoverageConsole.jsx` | 193, 230-242 | `currentRole === 'super_admin'` | `isPlatformAdmin()`. |
| `components/Admin/PackageBuilder.jsx` | 48, 62, 78 | `currentRole === 'super_admin'` | `isPlatformAdmin()`. |
| `components/Admin/PackageManagementConsole.jsx` | 71, 85 | Same | Same. |
| `components/Admin/AppSettings.js` | 18-24, 104, 166 | `isSuperAdmin = getUserRole() === 'super_admin'` | `isPlatformAdmin()`. |
| `components/Admin/PaymentVerificationQueue.jsx` | 24-25 | `canAccess = isAdmin \|\| userRole === 'admin' \|\| userRole === 'super_admin'` | `isTenantAdmin() \|\| isBillingAdmin() \|\| isPlatformAdmin()`. |
| `components/Admin/CampaignReviewQueue.jsx` | 36-38 | Same hard-coded string check | `isTenantAdmin() \|\| isAlumniAdmin() \|\| isPlatformAdmin()`. |
| `components/Admin/CampaignContributionQueue.jsx` | 8-10 | Same | Same. |
| `components/Admin/DataTools.jsx` | 72, 83 | `const { isAdmin } = useAuth()` and early deny | `isAdminLike()` using V2 roles. |
| `components/Admin/CSVImportExport.js` | 74, 103, 547 | Same `isAdmin` usage | `isTenantAdmin() \|\| isPlatformAdmin()`. |
| `components/Admin/CSVExport.js` | 118, 228 | Same `isAdmin` usage | Same. |
| `components/Admin/OutcomeEvidenceCenterPage.jsx` | 290 | `canViewLeadership = userRole === 'admin' \|\| userRole === 'super_admin'` | `isTenantAdmin() \|\| isPlatformAdmin()`. |
| `components/Admin/AdminUsersPage.jsx` | 40-42 | `canHardDelete`/`canPurge`/`canSoftDelete` keyed to legacy role | Use platform ownership / tenant admin permissions. |
| `components/Admin/InviteUsersPageNew.jsx` | 25-29, 57-59 | `INVITE_ROLES` = placement_officer / admin / super_admin | Use V2 `tenant_role_enum` and `platform_role_enum` values. |
| `components/Admin/EditUserModal.js` | 9-17 | `BASE_ROLES` / `ALL_ROLES` legacy | V2 role lists with permission-aware filtering. |
| `components/Admin/PermissionMatrixViewer.jsx` | 12-18 | `ALL_ROLES` legacy array | V2 `platform_role_enum` + `tenant_role_enum`. |
| `components/Admin/PreviewWrapper.jsx` | 11-16 | Mock profile `role: 'super_admin'` | Update to `platform_owner` or remove mock. |

### 5.4 Permission checks against `tenant_memberships` / `platform_memberships`

Only **one** Admin UI component currently references `tenant_memberships`, and it still mixes legacy `profiles.role` logic:

| File | Lines | Evidence |
|------|-------|----------|
| `components/Admin/PlatformUserManagement.jsx` | 61-66 | `.from('tenant_memberships').select('id, user_id, tenant_id, role, tenants(name, slug)').in('user_id', userIds)` |
| `components/Admin/PlatformUserManagement.jsx` | 145-152 | `supabase.rpc('add_tenant_member', {...})` with `p_role: addMember.role` where `role` default is `'admin'` (legacy). |
| `components/Admin/PlatformUserManagement.jsx` | 162-178 | `supabase.rpc('remove_tenant_member', {...})` |
| `pages/InstitutionAdminPage.jsx` | 22-31 | `supabase.from('tenant_memberships').select(...).eq('tenant_id', tenant.id)` — **correctly tenant-scoped**, but no role check is performed at route level. |

No component reads `platform_memberships` directly except via `profiles.role` fallbacks.

---

## 6. Permission Gaps Table (P0 / P1 / P2)

### 6.1 P0 — Access control is broken or data can leak across tenants

| # | Gap | File(s) / Line(s) | Why it is P0 |
|---|-----|-------------------|--------------|
| P0-1 | `public.profiles` has no `role` column, but the entire Admin UI and `AuthContext.getUserRole()` depend on it. | `contexts/AuthContext.js:962-974`; `components/Admin/SuperAdminPanel.js`; `components/Admin/AdminSettings.js`; `components/Admin/AdminNarrativeCard.jsx:115-120`; `utils/changeUserRole.js` | `getUserRole()` will return `'alumni'` for every V2 user; no admin route can be reached legitimately. |
| P0-2 | `ProtectedRoute` and `AdminRoutes` only accept legacy `admin`/`super_admin`. | `routes/AdminRoutes.jsx:91-119`; `routes/PlacementRoutes.jsx:61-85`; `components/Auth/ProtectedRoute.js:67-88`; `components/Admin/AdminGate.js:14-16` | V2 `platform_owner`, `tenant_admin`, `placement_admin`, etc. are denied or sent to `/access-denied`. |
| P0-3 | `DataVerificationDashboard` has **no role guard** and queries `jobs`, `job_applications`, `companies` without `tenant_id`. | `components/Admin/DataVerificationDashboard.jsx:50-53` | Any authenticated user reaching this page can load 200 rows of cross-tenant data (RLS is the only backstop, and the page is meant for admins). |
| P0-4 | `CSVExport` runs `.from(tableName).select('*')` with no tenant filter for arbitrary table names. | `components/Admin/CSVExport.js:135-137` | Tenant-scoped tables can be dumped cross-tenant if RLS is misconfigured; UI does not enforce tenant filter. |
| P0-5 | `CSVImportExport` queries `csv_import_history` / `import_batches` and arbitrary `tableName` without `tenant_id`. | `components/Admin/CSVImportExport.js:129-132, 438-440` | Import/export history and dry-run preview can leak across tenants. |
| P0-6 | `AdminNarrativeCard` filters `profiles` by `.eq('role','alumni')` / `.eq('role','student')` (column removed) and counts `jobs`/`events` without `tenant_id`. | `components/Admin/AdminNarrativeCard.jsx:115-120` | Will always return zero alumni/student counts and will aggregate cross-tenant event/job totals. |
| P0-7 | `ContentApproval` loads `jobs`, `events`, `groups`, `content_approvals` without `tenant_id`. | `components/Admin/ContentApproval.js:63-90` | Content queues will show all tenants; delete buttons depend on `profile.role === 'super_admin'`. |
| P0-8 | `EventFeedbackReport` queries `events`, `event_feedback`, `event_attendees`, `event_rsvps` only by `event_id`, no `tenant_id`. | `components/Admin/EventFeedbackReport.js:18-69` | Leaks event feedback if an admin guesses an `event_id` and RLS does not block. |
| P0-9 | `Analytics` counts `event_attendees` and `events` globally. | `components/Admin/Analytics.js:223-232` | Cross-tenant analytics without tenant filter. |
| P0-10 | `PaymentVerificationQueue` loads all `events` with `has_cost=true` globally. | `components/Admin/PaymentVerificationQueue.jsx:35-39` | Payment queue spans tenants. |
| P0-11 | `changeUserRole` uses `profiles.role` and `safe_change_user_role` RPC, which is in the `live` schema and not updated for V2. | `utils/changeUserRole.js:4-62` | Cannot assign V2 platform/tenant roles; will fail or corrupt data. |
| P0-12 | `AdminUsersPage` and API call legacy RPCs `admin_list_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_count_profiles_for_approval`. | `api/adminUsers.js:28-68`; `components/Admin/users/AdminUsersPage.jsx:93-99` | These RPCs reside in `live` schema and are not in `public` (verified). Will fail or bypass tenant policies. |
| P0-13 | `AdminGate` denies everyone except legacy `admin`/`super_admin`. | `components/Admin/AdminGate.js:14-16` | V2 tenant admins never see the admin console even if `ProtectedRoute` is fixed. |
| P0-14 | `isAdminLike` in `utils/roles.js` and `AuthContext` does **not** include V2 tenant/platform admin roles, while the DB `is_admin_like()` function does. | `utils/roles.js:30`; `contexts/AuthContext.js:981-982` | Approval/onboarding bypass is inconsistent; tenant admins are treated as regular users. |

### 6.2 P1 — UI/permission mismatches that break the experience or hide controls

| # | Gap | File(s) / Line(s) | Recommended fix |
|---|-----|-------------------|-----------------|
| P1-1 | `AdminSettings` tabs use `allowedRoles: ['admin','super_admin']` and hide tabs only by `superAdminOnly` boolean; `hasPermission` still uses legacy `BASE_PERMISSIONS`. | `components/Admin/AdminSettings.js:336-431` | Replace `allowedRoles` / `superAdminOnly` with V2 permission/role helpers; derive per tab. |
| P1-2 | `OutcomeEvidenceCenterPage` leadership tab is gated with legacy `admin`/`super_admin`. | `components/Admin/OutcomeEvidenceCenterPage.jsx:290` | Use `isTenantAdmin() \|\| isPlatformAdmin()`. |
| P1-3 | `PaymentVerificationQueue`, `CampaignReviewQueue`, `CampaignContributionQueue`, `DataTools`, `CSVImportExport`, `CSVExport` all use `isAdmin` boolean or hard-coded legacy role strings. | `components/Admin/PaymentVerificationQueue.jsx:24-25`; `CampaignReviewQueue.jsx:36-38`; `CampaignContributionQueue.jsx:8-10`; `DataTools.jsx:72,83`; `CSVImportExport.js:74,547`; `CSVExport.js:118,228` | Replace with V2 role/permission checks. |
| P1-4 | `ContentApproval` delete buttons hidden by `profile?.role === 'super_admin'`. | `components/Admin/ContentApproval.js:58, 278, 311` | Use `isPlatformAdmin() \|\| isTenantAdmin()` for delete; content moderator should approve/reject only. |
| P1-5 | `SuperAdminPanel` last-super-admin guard counts `profiles` by `role='super_admin'` (column removed). | `components/Admin/SuperAdminPanel.js:31-34, 163-164` | Count `platform_memberships` with `role='platform_owner'` and enforce ownership-transfer flow. |
| P1-6 | `AdminUsersPage` hard-delete / purge / soft-delete gating uses legacy role. | `components/Admin/users/AdminUsersPage.jsx:40-42` | Use platform admin for hard delete, tenant admin for soft delete. |
| P1-7 | `EditUserModal`, `UserTable`, `UserDetailDrawer`, `UserFiltersBar` all display/assign legacy roles. | `components/Admin/users/*` | Update to V2 role labels, badges, and filter options. |
| P1-8 | `PermissionMatrixViewer` role list and `BASE_PERMISSIONS` are legacy. | `components/Admin/PermissionMatrixViewer.jsx:12-18`; `utils/authUtils.js:71-140` | Regenerate matrix from V2 roles and permission catalog. |
| P1-9 | `InviteUsersPageNew` invite role dropdown only offers `placement_officer`, `admin`, `super_admin`. | `components/Admin/InviteUsersPageNew.jsx:25-29` | Use V2 platform/tenant role enums. |
| P1-10 | `FeatureCoverageConsole`, `PackageBuilder`, `PackageManagementConsole` gate by `getUserRole() === 'super_admin'`. | `components/Admin/FeatureCoverageConsole.jsx:193`; `PackageBuilder.jsx:48`; `PackageManagementConsole.jsx:71` | Use `isPlatformAdmin()`. |
| P1-11 | `AppSettings` page checks `getUserRole() === 'super_admin'`. | `components/Admin/AppSettings.js:18, 166` | Use `isPlatformAdmin()`. |
| P1-12 | `AdminNotificationAnalytics` denies all V2 users because `profile.role` no longer exists. | `components/Admin/AdminNotificationAnalytics.jsx:63` | Use membership-based check. |

### 6.3 P2 — Cleanup / guardrails

| # | Gap | File(s) / Line(s) | Recommended fix |
|---|-----|-------------------|-----------------|
| P2-1 | `routes/AdminRoutes.jsx` still wraps `/admin/super-admin` and `/admin/platform-users` with `AdminGate`, which permits legacy `admin` and then shows an access-denied UI. | `routes/AdminRoutes.jsx:113-114`; `components/Admin/AdminGate.js:14-16` | Remove `AdminGate` for platform-only routes or make `AdminGate` permission-aware. |
| P2-2 | `PreviewWrapper.jsx` mock role is `super_admin`. | `components/Admin/PreviewWrapper.jsx:11-16` | Use `platform_owner` mock or delete preview. |
| P2-3 | `App.js` login redirect uses legacy `getRoleHomePath`. | `App.js:87-88,107` | Update `utils/roles.js:getRoleHomePath` to V2 role mapping. |
| P2-4 | `PublicRoutes` redirects `/admin/*` to `/login` — consistent, but admin catch-all already handles auth. | `routes/PublicRoutes.jsx:52` | Keep; not a security issue. |
| P2-5 | `InstitutionAdminPage` has no `ProtectedRoute` wrapper. | `App.js:165` | Wrap in `ProtectedRoute` requiring `tenant_owner` / `tenant_admin` / `platform_admin`. |

---

## 7. Missing Tenant-ID Filters in Admin Queries

The following Admin UI components query tenant-scoped tables but do **not** append `.eq('tenant_id', currentTenant.id)`. Tenant isolation currently depends entirely on RLS. For defense in depth and to avoid RLS bypass bugs, every admin query against a table that has `tenant_id` should include it.

| Component | Query lines | Tables queried | Missing `tenant_id` filter? |
|-----------|-------------|----------------|---------------------------|
| `AdminNarrativeCard.jsx` | 115-120 | `profiles`, `jobs`, `events` | Yes |
| `Analytics.js` | 223-232 | `event_attendees`, `events` | Yes |
| `ContentApproval.js` | 63-90 | `jobs`, `events`, `groups`, `content_approvals` | Yes |
| `CSVExport.js` | 135-137 | user-selected `tableName` | Yes (uses `select('*')`) |
| `CSVImportExport.js` | 129-132, 438-440 | `csv_import_history`, user-selected `tableName` | Yes |
| `DataVerificationDashboard.jsx` | 50-53 | `jobs`, `job_applications`, `companies` | Yes |
| `EventFeedbackReport.js` | 18-69 | `events`, `event_feedback`, `event_attendees`, `event_rsvps` | Yes (filters only by `event_id`) |
| `PaymentVerificationQueue.jsx` | 35-39 | `events` | Yes |
| `PlatformUserManagement.jsx` | 44-48, 90-94 | `profiles` | Yes (uses `profiles` which has `tenant_id` but no filter) |
| `SuperAdminPanel.js` | 31-34, 84-87 | `profiles` | Yes |
| `AdminSettings.js` | 144-148, 198-201 | `profiles` | Yes |
| `AdminUsersPage.jsx` (via hook) | `api/adminUsers.js:28-68` | `admin_list_profiles_for_approval` RPC | RPC must enforce tenant; UI passes no `tenant_id` |
| `InstitutionAdminPage.jsx` | 22-31 | `tenant_memberships`, `tenant_invitations` | **No** — correctly filters `tenant_id` |

### 7.1 Why the `profiles` role queries are already broken

`components/Admin/SuperAdminPanel.js:31-34` and `AdminSettings.js:144-148` execute:

```js
supabase.from('profiles')
  .select('id, first_name, last_name, email, role')
  .or('role.eq.admin,role.eq.super_admin')
```

Because `public.profiles` has **no `role` column**, this query will error with `column profiles.role does not exist`. The `or` filter also will fail. This is a **P0 runtime blocker** for every admin users / super-admin page.

---

## 8. Missing Role-Gated UI Elements (Platform vs Tenant)

Several pages allow a broader route guard but then hide/show dangerous actions based on legacy role checks, which will be wrong for V2.

| Component | Legacy gate | Effect in V2 | Recommended fix |
|-----------|-------------|--------------|-----------------|
| `SuperAdminPanel.js` | `profile.role === 'super_admin'` + `currentRole === 'super_admin'` | `platform_admin` / `platform_owner` sees access-denied UI even if route allows it. | Gate route to `isPlatformAdmin()` and remove inner denial. |
| `AdminSettings.js` Reports tab | `hasPermission('access:all')` only | `tenant_admin` may not have `access:all` if `BASE_PERMISSIONS` is V2-empty; tab missing. | Use `isTenantAdmin() \|\| isPlatformAdmin()`. |
| `AdminSettings.js` App Settings / Super Admin tabs | `allowedRoles: ['super_admin']` | `platform_owner` / `platform_admin` cannot see tabs. | Use `isPlatformAdmin()`. |
| `AdminUsersPage.jsx` | `canHardDelete = role === 'super_admin'`, `canPurge = role === 'super_admin'`, `canSoftDelete = role === 'admin' \|\| role === 'super_admin'` | `tenant_admin` cannot soft-delete; `platform_owner` cannot hard-delete. | `canHardDelete = isPlatformOwner()`, `canPurge = isPlatformAdmin()`, `canSoftDelete = isTenantAdmin()`. |
| `ContentApproval.js` | Delete button only for `profile.role === 'super_admin'` | `platform_owner` cannot delete; `tenant_admin` might see delete if `profile.role` accidentally matches. | Delete = `isPlatformAdmin() \|\| isTenantAdmin()`; approve/reject = `content_moderator` +. |
| `OutcomeEvidenceCenterPage.jsx` | `canViewLeadership = userRole === 'admin' \|\| userRole === 'super_admin'` | `tenant_admin` / `placement_admin` cannot see leadership tab. | Use `isTenantAdmin() \|\| isPlatformAdmin()`. |
| `PaymentVerificationQueue.jsx` | `isAdmin \|\| userRole === 'admin' \|\| userRole === 'super_admin'` | `billing_admin` / `tenant_owner` denied. | `isBillingAdmin() \|\| isTenantOwner() \|\| isPlatformAdmin()`. |
| `CampaignReviewQueue.jsx` / `CampaignContributionQueue.jsx` | same | `alumni_admin` / `tenant_admin` denied. | `isTenantAdmin() \|\| isAlumniAdmin() \|\| isPlatformAdmin()`. |
| `CSVImportExport.js` / `CSVExport.js` / `DataTools.jsx` | `isAdmin` boolean from `useAuth()` | `tenant_admin` / `platform_admin` denied depending on legacy `isAdmin`. | `isTenantAdmin() \|\| isPlatformAdmin()`. |
| `AdminNotificationAnalytics.jsx` | `profile.role !== 'admin' && profile.role !== 'super_admin'` | Always denies because `profile.role` is undefined. | `isTenantAdmin() \|\| isPlatformAdmin()`. |
| `PermissionMatrixViewer.jsx` | Entire matrix keyed to legacy `ALL_ROLES` | V2 roles absent, matrix is misleading. | Regenerate from V2 enums + permissions. |

---

## 9. Recommended UI / RLS Changes

### 9.1 High-priority UI changes

1. **Rebuild `AuthContext` role resolution**
   - Source of truth: `public.platform_memberships` for platform-wide role and `public.tenant_memberships` for the current tenant (`current_tenant_id()`).
   - `getUserRole()` should return an object or a normalized effective role, e.g. `{ platformRole, tenantRole, effectiveRole }`.
   - Stop reading `profile.role` and stop validating against legacy strings in `isRole`.

2. **Update `utils/roles.js` and `utils/authUtils.js`**
   - Add `isPlatformAdmin()`, `isPlatformOwner()`, `isTenantAdmin()`, `isTenantOwner()`, `isPlacementAdminOrOfficer()`, `isBillingAdmin()`, `isAuditor()`, `isSupportAdmin()`.
   - Re-key `BASE_PERMISSIONS` by V2 roles or move to a permission table and load it from `feature_role_permissions` / `module_catalog`.

3. **Replace route guards**
   - `AdminGate.js`: gate by `isAdminLike()` (V2-aware) and membership checks.
   - `ProtectedRoute.js`: deprecate `allowRoles` string arrays; use `requiredPermission` plus `getEffectivePermissions()`. Where explicit role lists are needed, use V2 enums.
   - `routes/AdminRoutes.jsx` / `routes/PlacementRoutes.jsx`: replace `allowRoles={['admin','super_admin']}` with permission strings and V2 role helpers.

4. **Add `tenant_id` to every admin query**
   - Use `useTenant()` to get `currentTenant.id` and append `.eq('tenant_id', currentTenant.id)` to all `profiles`, `events`, `jobs`, `groups`, `companies`, `csv_import_history`, `import_batches` queries.
   - For platform-wide pages (`/admin/platform-users`, `/admin/super-admin`), platform admins may omit the tenant filter but should still be isolated by policy.

5. **Fix admin user grid and role management**
   - `AdminUsersPage.jsx`, `UserTable.jsx`, `UserDetailDrawer.jsx`, `UserFiltersBar.jsx`: update role labels, badges, filter values, and `EditUserModal` options to V2 enums.
   - `changeUserRole.js`: stop using `profiles.role` and `safe_change_user_role`. Manage `platform_memberships` and `tenant_memberships` via dedicated RPCs or direct inserts with RLS.
   - `SuperAdminPanel.js` / `AdminSettings.js`: query memberships, not `profiles.role`.

6. **Fix component-level permission gates**
   - Replace `isAdmin`, `userRole === 'super_admin'`, `profile.role === 'super_admin'` with V2 helpers in every component listed in Sections 5 and 8.
   - `DataVerificationDashboard.jsx`: add a role guard and `tenant_id` filters.

### 9.2 RLS / backend alignment

1. **Ensure `platform_memberships` grants are respected**
   - `public.profiles` RLS policies (`profiles_select_own_or_admin`, `profiles_baseline_restrictive`) use `is_tenant_admin()` and `fc_tenant_visible()`. They do **not** explicitly allow `is_platform_admin()` / `is_platform_owner()`. Platform admins cannot currently read cross-tenant profiles unless `is_admin_like()` is folded into the policies.

2. **Ensure admin RPCs exist in `public` and are tenant-aware**
   - The frontend calls `safe_change_user_role`, `admin_list_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_count_profiles_for_approval`, `get_notification_analytics`, `export_admin_metrics`, `get_rsvp_rate`, `get_event_satisfaction`, `add_tenant_member`, `remove_tenant_member`.
   - Verified: these functions exist in the `live` schema but **not in `public`** (or do not exist). Either migrate them to `public` with V2 semantics or update frontend calls.

3. **Add `tenant_id` to every tenant-scoped table and ensure RLS policies use it**
   - Tables already have `tenant_id`: `profiles`, `events`, `jobs`, `groups`, `companies`, `csv_import_history`, `import_batches`, `support_tickets`.
   - `event_feedback`, `event_attendees`, `event_rsvps`, `job_applications`, `content_approvals` should be tenant-isolated via their parent (`events`, `jobs`, `groups`) and RLS; add `tenant_id` or policy joins to prevent cross-tenant leakage.

4. **Support session model for `support_admin`**
   - `/admin/support` should require an approved, non-expired `support_access_sessions` row. The `is_admin_like()` DB helper already checks `fc_has_active_support_access(tenant_id, ...)`; route guards should mirror this.

5. **Permissions table**
   - Replace `BASE_PERMISSIONS` with a seeded `feature_role_permissions` matrix that maps V2 roles to permission slugs, then load it at auth init.

---

## 10. Rollback Notes

- **No code changes were made** in this Stage 12 pass. This report is evidence-only.
- If the recommended fixes are applied, the highest-risk reverts are in:
  - `contexts/AuthContext.js` (role resolution)
  - `utils/roles.js` and `utils/authUtils.js` (permission helpers and `BASE_PERMISSIONS`)
  - `components/Auth/ProtectedRoute.js` and `components/Admin/AdminGate.js` (route guards)
  - `routes/AdminRoutes.jsx` and `routes/PlacementRoutes.jsx`
- The repo has backup branches/tags per `AGENTS.md`: `backup/pre-monorepo-2026-07-08` and `backup/legacy-ui-complete-2026-07-08`. A full revert can be performed by checking out those backups or reverting the specific files listed in this report.
- Do **not** run the V2 data-migration stubs (`generate_v2_migration_stubs.py`) against production until the UI role mapping is updated; otherwise admin users will be created with V2 memberships but the UI will not recognize them.

---

## 11. Summary for Handoff

### Concise P0 permission leaks

1. **The entire admin console is unreachable**: `public.profiles` no longer has a `role` column, but `AuthContext`, `ProtectedRoute`, `AdminGate`, and every admin route rely on `profile.role` or legacy `admin`/`super_admin` strings.
2. **All admin data queries leak (or fail) across tenants**: `DataVerificationDashboard`, `CSVExport`, `CSVImportExport`, `AdminNarrativeCard`, `ContentApproval`, `EventFeedbackReport`, `Analytics`, and `PaymentVerificationQueue` query tenant-scoped tables without `tenant_id` and/or rely on `profiles.role` filters that cannot execute.
3. **Role-assignment utilities are broken**: `changeUserRole.js` and `SuperAdminPanel` still target `profiles.role` and legacy RPCs (`safe_change_user_role`, `add_tenant_member` etc.) in the `live` schema.
4. **No V2 role is recognized by the UI**: `utils/roles.js`, `BASE_PERMISSIONS`, `isAdminLike`, and route `allowRoles` arrays only know `admin`/`super_admin`/`placement_officer`.
5. **Component-level gates are silent failures**: `AdminNotificationAnalytics`, `ContentApproval`, `AdminUsersPage`, `OutcomeEvidenceCenterPage`, `PaymentVerificationQueue`, `CampaignReviewQueue`, and others use `profile.role` or `getUserRole() === 'super_admin'` and will either deny valid V2 admins or expose controls accidentally.

### Top 5 files to fix

1. **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js`** — role resolution must read `platform_memberships` / `tenant_memberships` instead of `profile.role`.
2. **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roles.js`** — `isAdminLike`, `isAdmin`, `isPlacementStaff`, `ROLE_OPTIONS`, and `getRoleHomePath` must be updated to V2 enums.
3. **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/ProtectedRoute.js`** + **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminGate.js`** — route guards must recognize V2 platform/tenant admin roles.
4. **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/AdminRoutes.jsx`** + **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/PlacementRoutes.jsx`** — `allowRoles` arrays must be replaced with V2 roles/permissions.
5. **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminUsersPage.jsx`** + **`/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/api/adminUsers.js`** — user grid source, filters, and actions must use V2 memberships and call V2 RPCs.

---

*Generated for Stage 12 V2 Admin UI + Permission Alignment. No source code modified; no commits or pushes performed.*
