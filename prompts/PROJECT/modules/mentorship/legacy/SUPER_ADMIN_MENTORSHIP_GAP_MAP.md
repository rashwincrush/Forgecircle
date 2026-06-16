# Super Admin Mentorship Module — Discovery Mode Gap Map

**Role:** Super Admin  
**Module:** Mentorship  
**Discovery Date:** 2026-06-11  
**Status:** Discovery Complete — Awaiting Fix Mode Approval  
**Agent:** Super Admin Agent (Devin)

---

## 1. Super Admin Lifecycle Map

### 1.1 Current Super Admin Navigation Paths

| Path | Component | What SA Can Do |
|------|-----------|----------------|
| `/admin/settings` → Mentors tab | `AdminSettings.js` + `MentorsTab.jsx` | View all mentors, filter by status, search, approve, reject, force unavailable, export CSV |
| `/admin/mentor-approvals` | `AdminMentorApprovals.js` | View split queues (Alumni vs Admin mentor requests), approve/reject |
| `/mentorship?tab=requests` | `MentorshipRequestsDashboard.js` | View ALL mentorship requests platform-wide, accept/reject pending, schedule sessions |
| `/mentorship` | `MentorshipHub.jsx` | Navigate to Find Mentors, My Mentors, Requests, Calendar |

### 1.2 Current Super Admin Capabilities (Implemented)

| # | Capability | Evidence | Verdict |
|---|-----------|----------|---------|
| 1 | **View all mentors** | `MentorsTab.jsx:47-57` fetches from `mentors` joined to `profiles` | ✅ Works |
| 2 | **Filter mentors by status** | `MentorsTab.jsx:59-61` status filter (pending/approved/rejected/all) | ✅ Works |
| 3 | **Search mentors by name/email** | `MentorsTab.jsx:102-109` client-side search | ✅ Works |
| 4 | **Export mentor CSV** | `MentorsTab.jsx:13-30` `exportMentorsCSV()` | ✅ Works |
| 5 | **View mentor availability** | `MentorsTab.jsx:234-239` shows `is_available_for_mentorship` pill | ✅ Works |
| 6 | **View ALL mentorship requests** | `MentorshipRequestsDashboard.js:64-69` admin branch queries `mentorship_requests` unfiltered | ✅ Works |
| 7 | **Accept/reject mentorship requests** | `MentorshipRequestsDashboard.js:262-265` calls `acceptMentorshipRequest`/`rejectMentorshipRequest` → `mentorship_request_respond` RPC | ✅ SAFE |
| 8 | **Schedule sessions** | `MentorshipRequestsDashboard.js:269-278` shows Schedule Session button | ✅ Works |
| 9 | **View session scheduling status** | `MentorshipRequestsDashboard.js:246-258` shows `is_video_session_scheduled`, `scheduled_start_time`, `meeting_url` | ✅ Works |
| 10 | **Force mentor unavailable** | `MentorsTab.jsx:82-100` calls `adminForceMentorUnavailable` | ⚠️ UNSAFE (see Security) |
| 11 | **Approve mentor** | `MentorsTab.jsx:111-127` | ⚠️ UNSAFE (see Security) |
| 12 | **Reject mentor** | `MentorsTab.jsx:129-144` | ⚠️ UNSAFE (see Security) |

---

## 2. Critical Security/RLS Risks (🔴 Blockers)

### Risk S1: Mentor Approval Uses Direct Table Update (NO RPC)

| Detail | Evidence |
|--------|----------|
| **File** | `MentorsTab.jsx` |
| **Lines** | 116-119 |
| **Code** | `await supabase.from('mentors').update({ status: 'approved' }).eq('user_id', userId);` |
| **Impact** | Bypasses `admin_update_mentor_status` RPC. No role guard on frontend. RLS on `mentors` table may allow this, but there's no audit trail, no reason capture, no backend validation of eligibility. If RLS is bypassed or misconfigured, any authenticated user could approve mentors. |
| **Fix** | Replace with `adminUpdateMentorStatus(userId, 'approved')` from `services/adminMentorship.js` |

### Risk S2: Mentor Rejection Uses Direct Table Update (NO RPC)

| Detail | Evidence |
|--------|----------|
| **File** | `MentorsTab.jsx` |
| **Lines** | 133-136 |
| **Code** | `await supabase.from('mentors').update({ status: 'rejected' }).eq('user_id', userId);` |
| **Impact** | Same as S1. No backend validation. No reason captured. No audit trail. |
| **Fix** | Replace with `adminUpdateMentorStatus(userId, 'rejected')` |

### Risk S3: Force Unavailable Uses Direct Profile Update (NO RPC)

| Detail | Evidence |
|--------|----------|
| **File** | `services/mentorship.js:193-199` / `services/mentorship.ts:156-163` |
| **Code** | `await supabase.from('profiles').update({ is_available_for_mentorship: false }).eq('id', userId);` |
| **Called from** | `MentorsTab.jsx:91` |
| **Impact** | Direct update on `profiles` table. No role guard. No audit log. If called by non-admin, RLS on `profiles` should block, but this is fragile. |
| **Fix** | Replace with RPC call. Create `admin_force_mentor_unavailable(p_user_id)` or use `admin_update_mentor_status` if it also handles availability. |

### Risk S4: `admin_update_mentee_status` Uses Wrong JWT Claim Path

| Detail | Evidence |
|--------|----------|
| **File** | `schema.sql:2769-2800` (current definition) |
| **Bug** | `current_setting('request.jwt.claims', true)::jsonb->>'role'` reads top-level Postgres role (`authenticated`) instead of custom role |
| **Fix migration exists** | `20260610_fix_jwt_role_claim_path.sql:186-224` patches this |
| **Status** | May not be applied to local/remote DB. Must verify. |
| **Impact** | Admin users treated as `alumni`. `admin_update_mentee_status` returns `not_authorized` for legitimate admins. |

### Risk S5: `admin_update_mentor_status` Uses Wrong JWT Claim Path

| Detail | Evidence |
|--------|----------|
| **File** | `schema.sql:2803-2847` (current definition) |
| **Bug** | Same as S4 — reads `jwt->>'role'` instead of `jwt->'app_metadata'->>'role'` |
| **Fix migration exists** | `20260610_fix_jwt_role_claim_path.sql` |
| **Status** | May not be applied to local/remote DB. Must verify. |

### Risk S6: `is_site_admin()` Missing `SECURITY DEFINER`

| Detail | Evidence |
|--------|----------|
| **File** | `schema.sql:13316-13324` |
| **Bug** | No `SECURITY DEFINER`. When called from a `SECURITY DEFINER` function running as `postgres`, `profiles` table has `FORCE ROW SECURITY`, so `SELECT` fails silently → returns `FALSE` |
| **Fix migration exists** | `20260610_fix_is_site_admin_security_definer.sql:32-47` |
| **Status** | May not be applied. |
| **Impact** | All `is_site_admin()` checks inside SECURITY DEFINER functions return FALSE, breaking admin bypass in `mentorship_request_respond_v2`, `schedule_mentorship_video_session`, etc. |

---

## 3. Audit/History Gaps (🔴 Blockers)

| # | Gap | Evidence | Impact |
|---|-----|----------|--------|
| A1 | **No mentorship-specific audit trail** | `mentorship_audit_log` table does not exist | Cannot trace who approved a mentor, who rejected a request, who forced unavailable, when, and why |
| A2 | **Mentor approve/reject not logged** | `MentorsTab.jsx:116-144` — no `logActivity`, no `admin_actions` insert, no trigger captures actor+reason | Forensic gap: if a mentor is wrongly approved, no record of who did it |
| A3 | **Force unavailable not logged** | `services/mentorship.js:193-199` — no audit logging | No record of admin forcing mentor off |
| A4 | **Request accept/reject by admin not distinguished** | `MentorshipRequestsDashboard.js:262-265` uses same `acceptMentorshipRequest`/`rejectMentorshipRequest` as mentor — no `actor_role` field in RPC | Cannot distinguish "mentor accepted" from "admin accepted on behalf" |
| A5 | **No status history timeline** | `mentorship_requests` has single `status` column + `responded_at`. No history table. | Cannot see full lifecycle: pending → accepted → ended |
| A6 | **Admin actions not in `activity_events`** | `activity_events` table exists with `entity_type='mentorship'` enum value, but no trigger writes mentor approval/rejection to it | Platform-wide audit log missing mentorship admin actions |

**Note:** The `activity_events` table (canonical mutation log) and `admin_actions` table DO exist. The gap is that Super Admin mentorship actions are NOT being written to them.

---

## 4. UI/UX Gaps

### 4.1 Missing Information Display

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| U1 | **Admin cannot see request message/goals** | `MentorshipRequestsDashboard.js:236-258` renders: mentor name, mentee name, status chip, timestamp, video session info — NO `message`, NO `goals` | Add expandable detail or modal |
| U2 | **No mentor detail view** | `MentorsTab.jsx:211-280` renders table row only — no click-to-expand, no modal, no detail page | Add `MentorDetailModal` |
| U3 | **No request detail view** | `MentorshipRequestsDashboard.js:233-282` renders card with basic info — no detail modal | Add `RequestDetailModal` |
| U4 | **No relationship detail view** | No component shows full relationship with goals, progress, feedback, session history | Add relationship detail |

### 4.2 Missing Admin Actions

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| U5 | **Cannot cancel request as admin** | No cancel button in admin view. Only mentor can cancel via `mentorship_request_cancel` RPC | Add admin cancel with reason |
| U6 | **Cannot end relationship as admin** | No "End Relationship" button in `MentorshipRequestsDashboard.js` | Add admin end with reason |
| U7 | **Cannot assign/create relationship** | No UI to manually pair mentor+mentee | Add with eligibility checks |
| U8 | **No bulk operations** | `MentorsTab.jsx` has no checkboxes, no bulk action bar | Add bulk select + bulk approve/reject |
| U9 | **No admin session calendar** | `MentorshipCalendar.jsx` only shows own sessions | Add admin calendar with all sessions |
| U10 | **No analytics dashboard** | `Analytics.js` shows only `mentorshipsActive` count | Add mentorship-specific analytics panel |
| U11 | **No stuck request detector** | No badge, no filter, no alert for old pending requests | Add stale request count + list |

### 4.3 Missing UI States

| # | Gap | Evidence |
|---|-----|----------|
| U12 | **No loading state during approve/reject** | `MentorsTab.jsx:111-144` — no `loadingId` state per row. User can click multiple times. |
| U13 | **No confirmation dialog for destructive actions** | `handleApprove`, `handleReject`, `forceUnavailable` fire immediately without confirmation |
| U14 | **No reason field for reject/unavailable** | Mentor rejection and force unavailable happen without requiring a reason |
| U15 | **No empty state for scheduled sessions** | `MentorshipRequestsDashboard.js:246-258` — if no session scheduled, section is simply absent rather than showing "No sessions scheduled" |
| U16 | **No error retry in MentorsTab** | `MentorsTab.jsx:70-73` — shows "Failed to load mentors" but no retry button |

---

## 5. Direct Frontend Writes That Must Become RPCs

| # | File | Lines | Current Code | Should Be |
|---|------|-------|--------------|-----------|
| W1 | `MentorsTab.jsx` | 116-119 | `supabase.from('mentors').update({ status: 'approved' })` | `adminUpdateMentorStatus(userId, 'approved')` |
| W2 | `MentorsTab.jsx` | 133-136 | `supabase.from('mentors').update({ status: 'rejected' })` | `adminUpdateMentorStatus(userId, 'rejected')` |
| W3 | `services/mentorship.js` | 193-199 | `supabase.from('profiles').update({ is_available_for_mentorship: false })` | New RPC: `admin_force_mentor_unavailable(p_user_id)` |
| W4 | `services/mentorship.ts` | 156-163 | Same as W3 | Same fix |

**Note:** `MentorshipRequestsDashboard.js:262-265` accept/reject already uses `acceptMentorshipRequest`/`rejectMentorshipRequest` → `mentorship_request_respond` RPC. This is correct.

**Note:** `MentorshipRequestsDashboard.js:66-69` admin read of `mentorship_requests` is acceptable — read-only, RLS-protected, no state mutation.

---

## 6. Privacy/Unauthorized Access Risks

| # | Risk | Evidence | Mitigation |
|---|------|----------|------------|
| P1 | **Admin can see all request data** | `MentorshipRequestsDashboard.js:66-69` fetches `.select('*')` including `message`, `goals` | ✅ Acceptable for admin audit role. But message/goals are NOT rendered in UI — wasted bandwidth and hidden data. |
| P2 | **No DM content access** | ✅ CORRECT — `useOpenMentorshipChat.js` only opens chat for the relationship party. No admin DM reading. | ✅ Good |
| P3 | **Admin sees mentor email in MentorsTab** | `MentorsTab.jsx:226` shows `row.applicant?.email` | ✅ Acceptable for admin role |
| P4 | **RLS bypass via `is_site_admin()`** | `mentorship_request_respond_v2:15818-15822` allows admin to act on any request | ✅ Correct design, but depends on `is_site_admin()` being fixed (Risk S6) |

---

## 7. Test Plan for Super Admin

### 7.1 Tests to Add

| # | Test | Priority |
|---|------|----------|
| T1 | Super Admin can view all mentors in MentorsTab | P0 |
| T2 | Super Admin can filter mentors by pending/approved/rejected/all | P0 |
| T3 | Super Admin can search mentors by name/email | P0 |
| T4 | Super Admin can export mentor CSV | P1 |
| T5 | Super Admin can approve mentor via RPC (not direct update) | P0 |
| T6 | Super Admin can reject mentor via RPC (not direct update) | P0 |
| T7 | Super Admin can force mentor unavailable via RPC (not direct update) | P0 |
| T8 | Non-admin CANNOT approve/reject mentor | P0 |
| T9 | Super Admin can view all mentorship requests | P0 |
| T10 | Super Admin can see request message and goals | P0 |
| T11 | Super Admin can accept request on behalf | P1 |
| T12 | Super Admin can reject request on behalf | P1 |
| T13 | Super Admin can cancel request with reason | P1 |
| T14 | Super Admin can end relationship with reason | P1 |
| T15 | Every admin action writes to audit log | P0 |
| T16 | Audit log is append-only (no edits/deletes by users) | P0 |
| T17 | RLS prevents non-admin from reading audit log | P0 |
| T18 | `is_site_admin()` returns TRUE for admin inside SECURITY DEFINER function | P0 |
| T19 | `admin_update_mentor_status` works with `app_metadata->>'role'` | P0 |
| T20 | `admin_update_mentee_status` works with `app_metadata->>'role'` | P0 |

### 7.2 Manual UAT Checklist

- [ ] Login as Super Admin → `/admin/settings` → Mentors tab loads
- [ ] Approve a pending mentor → status changes to approved → toast success
- [ ] Reject a pending mentor → status changes to rejected → toast success
- [ ] Force an approved mentor unavailable → `is_available_for_mentorship` becomes false
- [ ] Navigate to `/mentorship?tab=requests` → see ALL requests (not just own)
- [ ] Click on a request → see message and goals
- [ ] Accept a pending request as admin → relationship created
- [ ] Reject a pending request as admin → status changed
- [ ] Verify audit log has entries for all above actions

---

## 8. Super Admin Readiness Score

| Category | Weight | Score | Notes |
|----------|--------|-------|-------|
| **Security** | 30% | 30/100 | 3 critical direct-write vulnerabilities (S1-S3) + 3 backend JWT/SD bugs (S4-S6) |
| **Audit Trail** | 20% | 10/100 | No mentorship-specific audit. No logging of admin actions. |
| **Core UI** | 20% | 60/100 | Can see mentors and requests. Cannot see message/goals. No detail modals. |
| **Admin Actions** | 15% | 40/100 | Can approve/reject but UNSAFELY. Cannot cancel request, end relationship, bulk ops. |
| **Analytics/Oversight** | 10% | 20/100 | Only `mentorshipsActive` count. No dashboard. |
| **Tests** | 5% | 0/100 | Zero mentorship tests found in codebase. |

### **Overall Readiness: 29/100 — NOT PRODUCTION READY**

---

## 9. Blocker List (Must Fix Before Production)

### 🔴 P0 Blockers (Fix Immediately)

| # | Blocker | File | Fix |
|---|---------|------|-----|
| B1 | `handleApprove` does direct `.update()` on `mentors` table | `MentorsTab.jsx:116-119` | Use `adminUpdateMentorStatus` RPC |
| B2 | `handleReject` does direct `.update()` on `mentors` table | `MentorsTab.jsx:133-136` | Use `adminUpdateMentorStatus` RPC |
| B3 | `adminForceMentorUnavailable` does direct `.update()` on `profiles` | `services/mentorship.js:193-199` | Create/use RPC |
| B4 | `admin_update_mentor_status` uses wrong JWT claim path | `schema.sql:2803-2847` | Apply migration `20260610_fix_jwt_role_claim_path.sql` |
| B5 | `admin_update_mentee_status` uses wrong JWT claim path | `schema.sql:2769-2800` | Apply migration `20260610_fix_jwt_role_claim_path.sql` |
| B6 | `is_site_admin()` missing `SECURITY DEFINER` | `schema.sql:13316-13324` | Apply migration `20260610_fix_is_site_admin_security_definer.sql` |

### 🟡 P1 Blockers (Fix Before UAT)

| # | Blocker | File | Fix |
|---|---------|------|-----|
| B7 | Admin cannot see request `message`/`goals` | `MentorshipRequestsDashboard.js:236-258` | Add detail modal |
| B8 | No mentorship audit trail | N/A | Create `mentorship_audit_log` table + RPC |
| B9 | No confirmation/reason dialogs for approve/reject | `MentorsTab.jsx:111-144` | Add confirmation + reason input |
| B10 | No loading state per-row | `MentorsTab.jsx` | Add `processingId` state |

### 🟢 P2 Gaps (Nice-to-Have)

| # | Gap | File |
|---|-----|------|
| B11 | No mentor detail modal | `MentorsTab.jsx` |
| B12 | No admin cancel request | `MentorshipRequestsDashboard.js` |
| B13 | No admin end relationship | `MentorshipRequestsDashboard.js` |
| B14 | No bulk operations | `MentorsTab.jsx` |
| B15 | No analytics dashboard | `Analytics.js` |
| B16 | No stuck request detector | `MentorshipRequestsDashboard.js` |
| B17 | No admin session calendar | New component |

---

## 10. Shared Dependencies with Other Roles

These items require backend changes that would benefit ALL roles, not just Super Admin. If another agent is working on these, coordinate:

| # | Shared Item | Why Shared |
|---|-------------|-----------|
| SH1 | `mentorship_audit_log` table | All roles' actions should be logged (mentor accepts, mentee cancels, admin overrides) |
| SH2 | `is_site_admin()` fix | Fixes admin bypass for ALL modules (jobs, events, groups, mentorship) |
| SH3 | `mentorship_request_respond_v2` reason field | Mentor rejection should also support reason |
| SH4 | `mentor_availability` UI | Mentor needs slot UI; Admin needs oversight |
| SH5 | `get_mentorship_analytics()` RPC | Used by admin dashboard, but data comes from all roles |

---

## 11. Recommended Fix Mode Scope

Given the readiness score of **29/100**, I recommend:

### Phase 1: Fix P0 Security Blockers (Critical)
1. Replace direct updates in `MentorsTab.jsx` with RPC calls
2. Replace `adminForceMentorUnavailable` with RPC
3. Verify/apply JWT claim path fix migrations
4. Verify/apply `is_site_admin()` SECURITY DEFINER fix
5. Add confirmation + reason dialogs to approve/reject/unavailable
6. Add per-row loading state

### Phase 2: Fix P1 Audit + UI Blockers (UAT-Ready)
7. Create `mentorship_audit_log` table with RLS
8. Wire all admin actions to write audit entries
9. Add request detail modal showing message/goals
10. Add mentor detail modal

### Phase 3: P2 Enterprise Features (Post-UAT)
11. Admin cancel request / end relationship
12. Bulk operations
13. Analytics dashboard
14. Stuck request detector
15. Admin calendar

---

## 12. Go/No-Go Decision

**Fix Mode is NOT safe to start for production** until:
- [ ] User approves which phases to implement
- [ ] User confirms no other agent is editing `MentorsTab.jsx`, `MentorshipRequestsDashboard.js`, `services/mentorship.js`, `services/mentorship.ts` concurrently
- [ ] User confirms migration application status (`20260610_fix_jwt_role_claim_path.sql`, `20260610_fix_is_site_admin_security_definer.sql`)

**Fix Mode IS safe to start for development/UAT** because:
- All changes are additive or replacing unsafe patterns with safe ones
- No destructive schema changes in Phase 1-2
- Rollback path: revert commits, re-apply old code

---

*End of Super Admin Discovery Mode Gap Map. Awaiting approval to enter Fix Mode.*
