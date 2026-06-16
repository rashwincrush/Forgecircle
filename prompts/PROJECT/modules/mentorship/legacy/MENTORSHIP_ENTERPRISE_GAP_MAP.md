# Mentorship Module — Enterprise/Audit-Grade Gap Map & Discovery Report

**Generated:** 2026-06-11
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** @Council (@DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @UXReviewer)
**Status:** Discovery Complete — Awaiting Fix Mode Approval

---

## 1. Executive Summary

The Mentorship module has a **solid backend foundation** (RLS, triggers, scheduling audit, session history, student-mentor blocks, secure admin RPCs for mentor/mentee status) but is **not enterprise/audit-grade** due to critical gaps in:

1. **Unsafe direct frontend writes** (P0)
2. **Missing core RPC definitions in version control** (P0)
3. **No general mentorship status audit trail** (P0)
4. **Admin views lack request detail (message/goals, timeline)** (P1)
5. **No availability slot management** (only boolean toggle) (P1)
6. **No mentorship analytics, stuck-request detector, or bulk ops** (P1)
7. **Zero automated tests** for any mentorship flow (P1)
8. **No mentor detail view or admin session calendar** (P1)
9. **Admin mentor approval/rejection lacks mandatory reason and audit logging** (P1)

**Verdict before fix:** The module is founder-UAT functional for the happy path, but fails enterprise security, audit, and observability requirements.

---

## 2. Role-by-Role Lifecycle Matrix

### A. Student / Mentee

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Access mentorship** | ✅ Implemented | Feature flag `mentorship_enabled`; route guarded by `request:mentorship` permission in `AuthContext.js`. |
| **Browse approved mentors** | ✅ Implemented | `FindMentorsPanel.jsx` uses `get_mentors_for_current_mentee` RPC. Filters by `is_available_for_mentorship` and capacity. |
| **Filter/search mentors** | ⚠️ Partial | Client-side text search only (name, org, title). No backend filter by expertise/industry/department. |
| **View mentor profile/card** | ✅ Implemented | `MentorProfile.js`, `MentorMatchCard.jsx`, `FindMentorsPanel.jsx` render capacity pill and basic profile. |
| **Send request with message + goals** | ✅ Implemented | `createMentorshipRequest` RPC (`mentorship_request_create`) via `api/mentorshipApi.js`. |
| **Prevent duplicate active/pending request** | ✅ Implemented | Backend enforces duplicate check (frontend maps `DUPLICATE_ACTIVE_REQUEST` error). |
| **Prevent request if mentor unavailable/at capacity** | ✅ Implemented | Backend enforces availability and capacity; frontend filters accepting-only and shows capacity state. |
| **Track request status** | ✅ Implemented | `RequestsPanel.jsx` shows `pending`, `accepted`, `rejected`, `cancelled_by_user`, `cancelled_by_system`. |
| **Cancel pending request** | ✅ Implemented | `cancelMentorshipRequest` RPC (`mentorship_request_cancel`) via `api/mentorshipApi.js`. |
| **See active relationship** | ✅ Implemented | `MyMentorsPanel.jsx` / `MyMenteesPanel.jsx` and `useMentorshipSummary` hook. |
| **Open mentorship chat** | ✅ Implemented | `useOpenMentorshipChat.js` calls `mentorship_open_chat` RPC. |
| **Schedule/reschedule/cancel session** | ⚠️ Partial | `ScheduleVideoSessionModal.jsx` + `schedule_mentorship_video_session` RPC exist. **No UI for mentor/mentee to *reschedule* or *cancel* an already-scheduled session.** |
| **See session history** | ⚠️ Partial | `sessions_history` table exists with RLS. **No frontend UI to view session history for mentee.** |
| **End mentorship with reason** | ⚠️ Partial | `endMentorshipRelationship` RPC (`mentorship_relationship_end`) exists. **Reason is optional in UI, not mandatory.** |
| **Submit feedback** | ⚠️ Partial | `sessions_history` supports `mentee_feedback`/`mentee_rating`. **No frontend UI to submit feedback.** |
| **Notifications** | ✅ Implemented | `notify_mentee_response` trigger function exists. |
| **Export own data** | ❌ Missing | No GDPR/self-export UI for mentorship data. |
| **Privacy** | ✅ Implemented | RLS on `mentorship_requests`, `mentorship_relationships`, `sessions_history` restricts to self + admin. |
| **Tests** | ❌ Missing | Zero test coverage. |

### B. Alumni / Mentee

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **All Student/Mentee capabilities** | ✅ Inherited | Same UI paths and RPCs. |
| **Alumni-specific permission checks** | ✅ Implemented | `AuthContext.js` alumni role has `request:mentorship`. |
| **Become mentor if eligible** | ✅ Implemented | `BecomeMentorForm.js`, `MentorRegistrationForm.js`, `save_mentor_profile` RPC. Student blocked by trigger. |
| **Dual-role UI separation** | ✅ Implemented | `MentorshipHub.jsx` + `MentorshipTabs.jsx` separate "My Mentors" (`MyMentorsPanel`) and "My Mentees" (`MyMenteesPanel`). |
| **No cross-leakage** | ✅ Implemented | Panels query distinct views (`v_my_mentorship_requests`, `v_my_mentorship_dashboard`). |
| **Tests** | ❌ Missing | Zero test coverage. |

### C. Alumni Mentor Applicant

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Apply to become mentor** | ✅ Implemented | `BecomeMentorForm.js` → `save_mentor_profile` RPC. |
| **Complete mentor profile** | ✅ Implemented | `MentorRegistrationForm.js` collects expertise, statement, experience, capacity, max_mentees. |
| **See pending/approved/rejected status** | ✅ Implemented | `MentorshipSettingsPanel.jsx` reads `mentors.status`. `MyMentorship.js` also shows status. |
| **Edit/resubmit if rejected** | ✅ Implemented | `save_mentor_profile` RPC sets `status = 'pending'` if previously `rejected`. |
| **Receive notification on approval/rejection** | ⚠️ Partial | `notify_admins_new_mentor` exists for admin notification. **No explicit notification to applicant on approve/reject found in code.** |
| **Student blocked from becoming mentor** | ✅ Implemented | `trg_prevent_student_mentors` trigger + `save_mentor_profile` RPC + RLS policy `mentors_insert_non_student`. |
| **RLS/RPC guards** | ✅ Implemented | `save_mentor_profile` is SECURITY DEFINER with role check. `mentors_insert_non_student` RLS policy. |
| **Tests** | ❌ Missing | Zero test coverage. |

### D. Approved Mentor

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Manage mentor profile** | ✅ Implemented | `MentorRegistrationForm.js` + `save_mentor_profile` RPC. |
| **Manage expertise/tags** | ✅ Implemented | Part of mentor profile form. |
| **Manage capacity/max mentees** | ✅ Implemented | `max_mentees` field in `mentors` table; capacity pill shown in UI. |
| **Pause/unpause availability** | ✅ Implemented | `MentorshipSettingsPanel.jsx` toggle calls `mentorship_toggle_availability` RPC. |
| **Manage availability slots** | ❌ Missing | Only boolean `is_available_for_mentorship` on `profiles`. No `mentor_availability` slot table or UI. |
| **View incoming requests** | ✅ Implemented | `RequestsPanel.jsx` (sub=received) + `MentorshipRequestsDashboard.js`. |
| **See mentee message/goals before accepting** | ❌ Missing | `MentorshipRequestCard.jsx` and `RequestsPanel.jsx` **do NOT render `message` or `goals`**. Admin request view also omits them. |
| **Accept/reject with reason** | ⚠️ Partial | `respondToMentorshipRequest` RPC exists. **No UI field for rejection reason. No mandatory reason enforcement.** |
| **Capacity enforcement** | ✅ Implemented | Backend enforces capacity; frontend shows capacity state. |
| **See active mentees/relationships** | ✅ Implemented | `MyMenteesPanel.jsx`. |
| **Open chat with mentee** | ✅ Implemented | `useOpenMentorshipChat`. |
| **Schedule/reschedule/cancel sessions** | ⚠️ Partial | `schedule_mentorship_video_session` RPC exists. **No UI for reschedule/cancel by mentor.** |
| **See session history** | ❌ Missing | No mentor-facing session history UI. |
| **End mentorship with reason** | ⚠️ Partial | `endMentorshipRelationship` RPC exists. **Reason optional in UI, not mandatory.** |
| **Give/request feedback** | ❌ Missing | `sessions_history` supports feedback columns. No UI to submit or view feedback. |
| **Notifications** | ✅ Implemented | `notify_mentor_request` trigger exists for new requests. `notify_mentee_response` covers responses (mentee-side). |
| **Tests** | ❌ Missing | Zero test coverage. |

### E. Admin

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Mentor approval queue** | ✅ Implemented | `AdminMentorApprovals.js` uses secure `adminUpdateMentorStatus` RPC. |
| **Review pending applications** | ✅ Implemented | `AdminMentorApprovals.js` reads `mentors` table with `status=pending`. |
| **Approve/reject mentors via secure RPC** | ✅ Implemented | `admin_update_mentor_status` RPC in `services/adminMentorship.js`. |
| **View mentorship metrics** | ⚠️ Partial | `get_admin_dashboard_metrics` RPC returns `mentorships_active` count. **No dedicated mentorship analytics view.** |
| **View mentor detail** | ❌ Missing | `MentorsTab.jsx` is a list only. No detail modal/page with full profile, completeness flags, capacity, availability, requests, relationships, sessions. |
| **View audit logs** | ⚠️ Partial | `ActivityLogs.js` component exists. **Not verified if mentorship-specific actions are routed here.** |
| **Admin-only overrides** | ⚠️ Risk | `MentorsTab.jsx` allows approve/reject via **direct `.update()` on `mentors` table** (NOT secure RPC). This bypasses `admin_update_mentor_status`. |
| **Audit log for admin actions** | ❌ Missing | `admin_update_mentor_status` RPC does **NOT** write to `admin_actions` or `activity_log`. |
| **Tests** | ❌ Missing | Zero test coverage. |

### F. Super Admin

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Full mentor list with filters + CSV export** | ⚠️ Partial | `MentorsTab.jsx` has filters and CSV export, but CSV only exports `name, email, status, created_at`. **No bulk operations.** |
| **Mentor detail page/modal** | ❌ Missing | No component exists. |
| **Approve/reject with reason** | ❌ Missing | `AdminMentorApprovals.js` and `MentorsTab.jsx` have no reason field. |
| **Force unavailable/reactivate with reason** | ⚠️ Partial | `adminForceMentorUnavailable` in `services/mentorship.js` does a **direct `.update()` on `profiles`** (no RPC, no audit). |
| **View all mentorship requests** | ✅ Implemented | `MentorshipRequestsDashboard.js` admin branch reads `mentorship_requests` directly. |
| **See request message and goals** | ❌ Missing | Admin view in `MentorshipRequestsDashboard.js` selects `*` but the rendered UI **does not display `message` or `goals`**. |
| **View request detail with timeline** | ❌ Missing | No request detail modal/page. No status history/audit timeline component. |
| **Accept/reject/cancel on behalf of users** | ⚠️ Partial | Admin can click Accept/Reject in `MentorshipRequestsDashboard.js`, which calls `mentorship_request_respond` RPC. **No mandatory reason. No explicit audit log for admin override.** |
| **Create/assign relationship** | ❌ Missing | Not implemented. |
| **End relationship with mandatory reason** | ❌ Missing | No admin UI for ending relationships. |
| **View all sessions in admin calendar/list** | ❌ Missing | No admin calendar or session oversight view. |
| **Schedule/reschedule/cancel sessions with reason** | ❌ Missing | Admin cannot schedule/reschedule/cancel sessions on behalf of users. |
| **Mentorship analytics dashboard** | ❌ Missing | No dedicated mentorship analytics component. |
| **Detect stale/stuck pending requests** | ❌ Missing | No stuck-request detector UI or RPC. |
| **Bulk approve/reject/force-unavailable/export** | ❌ Missing | No bulk operation UI or RPCs. |
| **Export mentors, requests, relationships, sessions, stuck requests, audit history** | ⚠️ Partial | `MentorsTab.jsx` has basic CSV export for mentors. No export for requests, relationships, sessions, or audit. |
| **View full mentorship audit trail** | ❌ Missing | No dedicated mentorship audit trail table or view. Only `mentorship_schedule_audit` (scheduling) and `sessions_history` exist. |
| **Never silently read private DM content** | ✅ Implemented | Admin views show chat existence/status, not message body. `ChatWindow.js` and `MessagingSystem.js` enforce RLS-based access. |
| **Tests** | ❌ Missing | Zero test coverage. |

---

## 3. Security Findings

### P0 — Critical

1. **`MentorsTab.jsx` performs direct table writes for mentor approve/reject**
   - Lines 116-127: `supabase.from('mentors').update({ status: 'approved' }).eq('user_id', userId)`
   - Lines 129-144: `supabase.from('mentors').update({ status: 'rejected' }).eq('user_id', userId)`
   - **Impact:** Bypasses `admin_update_mentor_status` RPC, bypasses student-block guard, bypasses audit logging, bypasses any future business rules in the RPC.
   - **Fix:** Replace with `adminUpdateMentorStatus(userId, 'approved')` / `adminUpdateMentorStatus(userId, 'rejected')`.

2. **`services/mentorship.js` — `adminForceMentorUnavailable` does direct `.update()` on `profiles`**
   - Lines 193-199: `supabase.from('profiles').update({ is_available_for_mentorship: false }).eq('id', userId)`
   - **Impact:** Bypasses RLS if called by admin, but no audit log, no reason, no RPC guard.
   - **Fix:** Create secure RPC `admin_force_mentor_unavailable(p_user_id, p_reason)` with audit logging.

3. **Core mentorship RPC definitions are MISSING from version control**
   - `mentorship_request_respond`, `mentorship_request_cancel`, `mentorship_request_create`, `mentorship_relationship_end`, `mentorship_open_chat`, `mentorship_toggle_availability`, `mentorship_end_all_between`, `mentorship_full_disconnect` are called by the frontend but **not found in any `.sql` file in the repository**.
   - **Impact:** Operational risk. If the database is restored from migrations, these functions will be missing and the module will break. Cannot verify their security, `search_path`, or RLS integration without DB access.
   - **Fix:** Dump these functions from the active database and add them as a canonical migration.

### P1 — High

4. **`admin_update_mentor_status` and `admin_update_mentee_status` RPCs do not write audit logs**
   - These RPCs update `profiles.mentor_status` / `profiles.mentee_status` but do not insert into `admin_actions`, `activity_log`, or a dedicated mentorship audit table.
   - **Fix:** Add `admin_actions` insert with actor, target, old_status, new_status, reason.

5. **Admin request view does not render `message` or `goals`**
   - `MentorshipRequestsDashboard.js` admin branch selects `*` but the rendered card only shows mentor/mentee names, status, and scheduled time.
   - **Fix:** Add expandable detail section showing `message`, `goals`, `created_at`, `responded_at`, `responded_by` (if available).

6. **`AuthContext.isAdmin` includes legacy `profile?.is_admin` flag**
   - `isAdmin = userRole === 'admin' || userRole === 'super_admin' || !!profile?.is_admin`
   - **Impact:** If `is_admin` boolean is stale or set inconsistently, it could grant admin rights incorrectly.
   - **Fix:** Canonicalize to `userRole === 'admin' || userRole === 'super_admin'` only, and remove `profile?.is_admin` from the check.

7. **No mandatory reason for rejection or cancellation**
   - Mentor rejection and admin override lack a required reason field in both UI and RPC.
   - **Fix:** Add `p_reason` parameter to `mentorship_request_respond` (or create `mentorship_request_respond_v2`), enforce non-empty reason on reject/cancel-by-admin.

8. **`MentorshipRequestsDashboard.js` admin branch reads `mentorship_requests` directly**
   - While RLS likely restricts this, the component relies on frontend `isAdmin` flag rather than a dedicated admin RPC or secure view.
   - **Fix:** Prefer an admin-only RPC (`admin_get_mentorship_requests`) or verify RLS policy explicitly allows admin select.

### P2 — Medium

9. **`checkSchedulingConflicts` in `api/mentorshipApi.js` reads `mentorship_requests` directly**
   - This is a read-only query, but it exposes scheduling data. Should ideally be an RPC.
   - **Fix:** Low priority; RLS handles it.

10. **`MentorshipSettingsPanel.jsx` reads `profiles.is_available_for_mentorship` directly**
    - Read-only, acceptable, but could use a dedicated mentor status hook.

---

## 4. Database & RPC Findings

### Existing Secure Assets

| Asset | File | Status |
|-------|------|--------|
| `trg_prevent_student_mentors` | `20251215_prevent_student_mentors.sql` | ✅ Secure |
| `mentors_insert_non_student` RLS | `20251215_prevent_student_mentors.sql` | ✅ Secure |
| `mentors_update_non_student` RLS | `20251215_prevent_student_mentors.sql` | ✅ Secure |
| `save_mentor_profile` RPC | `20251215_prevent_student_mentors.sql` | ✅ Secure (blocks students) |
| `admin_update_mentor_status` RPC | `20251215_prevent_student_mentors.sql` | ✅ Secure (admin check, student block) |
| `admin_update_mentee_status` RPC | `20251215_admin_update_mentorship_status.sql` | ✅ Secure (admin check) |
| `schedule_mentorship_video_session` RPC | `20260603_consolidate_mentorship_scheduling.sql` / `20260603_fix_security_definer_signatures.sql` | ✅ Secure (mentor/mentee/admin auth, `search_path = public`) |
| `update_mentorship_meeting_link` RPC | `20260603_consolidate_mentorship_scheduling.sql` | ✅ Secure |
| `mentorship_schedule_audit` table + trigger | `20260603_mentorship_schedule_audit.sql` | ✅ Secure (RLS, trigger on `mentorship_requests`) |
| `sessions_history` table + RLS | `20260603_create_sessions_history.sql` | ✅ Secure |
| `create_session_history_from_request` RPC | `20260603_create_sessions_history.sql` | ✅ Secure |
| `update_session_feedback` RPC | `20260603_create_sessions_history.sql` | ✅ Secure |
| `get_admin_dashboard_metrics` RPC | `20260603_get_admin_dashboard_metrics.sql` | ✅ Secure (admin check) |
| Performance indexes | `20260603_mentorship_performance_indexes.sql` | ✅ Secure |
| `get_mentors_for_current_mentee` RPC | Assumed in DB | ⚠️ Called by frontend, **not in repo** |

### Missing / Orphaned Assets

| Asset | Gap | Severity |
|-------|-----|----------|
| `mentorship_request_create` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_request_respond` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_request_cancel` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_relationship_end` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_open_chat` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_toggle_availability` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_end_all_between` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_full_disconnect` RPC | Called by frontend, **not in any migration** | P0 |
| `user_block` RPC | Called by frontend, **not in any migration** | P0 |
| `mentorship_status_history` / `mentorship_audit_log` table | No general audit trail for request/relationship transitions | P0 |
| `mentor_availability` table (time slots) | Availability is only a boolean on `profiles` | P1 |
| `admin_actions` integration in `admin_update_mentor_status` | No audit log written | P1 |
| `admin_get_mentorship_requests` RPC / view | Admin reads directly from table in frontend | P1 |

---

## 5. Frontend / UI Gap Analysis

### Implemented & Working
- `MentorshipHub.jsx` + `MentorshipTabs.jsx` — central routing
- `FindMentorsPanel.jsx` — browse, request, cancel
- `RequestsPanel.jsx` — sent/received requests, accept/reject/cancel
- `MyMentorsPanel.jsx` / `MyMenteesPanel.jsx` — active relationships
- `MentorshipSettingsPanel.jsx` — mentor availability toggle, registration form
- `MentorRegistrationForm.js` / `BecomeMentorForm.js` — mentor application
- `AdminMentorApprovals.js` — secure admin approval queue
- `ScheduleVideoSessionModal.jsx` / `ScheduleSession.jsx` — session scheduling
- `MentorshipRequestCard.jsx` — card component for requests
- `MentorshipRelationshipCard.jsx` — card for active relationships
- `MentorshipCalendar.jsx` — personal calendar view

### Missing Components

| Component | Purpose | Priority |
|-----------|---------|----------|
| `AdminMentorDetailModal` / `AdminMentorDetailPage` | Full mentor profile, completeness flags, capacity, availability, requests, relationships, sessions, feedback, audit timeline | P1 |
| `AdminRequestDetailModal` | Request detail with message, goals, status timeline, participants, created/updated/responded timestamps, cancellation/rejection reason | P1 |
| `AdminMentorshipCalendar` | Admin oversight of all scheduled sessions | P1 |
| `MentorshipAnalyticsDashboard` | Charts: active mentorships, request conversion, mentor utilization, session completion, stuck requests | P1 |
| `StuckRequestsDetector` | List pending requests older than N days with admin resolve actions | P1 |
| `BulkMentorOperations` | Bulk approve/reject/force-unavailable/export mentors | P1 |
| `MentorshipAuditTrailView` | General audit log for all mentorship status changes | P1 |
| `MentorAvailabilitySlotManager` | Weekly recurring / one-off slot management | P1 |
| `SessionHistoryView` | Mentor and mentee view of past sessions with feedback | P1 |
| `FeedbackForm` | Post-session and post-relationship feedback submission | P1 |
| `MentorshipDataExport` | Self-export for GDPR / admin export for all entities | P2 |

---

## 6. Audit Trail Gap Analysis

### What IS Audited
- **Scheduling changes:** `mentorship_schedule_audit` table captures `schedule`, `reschedule`, `cancel`, `meeting_link_update` with old/new values and `performed_by`.
- **Session completions:** `sessions_history` table captures scheduled/actual times, completion reason, completed_by.
- **Admin user restore/delete:** `admin_actions` and `activity_log` are used in `admin_restore_user` and `admin_delete_user_rpc`.

### What is NOT Audited
- **Mentor application submitted** — no log
- **Mentor approved / rejected** — `admin_update_mentor_status` does NOT write to `admin_actions`
- **Mentee status changed** — `admin_update_mentee_status` does NOT write to `admin_actions`
- **Mentorship request created** — no log (only notification trigger)
- **Mentorship request accepted / rejected / cancelled** — no log (only notification trigger)
- **Mentorship relationship created / ended** — no log (only `sessions_history` for completed sessions)
- **Mentor availability toggled** — no log
- **Admin override on request** — no log
- **Bulk operation performed** — no log
- **Feedback submitted** — stored in `sessions_history` but no separate audit event

### Required Audit Schema (Recommendation)
Create `mentorship_audit_log` table:
```sql
CREATE TABLE public.mentorship_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID NOT NULL REFERENCES public.profiles(id),
  actor_role TEXT NOT NULL,
  entity_type TEXT NOT NULL CHECK (entity_type IN ('mentor_profile', 'mentorship_request', 'mentorship_relationship', 'mentorship_session', 'mentor_availability', 'bulk_operation')),
  entity_id UUID NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('created', 'updated', 'deleted', 'approved', 'rejected', 'cancelled', 'ended', 'scheduled', 'rescheduled', 'feedback_submitted', 'availability_changed', 'admin_override')),
  old_status TEXT,
  new_status TEXT,
  reason TEXT,
  metadata JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);
```
With RLS: admin select all, participants select own.

---

## 7. Testing Gap Analysis

| Test Type | Status |
|-----------|--------|
| Unit tests for mentorship RPC wrappers | ❌ None |
| Unit tests for `mapMentorshipError` | ❌ None |
| Integration tests for request → accept → chat → schedule → end lifecycle | ❌ None |
| RLS policy tests | ❌ None |
| Admin action tests (approve mentor, force unavailable) | ❌ None |
| Capacity enforcement tests | ❌ None |
| Student-blocked-from-mentor tests | ❌ None |
| Build/lint verification | ⚠️ Unknown — must run `npm run build` and `npm run lint` |

---

## 8. Fix Mode Workstreams

Based on the above, the following workstreams are required to achieve enterprise/audit-grade status:

### Workstream 1: Emergency Security Patches (P0)
1. Replace direct writes in `MentorsTab.jsx` with secure RPC calls.
2. Replace `adminForceMentorUnavailable` direct write with secure RPC.
3. Remove `profile?.is_admin` from `isAdmin` derivation in `AuthContext.js`.
4. Dump missing core mentorship RPCs from active DB and add to version control as a migration.

### Workstream 2: Audit Trail Foundation (P0)
5. Create `mentorship_audit_log` table with RLS.
6. Create `log_mentorship_audit(p_actor_id, p_actor_role, p_entity_type, p_entity_id, p_action, p_old_status, p_new_status, p_reason, p_metadata)` RPC.
7. Wire audit logging into all status transitions (request create, accept, reject, cancel, relationship end, mentor approve/reject, availability toggle, admin override).

### Workstream 3: Admin UI Completion (P1)
8. Add `message` and `goals` display to admin request view (`MentorshipRequestsDashboard.js`).
9. Build `AdminMentorDetailModal` with full profile, capacity, availability, requests, relationships, sessions, feedback, audit timeline.
10. Build `AdminRequestDetailModal` with status timeline, reason fields, and participant info.
11. Build `AdminMentorshipCalendar` for session oversight.
12. Add mandatory `reason` field to mentor rejection and admin request override UI + RPC.

### Workstream 4: Mentor & Mentee UI Completion (P1)
13. Display `message` and `goals` in `MentorshipRequestCard.jsx` for received requests.
14. Add session reschedule/cancel UI for mentor and mentee.
15. Add `SessionHistoryView` for both roles.
16. Add `FeedbackForm` for post-session feedback.
17. Make `reason` mandatory for ending a relationship.

### Workstream 5: Availability & Slot Management (P1)
18. Create `mentor_availability` table (mentor_id, day_of_week, start_time, end_time, is_recurring, specific_date, is_active).
19. Build `MentorAvailabilitySlotManager` UI.
20. Update `get_mentors_for_current_mentee` RPC to consider time slots.

### Workstream 6: Analytics & Operations (P1)
21. Build `MentorshipAnalyticsDashboard` component (request funnel, mentor utilization, session stats).
22. Build `StuckRequestsDetector` (pending > 7 days) with admin resolve actions.
23. Build `BulkMentorOperations` (bulk approve/reject/force-unavailable + CSV export).
24. Build `MentorshipAuditTrailView` for Super Admin.

### Workstream 7: Testing & Verification (P1)
25. Write Playwright or Jest tests for the full Student and Alumni mentee lifecycles.
26. Write tests for Alumni mentor application → approval → request acceptance.
27. Write tests for capacity enforcement and student blocking.
28. Write tests for admin RPC guards (non-admin cannot call admin RPCs).
29. Run `npm run lint`, `npm run build`, secret grep.
30. Verify all new and existing migrations apply cleanly to local DB.

---

## 9. Remaining Unknowns

1. **Active DB state:** The missing core RPCs (`mentorship_request_respond`, etc.) must be dumped from the active database to verify their `search_path`, auth checks, and audit behavior.
2. **`is_site_admin()` helper:** Its implementation and RLS usage need verification in the active DB.
3. **`v_my_mentorship_requests` and `v_my_mentorship_dashboard` views:** Need to verify their definitions and RLS compliance.
4. **`mentorship_scheduling` feature flag:** Currently gated in UI. Need to confirm if it should be permanently enabled for enterprise readiness.

---

## 10. Pre-Fix Verdict

| Criterion | Status |
|-----------|--------|
| All role lifecycles implemented | ❌ No — gaps in admin detail, request detail, session history, feedback, availability slots |
| All sensitive actions secured by RPC/RLS | ❌ No — `MentorsTab.jsx` and `adminForceMentorUnavailable` use direct writes |
| All status changes audited | ❌ No — only scheduling is audited |
| Analytics/stuck detection/detail/calendar/bulk/export flows exist | ❌ No |
| Build/tests pass | ⚠️ Unknown — must run |
| Active DB migration state verified | ⚠️ Partial — missing RPCs in repo |
| No secrets found | ⚠️ Must run grep |
| No unsafe direct writes remain | ❌ No — `MentorsTab.jsx` and `services/mentorship.js` |
| Manual UAT script ready | ❌ No |

**Overall:** The Mentorship module is approximately **60% enterprise-ready**. The backend schema and scheduling audit are strong, but the frontend has critical security holes, missing UI components, and zero test coverage.

---

*End of Discovery Report. Awaiting Council approval to enter Fix Mode.*
