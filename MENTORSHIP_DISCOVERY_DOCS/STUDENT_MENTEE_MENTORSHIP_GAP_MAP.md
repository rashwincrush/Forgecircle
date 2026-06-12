# Student / Mentee — Mentorship Module Role-Specific Gap Map

**Generated:** 2026-06-11
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** @Council (@DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @UIUXAudit)
**Status:** Discovery Complete — Fix Mode NOT yet approved
**Scope:** Student/Mentee role ONLY. Super Admin work excluded. Alumni/Mentor work excluded except where shared UI/components overlap.

---

## 1. Executive Summary

The Student/Mentee role has a **functional happy path** for finding mentors, sending requests, tracking status, and opening chat. However, it contains **critical P0 security gaps** that block enterprise readiness, the most severe being an **unsafe direct frontend write in the video session scheduling modal** shared between mentee and mentor.

**Verdict:** ~70% ready for founder UAT. **~35% enterprise/audit-grade.** Fix Mode is **BLOCKED** until P0 direct-write issues are resolved.

---

## 2. Student/Mentee Lifecycle Map

```
[Student/Mentee] --approved profile--> [can access mentorship module]
                                          |
                                          v
                              [FindMentorsPanel.jsx] --browse--> [get_mentors_for_current_mentee RPC]
                                          |
                                          v
                              [MentorProfile.js] --view detail--> [send request with message+goals]
                                          |
                                          v
                              [mentorship_request_create RPC]
                                          |
                                          v
                              [RequestsPanel.jsx] --track status--> [pending | accepted | rejected | cancelled]
                                          |
                                          v
                              [cancelMentorshipRequest RPC] --cancel pending
                                          |
                                          v
                              [MyMentorsPanel.jsx] --active relationship--> [MentorshipRelationshipCard.jsx]
                                          |
                                          v
                              [useOpenMentorshipChat.js] --open chat--> [mentorship_open_chat RPC]
                                          |
                                          v
                              [ScheduleVideoSessionModal.jsx] --schedule session--> **DIRECT WRITE (P0)**
                                          |
                                          v
                              [SessionDetails.jsx] --view session detail / feedback--> **incomplete**
                                          |
                                          v
                              [endMentorshipRelationship RPC] --end--> **reason optional (P1)**
```

---

## 3. What Student/Mentee Can See (Read)

| Capability | Status | Evidence |
|------------|--------|----------|
| Access mentorship module | Implemented | `AuthContext.js` grants `request:mentorship` to `student` role. Route guarded. |
| Browse approved mentors | Implemented | `FindMentorsPanel.jsx` calls `get_mentors_for_current_mentee` RPC. Filters by `is_available_for_mentorship` + capacity. |
| View mentor profile/card | Implemented | `MentorProfile.js` hydrates via `getPublicIdentity`. `MentorMatchCard.jsx` shows AI match. |
| See own request status | Implemented | `RequestsPanel.jsx` queries `v_my_mentorship_requests` via `fetchMenteeRequests`. Shows `pending`, `accepted`, `rejected`, `cancelled_by_user`. |
| See active mentors | Implemented | `MyMentorsPanel.jsx` queries `v_my_mentorship_relationships` where `mentee_id = user.id`. Deduplicates by mentor. |
| See session scheduling status | Partial | `MentorshipRelationshipCard.jsx` shows `is_video_session_scheduled`, `scheduled_start_time`, `videoMeetingLink`. |
| See session history | Missing | `sessions_history` table exists with RLS, but **no frontend UI to list session history for mentee.** `SessionDetails.jsx` exists but is only opened as a modal from the relationship card. |
| See mentee settings | Missing | `MentorshipSettingsPanel.jsx` mentee mode is a placeholder: "Mentee settings coming soon." |
| Notifications | Implemented | Backend triggers: `notify_mentee_response` (found in `20241210_notifications_consolidation.sql`). |

---

## 4. What Student/Mentee Can Create

| Capability | Status | Evidence |
|------------|--------|----------|
| Send mentorship request with message + goals | Implemented | `MentorProfile.js:52-111` → `createMentorshipRequest` RPC (`mentorship_request_create`). |
| Schedule video session | **P0 — DIRECT WRITE** | `ScheduleVideoSessionModal.jsx:74-83` does `supabase.from('mentorship_requests').update(...)` instead of calling `schedule_mentorship_video_session` RPC. |
| Create session history / mark completed | Partial | `SessionDetails.jsx:86` calls `create_session_history_from_request` RPC, but UI is not discoverable. |
| Submit feedback | Partial | `SessionDetails.jsx:106-145` calls `update_session_feedback` RPC, but no dedicated mentee feedback UI. Feedback form is inside a modal that must be opened from the relationship card. |

---

## 5. What Student/Mentee Can Update

| Capability | Status | Evidence |
|------------|--------|----------|
| Cancel pending request | Implemented | `cancelMentorshipRequest` RPC (`mentorship_request_cancel`). `FindMentorsPanel.jsx:102-117`, `RequestsPanel.jsx:115-127`. |
| Reschedule video session | Missing | Modal title changes to "Reschedule" if `scheduledStartTime` exists, but still performs the same direct write. No explicit reschedule flow or reason capture. |
| Cancel scheduled video session | Missing | No "Cancel Session" button. The schedule audit trigger detects `is_video_session_scheduled = false` as cancel, but no UI exposes this. |
| End active mentorship | Partial | `endMentorshipRelationship` RPC exists. `MentorshipRelationshipCard.jsx:153-188`. **UI has no reason text input** — reason is optional and never collected from mentee. |
| Edit request message/goals after send | Missing | No UI or RPC. |

---

## 6. What Student/Mentee Can Export / Receive

| Capability | Status | Evidence |
|------------|--------|----------|
| Export own mentorship data | Missing | No GDPR self-export UI for mentorship-specific data. |
| Receive request response notification | Implemented | `notify_mentee_response` trigger. |
| Receive new session scheduled notification | Unverified | May be covered by general notification pipeline, but no explicit trigger name found in reviewed migrations. |

---

## 7. Implemented Capabilities with File/Function Evidence

| # | Capability | File | Function / Lines |
|---|-----------|------|------------------|
| 1 | Browse mentors | `FindMentorsPanel.jsx` | `useQuery` → `get_mentors_for_current_mentee` RPC (35-62) |
| 2 | Search mentors (client-side) | `FindMentorsPanel.jsx` | `filteredMentors` useMemo (65-73) |
| 3 | View mentor profile | `MentorProfile.js` | `fetchMentorAndRequestStatus` (113-193) |
| 4 | Send request with message/goals | `MentorProfile.js` | `handleRequestSubmit` (52-111) |
| 5 | Cancel pending request | `FindMentorsPanel.jsx` / `RequestsPanel.jsx` | `handleCancelRequest` / `handleCancel` |
| 6 | Track request status | `RequestsPanel.jsx` | `fetchMenteeRequests` via `fetchMenteeRequests` (36-71) |
| 7 | View active mentors | `MyMentorsPanel.jsx` | `useQuery` → `v_my_mentorship_relationships` (19-45) |
| 8 | Open chat | `useOpenMentorshipChat.js` | `openChat` → `mentorship_open_chat` RPC (28-62) |
| 9 | End mentorship | `MentorshipRelationshipCard.jsx` | `handleEndMentorship` (153-188) |
| 10 | View session detail modal | `SessionDetails.jsx` | Triggered from `MentorshipRelationshipCard.jsx:73-93` |
| 11 | Mark session complete | `SessionDetails.jsx` | `handleCompleteSession` (79-104) → `create_session_history_from_request` RPC |
| 12 | Save feedback | `SessionDetails.jsx` | `handleSaveFeedback` (106-145) → `update_session_feedback` RPC |

---

## 8. Missing Capabilities

| # | Capability | Priority | Notes |
|---|-----------|----------|-------|
| 1 | **Reschedule scheduled session** | P0 | Modal supports "Reschedule" title but no distinct flow or reason capture. |
| 2 | **Cancel scheduled session** | P0 | No "Cancel Session" UI. Mentee cannot cancel an already-scheduled video session. |
| 3 | **Session history list view** | P1 | `sessions_history` table exists. No mentee-facing list of past sessions. |
| 4 | **Dedicated feedback/rating UI** | P1 | `SessionDetails.jsx` has feedback fields, but they are buried in a modal. No post-session prompt. |
| 5 | **Mentee settings page** | P1 | `MentorshipSettingsPanel.jsx` mentee mode is a placeholder. |
| 6 | **Export own mentorship data** | P1 | GDPR/self-export gap. |
| 7 | **Availability slot browsing** | P2 | Mentor availability is only a boolean. Mentee cannot see specific time slots. |
| 8 | **Backend filter by expertise/industry** | P2 | `FindMentorsPanel.jsx` only does client-side text search. |
| 9 | **Pagination in mentor list** | P2 | `get_mentors_for_current_mentee` accepts `p_limit`/`p_offset` but frontend hardcodes limit 50. |
| 10 | **Mentor request card shows message/goals** | P2 | `MentorshipRequestCard.jsx` does NOT render `message` or `goals`. Mentee cannot review what they wrote. |

---

## 9. Security / RLS Risks

### P0 — Critical

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S1 | **ScheduleVideoSessionModal.jsx does direct `.update()` on `mentorship_requests`** | `ScheduleVideoSessionModal.jsx:74-83` | Bypasses `schedule_mentorship_video_session` RPC, bypasses validation (scheduling conflicts, approved status check), bypasses audit logging. If RLS is misconfigured, arbitrary row updates possible. |
| S2 | **MentorProfile.js does direct `.select()` on `mentorship_requests` for duplicate check** | `MentorProfile.js:76-82` | Front-end duplicate check is a UX guard only; should rely on RPC. Not a direct security breach but fragile. |
| S3 | **MentorProfile.js does direct `.select()` on `mentorship_requests` for existing request** | `MentorProfile.js:171-179` | Reads base table directly instead of using a view/RPC. |

### P1 — High

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S4 | `checkSchedulingConflicts()` does direct query on `mentorship_requests` | `api/mentorshipApi.js:131-141` | Frontend-side scheduling conflict check. Should be an RPC or the `schedule_mentorship_video_session` RPC should handle it. |
| S5 | `useMentorshipRoleContext.js` does direct count queries on `mentorship_requests` and `mentorship_relationships` | `useMentorshipRoleContext.js:57-81` | Reads base tables directly. Views (`v_my_mentorship_requests`) should be preferred for consistency. |
| S6 | `useMentorshipSummary.js` reads `mentors` table directly | `useMentorshipSummary.js:49-52` | Reads own row, low risk, but inconsistent with view-based pattern. |
| S7 | End mentorship reason is optional in UI | `MentorshipRelationshipCard.jsx:388-446` | No `<textarea>` or `<input>` for reason. `endMentorshipRelationship` RPC accepts optional `reason`. Poor audit quality. |

### P2 — Medium

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S8 | `sessions_history` UPDATE policy allows mentor OR mentee to update the entire row | `20260603_create_sessions_history.sql:104-116` | Could theoretically overwrite the other party's feedback columns. Should be column-scoped or RPC-gated. |

---

## 10. Audit / History Gaps

| # | Gap | Evidence | Impact |
|---|-----|----------|--------|
| A1 | **No general mentorship status audit trail** | No `mentorship_audit_log` table found | Cannot trace who accepted/rejected/ended what and when. |
| A2 | **Request create → cancel lifecycle not logged** | No trigger or table captures request lifecycle | Forensic gap if disputes arise. |
| A3 | **End mentorship not logged with reason** | `mentorship_relationship_end` RPC accepts `p_reason` but UI never supplies it | No evidence of why a mentorship ended. |
| A4 | **Session scheduling changes not fully audited** | `mentorship_schedule_audit` table may exist in some migrations but not verified in current schema | Cannot trace reschedule/cancel history. |
| A5 | **No mentee-specific activity log integration** | `activity_logs` may capture some events, but not all mentee actions | Incomplete observability. |

---

## 11. UI / UX Gaps

| # | Gap | Evidence | Notes |
|---|-----|----------|-------|
| U1 | **Mentee settings placeholder** | `MentorshipSettingsPanel.jsx:149-169` | "Mentee settings coming soon." |
| U2 | **No session history list for mentee** | `MyMentorsPanel.jsx` only shows active/past relationships, not sessions | Mentee cannot see past scheduled meetings. |
| U3 | **No reschedule/cancel session flow** | `ScheduleVideoSessionModal.jsx` has no cancel mode | Once scheduled, mentee cannot change or cancel without contacting mentor. |
| U4 | **End mentorship dialog lacks reason input** | `MentorshipRelationshipCard.jsx:388-446` | Dialog has checkbox for disconnect but no textarea for reason. |
| U5 | **No post-session feedback prompt** | `SessionDetails.jsx` exists but is modal-only | Mentee is not prompted to leave feedback after a session ends. |
| U6 | **Request card does not show message/goals** | `MentorshipRequestCard.jsx:102-119` | Mentee cannot review what they wrote when viewing sent requests. |
| U7 | **FindMentorsPanel has no error boundary / retry for mentor list** | `FindMentorsPanel.jsx` has `error` from `useQuery` but no explicit error UI rendered | Only loading and empty states are shown. |
| U8 | **No pagination in mentor list** | `FindMentorsPanel.jsx:39-40` hardcodes `p_limit: 50, p_offset: 0` | Large mentor directories will truncate. |

---

## 12. Required Fixes

### Phase 1: Security Hardening (P0 Blockers)

| # | Fix | Files | Action |
|---|-----|-------|--------|
| F1 | Replace direct write in `ScheduleVideoSessionModal.jsx` | `ScheduleVideoSessionModal.jsx` | Call `scheduleMentorshipSession()` from `api/mentorshipApi.js` instead of `supabase.from('mentorship_requests').update(...)`. |
| F2 | Add mandatory reason for end mentorship | `MentorshipRelationshipCard.jsx` | Add `<textarea>` to end dialog; pass reason to `endMentorshipRelationship()` RPC. |
| F3 | Harden `MentorProfile.js` duplicate check | `MentorProfile.js` | Remove direct table query; rely on RPC error mapping (`DUPLICATE_ACTIVE_REQUEST`) or query the view. |

### Phase 2: Core Missing Capabilities (P1)

| # | Fix | Files | Action |
|---|-----|-------|--------|
| F4 | Add session history list view for mentee | `MyMentorsPanel.jsx` or new component | Query `sessions_history` where `mentee_id = user.id`; render list with status, date, meeting link. |
| F5 | Add cancel/reschedule session UI | `MentorshipRelationshipCard.jsx`, `ScheduleVideoSessionModal.jsx` | Add "Cancel Session" and "Reschedule" buttons. Cancel should call an RPC (or set `is_video_session_scheduled = false` via RPC). |
| F6 | Implement mentee settings page | `MentorshipSettingsPanel.jsx` | Replace placeholder with actual mentee preferences (goals, notification settings, etc.). |
| F7 | Add request message/goals display to sent request card | `MentorshipRequestCard.jsx` | Render `message` and `goals` fields when `direction === 'sent'`. |

### Phase 3: Audit & Observability (P1-P2)

| # | Fix | Files | Action |
|---|-----|-------|--------|
| F8 | Create mentorship audit log table + RPC | New migration | Log request create, cancel, accept, reject, end, schedule with actor, reason, timestamp. |
| F9 | Scope `sessions_history` UPDATE policy | `20260603_create_sessions_history.sql` or new migration | Prevent mentor from overwriting mentee feedback and vice versa. Prefer RPC `update_session_feedback`. |
| F10 | Add scheduling conflict check to RPC | `schedule_mentorship_video_session` RPC | Verify `checkSchedulingConflicts` logic inside the RPC, not frontend. |

---

## 13. Test Plan

| # | Test | Type | Priority |
|---|------|------|----------|
| T1 | Student can browse mentors | E2E / Component | P0 |
| T2 | Student can send request with message+goals | E2E | P0 |
| T3 | Duplicate request is blocked (backend + frontend) | E2E / Unit | P0 |
| T4 | Student can cancel pending request | E2E | P0 |
| T5 | Student sees active mentor after acceptance | E2E | P0 |
| T6 | Student can open chat from relationship card | E2E | P0 |
| T7 | Student can schedule video session via RPC (not direct write) | E2E / Security | P0 |
| T8 | Student cannot schedule session with unapproved request | E2E / Security | P0 |
| T9 | Student can end mentorship with mandatory reason | E2E | P1 |
| T10 | Student can view session history | E2E | P1 |
| T11 | Student can submit feedback after session | E2E | P1 |
| T12 | RLS: student cannot read other mentees' requests | Security / Unit | P0 |
| T13 | RLS: student cannot update other mentees' requests | Security / Unit | P0 |
| T14 | Rate limit: max 5 pending requests enforced | E2E / Unit | P1 |

---

## 14. Shared Dependencies with Super Admin Agent

The following items overlap with the Super Admin agent's scope. **Do not edit these blindly.** Flag them and coordinate.

| # | Shared Item | Why Shared | Action |
|---|-------------|------------|--------|
| D1 | `ScheduleVideoSessionModal.jsx` direct write fix | Both mentee and mentor use this modal. | **Fix once; benefits both roles.** Safe to edit because it is not admin-specific. |
| D2 | `mentorship_audit_log` table creation | Admin actions AND mentee/mentor lifecycle actions both need it. | **Coordinate schema design** with Super Admin agent. |
| D3 | `sessions_history` RLS policy tightening | Affects both mentee and mentor UPDATE rights. | **Coordinate** so the fix does not break mentor feedback flow. |
| D4 | `endMentorshipRelationship` RPC reason field | Used by mentee, mentor, and admin. | **Coordinate** so admin override also benefits from mandatory reason. |
| D5 | `MentorshipRelationshipCard.jsx` | Shared component used by `MyMentorsPanel.jsx` (mentee) and `MyMenteesPanel.jsx` (mentor). | **Any changes to end-dialog, schedule-modal, or session-details affect both roles.** Review carefully. |

---

## 15. Role Readiness Percentage

| Dimension | Weight | Score | Notes |
|-----------|--------|-------|-------|
| Happy-path functionality | 25% | 85% | Find, request, track, chat, end all work. Scheduling works but via direct write. |
| Security / RLS | 25% | 30% | P0 direct write in schedule modal. Several direct reads that should be RPCs/views. |
| Audit / Compliance | 20% | 20% | No audit trail. No mandatory reason for end. No export. |
| UI / UX completeness | 20% | 50% | Missing session history list, cancel/reschedule, mentee settings, feedback prompt. |
| Test coverage | 10% | 0% | Zero automated tests for mentorship flows. |
| **Weighted Total** | **100%** | **~42%** | |

**Readiness: ~42% overall. ~70% founder-UAT functional. 0% enterprise/audit-grade.**

---

## 16. Fix Mode Approval

**Fix Mode is NOT safe to start** until:

1. [ ] `ScheduleVideoSessionModal.jsx` direct write is replaced with `scheduleMentorshipSession` RPC call.
2. [ ] `endMentorshipRelationship` UI collects mandatory reason.
3. [ ] `MentorProfile.js` direct table reads for duplicate/existing request are removed or view-ified.

After P0 blockers are resolved, Phase 2 (missing capabilities) and Phase 3 (audit) can proceed.

---

*Generated with FADOS V4 Discovery Mode. Do not claim production readiness.*
