# Admin UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Admin
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents admin user behavior only. Admin is a distinct role with `access:all` permission. Super Admin is a superset with additional `view:feedback_reports`. This document maps the complete admin lifecycle from static code inspection.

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

## 3. Admin Role / Permission Detection

### 3.1 Role Enum

Source: `frontend/src/utils/roles.js`, `frontend/src/constants/roles.js`, `frontend/src/contexts/AuthContext.js`

| Field | Value |
|-------|-------|
| Role enum | `admin` |
| Also valid | `super_admin` |
| `ROLE_LABELS['admin']` | `Admin` |
| `isRole('admin')` | `true` |

### 3.2 Approval Requirement

| Requirement | Source |
|-------------|--------|
| `approval_status = 'approved'` OR `alumni_verification_status = 'approved'` | `AuthContext.js:computeApprovalFlagsFromProfile` |
| `is_fully_approved = true` | Derived from `approvalStatus === 'approved'` |
| Profile completeness | Same as alumni/student/employer rules in `useApproval.js` |

### 3.3 Permissions Granted to Admin

Source: `AuthContext.js` — `BASE_PERMISSIONS['admin']`

| Permission | Capability |
|------------|------------|
| `access:all` | Universal admin route access |
| `access:events` | Browse/view events |
| `events:create` | Create/edit events |

### 3.4 Permissions NOT Granted to Admin

| Permission | Denied Capability |
|------------|-------------------|
| `view:feedback_reports` | **Super Admin only** — user feedback report access |

### 3.5 Permissions Granted to Super Admin

Source: `AuthContext.js` — `BASE_PERMISSIONS['super_admin']`

| Permission | Capability |
|------------|------------|
| `access:all` | Universal admin route access |
| `access:events` | Browse/view events |
| `events:create` | Create/edit events |
| `view:feedback_reports` | **Super Admin exclusive** — feedback reports |

### 3.6 ProtectedRoute Enforcement

`ProtectedRoute.js` checks:
- `isAuthenticated` → `/login` redirect
- `requireAdmin` + `isAdminLike(userRole)` → `/access-denied`
- `allowRoles` array → `/dashboard` redirect if role not allowed
- `requiredPermission` + `hasPermission(perm)` → `/access-denied`

Admin routes use: `allowRoles={['admin', 'super_admin']}` + `requiredPermission="access:all"`

`/admin/feedback` uses: `allowRoles={['super_admin']}` + `requiredPermission="view:feedback_reports"`

### 3.7 AdminGate Enforcement

Source: `frontend/src/components/Admin/AdminGate.js`

| Check | Behavior |
|-------|----------|
| `loading` | Renders "Loading…" |
| `role === 'admin' \|\| role === 'super_admin'` | Renders children |
| Otherwise | `<Navigate to="/" replace />` |

`AdminGate` is an **additional** layer beyond `ProtectedRoute`, used on some admin pages (e.g., `/admin/insights`).

### 3.8 RLS / RPC Expectations

- Admin actions should use backend RPCs with server-side role checks (e.g., `admin_update_profile_approval`, `admin_set_user_role`, `admin_soft_delete_user`).
- Frontend `isAdmin` flag must not be the sole security boundary.
- Direct Supabase `.from().update()` calls from admin components should be protected by RLS policies that verify `auth.uid()` has admin role.

---

## 4. Admin Route Matrix

| Route | Admin Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ----------------------- | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed; renders `AdminDashboard` with analytics cards, pending queues | `App.js:166` — `if (userRole === 'admin' \|\| userRole === 'super_admin') return <AdminDashboard />` | **PASS** | — | `App.js:165-167` | — |
| `/admin/analytics` | Allowed (`access:all`); renders `Analytics` with KPIs, charts | `ProtectedRoute allowRoles=['admin','super_admin']` + `requiredPermission="access:all"` | **PASS** | — | `App.js:375` | — |
| `/admin/users` | Allowed (`access:all`); renders `AdminUsersPage` with table, filters, drawer | Same admin guard. `AdminUsersPage` fetches grid via `useAdminUsersGrid` → `admin_list_profiles_for_approval` RPC. | **PASS** | — | `App.js:376` | — |
| `/admin/activity-logs` | Allowed (`access:all`); renders `ActivityLogs` | Same admin guard. | **PASS** | — | `App.js:378` | — |
| `/admin/settings` | Allowed (`access:all`); renders `AdminSettings` with tabs (Users, Content, Reports, System) | Same admin guard. `AdminSettings` contains `SystemAdministration` tab with super-admin-only features gated by `isSuperAdmin`. | **PASS** | — | `App.js:379` | — |
| `/admin/csv` | Allowed (`access:all`); renders `CSVImportExport` | Same admin guard. | **PASS** | — | `App.js:377` | — |
| `/admin/data-tools` | Allowed (`access:all`); renders `DataTools` | Same admin guard. `DataTools.jsx` has redundant `isAdmin` check. | **PASS** | — | `App.js:387` | — |
| `/admin/events/:id/feedback` | Allowed (`access:all`); renders `EventFeedbackReport` | `ProtectedRoute requiredPermission="access:all"`. Per-event feedback report. | **PASS** | — | `App.js:250` | — |
| `/admin/events/moderation` | Allowed (`access:all`); renders `EventModerationPanel` | `ProtectedRoute requiredPermission="access:all"`. | **PASS** | — | `App.js:251` | — |
| `/admin/mentor-approvals` | Allowed (`access:all`); renders `AdminMentorApprovals` | Same admin guard. | **PASS** | — | `App.js:380` | — |
| `/admin/verify` | Allowed (`access:all`); renders `DataVerificationDashboard` | Same admin guard. Read-only data checks. | **PASS** | — | `App.js:381` | — |
| `/admin/groups` | Allowed (`access:all`); renders `AdminGroupsPage` | Same admin guard. `AdminGroupsPage` has its own `isAdmin` check using `profile?.is_admin`. | **PASS** | — | `App.js:389` | — |
| `/admin/email-templates` | Allowed (`access:all`); renders `EmailTemplateManager` | Same admin guard. | **PASS** | — | `App.js:383` | — |
| `/admin/email-templates/new` | Allowed (`access:all`); renders `EmailTemplateEditor` | Same admin guard. | **PASS** | — | `App.js:384` | — |
| `/admin/email-templates/:id` | Allowed (`access:all`); renders `EmailTemplateEditor` | Same admin guard. | **PASS** | — | `App.js:385` | — |
| `/admin/insights` | Allowed (`access:all`); renders `AdminNarrativeCard` | Same admin guard + `AdminGate` wrapper. | **PASS** | — | `App.js:387` | — |
| `/admin/news` | Allowed (`access:all`); renders `AdminNewsPage` | Same admin guard. | **PASS** | — | `App.js:388` | — |
| `/admin/feedback` | **Denied** — Super Admin only | `ProtectedRoute allowRoles={['super_admin']}` + `requiredPermission="view:feedback_reports"`. Admin is redirected to `/dashboard`. | **PASS** | — | `App.js:386` | — |
| `/directory` | Allowed (`view:alumni_directory`) | `allowRoles=['student','alumni','admin','super_admin']` | **PASS** | — | `App.js:285` | — |
| `/jobs` | Allowed (`view:jobs`) | `ProtectedRoute requiredPermission="view:jobs"` | **PASS** | — | `App.js:252` | — |
| `/jobs/applications` | Allowed (`view:job_applications`) | `allowRoles=['employer','admin','super_admin']` | **PASS** | — | `App.js:259` | — |
| `/jobs/:jobId/manage` | Allowed (`view:job_applications`) | `allowRoles=['employer','admin','super_admin']` | **PASS** | — | `App.js:269` | — |
| `/events` | Allowed (`access:events`) | `ProtectedRoute requiredPermission="access:events"` | **PASS** | — | `App.js:244` | — |
| `/events/create` | Allowed (`events:create`) | `allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"` | **PASS** | — | `App.js:247` | — |
| `/groups` | Allowed (`access:groups`) | `allowRoles=['student','alumni','admin','super_admin']` | **PASS** | — | `App.js:351` | — |
| `/mentorship` | Allowed (`request:mentorship`) | `allowRoles=['student','alumni','admin','super_admin']` | **PASS** | — | `App.js:313` | — |
| `/messages` | Allowed (`message:users`) | `ProtectedRoute requiredPermission="message:users"` | **PASS** | — | `App.js:371` | — |
| `/notifications` | Accessible (no permission guard) | Route has no `requiredPermission`. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303` | Add `requiredPermission` or verify `NotificationsPage` handles admin gracefully |
| `/news` | Allowed (`access:news`) | `ProtectedRoute requiredPermission="access:news"` | **PASS** | — | `App.js:389` | — |

---

## 5. Admin Lifecycle Checklist

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| 1. Login | `AuthContext.js` / `App.js` | Admin with `approval_status = 'approved'` logs in, lands on `/dashboard` which renders `AdminDashboard` | `fetchUserProfile` loads profile; `userRole === 'admin'` triggers `AdminDashboard`. | `fc.test+admin01@example.com` with role `admin`, approval `approved` | **PASS** | — | `App.js:165-167` | — |
| 2. Admin dashboard | `AdminDashboard.js` | Shows stats cards (total users, pending users, pending jobs, pending events), recent activity, chart | Fetches metrics via `get_admin_dashboard_metrics` RPC, pending users from `profiles`, pending content from `jobs`/`events`, activity from `admin_actions`, chart from `profiles` created_at. | Admin account + some platform data | **PASS** | — | `AdminDashboard.js:94-220` | — |
| 3. View analytics | `Analytics.js` | Shows overview stats (alumni, active users, events, jobs), engagement charts, job/mentorship metrics | Uses `useAnalytics` hook + RPCs (`get_user_analytics`, `get_recent_activity`, `get_alumni_approved_count`). Some metrics are hardcoded placeholders (e.g., "+12%"). | Platform data | **PASS_WITH_RISKS** | LOW | `Analytics.js:44-96`, `Analytics.js:209-234` | Replace hardcoded change percentages with real computed deltas |
| 4. View users | `AdminUsersPage.jsx` | Paginated grid of all users with name, email, role, status, mentor status | `useAdminUsersGrid` → `fetchAdminUserGrid` → `admin_list_profiles_for_approval` RPC + mentor status join + last login join. `PAGE_SIZE = 20`. | Multiple user records | **PASS** | — | `AdminUsersPage.jsx:73-85` | — |
| 5. Search/filter users | `UserFiltersBar.jsx` + `AdminUsersPage.jsx` | Search by name/email, filter by role, status, mentor status | Search debounced 300ms. Filters applied client-side + server-side. Role filter "Admin & Super Admin" matches both. | Same as above | **PASS** | — | `UserFiltersBar.jsx:27-134`, `AdminUsersPage.jsx:94-129` | — |
| 6. View user details | `UserDetailDrawer.jsx` | Slide-out drawer showing avatar, name, email, role, status, location, last login, active/deleted flags, mentor status | Drawer renders with action buttons (approve, reject, toggle active, soft delete, restore, purge, delete auth). Self-user actions disabled. | User with various states | **PASS** | — | `UserDetailDrawer.jsx:1-278` | — |
| 7. Approve pending user | `AdminUsersPage.jsx` → `api/adminUsers.js` | Click "Approve user" → calls `admin_update_profile_approval` RPC with `decision: 'approve'` | `handleApprove` in `AdminUsersPage.jsx:194-215`. `adminUsersUpdateProfileApproval` wrapper. Toast on success. | Pending user record | **PASS** | — | `AdminUsersPage.jsx:194-215`, `api/admin.js:11-20` | — |
| 8. Reject user with reason | `AdminUsersPage.jsx` / `RejectUserModal.js` | Prompt for reason → calls `admin_update_profile_approval` with `decision: 'reject'` | `handleReject` uses `window.prompt` (not the dedicated `RejectUserModal` component). `RejectUserModal.js` exists but is not integrated into `AdminUsersPage`. | Pending user record | **PASS_WITH_RISKS** | MEDIUM | `AdminUsersPage.jsx:217-239` | Integrate `RejectUserModal.js` for consistent UX instead of `window.prompt` |
| 9. Edit user profile if supported | `UserDetailDrawer.jsx` | Shows user fields but no inline edit capability observed | Drawer is read-only for profile fields. No "Edit profile" action in drawer. | Any user | **PASS** | — | `UserDetailDrawer.jsx:100-165` | — |
| 10. Change user role if supported | `AdminUsersPage.jsx` → `EditUserModal.js` | Open role modal → select new role → `changeUserRole` → `admin_set_user_role` RPC | `handleOpenEditRole` → `EditUserModal`. Super admin actor can assign `super_admin`. Last super_admin guard enforced client-side in `changeUserRole.js`. | User with different role | **PASS** | — | `AdminUsersPage.jsx:139-184`, `changeUserRole.js:16-62` | — |
| 11. Block/unblock user if supported | `AdminUsersPage.jsx` → `api/adminUsers.js` | Toggle active status → `admin_toggle_active` RPC | `handleToggleActive` in `AdminUsersPage.jsx:241-279`. Confirmation via `window.confirm`. | Active user | **PASS** | — | `AdminUsersPage.jsx:241-279` | — |
| 12. Soft delete/anonymize user if supported | `AdminUsersPage.jsx` → `api/adminUsers.js` | "Soft delete user" → `admin_soft_delete_user` RPC | `handleSoftDelete` in `AdminUsersPage.jsx`. Confirmation via `ConfirmationDialog`. Disabled for self. | Active user | **PASS** | — | `AdminUsersPage.jsx`, `UserTable.jsx:171-182` | — |
| 13. Restore user if supported | `AdminUsersPage.jsx` → `api/adminUsers.js` | "Restore user" → `admin_restore_user` RPC | `handleRestore` in `AdminUsersPage.jsx`. Only visible when `user.is_deleted === true`. | Soft-deleted user | **PASS** | — | `AdminUsersPage.jsx`, `UserTable.jsx:184-196` | — |
| 14. View activity logs | `ActivityLogs.js` | Paginated list of admin/user activity with categories, entities, action labels | Reads from `activity_logs` (implied by `useActivityLogs` / direct queries). Supports search, filter, pagination (25/50/100/200). Human-friendly labels mapped from snake_case actions. | Activity log records | **PASS** | — | `ActivityLogs.js:1-766` | — |
| 15. View admin audit logs if present | `AdminDashboard.js` / `ActivityLogs.js` | `AdminDashboard` shows recent `admin_actions` (5 rows). `ActivityLogs` shows full activity. | `fetchRecentActivity` in `AdminDashboard.js:158-184` queries `admin_actions`. `ActivityLogs.js` queries `activity_logs` (or similar). | `admin_actions` records | **PASS** | — | `AdminDashboard.js:158-184` | — |
| 16. Review mentor applications | `AdminMentorApprovals.js` | View pending mentors, approve/reject | Fetches `mentors.status = 'pending'` with applicant profile join. Calls `adminUpdateMentorStatus` RPC. Separates alumni vs admin mentor queues. | Pending mentor profile | **PASS** | — | `AdminMentorApprovals.js:1-138` | — |
| 17. Approve mentor | `AdminMentorApprovals.js` | Click Approve → `admin_update_mentor_status` RPC with `'approved'` | `handleDecision` → `adminUpdateMentorStatus` → `admin_update_mentor_status` RPC. | Pending mentor profile | **PASS** | — | `AdminMentorApprovals.js:42-55` | — |
| 18. Reject mentor | `AdminMentorApprovals.js` | Click Reject → `admin_update_mentor_status` RPC with `'rejected'` | Same as above with `'rejected'`. | Pending mentor profile | **PASS** | — | `AdminMentorApprovals.js:42-55` | — |
| 19. Verify/moderate jobs if supported | `ContentApproval.js` / `JobVerification.js` | View pending jobs, approve/reject with reason | `ContentApproval.js` uses `approve_job` RPC + direct `jobs` update. `JobVerification.js` uses `admin_set_job_approval` RPC + sends email notification. Both exist — `ContentApproval` is the unified view. | Pending job records | **PASS** | — | `ContentApproval.js:114-133`, `JobVerification.js:38-84` | — |
| 20. Verify/moderate events if supported | `ContentApproval.js` | View pending events, approve/reject with reason | `ContentApproval.js` updates `events` table directly with `approval_status` and `reviewed_by`. | Pending event records | **PASS** | — | `ContentApproval.js:124-128` | — |
| 21. View event feedback report | `EventFeedbackReport.js` | Per-event feedback viewer with ratings, comments, CSV export | Fetches `event_feedback` joined with `profiles`. Exports via `admin_get_event_feedback_csv` RPC. | Event with feedback entries | **PASS** | — | `EventFeedbackReport.js:1-216` | — |
| 22. Manage groups | `AdminGroupsPage.jsx` | Approve, reject, archive, delete groups | Uses `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc`, `deleteGroupRpc`. Confirmation dialogs for destructive actions. | Pending/rejected/archived groups | **PASS** | — | `AdminGroupsPage.jsx:118-195` | — |
| 23. Manage news | `AdminNewsPage.jsx` | Create, publish, archive, delete, toggle featured, search/filter news | CRUD on `news` table. Stats cards for total/published/pending/draft. | News records in various statuses | **PASS** | — | `AdminNewsPage.jsx:1-392` | — |
| 24. CSV import | `CSVImportExport.js` | Upload CSV → map columns → validate → queue import | Uploads to `csv_files` storage bucket. Creates `csv_import_history` record. Supports strict/lenient/preview modes and duplicate strategies. | CSV test file | **PASS** | — | `CSVImportExport.js:70-276` | — |
| 25. CSV export | `CSVImportExport.js` / `CSVExport.js` | Export users/events/jobs/companies to CSV | `CSVExport.js` handles export UI. Uses `downloadCSV` utility. | Platform data | **PASS** | — | `CSVExport.js` (imported in `AdminSettings.js`) | — |
| 26. Data verification tools | `DataVerificationDashboard.jsx` | Read-only checks for jobs, applications, companies | Fetches samples (limit 200) and flags issues: missing `created_by`, multiple URLs, past deadlines, missing resumes. | Jobs/applications/companies data | **PASS** | — | `DataVerificationDashboard.jsx:1-206` | — |
| 27. Data tools (validation) | `DataTools.jsx` | Run data integrity checks, view validation history | `useDataValidation` hook. Checks orphan RSVPs, orphan applications, orphan group members, missing emails, missing titles. | Validation run records | **PASS** | — | `DataTools.jsx:71-260` | — |
| 28. Manage email templates | `EmailTemplateManager.jsx` / `EmailTemplateEditor.jsx` | List, search, filter, create, edit, clone, delete, test-send email templates | CRUD via `api/emailTemplates`. Supports categories (transactional, marketing, notification, system), versioning, rollback. | Email template records | **PASS** | — | `EmailTemplateManager.jsx:1-379`, `EmailTemplateEditor.jsx:1-492` | — |
| 29. View admin insights/narrative | `AdminNarrativeCard.jsx` | AI-generated briefing card with greeting and insight sections | Invokes `admin-narrative` Supabase edge function. Falls back to hidden on error. | Platform data + edge function | **PASS** | — | `AdminNarrativeCard.jsx:1-88` | — |
| 30. Confirm `/admin/feedback` is denied if super-admin-only | `App.js` | Admin redirected to `/dashboard` | `allowRoles={['super_admin']}` blocks admin. | Admin account | **PASS** | — | `App.js:386` | — |
| 31. View regular user modules as admin | Various | Admin can access `/directory`, `/jobs`, `/events`, `/groups`, `/mentorship`, `/messages`, `/news` | All these routes allow `admin`/`super_admin` in `allowRoles` or grant `requiredPermission` via `BASE_PERMISSIONS`. | Admin account | **PASS** | — | `App.js` various routes | — |
| 32. Logout | `AuthContext.js` / `Navigation.js` | Standard sign-out | `signOut()` from `AuthContext`. | Any account | **PASS** | — | `Navigation.js:56-62` | — |


---

## 6. Admin Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| `/admin/feedback` | Redirect to `/dashboard` | `ProtectedRoute allowRoles={['super_admin']}` + `requiredPermission="view:feedback_reports"`. Admin excluded. | **PASS** | — | `App.js:386` |
| Super admin-only settings (feedback link in Reports tab) | Hidden from admin | `AdminSettings.js:36` — feedback link wrapped in `{isSuperAdmin && (...)}`. | **PASS** | — | `AdminSettings.js:36-52` |
| Assign super admin role | Hidden/guarded | `AdminSettings.js` SystemAdministration tab allows email search + super admin assignment, but only for existing admins. The `changeUserRole` helper enforces "last super_admin" guard client-side. `SuperAdminPanel.js` is the dedicated page for this. | **PASS_WITH_RISKS** | MEDIUM | `changeUserRole.js:30-47`, `SuperAdminPanel.js:49-77` | Verify backend RPC `admin_set_user_role` also enforces last-super-admin guard |
| Purge user data | Hidden from admin | `UserTable.jsx:197-214` shows "Purge data" only when `canPurge = true`, which is `role === 'super_admin'`. | **PASS** | — | `UserTable.jsx:197-214`, `AdminUsersPage.jsx:36-38` |
| Delete auth user (hard delete) | Hidden from admin | `UserTable.jsx:215-232` shows "Delete Auth user" only when `canHardDelete = true`, which is `role === 'super_admin'`. | **PASS** | — | `UserTable.jsx:215-232`, `AdminUsersPage.jsx:36-38` |
| Service-role-only operations from frontend | Not exposed | No frontend UI for service-role operations observed. | **PASS** | — | — |
| Direct secret viewing | Not exposed | No secrets or env values displayed in admin UI. | **PASS** | — | — |
| Unrestricted impersonation | Not exposed | No "impersonate user" feature observed in admin components. | **PASS** | — | — |
| AMET backup/evidence/archive access | Not exposed | No backup/archive admin UI observed. | **PASS** | — | — |

---

## 7. Admin Data Requirements For Live UAT

### 7.1 Required Safe Mock Data

| Data Type | Needed For | Safe to Create? |
|-----------|------------|-----------------|
| Approved admin test account | All admin steps | Requires account creation + admin role assignment |
| Approved super admin test account | Steps 30, denied actions | Requires existing super admin to promote |
| Pending student/alumni/employer users | Steps 7, 8, 4, 5, 6 | Requires registration without approval |
| Rejected user test records | Step 6, filter verification | Requires admin rejection action |
| Approved student/alumni/employer users | Steps 4, 10, 11, 12, 13 | Requires approved accounts |
| Soft-deleted user | Step 13, filter verification | Requires admin soft delete |
| Blocked/inactive user | Step 11, filter verification | Requires admin toggle active |
| Pending mentor application | Steps 16, 17, 18 | Requires alumni mentor application |
| Approved mentor profile | Step 5 (mentor status filter) | Requires admin mentor approval |
| Jobs in pending/approved/rejected states | Steps 19, 26 | Requires employer job posts |
| Events in pending/approved/cancelled states | Steps 20, 21 | Requires alumni/admin event creation |
| Event feedback records | Step 21 | Requires users to submit feedback |
| Groups with members/posts/resources | Step 22 | Requires group creation |
| News drafts/published/archived posts | Step 23 | Requires admin news creation |
| Activity logs / admin_actions | Steps 14, 15 | Generated by user actions |
| Email templates | Step 28 | Requires template creation |
| CSV test files | Step 24 | Safe synthetic CSV |

### 7.2 Proposed Test Accounts

| Account | Role | Base Approval | Special Flags | Purpose |
|---------|------|-------------|---------------|---------|
| `fc.test+admin01@example.com` | `admin` | `approved` | — | Primary admin UAT account |
| `fc.test+superadmin01@example.com` | `super_admin` | `approved` | — | Super admin denied-action verification |
| `fc.test+pending.student@example.com` | `student` | `pending` | — | Pending user approval flow |
| `fc.test+pending.alumni@example.com` | `alumni` | `pending` | — | Pending user approval flow |
| `fc.test+pending.employer@example.com` | `employer` | `pending` | — | Pending user approval flow |
| `fc.test+rejected.alumni@example.com` | `alumni` | `rejected` | — | Rejected user verification |
| `fc.test+approved.student@example.com` | `student` | `approved` | — | General platform data |
| `fc.test+approved.alumni@example.com` | `alumni` | `approved` | — | General platform data / mentor applicant |
| `fc.test+approved.employer@example.com` | `employer` | `approved` | — | Job posting / application flow |

---

## 8. Admin Mutation Risk Map

Do not run DB writes.

| Action | Required Permission/RPC | Expected Audit Logging | Rollback Expectation | Live UAT Requires Staging? |
|--------|------------------------|----------------------|---------------------|---------------------------|
| Approve user | `admin_update_profile_approval` RPC | Yes — should write to `admin_actions` | `admin_restore_user` or re-reject | **Yes** — irreversible state change |
| Reject user | `admin_update_profile_approval` RPC | Yes | Approve user to reverse | **Yes** |
| Role change | `admin_set_user_role` RPC | Yes | Change role back via same RPC | **Yes** — privilege escalation risk |
| Block/unblock user | `admin_toggle_active` RPC | Yes | Toggle again | **Yes** |
| Soft delete user | `admin_soft_delete_user` RPC | Yes | `admin_restore_user` RPC | **Yes** |
| Purge user data | `admin_purge_user_data` RPC | Yes | **No rollback** — destructive | **Yes** — super admin only |
| Delete auth user | `admin_delete_user_rpc` RPC | Yes | **No rollback** — auth account destroyed | **Yes** — super admin only |
| CSV import | Upload to `csv_files` bucket + `csv_import_history` insert | Import history record | Delete imported rows manually | **Yes** — bulk data mutation |
| Email template test send | `testSendEmailTemplate` API | No explicit audit observed | None (email sent) | **Yes** — may send real email |
| Mentor approval | `admin_update_mentor_status` RPC | Yes | Re-approve or reject | **Yes** |
| Job/event/group moderation | `approve_job`, `admin_review_group`, direct `events` update | Yes | Reverse action | **Yes** |
| News publish/delete | Direct `news` table insert/update/delete | No explicit audit observed | Re-publish or recreate | **Yes** |
| Settings changes | Various direct updates | No explicit audit observed | Manual reversal | **Yes** |

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification | Evidence |
|---------|----------------------|----------|
| User approved | In-app notification to user; possible email | `admin_update_profile_approval` RPC likely triggers notification |
| User rejected | In-app notification to user; possible email | Same RPC |
| Mentor approved/rejected | In-app notification to applicant | `admin_update_mentor_status` RPC |
| Job approved/rejected | Email to employer via `notifyJobApproved` / `notifyJobRejected` | `JobVerification.js:54-69` |
| Event approved/rejected | No explicit email observed in `ContentApproval.js` | — |
| Group moderation action | No explicit email observed | — |
| News published | No explicit notification observed | — |
| Email template changes | No notification observed | — |
| CSV import result | History record in `csv_import_history` | `CSVImportExport.js:252-265` |
| Admin action audit log | Record in `admin_actions` or `activity_logs` | `AdminDashboard.js:158-184` |

---

## 10. DB/RLS/RPC Boundary Expectations

| Expectation | Enforcement Point |
|-------------|-------------------|
| Admin-only RPCs must verify admin role server-side | `admin_update_profile_approval`, `admin_set_user_role`, `admin_soft_delete_user`, `admin_restore_user`, `admin_purge_user_data`, `admin_delete_user_rpc`, `admin_toggle_active` |
| Admin can approve/reject users only through safe RPCs | Frontend uses RPC wrappers in `api/admin.js` and `api/adminUsers.js` |
| Admin cannot access super-admin-only feedback reports | Route guard: `allowRoles={['super_admin']}` on `/admin/feedback`. Component also checks `isAdmin`/`userRole` but route is the primary gate. |
| Admin actions must create audit logs | `AdminDashboard.js` reads `admin_actions`. Various components call `logActivity`. |
| Admin should not rely only on frontend `access:all` | Backend RPCs must enforce role checks independently |
| Frontend guards are not security source of truth | `ProtectedRoute` + `AdminGate` are UX layers only |
| Backend RLS/RPC role checks must remain final enforcement | Supabase RLS policies + RPC ownership checks |

---

## 11. Cross-Persona Findings Admin Must Resolve Later

These findings from earlier persona reports touch admin workflows. Admin owns the resolution.

| Finding | Source Persona | Admin Ownership | Notes |
|---------|---------------|-----------------|-------|
| Pending user lack of dashboard banner | Pending User UAT | **Admin** | Consider adding pending banner on dashboard when admin delays approval |
| Rejected status inconsistency (`approval_status` vs `alumni_verification_status`) | Rejected User UAT | **Admin** | `fetchUserProfile` only checks `alumni_verification_status === 'rejected'`; `approval_status === 'rejected'` may cause UX flash before secondary redirect |
| Notifications route lacks permission guard | Visitor / Student / Alumni / Employer UAT | **Admin** | `App.js:303` — `/notifications` has no `requiredPermission`. Admin may want to add guard |
| Alumni posted jobs cannot view applications (EditJob `EmployerGuard` strict mode) | Alumni UAT | **Admin** | `EditJob.js` uses `EmployerGuard` which blocks non-employers in strict mode. Admin should verify if alumni job posters need application visibility |
| Employer applicant profile route weak guard | Employer UAT | **Admin** | Verify `/jobs/applications` and `/jobs/:jobId/manage` RLS enforce employer-only access correctly |
| Mentor approval / legacy component overlaps | Mentor UAT | **Admin** | `BecomeMentorForm.js` vs `MentorRegistrationForm.js` backend paths differ. Admin should audit mentor approval consistency |
| Hardcoded support/contact/legal/client-specific copy | Visitor UAT | **Admin** | `ContactUs.js`, `TermsOfService.js`, `PrivacyPolicy.js` contain institution-specific data. Admin should move to config/CMS |

---

## 12. Findings

### BLOCKER

None identified for Admin persona static discovery.

### HIGH

| Finding | Location | Evidence | Recommended Fix |
|---------|----------|----------|---------------|
| **Analytics hardcoded metrics** | `Analytics.js` | KPI change percentages (e.g., "+12%", "+15%", "85%") are static placeholders, not computed from real data. This misleads admin users. | Replace hardcoded `change`/`trend` values in `overviewStats`, `jobMetrics`, and `mentorshipMetrics` with actual computed deltas from historical data. |
| **Notifications route lacks permission guard** | `App.js:303` | `/notifications` route has no `requiredPermission` or `allowRoles` restriction. | Add `requiredPermission` to the `/notifications` route (e.g., `"view:notifications"`) or verify that `NotificationsPage` correctly handles all authenticated roles. |

### MEDIUM

| Finding | Location | Evidence | Recommended Fix |
|---------|----------|----------|---------------|
| **RejectUserModal.js orphaned** | `AdminUsersPage.jsx` / `RejectUserModal.js` | `RejectUserModal.js` exists as a dedicated modal component but `AdminUsersPage` uses `window.prompt` for rejection reason. | Integrate `RejectUserModal.js` into `AdminUsersPage.jsx` `handleReject` flow for consistent UX and better reason capture. |
| **Last super_admin guard is client-side only** | `changeUserRole.js:30-47` | The check preventing demotion of the last super_admin is implemented in the frontend utility. | Verify that the backend RPC `admin_set_user_role` independently enforces the "at least one super_admin" constraint. |
| **DataVerificationDashboard limit of 200** | `DataVerificationDashboard.jsx:50-54` | Hard limit of 200 rows per table sample. Large datasets may hide issues beyond the sample. | Add pagination or increase limit, or document that verification is a sample-based check, not exhaustive. |
| **ContentApproval direct table updates** | `ContentApproval.js:119-128` | Events and "other content" are updated via direct `supabase.from().update()` rather than RPC. | Wrap event/content approval in dedicated RPCs with server-side role verification, or confirm RLS policies strictly enforce admin-only updates on `events` and `content_approvals`. |
| **AdminGroupsPage relies on `is_admin` boolean in addition to role enum** | `AdminGroupsPage.jsx:68-70` | `isAdmin = profile?.is_admin === true \|\| isSuperAdmin`. This creates a dual-source-of-truth for admin identity (`role` vs `is_admin` boolean). | Audit whether `is_admin` boolean is still needed. Prefer single source of truth (`role` enum) to avoid desync. |

### LOW

| Finding | Location | Evidence | Recommended Fix |
|---------|----------|----------|---------------|
| **UserTable.jsx role label drift** | `UserTable.jsx:21-29` | `ROLE_MAPPINGS` includes `mentor` and `mentee_student` which are not canonical `profiles.role` enum values. These are UI-only labels derived from mentor profile status. | Document that these are display labels, not DB role values, or move them to a dedicated display utility to prevent confusion. |
| **ActivityLogs and AdminDashboard query different tables** | `ActivityLogs.js` / `AdminDashboard.js` | `AdminDashboard` queries `admin_actions`; `ActivityLogs` likely queries `activity_logs`. | Verify both tables are populated consistently and decide on a single audit table or document the split. |
| **Email template test send may hit real inboxes** | `EmailTemplateManager.jsx:110-142` | `testSendEmailTemplate` API sends actual emails to the provided address. | Warn admin users in the UI that test sends go to real email addresses, or sandbox test sends. |
| **AdminNarrativeCard edge function dependency** | `AdminNarrativeCard.jsx:25` | Relies on `admin-narrative` Supabase edge function. Falls back silently to `null` on error. | Add a user-visible fallback message when the edge function fails, rather than silently hiding the card. |

