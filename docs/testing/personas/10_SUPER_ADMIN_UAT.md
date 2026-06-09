# Super Admin UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Super Admin
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents super admin user behavior only. Super Admin is a superset of Admin with the additional `view:feedback_reports` permission and exclusive access to destructive user actions (purge data, delete auth). This document maps the complete super admin lifecycle from static code inspection.

---

## 2. Safety Checks

| Check | Result |
|-------|--------|
| Branch checked | `test/aggressive-persona-page-audit-20260609` |
| Git status checked | Clean working tree |
| Dev server started | **NO** |
| Login attempted | **NO** |
| DB writes | **NONE** |
| Seed scripts executed | **NONE** |
| `.env` printed | **NO** |
| App code changed | **NO** |

---

## 3. Super Admin Role / Permission Detection

### 3.1 Role Enum

Source: `frontend/src/utils/roles.js`, `frontend/src/constants/roles.js`, `frontend/src/contexts/AuthContext.js`

| Field | Value |
|-------|-------|
| Role enum | `super_admin` |
| Also valid | `admin` (subset) |
| `ROLE_LABELS['super_admin']` | `Super Admin` |
| `isRole('super_admin')` | `true` |

### 3.2 Approval Requirement

| Requirement | Source |
|-------------|--------|
| `approval_status = 'approved'` OR `alumni_verification_status = 'approved'` | `AuthContext.js:computeApprovalFlagsFromProfile` |
| `is_fully_approved = true` | Derived from `approvalStatus === 'approved'` |
| Profile completeness | Same as admin rules in `useApproval.js` |

### 3.3 Permissions Granted to Super Admin

Source: `AuthContext.js` — `BASE_PERMISSIONS['super_admin']`

| Permission | Capability |
|------------|------------|
| `access:all` | Universal admin route access |
| `access:events` | Browse/view events |
| `events:create` | Create/edit events |
| `view:feedback_reports` | **Super Admin exclusive** — user feedback reports |

### 3.4 Permissions NOT Granted to Super Admin (Beyond Admin)

Super Admin has all admin permissions. No additional restrictions observed beyond what applies to all authenticated users (e.g., profile completion requirements).

### 3.5 ProtectedRoute Enforcement

`ProtectedRoute.js` checks:
- `isAuthenticated` -> `/login` redirect
- `requireAdmin` + `isAdminLike(userRole)` -> `/access-denied`
- `allowRoles` array -> `/dashboard` redirect if role not allowed
- `requiredPermission` + `hasPermission(perm)` -> `/access-denied`

Super Admin routes use:
- Most admin routes: `allowRoles={['admin', 'super_admin']}` + `requiredPermission="access:all"`
- `/admin/feedback`: `allowRoles={['super_admin']}` + `requiredPermission="view:feedback_reports"`

### 3.6 AdminGate Enforcement

Source: `frontend/src/components/Admin/AdminGate.js`

| Check | Behavior |
|-------|----------|
| `loading` | Renders "Loading..." |
| `role === 'admin' \|\| role === 'super_admin'` | Renders children |
| Otherwise | `<Navigate to="/" replace />` |

Super Admin passes `AdminGate` identically to Admin.

### 3.7 RLS / RPC Expectations

- Super Admin RPCs must verify role server-side (e.g., `admin_delete_user_rpc`, `admin_purge_user_data`).
- Frontend `isSuperAdmin` flag must not be the sole security boundary for destructive actions.
- Direct Supabase `.from().update()` calls from super admin components should be protected by RLS policies.

---

## 4. Super Admin Route Matrix

| Route | Super Admin Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ----------------------------- | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed; renders `AdminDashboard` | `App.js:166` — `if (userRole === 'admin' \|\| userRole === 'super_admin') return <AdminDashboard />` | **PASS** | — | `App.js:165-167` | — |
| `/admin/analytics` | Allowed (`access:all`) | `ProtectedRoute allowRoles=['admin','super_admin']` + `requiredPermission="access:all"` | **PASS** | — | `App.js:375` | — |
| `/admin/users` | Allowed (`access:all`); **danger zone visible** | Same admin guard. `canPurge = true`, `canHardDelete = true` when `role === 'super_admin'`. | **PASS** | — | `AdminUsersPage.jsx:36-38`, `UserTable.jsx:197-232` | — |
| `/admin/activity-logs` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:378` | — |
| `/admin/settings` | Allowed (`access:all`); **System tab visible** | Same admin guard. `SystemAdministration` tab is visible to all admins but super-admin-only sub-features are gated. | **PASS** | — | `App.js:379`, `AdminSettings.js:305` | — |
| `/admin/csv` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:377` | — |
| `/admin/data-tools` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:387` | — |
| `/admin/events/:id/feedback` | Allowed (`access:all`) | `ProtectedRoute requiredPermission="access:all"`. | **PASS** | — | `App.js:250` | — |
| `/admin/events/moderation` | Allowed (`access:all`) | `ProtectedRoute requiredPermission="access:all"`. | **PASS** | — | `App.js:251` | — |
| `/admin/mentor-approvals` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:380` | — |
| `/admin/verify` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:381` | — |
| `/admin/groups` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:389` | — |
| `/admin/email-templates` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:383` | — |
| `/admin/email-templates/new` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:384` | — |
| `/admin/email-templates/:id` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:385` | — |
| `/admin/insights` | Allowed (`access:all`) | Same admin guard + `AdminGate` wrapper. | **PASS** | — | `App.js:387` | — |
| `/admin/news` | Allowed (`access:all`) | Same admin guard. | **PASS** | — | `App.js:388` | — |
| `/admin/feedback` | **Allowed exclusively** (`view:feedback_reports`) | `ProtectedRoute allowRoles={['super_admin']}` + `requiredPermission="view:feedback_reports"`. Only super_admin can access. | **PASS** | — | `App.js:386` | — |
| `/directory`, `/jobs`, `/events`, `/groups`, `/mentorship`, `/messages`, `/news` | Allowed (same as admin) | All routes that allow `admin` also allow `super_admin`. | **PASS** | — | `App.js` various routes | — |

---

## 5. Super Admin Lifecycle Checklist

All admin lifecycle steps (1-32 from `09_ADMIN_UAT.md`) apply to Super Admin identically, with the following **super-admin-specific** additions and differences:

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| S1. View feedback reports | `FeedbackReport.js` | Access `/admin/feedback` and view all user feedback with filters, status updates, screenshot viewing | `FeedbackReport.js:104-111` — `isAuthorized = userRole === 'super_admin' \|\| isAdmin`. However, **route guard in `App.js:386` strictly requires `super_admin`**, so the component's extra permissiveness never triggers for regular admins. MUI-based table with type/status/date/search filters. Screenshot support via signed URLs. Status updates to `user_feedback` table. | Feedback records in `user_feedback` | **PASS** | — | `App.js:386`, `FeedbackReport.js:57-265` | — |
| S2. Purge user data (danger zone) | `AdminUsersPage.jsx` -> `api/adminUsers.js` | "Purge data" action visible in user row menu and drawer. Calls `admin_purge_user_data` RPC. | `canPurge = role === 'super_admin'` in `AdminUsersPage.jsx:37`. `UserTable.jsx:197-214` renders purge button only when `canPurge`. Confirmation dialog required. Disabled for self. | Active user with data | **PASS** | — | `AdminUsersPage.jsx:37`, `UserTable.jsx:197-214` | — |
| S3. Delete auth user (danger zone) | `AdminUsersPage.jsx` -> `api/adminUsers.js` | "Delete Auth user" action visible. Calls `admin_delete_user_rpc` RPC. Permanently removes login. | `canHardDelete = role === 'super_admin'` in `AdminUsersPage.jsx:38`. `UserTable.jsx:215-232` renders delete-auth button only when `canHardDelete`. Confirmation dialog required. Disabled for self. | Active user | **PASS** | — | `AdminUsersPage.jsx:38`, `UserTable.jsx:215-232` | — |
| S4. Assign super admin role | `AdminSettings.js` -> `changeUserRole.js` | Search user by email -> confirm -> promote to `super_admin` via `admin_set_user_role` RPC | `SystemAdministration` tab in `AdminSettings.js:82-278`. Email search by `ilike`. Confirmation modal. `changeUserRole.js` has client-side "last super_admin" guard. | Existing admin or alumni user | **PASS** | — | `AdminSettings.js:113-140`, `changeUserRole.js:29-47` | Verify backend RPC also enforces last-super-admin guard |
| S5. Revoke super admin role | `AdminSettings.js` -> `changeUserRole.js` | Demote super admin back to `admin` via same flow | Same component. Button label changes based on current role. "Revoke Super Admin" vs "Make Super Admin". | Existing super admin (not last one) | **PASS** | — | `AdminSettings.js:245-275` | — |
| S6. View system settings (if present) | `AppSettings.js` | Manage `app_settings` table (site name, registration toggle, approval toggle, max file size, primary color, content moderation) | `AppSettings.js:12-301`. **Orphaned component — not imported anywhere in the app.** Reads/writes `app_settings` table directly. Has its own `isSuperAdmin` gate. Can create default settings and auto-create table via RPC. | `app_settings` table records | **PASS_WITH_RISKS** | HIGH | `AppSettings.js:1-301` | Either import `AppSettings` into `AdminSettings` System tab, or remove if deprecated |
| S7. Access dedicated super admin panel (if present) | `SuperAdminPanel.js` | Dedicated page for managing super admins, viewing system overview | `SuperAdminPanel.js:1-367`. **Orphaned component — not imported anywhere in the app.** Contains `ManageSuperAdmins` tab and other placeholders (Jobs Moderation, Events Moderation, Groups Moderation). | — | **PASS_WITH_RISKS** | HIGH | `SuperAdminPanel.js:1-367` | Either wire into a route (e.g., `/admin/super-admin`) or remove if deprecated |
| S8. Edit user role to super_admin | `EditUserModal.js` | Super admin actor sees `super_admin` option in role list | `EditUserModal.js:15-16` — `ALL_ROLES` includes `super_admin` only when `isSuperAdminActor = true`. | User to promote | **PASS** | — | `EditUserModal.js:6-17` | — |
| S9. Export event feedback CSV | `EventFeedbackReport.js` | Download per-event feedback as CSV via `admin_get_event_feedback_csv` RPC | Button calls `admin_get_event_feedback_csv` RPC with `p_event_id`. Blob download. | Event with feedback | **PASS** | — | `EventFeedbackReport.js:104-127` | — |
| S10. Logout | `AuthContext.js` / `Navigation.js` | Standard sign-out | `signOut()` from `AuthContext`. | Any account | **PASS** | — | `Navigation.js:56-62` | — |

---

## 6. Super Admin Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| Self-purge or self-delete-auth | Disabled in UI | `UserTable.jsx:171-232` — all destructive actions disabled when `user.id === currentUserId`. | **PASS** | — | `UserTable.jsx:171-232` |
| Demote last super_admin | Blocked with toast | `changeUserRole.js:42-45` — `"You cannot demote the last super admin."` | **PASS** | — | `changeUserRole.js:42-45` |
| Access without `super_admin` role | Redirected | `ProtectedRoute allowRoles={['super_admin']}` on `/admin/feedback`. | **PASS** | — | `App.js:386` |
| Direct secret viewing | Not exposed | No secrets or env values displayed. | **PASS** | — | — |
| Unrestricted DB access | Not exposed | No raw SQL or RLS bypass UI. | **PASS** | — | — |
| Service-role operations | Not exposed | No service-role key management UI. | **PASS** | — | — |
| AMET backup/evidence/archive | Not exposed | No backup/archive admin UI. | **PASS** | — | — |

---

## 7. Super Admin Data Requirements For Live UAT

### 7.1 Required Safe Mock Data

All data requirements from `09_ADMIN_UAT.md` Section 7.1 apply, plus:

| Data Type | Needed For | Safe to Create? |
|-----------|------------|-----------------|
| Approved super admin test account | S1, S2, S3, S4, S5 | Requires existing super admin to promote |
| Second super admin test account | S5 (revoke test) | Requires first super admin to promote |
| User feedback records | S1 | Requires users to submit feedback via `FeedbackWidget` |
| User with uploaded data (avatar, resume, applications) | S2 (purge verification) | Requires normal user activity |
| `app_settings` table rows | S6 | Super admin can create defaults via `AppSettings` UI (if wired) |

### 7.2 Proposed Test Accounts

| Account | Role | Base Approval | Special Flags | Purpose |
|---------|------|-------------|---------------|---------|
| `fc.test+superadmin01@example.com` | `super_admin` | `approved` | — | Primary super admin UAT account |
| `fc.test+superadmin02@example.com` | `super_admin` | `approved` | — | Secondary super admin for revoke test |
| `fc.test+admin01@example.com` | `admin` | `approved` | — | Verify admin cannot access `/admin/feedback` |
| `fc.test+feedback.user@example.com` | `alumni` | `approved` | — | Submit feedback for S1 verification |

---

## 8. Super Admin Mutation Risk Map

Do not run DB writes.

| Action | Required Permission/RPC | Expected Audit Logging | Rollback Expectation | Live UAT Requires Staging? |
|--------|------------------------|----------------------|---------------------|---------------------------|
| Purge user data | `admin_purge_user_data` RPC | Yes | **No rollback** — data permanently removed | **Yes** — destructive, irreversible |
| Delete auth user | `admin_delete_user_rpc` RPC | Yes | **No rollback** — auth account destroyed | **Yes** — destructive, irreversible |
| Assign super admin | `admin_set_user_role` RPC | Yes | Demote via same RPC | **Yes** — privilege escalation |
| Revoke super admin | `admin_set_user_role` RPC | Yes | Promote again | **Yes** — ensure at least one remains |
| View feedback reports | `view:feedback_reports` (read-only) | No mutation | N/A | No — read-only |
| Update feedback status | Direct `user_feedback` table update | No explicit audit observed | Revert status manually | **Yes** |
| All admin mutations | See `09_ADMIN_UAT.md` Section 8 | — | — | — |

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification | Evidence |
|---------|----------------------|----------|
| Feedback status updated | No explicit email observed | `FeedbackReport.js:225-251` updates `user_feedback` table directly |
| Super admin role assigned | Possible in-app notification | `admin_set_user_role` RPC |
| Super admin role revoked | Possible in-app notification | `admin_set_user_role` RPC |
| All admin triggers | See `09_ADMIN_UAT.md` Section 9 | — |

---

## 10. DB/RLS/RPC Boundary Expectations

| Expectation | Enforcement Point |
|-------------|-------------------|
| Super-admin-only RPCs must verify `super_admin` role server-side | `admin_purge_user_data`, `admin_delete_user_rpc` |
| Last-super-admin guard must be enforced server-side | `admin_set_user_role` RPC (need verification) |
| Self-destruct actions (purge own data, delete own auth) must be blocked | Frontend disables for `currentUserId`; backend must also guard |
| Frontend `isSuperAdmin` flag is not security source of truth | `ProtectedRoute` + route guards are UX layers only |
| Feedback report access must be strictly `super_admin` | Route `allowRoles={['super_admin']}` + RPC checks |

---

## 11. Cross-Persona Findings Super Admin Must Resolve Later

| Finding | Source Persona | Super Admin Ownership | Notes |
|---------|---------------|----------------------|-------|
| Client-side last-super-admin guard only | Super Admin UAT | **Super Admin** | `changeUserRole.js` enforces last-super-admin guard in frontend. Backend RPC must independently enforce this. |
| `AppSettings.js` orphaned | Super Admin UAT | **Super Admin** | Super admin system settings UI exists but is not imported anywhere. Either wire into `AdminSettings` or remove. |
| `SuperAdminPanel.js` orphaned | Super Admin UAT | **Super Admin** | Dedicated super admin panel exists but is not imported anywhere. Either wire into a route or remove. |
| Analytics hardcoded metrics | Admin UAT | **Super Admin** | Replace hardcoded KPI change percentages with real computed deltas |
| Notifications route lacks permission guard | Admin UAT | **Super Admin** | Add `requiredPermission` to `/notifications` route |
| ContentApproval direct table updates | Admin UAT | **Super Admin** | Wrap event/content approval in dedicated RPCs with server-side role verification |
| Alumni job poster application visibility | Alumni UAT | **Super Admin** | Verify if alumni job posters need application visibility despite `EmployerGuard` |

---

## 12. Findings

### BLOCKER

None identified for Super Admin persona static discovery.

### HIGH

| Finding | Location | Evidence | Recommended Fix |
|---------|----------|----------|---------------|
| **`AppSettings.js` is orphaned** | `frontend/src/components/Admin/AppSettings.js` | Component exports `AppSettings` but it is **never imported** anywhere in the frontend src tree. It manages `app_settings` table (site name, registration toggle, approval toggle, max file size, primary color, content moderation) but is unreachable. | Either import `AppSettings` into `AdminSettings.js` System tab, or create a dedicated route (e.g., `/admin/app-settings`), or remove if deprecated. |
| **`SuperAdminPanel.js` is orphaned** | `frontend/src/components/Admin/SuperAdminPanel.js` | Component exports `SuperAdminPanel` but it is **never imported** anywhere in the frontend src tree. Contains `ManageSuperAdmins` and placeholder moderation tabs. | Either wire into a route (e.g., `/admin/super-admin`), or consolidate functionality into `AdminSettings.js` System tab, or remove if deprecated. |
| **Last-super-admin guard is client-side only** | `frontend/src/utils/changeUserRole.js:30-47` | The check preventing demotion of the last super_admin is implemented only in the frontend utility. If the RPC `admin_set_user_role` does not independently enforce this, a malicious or buggy client could demote the last super_admin. | Verify and enforce last-super-admin constraint in the backend RPC `admin_set_user_role`. |

### MEDIUM

| Finding | Location | Evidence | Recommended Fix |
|---------|----------|----------|---------------|
| **FeedbackReport component auth check is more permissive than route** | `FeedbackReport.js:106` | Component allows `isAdmin` (`userRole === 'super_admin' \|\| isAdmin`), but route strictly requires `super_admin`. While not a security issue (route is primary gate), it creates maintenance debt. | Align component auth check with route guard: require `userRole === 'super_admin'` only. |
| **Feedback status update has no explicit audit log** | `FeedbackReport.js:225-251` | `handleUpdateStatus` updates `user_feedback` table directly with no observed audit logging. | Add audit log entry when feedback status is changed by admin/super admin. |
| **AppSettings direct table updates** | `AppSettings.js:55-86` | `updateSetting` performs direct `supabase.from('app_settings').update()` without RPC wrapper. | Wrap settings updates in an RPC with server-side role verification, or ensure RLS strictly enforces super-admin-only updates on `app_settings`. |

### LOW

| Finding | Location | Evidence | Recommended Fix |
|---------|----------|----------|---------------|
| **AppSettings can auto-create table via RPC** | `AppSettings.js:138-168` | `checkAndCreateTable` calls `create_app_settings_table` RPC if table missing. This could be a security concern if RPC is not restricted. | Verify `create_app_settings_table` RPC is restricted to super_admin only. |
| **SuperAdminPanel duplicates SystemAdministration functionality** | `SuperAdminPanel.js` vs `AdminSettings.js` | Both contain super admin assignment UI. `SuperAdminPanel` is orphaned; `AdminSettings` is the live path. | Consolidate or remove `SuperAdminPanel` to avoid future confusion. |

