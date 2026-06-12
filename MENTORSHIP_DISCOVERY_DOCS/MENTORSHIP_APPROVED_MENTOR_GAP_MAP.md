# Approved Mentor — Mentorship Module Role-Specific Gap Map

**Generated:** 2026-06-11
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** @Council (@DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @UIUXAudit)
**Status:** Discovery Complete — Fix Mode NOT yet approved
**Scope:** Approved Mentor role ONLY. Super Admin work is excluded and handled by a separate agent.

---

## 1. Executive Summary

The Approved Mentor role has a **functional happy path** but contains **P0 security and audit gaps** that block enterprise readiness. The most critical issue is an **unsafe direct frontend write** in the video session scheduling modal that bypasses all backend validation, RLS, and audit logging.

**Verdict:** 55% ready for founder UAT. **0% enterprise/audit-grade.** Fix Mode is **blocked** until P0 items are resolved.

---

## 2. Approved Mentor Lifecycle Matrix

### A. Onboarding & Profile Management

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Manage mentor profile** | ✅ Implemented | `MentorRegistrationForm.js` + `save_mentor_profile` RPC (`20251215_prevent_student_mentors.sql`). Security definer with role check. |
| **Manage expertise/tags** | ✅ Implemented | Part of `save_mentor_profile` RPC params (`p_expertise text[]`). |
| **Manage capacity/max mentees** | ✅ Implemented | `max_mentees` in `mentors` table; capacity pill in `MentorCapacityPill.jsx`; `MyMenteesPanel.jsx` shows `active / max`. |
| **Pause/unpause availability** | ✅ Implemented | `MentorshipSettingsPanel.jsx` toggle → `useToggleMentorAvailability` → `mentorship_toggle_availability` RPC. |
| **Manage availability slots/calendar** | ❌ Missing | Only boolean `is_available_for_mentorship` on `profiles`. No `mentor_availability` slot table or UI. Mentor cannot define specific times they are free. |
| **Edit profile after approval** | ✅ Implemented | `save_mentor_profile` coalesces updates without changing `approved` status. |

### B. Request Management (Received)

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **View incoming requests** | ✅ Implemented | `RequestsPanel.jsx` (sub=`received`) + `fetchMentorRequests` from `v_my_mentorship_dashboard`. |
| **See mentee message/goals before accepting** | ❌ Missing | `MentorshipRequestCard.jsx` **does NOT render `message` or `goals`**. Lines 102-119 only show name, job title, company, and timestamp. Mentor is flying blind on why the mentee wants to connect. |
| **Accept request** | ✅ Implemented | `RequestsPanel.jsx` `handleAccept` → `respondToMentorshipRequest` RPC (`mentorship_request_respond`). Opens chat on success. |
| **Reject request** | ⚠️ Partial | `handleReject` calls RPC but **no UI field for rejection reason**. No mandatory reason. Toast says "Request declined" but mentee receives no explanation. |
| **Capacity enforcement on accept** | ✅ Implemented | Backend `mentorship_request_respond` enforces capacity. Frontend maps `CAPACITY_REACHED` error. |
| **Duplicate request prevention** | ✅ Implemented | Backend enforces. Frontend maps `DUPLICATE_ACTIVE_REQUEST`. |

### C. Active Mentorship Management

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **See active mentees** | ✅ Implemented | `MyMenteesPanel.jsx` queries `v_my_mentorship_relationships` where `mentor_id = user.id`. Deduplicates by mentee, separates Active vs Past. |
| **Open chat with mentee** | ✅ Implemented | `useOpenMentorshipChat.js` → `mentorship_open_chat` RPC → navigates to `/messages`. |
| **Schedule video session** | ⚠️ **CRITICAL — P0** | `ScheduleVideoSessionModal.jsx` **does a direct frontend write** to `mentorship_requests` table (lines 74-83) instead of calling `schedule_mentorship_video_session` RPC. Bypasses all validation, audit logging, and RLS. |
| **Reschedule video session** | ⚠️ Partial | Modal can be reopened (`scheduledStartTime ? 'Reschedule' : 'Schedule Meeting'`), but no explicit "Reschedule" flow or reason capture. |
| **Cancel video session** | ❌ Missing | No "Cancel Session" button or flow. The schedule audit trigger (`log_mentorship_schedule_changes`) detects `is_video_session_scheduled = false` as cancel, but no UI exposes this. |
| **Join video meeting** | ✅ Implemented | `MentorshipRelationshipCard.jsx` renders "Join Video Meeting" button when `videoMeetingLink` exists. |
| **View session details/history** | ⚠️ Partial | `handleOpenSessionDetails` fetches single `sessions_history` record by `mentorship_request_id`. No dedicated mentor session history list view. No pagination. |
| **End mentorship with reason** | ⚠️ **P0** | End dialog in `MentorshipRelationshipCard.jsx` (lines 388-446) has **NO reason text input**. `endMentorshipRelationship` RPC accepts optional reason but UI never collects it. Also no audit trail of who ended it and why. |
| **Disconnect + end mentorship** | ✅ Implemented | Checkbox "Also remove from my connections" in end dialog calls `fullDisconnectFromUser` RPC. |
| **Track mentorship goals** | ⚠️ Partial | `MentorshipProgress` component exists in `MentorshipRelationshipCard.jsx`. Fetches via `get_mentorship_progress` RPC. Can add/toggle goals. No loading skeleton. |
| **Submit feedback** | ⚠️ Partial | `submitFeedback` function exists but uses `window.prompt()` — not accessible, not enterprise-grade. No dedicated feedback form or rating UI (despite `mentor_rating` column in `sessions_history`). |

### D. Notifications & Audit

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Receive new request notification** | ✅ Implemented | `notify_mentor_request` trigger exists (`20241210_notifications_consolidation.sql`). |
| **Receive approval/rejection notification (as applicant)** | ⚠️ Partial | `notify_admins_new_mentor` notifies admins. No explicit applicant notification on approve/reject found. |
| **General mentorship status audit trail** | ❌ Missing | No `mentorship_status_audit` table. No record of request accept/reject/end with reasons. Only `mentorship_schedule_audit` exists for scheduling changes. |
| **Activity log integration** | ⚠️ Partial | `update_mentorship_goals` and `toggle_goal_achieved` write to `activity_logs`. Request respond/end do NOT write to `activity_logs`. |

### E. Export / Privacy / Security

| Capability | Status | Evidence / Gap |
|------------|--------|--------------|
| **Export own mentorship data** | ❌ Missing | No GDPR/self-export UI for mentorship data. |
| **Privacy — mentee data access** | ✅ Implemented | RLS on `mentorship_requests`, `mentorship_relationships`, `sessions_history` restricts to self + admin. Mentor can only see their own mentees' data. |
| **Privacy — session history leakage** | ⚠️ Risk | `sessions_history` UPDATE policy allows mentor OR mentee to update the row, not just their own feedback columns. Could theoretically overwrite the other party's feedback. |
| **Block / report mentee** | ❌ Missing | No UI for mentor to block or report a mentee. `user_block` RPC exists but no mentorship-specific UI wraps it. |

---

## 3. File-by-File Evidence for Approved Mentor

| File | Role Relevance | Key Lines | Finding |
|------|---------------|-----------|---------|
| `frontend/src/components/Mentorship/panels/MyMenteesPanel.jsx` | Core view | 16-41, 78-97, 165-220 | Fetches relationships, deduplicates, renders active/past. Uses `getPublicIdentity` for hydration. No session history list. |
| `frontend/src/components/Mentorship/panels/RequestsPanel.jsx` | Core view | 36-71, 82-113 | Fetches mentor requests via `fetchMentorRequests`. `handleAccept` opens chat. `handleReject` has no reason field. |
| `frontend/src/components/Mentorship/cards/MentorshipRequestCard.jsx` | Request card | 102-119 | **Does not render `message` or `goals`**. Mentor cannot see mentee intent. |
| `frontend/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | Relationship card | 73-93, 153-188, 288, 373-446, 472-567 | End dialog lacks reason input. Progress component uses `window.prompt` for feedback. Direct read from `sessions_history`. |
| `frontend/src/components/Mentorship/ScheduleVideoSessionModal.jsx` | Session scheduling | 35-97, 73-83 | **P0: Direct `supabase.from('mentorship_requests').update(...)` write.** Bypasses RPC, validation, audit. |
| `frontend/src/components/Mentorship/panels/MentorshipSettingsPanel.jsx` | Mentor settings | 24-62, 64-84, 111-145 | Reads availability from `profiles` directly. Toggle uses `useToggleMentorAvailability` (RPC). Student restriction card present. |
| `frontend/src/hooks/useMentorshipMutations.ts` | Mutations | 102-119 | `useToggleMentorAvailability` properly invalidates queries. No mutation for schedule/reschedule/cancel. |
| `frontend/src/api/mentorshipApi.ts` | API wrappers | 13-174 | Well-structured RPC wrappers. `respondToMentorshipRequest` accepts status but no reason param in this wrapper (the `services/mentorship.ts` version does). |
| `frontend/src/services/mentorship.ts` | Service layer | 98-163 | `acceptMentorshipRequest` and `rejectMentorshipRequest` accept optional `reason` but UI never passes it. `adminForceMentorUnavailable` is admin-only. |
| `frontend/src/hooks/useOpenMentorshipChat.js` | Chat | 28-64 | Clean hook. Calls `mentorship_open_chat` RPC. Handles navigation. |
| `frontend/src/hooks/useMentorshipRoleContext.ts` | Role context | 26-128 | Fetches mentor profile + summary counts. Reads from `mentors`, `mentorship_requests`, `mentorship_relationships` directly for counts. |

---

## 4. Security / RLS Risks

| Risk | Severity | Evidence | Mitigation Needed |
|------|----------|----------|-------------------|
| **Direct frontend write in ScheduleVideoSessionModal** | **P0** | Lines 74-83: `supabase.from('mentorship_requests').update({scheduled_start_time, scheduled_end_time, is_video_session_scheduled, video_meeting_link})` | Replace with `schedule_mentorship_video_session` RPC. Remove all direct `.update()` calls to `mentorship_requests`. |
| **No mandatory reason for ending mentorship** | P0 | End dialog (lines 388-446) has no `<textarea>` or reason field. | Add required reason input to end dialog. Pass to `endMentorshipRelationship` RPC. |
| **sessions_history UPDATE policy too broad** | P1 | `users_can_update_own_sessions_history` allows mentor or mentee to update entire row. | Split into separate policies or use RPC to restrict which columns each role can update. |
| **MentorshipRequestCard does not show message/goals** | P1 | Card renders name, title, company, timestamp only. | Add expandable section for `message` and `goals`. |
| **No rejection reason UI** | P1 | `handleReject` in `RequestsPanel.jsx` passes no reason to RPC. | Add optional/mandatory reason textarea in reject confirm flow. |
| **Direct table reads for counts** | P2 | `useMentorshipRoleContext.ts` reads `mentorship_requests` and `mentorship_relationships` directly for counts. | Low risk (read-only, RLS-protected), but could use RPC for consistency. |
| **No audit trail for request respond/end** | P1 | No `mentorship_status_audit` table or trigger. | Create audit table + trigger on `mentorship_requests` status changes and `mentorship_relationships` end actions. |
| **window.prompt for feedback** | P1 | `submitFeedback` in `MentorshipProgress` uses `window.prompt()`. | Replace with proper modal/form component with textarea and star rating. |

---

## 5. Audit / History Gaps

| Gap | Severity | Evidence |
|-----|----------|----------|
| No general mentorship status audit trail | P0 | `mentorship_schedule_audit` exists but only for scheduling. No table tracking accept/reject/end with reasons. |
| No activity log on request respond | P1 | `mentorship_request_respond` RPC does not insert into `activity_logs`. |
| No activity log on relationship end | P1 | `mentorship_relationship_end` RPC does not insert into `activity_logs`. |
| No mentor-facing session history list | P1 | `sessions_history` table exists but only single-record fetch in relationship card. No list view, no pagination. |
| No schedule audit UI | P2 | `mentorship_schedule_audit` is readable by mentor via RLS, but no component renders it. |

---

## 6. UI/UX Gaps

| Gap | Severity | Evidence |
|-----|----------|----------|
| **ScheduleVideoSessionModal uses direct write + full page reload** | P0 | `handleDone` does `window.location.reload()`. Write is direct table update. |
| End mentorship dialog lacks reason input | P0 | Lines 388-446: only checkbox for "also disconnect". |
| Request card hides mentee message/goals | P1 | `MentorshipRequestCard.jsx` omits `message` and `goals`. |
| Feedback uses browser prompt | P1 | `submitFeedback` uses `window.prompt()`. No star rating UI. |
| No loading skeleton for progress | P2 | `MentorshipProgress` shows nothing while `progress` is null. |
| No empty state for session history | P2 | `SessionDetails` may receive null `sessionHistory` with no dedicated empty state. |
| No reschedule/cancel session buttons | P1 | Only "Schedule Meeting" / "Reschedule" button. No "Cancel Session". |
| No mentor availability calendar | P1 | Boolean toggle only. |
| No block/report mentee action | P2 | `user_block` RPC exists but no UI. |

---

## 7. Direct Frontend Writes That Should Become RPCs

| File | Line(s) | Current Code | Should Become |
|------|---------|--------------|---------------|
| `ScheduleVideoSessionModal.jsx` | 74-83 | `supabase.from('mentorship_requests').update({...})` | `schedule_mentorship_video_session` RPC (already exists!) |
| `MentorshipRelationshipCard.jsx` | 78-82 | `supabase.from('sessions_history').select('*')` | Read-only view query; acceptable but could use dedicated RPC for consistency. |
| `MentorshipSettingsPanel.jsx` | 34-38 | `supabase.from('profiles').select('is_available_for_mentorship')` | Read-only; acceptable. |
| `useMentorshipRoleContext.ts` | 61-84 | `supabase.from('mentorship_requests').select(..., {count: 'exact'})` | Read-only counts; acceptable. |

---

## 8. Missing UI States

| State | Location | Status |
|-------|----------|--------|
| Loading skeleton for `MentorshipProgress` | `MentorshipRelationshipCard.jsx` | Missing — renders null while loading |
| Empty state for session history | `SessionDetails` component | Unknown — needs inspection |
| Error state for schedule modal | `ScheduleVideoSessionModal.jsx` | Present — toast on error |
| Validation for rejection reason | `RequestsPanel.jsx` | Missing — no reason field |
| Validation for end reason | `MentorshipRelationshipCard.jsx` | Missing — no reason field |

---

## 9. Tests Needed for Approved Mentor

| Test | Priority | Description |
|------|----------|-------------|
| Request acceptance flow | P0 | Mentor accepts request → relationship created → chat opens |
| Request rejection flow | P0 | Mentor rejects request → status updated → reason stored |
| Capacity enforcement | P0 | Mentor at max mentees cannot accept new request |
| Schedule session via RPC | P0 | Modal calls RPC, not direct write |
| End mentorship with reason | P0 | End dialog requires reason → passed to RPC |
| Toggle availability | P1 | Toggle on/off updates backend + invalidates queries |
| Progress/goal CRUD | P1 | Add goal, toggle achieved, calculate percentage |
| Feedback submission | P1 | Submit feedback via form (not prompt) → stored in DB |
| Session history fetch | P1 | Fetch session history for active relationship |
| Chat opening | P1 | Open chat from relationship card → navigates to messages |
| RLS — mentor cannot see other mentors' mentees | P0 | Security regression test |
| RLS — mentor cannot overwrite mentee feedback | P0 | Security regression test |
| Dual-role navigation | P1 | Mentor who is also mentee sees correct tabs |

**Current test coverage:** 0 files found in `frontend/src/components/Mentorship/**/*.test.*`.

---

## 10. Shared Dependencies with Super Admin Agent

| Dependency | Why Shared | Action |
|------------|-----------|--------|
| `admin_update_mentor_status` RPC | Admin approves/rejects mentor applicants | **Flag only** — do NOT edit. Super Admin agent owns this. |
| `fetchMentorsAdmin` query | Admin mentor queue view | **Flag only** — do NOT edit. Super Admin agent owns this. |
| `mentorship_schedule_audit` table | Admin may need full audit view | Mentor gets read-only RLS. If adding mentor audit UI, coordinate with Super Admin agent. |
| `activity_logs` table | Both roles may write mentorship actions | Use consistent action names (`mentorship_request_accepted`, `mentorship_relationship_ended`, etc.). Coordinate naming convention. |

---

## 11. Required Fixes (Prioritized)

### P0 — Must Fix Before Fix Mode Approval

1. **Replace direct write in `ScheduleVideoSessionModal.jsx`**
   - Replace `supabase.from('mentorship_requests').update(...)` with `schedule_mentorship_video_session` RPC.
   - Ensure modal passes `meeting_url`, `session_notes`, `duration_minutes`.
   - Remove `window.location.reload()` — use `onSuccess` callback + query invalidation.

2. **Add mandatory reason field to end mentorship dialog**
   - Add `<textarea>` to end dialog in `MentorshipRelationshipCard.jsx`.
   - Pass reason to `endMentorshipRelationship(relationshipId, reason)`.
   - Add frontend validation: reason required, min length 10 chars.

3. **Add mentee message/goals to `MentorshipRequestCard.jsx`**
   - Render `message` and `goals` in an expandable/collapsible section.
   - Only for `direction === 'received'` (mentor view).

### P1 — Required for Enterprise Grade

4. **Add rejection reason UI in `RequestsPanel.jsx`**
   - Extend reject confirm flow with `<textarea>` for reason.
   - Pass reason to `rejectMentorshipRequest(requestId, reason)`.

5. **Replace `window.prompt()` feedback with proper form**
   - Create `MentorshipFeedbackModal.jsx` with textarea + star rating.
   - Use `submit_mentorship_feedback` RPC.

6. **Add mentor-facing session history list**
   - Create panel or expand relationship card to show paginated session history.
   - Query `sessions_history` with ordering by `completed_at DESC`.

7. **Add cancel session flow**
   - "Cancel Session" button in relationship card when session is scheduled.
   - Call `schedule_mentorship_video_session` RPC or create `cancel_mentorship_session` RPC.
   - Capture cancel reason.

8. **Add general mentorship status audit table**
   - Create `mentorship_status_audit` table (request_id, action, old_status, new_status, reason, performed_by, created_at).
   - Trigger on `mentorship_requests` status changes and `mentorship_relationships` end actions.

9. **Fix `sessions_history` UPDATE RLS**
   - Restrict UPDATE so mentor can only update `mentor_feedback`, `mentor_rating`, `mentor_feedback_topics`.
   - Restrict UPDATE so mentee can only update `mentee_feedback`, `mentee_rating`, `mentee_feedback_topics`.

10. **Add tests**
    - Minimum: request accept/reject, capacity enforcement, schedule via RPC, end with reason, RLS security.

### P2 — Nice to Have

11. Loading skeleton for `MentorshipProgress`.
12. Block/report mentee action in relationship card menu.
13. Mentor availability calendar (slots table + UI).
14. Empty state for session history in `SessionDetails`.

---

## 12. Role Readiness Assessment

| Dimension | Score | Notes |
|-----------|-------|-------|
| **Happy Path Functionality** | 70% | Mentor can accept, chat, schedule (but dangerously), end. |
| **Security** | 30% | Direct write in schedule modal is a critical flaw. RLS mostly good but `sessions_history` UPDATE too broad. |
| **Audit / Compliance** | 15% | No status audit trail. No mandatory reasons. Activity logs incomplete. |
| **UI/UX Polish** | 40% | Missing message/goals in requests. Feedback via prompt. No session history list. |
| **Test Coverage** | 0% | Zero tests found. |
| **Enterprise / Audit-Grade** | 10% | Far from enterprise-ready. P0 blockers are show-stoppers. |

### Overall Approved Mentor Readiness: **35%**

---

## 13. Blocker List — Fix Mode NOT Safe to Start

The following blockers must be resolved **before** Fix Mode is approved:

1. **P0 — Unsafe direct frontend write in `ScheduleVideoSessionModal.jsx`**
   - This is a live security vulnerability. Any authenticated user with the request ID can mutate scheduling fields directly.
   
2. **P0 — No mandatory reason for ending mentorship**
   - Audit/compliance requirement. Cannot ship without this.
   
3. **P0 — Missing mentee message/goals in request card**
   - Mentor cannot make informed accept/reject decisions. Product blocker.

### Secondary Blockers (can be fixed in Fix Mode but must be tracked):

4. No rejection reason UI.
5. No general mentorship status audit trail.
6. No tests.
7. `sessions_history` UPDATE RLS too broad.
8. `window.prompt()` for feedback.

---

## 14. Recommended Fix Mode Order

If/when Fix Mode is approved, execute in this order:

1. **Secure the schedule modal** (P0) — replace direct write with RPC.
2. **Add reason to end mentorship dialog** (P0) — UI + pass to RPC.
3. **Show message/goals in request card** (P0) — render fields from query.
4. **Add rejection reason UI** (P1) — extend `RequestsPanel.jsx`.
5. **Add mentorship status audit table + triggers** (P1) — backend migration.
6. **Fix `sessions_history` UPDATE RLS** (P1) — migration.
7. **Build proper feedback modal** (P1) — replace `window.prompt()`.
8. **Add cancel session flow** (P1) — UI + RPC.
9. **Add mentor session history list** (P1) — new panel or expand card.
10. **Write tests** (P1) — start with P0 flows.

---

## 15. Handoff Notes for Fix Mode

- **Do NOT touch** `AdminMentorApprovals.js`, `admin_update_mentor_status` RPC, `fetchMentorsAdmin` query, or any file prefixed with `Admin` in the Mentorship folder. These are Super Admin agent responsibilities.
- **Do NOT modify** `mentorship_schedule_audit` table schema. If mentor audit UI is needed, create a read-only view component.
- **Coordinate with Super Admin agent** on:
  - `activity_logs` action naming convention for mentorship events.
  - `mentorship_status_audit` table schema (admin will likely need full read access).
- **Safe to modify:** All `panels/`, `cards/`, `banners/`, `hooks/useMentorship*.js|ts`, `api/mentorshipApi.ts`, `services/mentorship.ts`, `lib/queries/mentorship.ts`.

---

*Discovery generated by FADOS V4 Council Mode. Do not claim production readiness. Fix Mode is blocked pending P0 resolution plan approval.*
