# Mentorship Module — Admin Role Discovery Report

**Generated:** 2026-06-11
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** @Council (@DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @UXReviewer)
**Status:** Discovery Complete — Fix Mode NOT yet approved
**Scope:** Admin role ONLY. Super Admin work is explicitly excluded per council decision.

---

## 1. Executive Summary

Admin role readiness for the Mentorship module is **~45%**. The foundational backend exists (secure RPCs for mentor/mentee status, RLS, scheduling audit, session history), but the Admin frontend has critical security vulnerabilities, missing audit integration, and incomplete oversight capabilities.

**Do not claim production readiness.**

---

## 2. Admin Lifecycle Map

### 2.1 Current Lifecycle

```
[Applicant] --submits mentor profile--> [mentors.status = 'pending']
                                            |
                                            v
[Admin] --reviews--> [AdminMentorApprovals.js] --approves/rejects--> [admin_update_mentor_status RPC]
                                            |
                                            v
[Admin] --views all requests--> [MentorshipRequestsDashboard.js] (isAdmin branch)
                                            |
                                            v
[Admin] --can accept/reject on behalf--> [mentorship_request_respond RPC]
                                            |
                                            v
[Admin] --views mentor list--> [MentorsTab.jsx] --approve/reject/force-unavailable
                                            |
                                            v
[Admin] --no audit trail, no reason, no detail view
```

### 2.2 What Admin Can See (Read)

| Capability | Status | Evidence |
|------------|--------|----------|
| Pending mentor applications | Implemented | `AdminMentorApprovals.js` |
| All mentorship requests | Implemented | `MentorshipRequestsDashboard.js` isAdmin branch |
| Mentor list with status filter | Implemented | `MentorsTab.jsx` |
| Mentor availability flag | Implemented | `MentorsTab.jsx` reads `is_available_for_mentorship` |
| Basic CSV export of mentors | Implemented | `MentorsTab.jsx` `exportMentorsCSV()` |
| Active mentorship metrics | Partial | `get_admin_dashboard_metrics` RPC returns `mentorships_active` count only |

### 2.3 What Admin Can Create

| Capability | Status | Evidence |
|------------|--------|----------|
| Approve/reject mentor application | Implemented | `admin_update_mentor_status` RPC |
| Set mentee status | Implemented | `admin_update_mentee_status` RPC |
| Force mentor unavailable | **DIRECT WRITE (unsafe)** | `services/mentorship.js` `adminForceMentorUnavailable` |
| Create/assign relationship | Missing | No UI or RPC |
| Schedule session on behalf | Missing | No admin scheduling UI |

### 2.4 What Admin Can Update

| Capability | Status | Evidence |
|------------|--------|----------|
| Mentor status (approve/reject) | Implemented | `admin_update_mentor_status` RPC via `AdminMentorApprovals.js` |
| Mentee status | Implemented | `admin_update_mentee_status` RPC via `AdminUsersPage.jsx` |
| Force mentor unavailable | **DIRECT WRITE** | `services/mentorship.js:193-199` |
| Override request status (accept/reject) | Partial | `MentorshipRequestsDashboard.js` admin can click accept/reject; no mandatory reason |
| End relationship with reason | Missing | No admin UI |
| Reschedule/cancel session | Missing | No admin UI |

### 2.5 What Admin Can Cancel/End

| Capability | Status | Evidence |
|------------|--------|----------|
| Cancel pending request on behalf | Partial | Admin can click cancel in `MentorshipRequestsDashboard.js` but no explicit admin override RPC |
| End active relationship with reason | Missing | No admin UI or RPC |
| Force end all mentorships between users | Missing | `mentorship_end_all_between` exists but no admin UI |

### 2.6 What Admin Can Export

| Capability | Status | Evidence |
|------------|--------|----------|
| Export mentors CSV | Implemented | `MentorsTab.jsx` exports name, email, status, created_at |
| Export requests | Missing | No UI or RPC |
| Export relationships | Missing | No UI or RPC |
| Export sessions | Missing | No UI or RPC |
| Export audit trail | Missing | No audit trail to export |

### 2.7 What Admin Receives (Notifications)

| Capability | Status | Evidence |
|------------|--------|----------|
| New mentor application notification | Implemented | `notify_admins_new_mentor` trigger |
| Mentorship-specific admin notifications | Missing | No dedicated admin notification type for stuck requests, capacity alerts, etc. |

---

## 3. Implemented Capabilities with File/Function Evidence

| # | Capability | File | Function/Line |
|---|-----------|------|---------------|
| 1 | View pending mentor approvals | `AdminMentorApprovals.js` | `fetchPending()` |
| 2 | Approve/reject mentor via secure RPC | `services/adminMentorship.js` | `adminUpdateMentorStatus()` |
| 3 | Set mentee status via secure RPC | `services/adminMentorship.js` | `adminUpdateMenteeStatus()` |
| 4 | View all mentorship requests | `MentorshipRequestsDashboard.js` | `fetchRequests()` (isAdmin branch) |
| 5 | Accept/reject request on behalf | `MentorshipRequestsDashboard.js` | `handleAction()` |
| 6 | View mentor list with filters | `components/Admin/MentorsTab.jsx` | `fetchRows()` |
| 7 | Basic CSV export | `components/Admin/MentorsTab.jsx` | `exportMentorsCSV()` |
| 8 | Mentor availability toggle (read) | `components/Admin/MentorsTab.jsx` | `forceUnavailable()` |
| 9 | Admin dashboard metrics (basic count) | `get_admin_dashboard_metrics` RPC | Returns `mentorships_active` |

---

## 4. Missing Capabilities

| # | Capability | Priority | Notes |
|---|-----------|----------|-------|
| 1 | Mentor detail view/modal | P1 | Admin sees list only; cannot inspect full profile, capacity, requests, relationships |
| 2 | Request detail with message/goals | P1 | `MentorshipRequestsDashboard.js` selects `*` but UI does not render `message` or `goals` |
| 3 | Request status timeline/audit | P1 | No history of when request was created, responded, cancelled |
| 4 | Admin session calendar oversight | P1 | Cannot see all scheduled sessions |
| 5 | Stuck request detector | P1 | No UI for pending requests older than N days |
| 6 | Mentorship analytics dashboard | P1 | Only single count from `get_admin_dashboard_metrics` |
| 7 | Bulk mentor operations | P1 | One-by-one approval only |
| 8 | Admin relationship override (end with reason) | P1 | No UI or RPC for admin to end relationships |
| 9 | Admin session override (reschedule/cancel with reason) | P1 | No UI or RPC |
| 10 | Export requests, relationships, sessions | P2 | Only mentor CSV exists |
| 11 | Dedicated admin notification center for mentorship | P2 | No admin-specific mentorship alerts |

---

## 5. Security/RLS Risks

### P0 — Critical

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S1 | `MentorsTab.jsx` does **direct `.update()` on `mentors` table** for approve/reject | `MentorsTab.jsx:116-127, 129-144` | Bypasses `admin_update_mentor_status` RPC, bypasses student-block guard, bypasses audit logging |
| S2 | `adminForceMentorUnavailable()` does **direct `.update()` on `profiles`** | `services/mentorship.js:193-199` | No RPC guard, no audit log, no reason field |
| S3 | Core mentorship RPCs **MISSING from version control** | Not found in any `.sql` migration file | Operational risk; cannot verify security on restore |
| S4 | `admin_update_mentee_status` may use wrong JWT claim path | `schema.sql` vs `20260610_fix_jwt_role_claim_path.sql` | May fail or be bypassed if migration not applied |

### P1 — High

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S5 | `admin_update_mentor_status` and `admin_update_mentee_status` do **NOT write audit logs** | `20251215_admin_update_mentorship_status.sql` | No traceability of who changed what when |
| S6 | `MentorshipRequestsDashboard.js` admin branch reads base table directly | `MentorshipRequestsDashboard.js:66-71` | Relies on frontend `isAdmin` flag; should use admin RPC or verified RLS policy |
| S7 | No mandatory reason for admin reject/cancel/force-unavailable | UI lacks reason fields | Poor audit quality, poor user experience |
| S8 | `AuthContext.isAdmin` includes legacy `profile?.is_admin` flag | `AuthContext.js` (assumed) | Potential privilege escalation if boolean is stale |

### P2 — Medium

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S9 | `checkSchedulingConflicts()` reads `mentorship_requests` directly | `api/mentorshipApi.js:131-141` | Read-only but not RPC-encapsulated |

---

## 6. Audit/History Gaps

### What IS Audited
- **Scheduling changes:** `mentorship_schedule_audit` table (schedule, reschedule, cancel, meeting_link_update)
- **Session completions:** `sessions_history` table
- **Admin restore/delete user:** `admin_actions` / `activity_log` (in general admin, not mentorship-specific)

### What is NOT Audited
- Mentor application submitted
- Mentor approved / rejected by admin
- Mentee status changed by admin
- Mentorship request created / accepted / rejected / cancelled
- Mentorship relationship created / ended
- Mentor availability toggled
- Admin override on request
- Bulk operations

---

## 7. UI/UX Gaps

| # | Gap | Evidence |
|---|-----|----------|
| 1 | No empty state for admin request view when no requests | `MentorshipRequestsDashboard.js` has generic "No mentorship requests found" |
| 2 | No loading skeletons in admin views | `AdminMentorApprovals.js` uses `CircularProgress` only; `MentorsTab.jsx` has skeletons but `AdminMentorApprovals.js` does not |
| 3 | No error retry in `AdminMentorApprovals.js` | Single error Alert, no retry button |
| 4 | No request detail modal | Admin cannot see `message`, `goals`, `responded_at`, `responded_by` |
| 5 | No mentor detail modal/page | `MentorsTab.jsx` is list-only |
| 6 | No validation feedback on admin actions | `handleDecision` in `AdminMentorApprovals.js` shows toast but no inline form validation |
| 7 | No confirmation dialog for approve/reject | Immediate action, no "Are you sure?" |
| 8 | No reason field for any admin action | Approve, reject, force-unavailable all lack reason input |
| 9 | No admin calendar/session oversight | No component exists |
| 10 | No stuck-request highlighting | Old pending requests look identical to new ones |

---

## 8. Required Fixes (Admin Role Only)

### Phase 1: Security Hardening (P0)
1. Replace direct writes in `MentorsTab.jsx` with `adminUpdateMentorStatus()` RPC calls
2. Replace `adminForceMentorUnavailable()` direct write with secure RPC + audit log
3. Dump missing core mentorship RPCs from active DB and add to version control as migration
4. Verify `admin_update_mentee_status` JWT claim path is fixed in schema.sql or apply migration
5. Remove `profile?.is_admin` from `isAdmin` derivation

### Phase 2: Audit Trail (P0)
6. Add `admin_actions` insert to `admin_update_mentor_status` and `admin_update_mentee_status`
7. Create `mentorship_audit_log` table with RLS
8. Wire audit logging into all admin status transitions

### Phase 3: Admin UI Completion (P1)
9. Add `message` and `goals` display to `MentorshipRequestsDashboard.js` admin view
10. Add `responded_at`, `responded_by`, `created_at` to request cards
11. Build `AdminMentorDetailModal` with full profile, capacity, requests, relationships
12. Add mandatory reason field to all admin approve/reject/force-unavailable actions
13. Add confirmation dialogs for destructive actions
14. Add admin session oversight view (list or calendar)
15. Add stuck request detector (pending > N days with admin resolve actions)

### Phase 4: Export & Analytics (P1-P2)
16. Export requests, relationships, sessions CSV
17. Build mentorship analytics dashboard (acceptance rate, response time, utilization)

---

## 9. Test Plan

| # | Test | Type |
|---|------|------|
| 1 | Admin can approve mentor via RPC | E2E |
| 2 | Admin can reject mentor via RPC | E2E |
| 3 | Direct write to `mentors` table is blocked for non-admin | RLS/Integration |
| 4 | `admin_update_mentor_status` rejects student targets | RPC/Unit |
| 5 | `admin_update_mentor_status` writes to `admin_actions` | Integration |
| 6 | Admin can view all requests but not other admins' private data | RLS |
| 7 | Admin can accept/reject request on behalf with reason | E2E |
| 8 | Admin cannot accept/reject without mandatory reason | E2E |
| 9 | Stuck request detector returns correct rows | RPC/Unit |
| 10 | Mentor CSV export contains expected columns | E2E |
| 11 | `adminForceMentorUnavailable` is removed and replaced with RPC | Integration |
| 12 | Core mentorship RPCs exist in version control | Schema/Regression |

---

## 10. Shared Dependencies with Super Admin Agent

**DO NOT EDIT THESE — flag to Super Admin agent:**

| Dependency | Why Shared | Location |
|------------|-----------|----------|
| `admin_update_mentor_status` RPC | Both Admin and Super Admin call this | `services/adminMentorship.js`, `AdminUsersPage.jsx` |
| `admin_update_mentee_status` RPC | Both Admin and Super Admin call this | `services/adminMentorship.js`, `AdminUsersPage.jsx` |
| `MentorsTab.jsx` | Super Admin agent is handling full mentor management | `components/Admin/MentorsTab.jsx` |
| `AuthContext.isAdmin` | Changes affect all admin roles | `contexts/AuthContext.js` |
| `mentorship_request_respond` RPC | Both Admin and Super Admin may override requests | `MentorshipRequestsDashboard.js` |
| `activity_log` / `admin_actions` tables | Shared audit infrastructure | Database |

---

## 11. Verdict

**Admin Role Readiness: ~45%**

- Backend foundation (RPCs, RLS, triggers): 70%
- Admin frontend security: 25% (critical direct writes present)
- Admin frontend completeness: 30% (missing detail views, analytics, bulk ops)
- Audit/history: 20% (scheduling audited, nothing else)
- Tests: 0%

**Fix Mode is NOT safe to start until:**
1. Super Admin agent confirms which files they are touching (to avoid merge conflicts on `MentorsTab.jsx`, `AdminUsersPage.jsx`, `services/mentorship.js`)
2. A migration strategy is agreed for the missing core RPCs (shared dependency)
3. The council approves the phased fix plan above

**Blockers to Production:**
- P0: `MentorsTab.jsx` direct writes
- P0: `adminForceMentorUnavailable` direct write
- P0: Missing core RPCs in version control
- P0: No general mentorship audit trail
- P1: No mandatory reason fields for admin actions
- P1: No request detail (message/goals) in admin view
