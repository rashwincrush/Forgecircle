# FSRD Admin Role — Ship-Ready Drill Handoff Packet

**Date:** 2026-08-04
**Project:** ForgeCircle
**Role:** Admin (institute_owner / admin / platform_owner)
**Drill Type:** Ship-Ready Drill (UI/UX + Code + DB Audit)
**Status:** COMPLETED with P0 blockers

---

## 1. Executive Summary

The Admin role was audited across 7 sidebar hubs (11 stages) plus Placement and Platform Operations. The audit covered frontend components, API layer, and database health. One P1 frontend fix was applied (Analytics chart data mapping). Two P0 issues were identified but require DB schema changes and founder decisions to resolve.

**Verdict: NOT SHIP-READY** — 2 P0 blockers remain (broken two-person approval workflow + security bypass in SystemAdministration tab).

---

## 2. Admin Role Journey (11 Stages across 7 Hubs)

| # | Stage | Hub | Key Component | Route |
|---|-------|-----|---------------|-------|
| 1 | Dashboard | Overview | AdminDashboardV3.jsx | /admin/dashboard |
| 2 | User Approval | Users | AdminUsersPage.jsx | /admin/users |
| 3 | Content Moderation | Content | ContentApproval.js | /admin/settings?tab=content |
| 4 | News Management | News | AdminNewsPage | /admin/settings?tab=news |
| 5 | Analytics | Analytics | Analytics.js | /admin/analytics |
| 6 | Company CRM | Placement | AdminCompaniesPage.jsx | /admin/companies |
| 7 | Placement Drives | Placement | AdminPlacementDriveDetailPage.jsx | /admin/placement-drives/:id |
| 8 | Payment Verification | Operations | PaymentVerificationQueue.jsx | /admin/payments |
| 9 | Breach Workflow | Security | AdminBreachWorkflow.jsx | /admin/breach-workflow |
| 10 | Super Admin Panel | Settings | SuperAdminPanel.js | /admin/settings?tab=super-admin |
| 11 | System Administration | Settings | AdminSettings.js (SystemAdministration) | /admin/settings?tab=system |

---

## 3. Issues Found

### P0 — Critical (Blockers)

#### P0-1: Two-Person Approval Workflow Completely Broken (Missing DB Infrastructure)

**Severity:** P0 — Security feature non-functional
**Files:** `SuperAdminPanel.js`, `apps/web/src/api/admin.js`
**DB Objects Missing:**
- `request_platform_owner_change` RPC — does NOT exist
- `approve_platform_owner_change` RPC — does NOT exist
- `platform_owner_role_changes` table — does NOT exist

**Evidence:**
- `SuperAdminPanel.js` lines 79-84 call `requestSuperAdminChange()` → `adminRpc('request_platform_owner_change', ...)` → PGRST202 error
- `SuperAdminPanel.js` lines 106-113 call `getPendingSuperAdminRequests()` → `supabase.from('platform_owner_role_changes').select(...)` → relation does not exist
- `SuperAdminPanel.js` lines 116-133 call `approveSuperAdminChange()` → `adminRpc('approve_platform_owner_change', ...)` → PGRST202 error
- No migration files exist for these objects (grep of `supabase/` returned 0 matches)

**Impact:**
- The "Super Admin" tab (the canonical path for super admin role changes) is completely non-functional
- Any attempt to request or approve a super admin role change will throw an error
- The two-person approval security control documented in P0-SEC comments is not enforced

**Required Fix (DB Migration — requires founder approval):**
1. Create `platform_owner_role_changes` table with columns: `id`, `target_user_id`, `requested_by`, `old_role`, `new_role`, `status`, `reason`, `rejection_reason`, `created_at`, `expires_at`, `resolved_at`, `resolved_by`
2. Enable RLS with policies restricting to `institute_owner` role only
3. Create `request_platform_owner_change(p_target_user_id, p_old_role, p_new_role)` SECURITY DEFINER RPC with:
   - MFA (AAL2) check
   - Self-request prevention
   - Expiration (24h default)
4. Create `approve_platform_owner_change(p_request_id, p_rejection_reason)` SECURITY DEFINER RPC with:
   - Self-approval prevention
   - MFA (AAL2) check
   - Role hierarchy enforcement

#### P0-2: Security Bypass — SystemAdministration Tab Allows Single-Person Super Admin Assignment

**Severity:** P0 — Security control bypass
**Files:** `AdminSettings.js` (lines 143-345, `SystemAdministration` component)
**Root Cause:** The "System" tab in Admin Settings renders `SystemAdministration`, which calls `changeUserRole()` directly (lines 178-183) → `assign_tenant_role` RPC. This bypasses the two-person approval workflow that `SuperAdminPanel.js` is supposed to enforce.

**Evidence:**
- `AdminSettings.js` line 424: `{ name: 'System', component: <SystemAdministration /> }`
- `AdminSettings.js` lines 169-198: `handleSuperAdminAssignment` calls `changeUserRole({ userId, currentUserId, oldRole, newRole: 'institute_owner' })` directly
- `changeUserRole.js` lines 58-62: calls `supabase.rpc('assign_tenant_role', ...)` — single-person, no approval queue
- `SuperAdminPanel.js` lines 79-84: calls `requestSuperAdminChange()` — two-person approval (but broken, see P0-1)

**Impact:**
- Any admin with `manage_settings` permission can promote a user to `institute_owner` (super admin) without two-person approval
- This defeats the entire purpose of the two-person approval security control
- The `SystemAdministration` component also lacks MFA (AAL2) verification, unlike `SuperAdminPanel.js` which checks MFA

**Required Fix:**
- **Option A (recommended):** Remove super admin assignment capability from `SystemAdministration` — it should only display the admin list, not allow role changes. Route all super admin role changes through `SuperAdminPanel.js`.
- **Option B:** Add MFA check and two-person approval to `SystemAdministration` (duplicate of SuperAdminPanel — not recommended).
- **Note:** Do NOT remove `SystemAdministration` entirely until P0-1 is fixed, as it's the only working path for super admin assignment.

### P1 — High Priority

#### P1-1: Analytics User Engagement Chart Shows Undefined Values (FIXED)

**Severity:** P1 — Data display bug
**File:** `apps/web/src/components/Admin/Analytics.js`
**Root Cause:** Data mapping (lines 107-113) sets `registrations`, `activeUsers`, `newConnections`, but the render (lines 641-649) reads `data.logins`, `data.profileViews`, `data.messages` — properties that are never set.

**Fix Applied:** Updated the render to use the actual field names (`registrations`, `activeUsers`, `newConnections`) with `?? 0` fallback. Labels updated from "Logins/Views/Messages" to "Registrations/Active Users/New Connections" to match the actual data from `get_admin_registration_chart` RPC.

**Verification:** Lint passes for Analytics.js. Build succeeds.

### P2 — Medium Priority

#### P2-1: AdminUsersPage Unused Import

**File:** `apps/web/src/components/Admin/users/AdminUsersPage.jsx` line 5
**Issue:** `isSuperAdminRole` imported but never used (lint warning)

#### P2-2: AdminUsersPage Unused Variable

**File:** `apps/web/src/components/Admin/users/AdminUsersPage.jsx` line 655
**Issue:** `data` assigned but never used (lint warning)

### P3 — Low Priority

#### P3-1: Test Infrastructure Broken (Pre-existing)

**Issue:** All 134 test files fail with `ReferenceError: expect is not defined` / `describe is not defined`. The vitest config is not loading `@testing-library/jest-dom` globals. This is a pre-existing issue affecting the entire test suite, not just Admin components.

#### P3-2: Lint Errors in Admin Test Files

**Files:**
- `AdminCompaniesPage.test.jsx` — `import/first` error, `testing-library/no-node-access` error
- `AdminPlacementDriveDetailPage.test.jsx` — unused `screen` import (warning)

---

## 4. DB Health Check Results

### Admin-Related Tables — RLS Status

| Table | RLS Enabled | Policy Count | Status |
|-------|-------------|--------------|--------|
| admin_actions | YES | 4 | PASS |
| admin_analytics_audit_log | YES | 4 | PASS |
| admin_impersonation_sessions | YES | 4 | PASS |
| privacy_incidents | YES | 4 | PASS |
| content_approvals | YES | 4 | PASS |
| platform_owner_role_changes | N/A | N/A | TABLE DOES NOT EXIST (P0-1) |

### Admin-Related RPCs — Existence Check

| RPC | Exists | Security Definer | Status |
|-----|--------|------------------|--------|
| assign_tenant_role | YES | YES | PASS |
| get_app_context | YES | YES | PASS |
| end_impersonation | YES | YES | PASS |
| get_admin_registration_chart | YES | YES | PASS |
| get_user_analytics | YES | YES | PASS |
| get_recent_activity | YES | YES | PASS |
| admin_pending_counts | YES | YES | PASS |
| export_admin_metrics | YES | YES | PASS |
| get_alumni_approved_count | YES | YES | PASS |
| list_admin_and_po_profiles | YES | YES | PASS |
| request_platform_owner_change | NO | N/A | MISSING (P0-1) |
| approve_platform_owner_change | NO | N/A | MISSING (P0-1) |

---

## 5. Fixes Applied

| ID | Severity | File | Change | Verified |
|----|----------|------|--------|----------|
| P1-1 | P1 | Analytics.js | Fixed chart data mapping: `data.logins/profileViews/messages` → `data.registrations/activeUsers/newConnections` with `?? 0` fallback | Lint PASS, Build PASS |

---

## 6. Verification Results

| Check | Result |
|-------|--------|
| Lint (Analytics.js) | PASS (0 errors, 0 warnings) |
| Lint (full project) | 19 errors, 78 warnings (all pre-existing, in test files) |
| Build | PASS (✓ built in 1m 56s) |
| Tests | 134/134 failed (pre-existing: `expect is not defined` — vitest globals config issue) |
| DB Health (admin tables) | 5/5 existing tables have RLS enabled with policies |

---

## 7. Components Audited

| Component | File | Lines | Issues |
|-----------|------|-------|--------|
| AdminGate | AdminGate.js | 20 | None |
| AdminDashboardV3 | AdminDashboard-V3.jsx | 304 | None |
| AdminUsersPage | users/AdminUsersPage.jsx | ~700 | P2-1, P2-2 (lint warnings) |
| ContentApproval | ContentApproval.js | ~460 | None |
| Analytics | Analytics.js | ~900 | P1-1 (FIXED) |
| AdminSettings | AdminSettings.js | 616 | P0-2 (security bypass) |
| SuperAdminPanel | SuperAdminPanel.js | 424 | P0-1 (broken workflow) |
| AdminBreachWorkflow | AdminBreachWorkflow.jsx | 352 | None (MFA gated, feature-flagged) |
| PaymentVerificationQueue | PaymentVerificationQueue.jsx | 399 | None |
| DataVerificationDashboard | DataVerificationDashboard.jsx | 199 | None |
| AdminCompaniesPage | placement/AdminCompaniesPage.jsx | 638 | None (P1-3 keyboard a11y already implemented) |
| AdminPlacementDriveDetailPage | placement/AdminPlacementDriveDetailPage.jsx | 517 | None |
| changeUserRole | utils/changeUserRole.js | 72 | None (works correctly, but bypasses two-person approval) |

---

## 8. Rollback Notes

### P1-1 Fix (Analytics.js chart mapping)

**Rollback:** Revert the edit in `Analytics.js` lines 638-651. The old code read `data.logins`, `data.profileViews`, `data.messages` (which were always undefined). The new code reads `data.registrations`, `data.activeUsers`, `data.newConnections` (which are the actual fields set by the data mapping at lines 107-113).

**Risk:** None — the old code displayed "undefined" for all values; the new code displays actual data.

---

## 9. Required Founder Decisions

1. **P0-1:** Approve creation of `platform_owner_role_changes` table + `request_platform_owner_change` and `approve_platform_owner_change` RPCs. This is a DB migration requiring careful security design.

2. **P0-2:** Decide whether to remove super admin assignment from `SystemAdministration` (Option A) or add MFA + two-person approval to it (Option B). Recommendation: Option A, but only after P0-1 is fixed.

3. **P3-1:** Approve fixing the vitest globals configuration so tests can run. This affects the entire project, not just Admin.

---

## 10. Next Steps (Fix Mode)

1. **Priority 1:** Create DB migration for `platform_owner_role_changes` table + RPCs (P0-1)
2. **Priority 2:** Remove super admin assignment from `SystemAdministration` after P0-1 is verified (P0-2)
3. **Priority 3:** Fix vitest globals config (P3-1)
4. **Priority 4:** Clean up lint warnings in AdminUsersPage (P2-1, P2-2)

---

*Generated: 2026-08-04 | FSRD Admin Role Drill | ForgeCircle*
