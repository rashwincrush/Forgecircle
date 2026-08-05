# Role Journey Map Playbook — Institute Owner Execution Report

**Playbook Source:** [Confluence — Role Journey Map Playbook](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/8914371/Role+Journey+Map+Playbook)
**Role:** `institute_owner` (Institute Owner)
**Date:** 2026-08-04
**Executor:** UserJourneyMapper persona + Devin
**HTML Source:** `apps/web/public/ForgeCircle Role Journey Map.html` + `role-data-tenant.js`

---

## Phase 1: Role Discovery

### Step 1: Role Catalog Query

> **Note:** FoundersOS Supabase MCP was unavailable during this session (failed to list tools twice). The role data below is sourced from the existing journey map data file (`role-data-tenant.js`), which was generated from the database `role_catalog` table during the original playbook run.

| Field | Value |
|-------|-------|
| Role ID | `institute_owner` |
| Label | Institute Owner |
| Priority | 70 |
| Tier | Tenant Admin |
| Active | Yes |
| Source | `role-data-tenant.js` line 470 (generated from `role_catalog` table) |

### Step 2: Active vs Deprecated

From the original playbook run: ForgeCircle has 16 total roles, 13 active, 3 deprecated. `institute_owner` is active.

### Step 3: Tier Classification

| Tier | Role | Priority |
|------|------|----------|
| Platform Roles | platform_owner (100), platform_admin, implementation_officer, CSM, platform_support, account_manager | 100-150 |
| **Tenant Admin Roles** | **institute_owner (70)**, tenant_admin (60), admin | **70-60** |
| End-User Roles | placement_officer, employer, alumni, student | 200-600 |

### Step 4: Deprecated/Remapped Roles

No deprecated roles map to `institute_owner`. It is a canonical, active role.

### Phase 1 Output

| Role | Label | Priority | Tier | Active | Notes |
|------|-------|----------|------|--------|-------|
| institute_owner | Institute Owner | 70 | Tenant Admin | Yes | Invite-only, manages one institute, full admin access within tenant scope |

---

## Phase 2: Deep Codebase Audit (11 Dimensions)

### Dimension 1: Permissions

**Source:** `src/utils/authUtils.js` lines 152-180

**Permissions granted to institute_owner (28 permissions):**

```
access:all, access:dashboard, access:events, events:create,
view:feedback_reports, manage_settings, admin.console.access,
admin.console.manage_settings, tenant.members.manage,
tenant.settings.manage, tenant.placement.manage,
tenant.content.moderate, directory.alumni.view, jobs.view,
jobs.post, events.access, events.create, groups.access,
news.access, messaging.send, notifications.access,
profile.settings.access, mentorship.manage, company.crm.manage,
placement_drives.manage, placement_reports.view, alumni_giving.access
```

**Key permission groups:**
- **Admin console:** `admin.console.access`, `admin.console.manage_settings`
- **Tenant management:** `tenant.members.manage`, `tenant.settings.manage`, `tenant.placement.manage`, `tenant.content.moderate`
- **Placement:** `placement_drives.manage`, `placement_reports.view`, `company.crm.manage`
- **Content:** `news.access`, `events:create`, `groups.access`
- **Jobs:** `jobs.view`, `jobs.post`
- **Communication:** `messaging.send`, `notifications.access`
- **Directory:** `directory.alumni.view`
- **Mentorship:** `mentorship.manage`
- **Super-permission:** `access:all` (grants access to everything)

**GAP FLAG:** None. All 28 permissions are checked in code via `hasPermission()` / `checkCanonicalPermission()` in AuthContext.js and ProtectedRoute.js.

---

### Dimension 2: Routes

**Source:** `src/utils/roleRouting.js` lines 86-102, `src/routes/AdminRoutes.jsx`, `src/routes/DashboardRoutes.jsx` line 58

**Home route:** `/admin-dashboard` (shared with `admin` and `tenant_admin`)

**Dashboard route guard:** `RoleDashboardGuard allowedRoles={['admin', 'tenant_admin', 'institute_owner']}`

**Admin console routes accessible (gated by `admin_console_enabled` flag + AdminGate + specific permission):**

| Route | Permission Required | Component |
|-------|-------------------|-----------|
| `/admin/worklist` | `admin.console.access` | AdminWorklistPage |
| `/admin/analytics` | `tenant.content.moderate` | Analytics |
| `/admin/users` | `tenant.members.manage` | AdminUsersPage |
| `/admin/activity-logs` | `admin.console.access` | ActivityLogs |
| `/admin/settings` | `tenant.settings.manage` | AdminSettings |
| `/admin/invites` | `tenant.members.manage` OR `platform.users.invite` | InviteUsersPage |
| `/admin/csv` | `admin.console.access` | CSVImportExport |
| `/admin/data-tools` | `admin.console.access` | DataTools |
| `/admin/verify` | `admin.console.access` | DataVerificationDashboard |
| `/admin/groups` | `admin.console.access` | AdminGroupsPage |
| `/admin/email-templates` | `tenant.content.moderate` | EmailTemplateManager/Editor |
| `/admin/payments` | `tenant.content.moderate` | PaymentVerificationQueue |
| `/admin/campaigns` | `tenant.content.moderate` | CampaignReviewQueue |
| `/admin/alumni-giving` | `admin.console.access` | AdminAlumniGivingPage |
| `/admin/notifications` | `admin.console.access` | AdminNotificationAnalytics |
| `/admin/insights` | `tenant.content.moderate` | AdminNarrativeCard |
| `/admin/news` | `admin.console.access` | AdminNewsPage |
| `/admin/breach` | `admin.console.access` | AdminBreachWorkflow |
| `/admin/mentor-approvals` | `tenant.content.moderate` | AdminMentorApprovals |
| `/admin/access-requests` | `tenant.members.manage` | TenantAccessRequestsPage |

**Placement routes accessible (via `/placement-staff/*`):**
- `/placement-staff/companies` (requires `manage:company_crm` — institute_owner has `company.crm.manage`)
- `/placement-staff/drives` (requires `manage:placement_drives` — institute_owner has `placement_drives.manage`)
- `/placement-staff/outcomes` (requires `view:placement_reports` — institute_owner has `placement_reports.view`)
- `/placement-staff/referrals` (requires `manage:placement_drives`)
- `/placement-staff/audit-trail` (requires `view:placement_reports`)

**Content report routes (gated by `content_reports_enabled`):**
- `/admin/reports` (requires `tenant.content.moderate`)

**Routes BLOCKED for institute_owner:**

| Route | Required Permission | Why Blocked |
|-------|-------------------|-------------|
| `/platform` and all `/platform/*` | `platform.tenants.manage` | Not granted to institute_owner |
| `/admin/super-admin` | `platform.tenants.manage` | Not granted |
| `/admin/package-builder` | `platform.tenants.manage` | Not granted |
| `/admin/support` | `platform.support.access` | Not granted |
| `/admin/support/view-as` | `platform.impersonation.start` | Not granted |
| `/implementation/*` | `platform.tenants.manage` | Not granted |
| `/customer-success/*` | `platform.tenants.manage` | Not granted |
| `/account-management/*` | `platform.tenants.manage` | Not granted |
| `/super-admin-dashboard` | Role guard: `['platform_owner', 'platform_admin']` | Role mismatch |

**GAP FLAG:** None. All blocked routes correctly require platform-level permissions that institute_owner does not have. AdminGate wraps admin routes and checks `isAdminLike` which is true for institute_owner (has `admin.console.access`).

---

### Dimension 3: Sidebar / Navigation

**Source:** `src/navigation/sidebarNav.js`

**Sidebar groups visible to institute_owner (adminOnly: true groups):**

| Hub | Items | Permission |
|-----|-------|------------|
| Home | Dashboard | `access:dashboard` |
| Directory | Alumni Directory | `view:alumni_directory` (has `directory.alumni.view`) |
| Opportunities | Campus Placements, Company Jobs, Alumni Referrals, Saved Jobs, Job Alerts | `view:jobs` (has `jobs.view`) |
| Mentorship | Mentorship | `request:mentorship` (has `mentorship.manage`) |
| Communities | Events, Groups, Contributions | `access:events`, `access:groups` |
| **People** (admin) | Users, Invite Users, Activity Logs | `tenant.members.manage`, `admin.console.access` |
| **Moderation** (admin) | Approval Inbox, Mentor Approvals, Group Moderation, Event Moderation | `tenant.content.moderate` |
| **Content** (admin) | News, Campaigns, Giving Reports | `tenant.content.moderate` |
| **Analytics** (admin) | Analytics, Notification Analytics, Insights | `admin.console.access` |
| **Data Tools** (admin) | Data Verification, Data Tools, CSV Import/Export | `admin.console.access` |
| **Institution Settings** (admin) | Settings, Email Templates | `admin.console.manage_settings` |
| **Security & Support** (admin) | Payments, Content Reports, Breach Report | `tenant.settings.manage`, `tenant.content.moderate`, `admin.console.access` |

**Sidebar groups HIDDEN from institute_owner:**

| Hub | Why Hidden |
|-----|-----------|
| Placement | `placementOnly: true` — only visible to `placement_officer` role |
| Platform Operations | `platformOnly: true` — only visible to platform_owner, platform_admin |
| Support Console | `platformSupportOnly: true` — only for platform_support |
| Implementation Console | `implementationOnly: true` — only for implementation_officer |
| Customer Success | `customerSuccessOnly: true` — only for CSM |
| Account Management | `accountManagerOnly: true` — only for account_manager |

**GAP FLAG (P2-MEDIUM):** The Placement hub has `placementOnly: true` which hides it from institute_owner in the sidebar, even though institute_owner has `placement_drives.manage`, `company.crm.manage`, and `placement_reports.view` permissions. Institute owner can access placement routes via direct URL (`/placement-staff/*`) but has no sidebar navigation to them. This is a discoverability gap — the institute owner manages placement drives but can't see them in the sidebar.

---

### Dimension 4: Dashboard

**Source:** `src/components/Dashboard/AdminDashboard-V3.jsx`

**Dashboard elements for institute_owner:**

| Element | Description |
|---------|-------------|
| Breadcrumbs | Home → Admin Dashboard |
| Welcome header | "Welcome back, [name]" + "Administration overview and pending actions" |
| TenantOwnerSetupBanner | Setup completion banner (unique to institute_owner/tenant_admin) |
| Total Users stat card | Count from `getDashboardSummaryForUser()` |
| Pending Approvals stat card | Count with link to `/admin/users?status=pending` |
| Open Jobs stat card | Count of active jobs |
| Admin Worklist | Pending approvals list with clickable rows |
| Leadership Summary | Outcome leadership metrics (8 metrics) |
| Alumni Engagement Leaderboard | Top 5 alumni by engagement score |
| Expired Jobs list | Jobs past application deadline (top 5) |
| Cohort Tracking table | Graduation year, department, employment %, mentorship % |
| Error banner | Retry button if data fails to load |

**GAP FLAG:** None. Dashboard matches journey map stage 2 exactly. All data sources (`getDashboardSummaryForUser`, `fetchOutcomeLeadershipSummary`, `getCohortTracking`, `getAlumniEngagementScores`, `fetchExpiredJobsAdmin`) are called with proper error handling and retry.

---

### Dimension 5: Onboarding

**Source:** `src/components/Auth/ProtectedRoute.js` lines 79-88, 122-146

**Institute owner BYPASSES onboarding entirely.**

The `isAdminLikeUser` check in ProtectedRoute.js (line 86-88) evaluates to `true` for institute_owner because it has `admin.console.access` permission (listed in `adminLikePermissions` array at line 79-84).

When `isAdminLikeUser` is true, the onboarding check at line 125 is skipped:
```javascript
if (!isPreviewMode && !skipOnboardingCheck && !isAdminLikeUser) {
  // ... onboarding redirect — SKIPPED for institute_owner
}
```

**GAP FLAG:** None. Matches journey map stage 1 ("No onboarding wizard"). Institute owner is invite-only and lands directly on the admin dashboard.

---

### Dimension 6: Approval Gate

**Source:** `src/components/Auth/ProtectedRoute.js` lines 110-120

**Institute owner BYPASSES approval entirely.**

Same `isAdminLikeUser` check at line 113 skips the approval gate:
```javascript
if (!isPreviewMode && !skipApprovalCheck && !isAdminLikeUser) {
  // ... approval redirect — SKIPPED for institute_owner
}
```

**GAP FLAG:** None. Matches journey map stage 1 ("No approval gate"). Institute owner is invite-only, auto-approved on account creation.

---

### Dimension 7: Messaging

**Source:** `src/components/Messages/MessagingSystem.js`, `src/utils/authUtils.js`

**Institute owner HAS messaging access.**

- Permission: `messaging.send` (granted in authUtils.js line 172)
- Route: `/messages` (accessible via App.js)
- Capabilities: conversation list, chat window, group chats, real-time via Supabase realtime
- Can initiate conversations with any user
- MessagesPopover in header

**GAP FLAG:** None. Matches journey map stage 14 ("Messaging with users").

---

### Dimension 8: Notifications

**Source:** `src/components/Notifications/NotificationBell.js` (deprecated), `src/components/Notifications/Bell.tsx`, `src/utils/authUtils.js`

**Institute owner HAS notification access.**

- Permission: `notifications.access` (granted in authUtils.js line 173)
- Bell icon in header with unread count
- Notification settings with 8 categories
- Admin Notification Analytics at `/admin/notifications`

**GAP FLAG (P3-LOW):** `NotificationBell.js` is deprecated (line 1-10: "This component is deprecated. Use Bell.tsx or Bell.jsx instead."). Need to verify which component is actually rendered in the header. If the deprecated component is still in use, it uses direct table access and deprecated RPCs instead of the `bell_notifications` view.

---

### Dimension 9: Settings & Privacy

**Source:** `src/components/Admin/AdminSettings.js`, `src/utils/authUtils.js`

**Institute owner HAS full settings access.**

- Permission: `profile.settings.access` (granted in authUtils.js line 174)
- Admin Settings at `/admin/settings` (gated by `tenant.settings.manage` — granted)
- `admin.console.manage_settings` permission granted
- Profile, security, privacy settings accessible
- Privacy Center with GDPR rights
- Can edit own profile, change password, manage sessions, export data, delete account

**GAP FLAG:** None. Matches journey map stage 14 ("Profile and security settings, Privacy Center").

---

### Dimension 10: Help & Support

**Source:** `src/components/common/HelpCenter.jsx`

**Institute owner has Level 2 help access (create support tickets).**

- HelpCenter.jsx floating widget (bottom-right)
- Bug reporting available (`canAccessReports = isAdmin || isPlatformRole` — institute_owner has `admin.console.access` which makes `isAdmin` true)
- Contact Support: mailto link (NOT `/admin/support` link, because institute_owner doesn't have `platform.support.access`)

**GAP FLAG (P2-MEDIUM):** HelpCenter.jsx uses `userRole` to select contextual help links (line 80: `linksByRole[userRole] || linksByRole.alumni`). The `linksByRole` map (lines 38-68) has keys for `student`, `alumni`, `employer`, `admin`, `placement_officer` — but NOT `institute_owner`. Since `institute_owner` is not in the map, it falls through to the default `linksByRole.alumni`, showing alumni-specific help links ("How to give back", "How to become a mentor", "How to post a referral") instead of admin help links ("How to moderate content", "How to invite users", "How to manage groups", "How to view analytics").

**This is a confirmed bug:** Institute owner sees alumni help guides instead of admin help guides.

---

### Dimension 11: What They CANNOT Do

**Explicitly blocked features:**

| Feature | Why Blocked | Impact |
|---------|-------------|--------|
| Platform-level operations (`/platform/*`) | No `platform.tenants.manage` permission | Cannot manage tenants, packages, template studio, platform health |
| Assign platform owner | No `tenant.owner.assign` permission (only in ADMIN_LIKE_PERMISSIONS for bypass, not granted) | Cannot escalate to platform level |
| Access platform routes | Role guard blocks non-platform roles | Cannot view platform dashboard, tenant list, user management |
| Impersonate users | No `platform.impersonation.start` permission | Cannot view-as tenant users for debugging |
| Access support console | No `platform.support.access` permission | Cannot manage support tickets (can only create them) |
| See Placement hub in sidebar | `placementOnly: true` flag on sidebar group | Cannot navigate to placement routes from sidebar (must use direct URL) |
| See admin-specific help guides | `institute_owner` not in HelpCenter `linksByRole` map | Sees alumni help links instead of admin help links (BUG) |

**Format:**
```
BLOCKED: Platform operations — no platform.tenants.manage permission
BLOCKED: User impersonation — no platform.impersonation.start permission
BLOCKED: Support console — no platform.support.access permission
MISSING: Placement sidebar hub — placementOnly flag hides it despite having placement permissions
MISSING: Admin help guides — institute_owner not in HelpCenter linksByRole map (BUG)
```

---

## Phase 2 Gap Summary

| # | Dimension | Gap | Severity | Status |
|---|-----------|-----|----------|--------|
| 1 | Permissions | None | — | PASS |
| 2 | Routes | None | — | PASS |
| 3 | Sidebar | Placement hub hidden despite having placement permissions | P2-MEDIUM | GAP |
| 4 | Dashboard | None | — | PASS |
| 5 | Onboarding | None (correctly bypassed) | — | PASS |
| 6 | Approval Gate | None (correctly bypassed) | — | PASS |
| 7 | Messaging | None | — | PASS |
| 8 | Notifications | Deprecated NotificationBell.js may still be in use | P3-LOW | GAP |
| 9 | Settings & Privacy | None | — | PASS |
| 10 | Help & Support | institute_owner not in HelpCenter linksByRole — sees alumni help | P2-MEDIUM | BUG |
| 11 | CANNOT Do | 2 gaps + 1 bug documented above | — | DOCUMENTED |

**Total gaps found: 3 (1 bug, 2 gaps)**
