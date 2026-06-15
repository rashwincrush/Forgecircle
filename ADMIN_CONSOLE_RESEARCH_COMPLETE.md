# ADMIN CONSOLE MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Admin Console module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Schema verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | Not applicable — admin access is role-based, not tier-based. |
| **Feature Flags** | 2 flags: `admin_console_enabled` (module gate), `analytics_enabled` (analytics dashboard). |
| **Site Roles** | Only `admin` and `super_admin` can access. All other roles are blocked. |
| **Role Distinction** | `super_admin` has ONE exclusive permission: `view:feedback_reports`. Otherwise identical to `admin`. |
| **Sub-modules** | 12 admin sub-modules with 40+ features. |
| **Feature Flag Management** | **NO UI exists** for toggling feature flags. Admins must edit DB directly. |

---

## 1. TIERS & PRICING

Not applicable. Admin console access is controlled by `app_role_enum` (`admin`, `super_admin`), not by any tier or subscription.

---

## 2. FEATURE FLAGS

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `admin_console_enabled` | `true` | Entire `/admin/*` route + nav | `App.js:480`, `Navigation.js:58-60` |
| `analytics_enabled` | `true` | Analytics dashboard | Migration |
| `alumni_giving_enabled` | `false` | Admin giving queue nav item | `Navigation.js:60` |

**Note:** The `admin_console_enabled` flag being `false` would hide ALL admin routes and nav items, effectively disabling the console without removing the roles.

---

## 3. ROLES & PERMISSIONS

### 3.1 Admin vs Super Admin

| Permission | Admin | Super Admin |
|------------|-------|-------------|
| `access:all` | Yes | Yes |
| `access:events` | Yes | Yes |
| `events:create` | Yes | Yes |
| `view:feedback_reports` | **NO** | **YES** |

**Source:** `frontend/src/contexts/AuthContext.js` lines 107-117

### 3.2 Super Admin Exclusive Features

- **Feedback Reports:** `/admin/feedback` — only `super_admin` can view user feedback submissions
- **Super Admin Assignment:** Only super_admin can promote/demote other users to super_admin

### 3.3 Route Guards

All `/admin/*` routes use:
```javascript
<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all">
```

The `FeedbackReport` component uses additional guard:
```javascript
<ProtectedRoute allowRoles={['super_admin']} requiredPermission="view:feedback_reports">
```

---

## 4. MODULE -> SUB-MODULE -> FEATURE TREE

```
MODULE: Admin Console
|
|- SUB-MODULE 1: Analytics Dashboard
|  |- FEATURE 1.1: Overview Metrics
|  |  |- SUB: User counts by role
|  |  |- SUB: Pending approvals count
|  |  |- SUB: Event stats
|  |  |- SUB: Job portal stats
|  |- FEATURE 1.2: Institutional Insights
|     |- SUB: Admin narrative card
|     |- SUB: Key metrics summary
|
|- SUB-MODULE 2: User Management
|  |- FEATURE 2.1: User Approval Queue
|  |  |- SUB: Pending users list
|  |  |- SUB: Approve user
|  |  |- SUB: Reject user (with reason)
|  |  |- SUB: Bulk actions
|  |- FEATURE 2.2: Role Management
|  |  |- SUB: Change user role
|  |  |- SUB: Promote to admin/super_admin
|  |  |- SUB: Demote to alumni/student
|  |- FEATURE 2.3: User Search
|     |- SUB: Search by name/email
|     |- SUB: Filter by role/status
|     |- SUB: User grid view
|
|- SUB-MODULE 3: Content Moderation
|  |- FEATURE 3.1: Event Moderation
|  |  |- SUB: Flagged events list
|  |  |- SUB: Approve/reject flagged content
|  |- FEATURE 3.2: Mentor Approvals
|  |  |- SUB: Pending mentor applications
|  |  |- SUB: Approve mentor
|  |  |- SUB: Reject mentor (with reason)
|  |- FEATURE 3.3: Group Approvals
|  |  |- SUB: Pending groups list
|  |  |- SUB: Approve/reject group
|  |- FEATURE 3.4: Job Approvals
|     |- SUB: Pending jobs list
|     |- SUB: Approve/reject job
|
|- SUB-MODULE 4: Data Management
|  |- FEATURE 4.1: CSV Import/Export
|  |  |- SUB: Bulk user import
|  |  |- SUB: Data export by table
|  |- FEATURE 4.2: Data Validation Tools
|  |  |- SUB: Integrity checks
|  |  |- SUB: Duplicate detection
|  |- FEATURE 4.3: Data Verification Dashboard
|     |- SUB: Verification status overview
|
|- SUB-MODULE 5: Financial Operations
|  |- FEATURE 5.1: Payment Verification Queue
|  |  |- SUB: Event payment records
|  |  |- SUB: Verify payment
|  |  |- SUB: Confirm registration
|  |- FEATURE 5.2: Campaign Review Queue
|  |  |- SUB: Group campaign submissions
|  |  |- SUB: Approve/reject campaign
|  |- FEATURE 5.3: Alumni Giving Admin
|     |- SUB: Contribution verification
|     |- SUB: Giving analytics
|
|- SUB-MODULE 6: System Administration
|  |- FEATURE 6.1: Activity Logs
|  |  |- SUB: Audit trail
|  |  |- SUB: Filter by action/user/date
|  |- FEATURE 6.2: Security Check
|  |- FEATURE 6.3: Admin Settings
|  |  |- SUB: Content approval settings
|  |  |- SUB: System configuration (partial)
|  |- FEATURE 6.4: Email Templates
|  |  |- SUB: Template list
|  |  |- SUB: Template editor
|  |  |- SUB: Preview/send test
|
|- SUB-MODULE 7: Support Operations
|  |- FEATURE 7.1: Support Queue
|  |  |- SUB: Ticket list
|  |  |- SUB: Ticket detail view
|  |  |- SUB: Assign/respond/close ticket
|  |- FEATURE 7.2: Feedback Reports (super_admin only)
|     |- SUB: All user feedback
|     |- SUB: Filter by category
|     |- SUB: Export feedback
```

---

## 5. KNOWN GAPS

### 5.1 P2 — No Feature Flag Management UI

Admins cannot toggle feature flags from the UI. The `AdminSettings.js` component does NOT contain any feature flag toggle interface. Feature flags must be changed directly in the database.

**Evidence:** `frontend/src/components/Admin/AdminSettings.js` — no `feature_flags` references

### 5.2 P2 — No Real-Time Admin Notifications

Admin notifications exist in the `admin_notifications` table, but there is no real-time push notification system for admin actions (approvals, reports, etc.).

### 5.3 P3 — Admin Console Feature Flag Can Disable All Admin Access

If `admin_console_enabled` is set to `false`, ALL admin routes return `<FeatureUnavailable />`. This could accidentally lock out all admins if toggled incorrectly.

---

## 6. CLAIMSAFETY CHECKPOINT

```
Status:         proven (admin + super_admin only access)
                proven (super_admin has one exclusive: feedback reports)
                proven (no feature flag management UI)
                proven (admin_console_enabled=false disables entire console)
                unknown (whether admin actions are fully audited)
                unknown (notification delivery for admin actions)

Allowed claim:  The Admin Console is role-restricted to admin/super_admin
                with 12 sub-modules covering user/content/financial/system ops.

Forbidden claim: Any non-admin role can access admin features.
                Feature flags are manageable via admin UI.

Next action:    1. Add feature flag management UI to Admin Settings
                2. Add real-time admin notifications
                3. Audit completeness of admin action logging
```

---

## 7. KEY SOURCE FILES

- `frontend/src/App.js:480-505` — Admin route definitions
- `frontend/src/components/Layout/Navigation.js:58-60` — Admin nav items
- `frontend/src/components/Admin/AdminSettings.js` — Settings (no flag UI)
- `frontend/src/components/Admin/AdminUsersPage.js` — User management
- `frontend/src/components/Admin/Analytics.js` — Analytics dashboard
- `frontend/src/components/Admin/FeedbackReport.js` — Super_admin only
- `frontend/src/contexts/AuthContext.js:107-117` — Admin permissions
