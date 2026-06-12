# Alumni / Mentee — Mentorship Module Role-Specific Gap Map

**Generated:** 2026-06-11
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** @Council (@DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @UXReviewer)
**Status:** Discovery Complete — Fix Mode NOT yet approved
**Scope:** Alumni/Mentee role ONLY. Super Admin work is excluded and handled by a separate agent.

---

## 1. Executive Summary

The Alumni/Mentee role has a **functional happy path** for both mentee and mentor-applicant journeys, but contains **P0 security and audit gaps** that block enterprise readiness. The most critical issue is an **unsafe direct frontend write** in the video session scheduling modal that bypasses all backend validation, RLS, and audit logging. A second direct write exists in the legacy `MyMentorshipPage.jsx` for availability toggle.

**Verdict:** ~60% ready for founder UAT. **0% enterprise/audit-grade.** Fix Mode is **blocked** until P0 items are resolved.

---

## 2. Alumni/Mentee Lifecycle Matrix

### A. Mentee Journey (Alumni acting as mentee)

| Capability | Status | Evidence / Gap |
|------------|--------|----------------|
| **Access mentorship module** | ✅ Implemented | Feature flag `mentorship_enabled`; route guarded by `request:mentorship` permission in `AuthContext.js:84,124`. |
| **Browse approved mentors** | ✅ Implemented | `FindMentorsPanel.jsx:38` uses `get_mentors_for_current_mentee` RPC. `FindMentorsPage.jsx:35` also uses same RPC. |
| **Filter/search mentors** | ⚠️ Partial | Client-side text search only (name, org, title). No backend filter by expertise/industry/department. `FindMentorsPanel.jsx:65-73`. |
| **View mentor profile/card** | ✅ Implemented | `MentorProfile.js`, `MentorMatchCard.jsx`, `FindMentorsPanel.jsx` render capacity pill and basic profile. |
| **Send request with message + goals** | ✅ Implemented | `MentorProfile.js:52-111` → `createMentorshipRequest` RPC (`mentorship_request_create`). `RequestMentorshipButton.jsx:39` uses `useCreateMentorshipRequest`. |
| **Prevent duplicate active/pending request** | ✅ Implemented | Backend enforces duplicate check. Frontend also guards in `MentorProfile.js:76-93`. Maps `DUPLICATE_ACTIVE_REQUEST` error. |
| **Prevent request if mentor unavailable/at capacity** | ✅ Implemented | Backend enforces availability and capacity; frontend filters accepting-only and shows capacity state via `MentorCapacityPill.jsx`. |
| **Track request status** | ✅ Implemented | `RequestsPanel.jsx:36-71` shows `pending`, `accepted`, `rejected`, `cancelled_by_user`, `cancelled_by_system`. |
| **Cancel pending request** | ✅ Implemented | `cancelMentorshipRequest` RPC (`mentorship_request_cancel`) via `api/mentorshipApi.ts:72-82`. Used in `RequestsPanel.jsx:115-127` and `FindMentorsPanel.jsx:102-117`. |
| **See active relationship** | ✅ Implemented | `MyMentorsPanel.jsx:19-45` queries `v_my_mentorship_relationships`. Deduplicates by mentor, separates Active vs Past. |
| **Open mentorship chat** | ✅ Implemented | `useOpenMentorshipChat.js` calls `mentorship_open_chat` RPC. Navigates to `/messages`. |
| **Schedule video session** | ⚠️ **CRITICAL — P0** | `ScheduleVideoSessionModal.jsx:74-83` **does a direct frontend write** to `mentorship_requests` table instead of calling `schedule_mentorship_video_session` RPC. Bypasses all validation, audit logging, and RLS. |
| **Reschedule video session** | ❌ Missing | Modal can be reopened (`scheduledStartTime ? 'Reschedule' : 'Schedule Meeting'`), but no explicit "Reschedule" flow or reason capture. |
| **Cancel video session** | ❌ Missing | No "Cancel Session" button or flow. The schedule audit trigger (`log_mentorship_schedule_changes`) detects `is_video_session_scheduled = false` as cancel, but no UI exposes this. |
| **See session history** | ⚠️ Partial | `sessions_history` table exists with RLS (`20260603_create_sessions_history.sql:81-116`). **No frontend UI to view session history list for mentee.** `MentorshipRelationshipCard.jsx:73-93` fetches single record only. |
| **End mentorship with reason** | ⚠️ Partial | `endMentorshipRelationship` RPC (`mentorship_relationship_end`) exists. **Reason is optional in UI, not mandatory.** `MentorshipRelationshipCard.jsx:153-188` — no reason text input in end dialog. |
| **Submit feedback** | ⚠️ Partial | `sessions_history` supports `mentee_feedback`/`mentee_rating`. `SessionDetails.jsx` has feedback form but is only triggered via `handleOpenSessionDetails` in `MentorshipRelationshipCard.jsx`. No dedicated "Give Feedback" CTA for mentee. |
| **Notifications** | ✅ Implemented | `notify_mentee_response` trigger exists (`20241210_notifications_consolidation.sql`). Mentee receives notification on request accepted/rejected. |
| **Export own mentorship data** | ❌ Missing | No GDPR/self-export UI for mentorship data. |
| **Privacy — data access** | ✅ Implemented | RLS on `mentorship_requests`, `mentorship_relationships`, `sessions_history` restricts to self + admin. |
| **Tests** | ❌ Missing | Zero test coverage for any mentorship flow. |

### B. Mentor Applicant Journey (Alumni applying to become mentor)

| Capability | Status | Evidence / Gap |
|------------|--------|----------------|
| **Apply to become mentor** | ✅ Implemented | `BecomeMentorForm.js:180-189` → `create_or_update_mentor_profile` RPC. `MentorRegistrationForm.js:197` → `save_mentor_profile` RPC. |
| **Complete mentor profile** | ✅ Implemented | `MentorRegistrationForm.js:32-41` collects expertise, statement, experience, capacity, max_mentees, preferences. |
| **See pending/approved/rejected status** | ✅ Implemented | `MentorshipSettingsPanel.jsx` reads `mentors.status`. `BecomeMentorForm.js:227-242` shows pending banner; `MentorRegistrationForm.js:214-241` shows status pill. |
| **Edit/resubmit if rejected** | ✅ Implemented | `save_mentor_profile` RPC sets `status = 'pending'` if previously `rejected` (`20251215_prevent_student_mentors.sql:210`). |
| **Student blocked from becoming mentor** | ✅ Implemented | `trg_prevent_student_mentors` trigger + `save_mentor_profile` RPC + RLS policy `mentors_insert_non_student`. `MentorRegistrationForm.js:243` renders student restriction card. |
| **Receive notification on approval/rejection** | ⚠️ Partial | `notify_admins_new_mentor` exists for admin notification. **No explicit notification to applicant on approve/reject found in code.** |

### C. Approved Mentor Journey (Alumni as approved mentor — overlaps with Approved Mentor gap map)

| Capability | Status | Evidence / Gap |
|------------|--------|----------------|
| **Manage mentor profile** | ✅ Implemented | `MentorRegistrationForm.js` + `save_mentor_profile` RPC. |
| **Manage capacity/max mentees** | ✅ Implemented | `max_mentees` field in `mentors` table; capacity pill shown in UI. |
| **Pause/unpause availability** | ⚠️ Partial | `MentorshipSettingsPanel.jsx:64-84` uses `useToggleMentorAvailability` (RPC). **BUT** `MyMentorshipPage.jsx:84-104` does **direct `.update()` on `profiles`** for availability toggle — bypasses RPC. |
| **Manage availability slots/calendar** | ❌ Missing | Only boolean `is_available_for_mentorship` on `profiles`. No `mentor_availability` slot table or UI. `mentor_availability` table exists but ZERO UI. |
| **View incoming requests** | ✅ Implemented | `RequestsPanel.jsx` (sub=`received`) + `fetchMentorRequests`. |
| **See mentee message/goals before accepting** | ❌ Missing | `MentorshipRequestCard.jsx:102-119` **does NOT render `message` or `goals`**. Mentor is flying blind. |
| **Accept/reject with reason** | ⚠️ Partial | `respondToMentorshipRequest` RPC exists. **No UI field for rejection reason. No mandatory reason enforcement.** |
| **See active mentees** | ✅ Implemented | `MyMenteesPanel.jsx` queries `v_my_mentorship_relationships`. |
| **Open chat with mentee** | ✅ Implemented | `useOpenMentorshipChat`. |
| **Schedule/reschedule/cancel sessions** | ⚠️ Partial | Same P0 direct-write issue as mentee side. No reschedule/cancel UI. |
| **See session history** | ⚠️ Partial | Same gap as mentee side. No dedicated mentor session history list view. |
| **End mentorship with reason** | ⚠️ Partial | Same gap as mentee side — no reason input in UI. |
| **Submit feedback** | ⚠️ Partial | Same gap as mentee side. `SessionDetails.jsx` exists but not prominently wired. |

---

## 3. File-by-File Evidence for Alumni/Mentee

| File | Role Relevance | Key Lines | Finding |
|------|---------------|-----------|---------|
| `frontend/src/components/Mentorship/MentorshipHub.jsx` | Core hub | 17-113 | Role-aware default tab logic. Supports dual-role. |
| `frontend/src/components/Mentorship/MentorshipTabs.jsx` | Core navigation | 12-202 | Tab configuration based on `isMenteeApproved`, `hasMentorProfile`, `isDualRole`. |
| `frontend/src/components/Mentorship/panels/FindMentorsPanel.jsx` | Browse mentors | 19-382 | Uses `get_mentors_for_current_mentee` RPC. Client-side search only. Request counter with 5-limit indicator. |
| `frontend/src/pages/mentorship/FindMentorsPage.jsx` | Browse mentors (page) | 17-321 | Same RPC. Skeleton loaders. Relationship state derivation. |
| `frontend/src/components/Mentorship/panels/MyMentorsPanel.jsx` | Active mentors | 13-205 | Fetches `v_my_mentorship_relationships`. Hydrates mentor identities. Deduplicates by mentor. Empty state with CTA. |
| `frontend/src/components/Mentorship/panels/RequestsPanel.jsx` | Request tracking | 18-232 | Fetches via `fetchMenteeRequests`/`fetchMentorRequests`. Accept/reject/cancel handlers. Sub-tab toggle for dual-role. |
| `frontend/src/components/Mentorship/cards/MentorshipRequestCard.jsx` | Request cards | 26-207 | **Does not render `message` or `goals`**. Accept/reject UI lacks reason field. Schedule modal trigger for accepted requests. |
| `frontend/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | Relationship card | 35-696 | End dialog lacks reason input. Progress component uses `window.prompt` for feedback. Direct read from `sessions_history`. |
| `frontend/src/components/Mentorship/ScheduleVideoSessionModal.jsx` | Session scheduling | 12-286 | **P0: Direct `supabase.from('mentorship_requests').update(...)` write (lines 74-83).** Bypasses RPC, validation, audit. |
| `frontend/src/components/Mentorship/SessionDetails.jsx` | Session details | 32-429 | Feedback form exists (MUI Dialog). Uses `create_session_history_from_request` and `update_session_feedback` RPCs. |
| `frontend/src/components/Mentorship/MentorProfile.js` | Mentor detail + request | 16-417 | Hydrates mentor identity. Duplicate guard (lines 76-93). `createMentorshipRequest` RPC. |
| `frontend/src/components/Mentorship/RequestMentorshipButton.jsx` | Request button | 10-177 | Approval guard. `useCreateMentorshipRequest` mutation. Email notification attempt. |
| `frontend/src/components/Mentorship/BecomeMentorForm.js` | Mentor application | 8-441 | `create_or_update_mentor_profile` RPC. Student block via `useMentorshipRoleContext`. Pending/rejected status banners. |
| `frontend/src/components/Mentorship/MentorRegistrationForm.js` | Mentor profile | 21-627 | `save_mentor_profile` RPC via `upsertMentor`. Student restriction card. Status pill rendering. |
| `frontend/src/components/Mentorship/panels/MentorshipSettingsPanel.jsx` | Settings | 13-206 | Availability toggle uses `useToggleMentorAvailability` (RPC). Mentee settings is a placeholder ("coming soon"). |
| `frontend/src/pages/mentorship/MyMentorshipPage.jsx` | Legacy dashboard | 17-505 | **Direct `.update()` on `profiles` for availability toggle (lines 89-92).** End relationship without reason. |
| `frontend/src/api/mentorshipApi.ts` | API wrappers | 1-174 | Well-structured RPC wrappers. All writes go through RPCs EXCEPT where components bypass them. |
| `frontend/src/services/mentorship.ts` | Service layer | 1-163 | Error mapping. `adminForceMentorUnavailable()` does direct `.update()` on `profiles` (lines 156-163) — **admin path, not mentee**. |
| `frontend/src/services/mentors.js` | Mentor service | 1-136 | `upsertMentor` wraps `save_mentor_profile` RPC. `getMyMentorProfile` reads `mentors` table directly (read-only, RLS-protected). |
| `frontend/src/hooks/useMentorshipMutations.ts` | Mutations | 1-120 | Proper query invalidation. `useToggleMentorAvailability` properly uses RPC. |
| `frontend/src/hooks/useMentorshipSummary.js` | Summary | 1-137 | Reads `v_my_mentorship_requests`, `v_my_mentorship_relationships`, `mentors` directly. All read-only. |
| `frontend/src/hooks/useMentorshipRoleContext.ts` | Role context | 1-128 | Direct count queries on `mentorship_requests` and `mentorship_relationships` (read-only, head=true). |
| `frontend/src/hooks/useOpenMentorshipChat.js` | Chat opener | 1-71 | Canonical hook. Calls `mentorship_open_chat` RPC. Navigates to `/messages`. |
| `frontend/src/components/Mentorship/MentorshipChat.js` | Legacy chat | 36-278 | **DEPRECATED.** Direct write to `mentorship_messages` (line 189). Should not be routed to. |

---

## 4. Security / RLS Risks

### P0 — Critical (Block Fix Mode)

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S1 | `ScheduleVideoSessionModal.jsx` does **direct `.update()` on `mentorship_requests`** instead of calling `schedule_mentorship_video_session` RPC | `ScheduleVideoSessionModal.jsx:74-83` | Bypasses RPC validation (approved status, time order, authorization). Bypasses audit logging (`mentorship_schedule_audit`). If RLS is bypassed or misconfigured, arbitrary request rows could be updated. |
| S2 | `MyMentorshipPage.jsx` does **direct `.update()` on `profiles`** for availability toggle | `MyMentorshipPage.jsx:89-92` | Bypasses `mentorship_toggle_availability` RPC. No audit log. If called by non-mentor, RLS on `profiles` should block, but this is fragile. |
| S3 | `mentorship_toggle_availability` RPC is **missing `SECURITY DEFINER`** | `schema.sql:15947` | Function runs as invoking user. Relies on RLS policy granting UPDATE on `profiles` to authenticated users. Less robust than SECURITY DEFINER. |

### P1 — High

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S4 | `MentorshipRequestCard.jsx` **does not display `message` or `goals`** to mentor | `MentorshipRequestCard.jsx:102-119` | Mentor cannot evaluate mentee intent before accepting. Poor UX and potentially unsafe pairings. |
| S5 | End mentorship **reason is optional**, not mandatory | `MentorshipRelationshipCard.jsx:153-188` | No audit trail of why mentorship ended. No structured feedback for platform improvement. |
| S6 | `sessions_history` UPDATE policy allows mentor OR mentee to update **entire row**, not just own feedback columns | `20260603_create_sessions_history.sql:104-116` | Could theoretically overwrite the other party's feedback or session metadata. |
| S7 | `AuthContext.isAdmin` includes legacy `profile?.is_admin` flag | `AuthContext.js:798` | Potential privilege escalation if boolean is stale. Not mentorship-specific but affects all modules. |
| S8 | `MentorshipChat.js` (deprecated) has direct write to `mentorship_messages` | `MentorshipChat.js:189` | If accidentally routed to, bypasses canonical messaging system. Table has RLS but no proper policy audit found. |

### P2 — Medium

| # | Issue | Evidence | Impact |
|---|-------|----------|--------|
| S9 | `FindMentorsPanel.jsx` and `FindMentorsPage.jsx` do client-side filtering only | Lines 65-73, 45-63 | Cannot filter by expertise, industry, or department at the database level. Inefficient for large mentor directories. |
| S10 | `MentorProfile.js` reads `mentorship_requests` directly for duplicate check | Lines 76-82 | Read-only, RLS-protected, but redundant since RPC also enforces. Minor inefficiency. |
| S11 | `create_or_update_mentor_profile()` RPC lacks explicit role check | `schema.sql` (lines ~5602-5633) per backend audit | No student block inside the RPC itself. Relies on table-level trigger `trg_prevent_student_mentors` as safety net. Frontend `BecomeMentorForm.js` also guards with `useMentorshipRoleContext`. Not a critical vulnerability but fragile. |

---

## 5. Audit / History Gaps

| # | Gap | Evidence | Impact |
|---|-----|----------|--------|
| A1 | **No general mentorship status audit trail** | `mentorship_audit_log` table does not exist. Only `mentorship_schedule_audit` exists for scheduling changes. | Cannot trace who accepted a request, who ended a relationship, when, and why. |
| A2 | **Request accept/reject by mentor not logged with actor+reason** | `mentorship_request_respond_v2` accepts `p_reason` but no audit table exists to persist it. | Forensic gap. |
| A3 | **Relationship end not logged with actor+reason** | `mentorship_relationship_end` accepts `p_reason` but no audit table exists. | No traceability of who ended what and why. |
| A4 | **Activity log integration incomplete** | `update_mentorship_goals` and `toggle_goal_achieved` write to `activity_logs`. Request respond/end do NOT write to `activity_logs`. | Platform-wide activity log missing key mentorship lifecycle events. |
| A5 | **No mentee feedback analytics** | `sessions_history` collects feedback but no reporting view or admin RPC aggregates it. | Missed opportunity for mentorship quality insights. |

---

## 6. UI / UX Gaps

### 6.1 Missing Information Display

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| U1 | **Mentor cannot see request message/goals** | `MentorshipRequestCard.jsx:102-119` only shows name, job title, company, timestamp. | Add expandable detail or modal showing `message` and `goals`. |
| U2 | **No mentee session history list view** | `MyMentorsPanel.jsx` shows relationships but no linked session history list. | Add session history tab or accordion inside `MentorshipRelationshipCard.jsx`. |
| U3 | **No dedicated feedback CTA for mentee** | `SessionDetails.jsx` exists but only opened via "Session Details" in relationship card. | Add "Give Feedback" button to relationship card after session is completed. |
| U4 | **Mentee settings is a placeholder** | `MentorshipSettingsPanel.jsx:149-169` renders "Mentee settings coming soon." | Implement mentee goals, preferences, and notification settings. |

### 6.2 Missing Lifecycle Actions

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| U5 | **No reschedule session flow** | `ScheduleVideoSessionModal.jsx` can be reopened but no explicit "Reschedule with reason" flow. | Add reschedule button + reason capture + update via RPC. |
| U6 | **No cancel session flow** | No "Cancel Session" button anywhere in mentor/mentee UI. | Add cancel button + reason capture + call RPC (or direct update with audit). |
| U7 | **End mentorship lacks mandatory reason** | `MentorshipRelationshipCard.jsx:388-446` end dialog has no reason text input. | Add required textarea for ending reason. |
| U8 | **No mentee block/report mentor** | No UI for mentee to block or report a mentor. `user_block` RPC exists but no mentorship-specific UI wraps it. | Add "Block Mentor" / "Report Issue" actions in relationship card menu. |

### 6.3 Missing States

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| U9 | **No loading skeleton for request cards** | `RequestsPanel.jsx:177-184` uses spinner only, no skeleton. | Add skeleton cards for better perceived performance. |
| U10 | **No error state for failed schedule** | `ScheduleVideoSessionModal.jsx:93-94` only shows generic toast. | Show inline error with retry action. |
| U11 | **No empty state for rejected requests** | `RequestsPanel.jsx:188-203` shows generic empty state for both sent and received. | Differentiate empty states by direction and status filter. |

---

## 7. Required Fixes (Prioritized)

### Phase 1: Security Hardening (P0 — Must Fix Before Fix Mode)

| # | Fix | Files | Effort |
|---|-----|-------|--------|
| F1 | **Replace direct write in `ScheduleVideoSessionModal.jsx`** with `schedule_mentorship_video_session` RPC. Pass `meeting_url` (Jitsi link) as `p_meeting_url`. | `ScheduleVideoSessionModal.jsx` | Small |
| F2 | **Replace direct write in `MyMentorshipPage.jsx`** with `mentorship_toggle_availability` RPC or `useToggleMentorAvailability` hook. | `MyMentorshipPage.jsx` | Small |
| F3 | **Add `SECURITY DEFINER` to `mentorship_toggle_availability`** or verify RLS on `profiles` UPDATE is sufficiently restrictive. | `schema.sql` or new migration | Small |
| F4 | **Remove or hard-block `MentorshipChat.js`** from any route. Add ESLint deprecation warning or remove file. | `MentorshipChat.js`, router config | Small |

### Phase 2: Core UX Completion (P1)

| # | Fix | Files | Effort |
|---|-----|-------|--------|
| F5 | **Display `message` and `goals` in `MentorshipRequestCard.jsx`** for received requests. | `MentorshipRequestCard.jsx` | Small |
| F6 | **Add mandatory reason field to end mentorship dialog** in `MentorshipRelationshipCard.jsx`. Wire to `endMentorshipRelationship` RPC `p_reason` param. | `MentorshipRelationshipCard.jsx` | Small |
| F7 | **Add reject reason field** to `RequestsPanel.jsx` / `MentorshipRequestCard.jsx`. Wire to `mentorship_request_respond_v2` `p_reason` param. | `RequestsPanel.jsx`, `MentorshipRequestCard.jsx` | Small |
| F8 | **Add reschedule/cancel session UI** with reason capture. Wire to `schedule_mentorship_video_session` RPC or new `cancel_mentorship_session` RPC. | New components + `MentorshipRelationshipCard.jsx` | Medium |
| F9 | **Add session history list view** for mentee. Query `sessions_history` by `mentee_id`. | `MyMentorsPanel.jsx` or new panel | Medium |
| F10 | **Add feedback CTA** to relationship card after session completion. Prominently open `SessionDetails.jsx`. | `MentorshipRelationshipCard.jsx` | Small |
| F11 | **Implement mentee settings panel** (goals, preferences, notification settings). Replace placeholder. | `MentorshipSettingsPanel.jsx` | Medium |

### Phase 3: Audit & Observability (P1-P2)

| # | Fix | Files | Effort |
|---|-----|-------|--------|
| F12 | **Create `mentorship_audit_log` table** with RLS (admin select, system insert only). | New migration | Medium |
| F13 | **Add trigger/function to auto-log** `mentorship_requests` and `mentorship_relationships` status changes. | New migration | Medium |
| F14 | **Fix `sessions_history` UPDATE policy** to column-level security (mentor can only update mentor_feedback columns, mentee only mentee_feedback columns). | `20260603_create_sessions_history.sql` or new migration | Small |
| F15 | **Add applicant notification on mentor approve/reject.** | `admin_update_mentor_status` RPC or trigger | Small |

---

## 8. Test Plan

| # | Test | Type | Priority |
|---|------|------|----------|
| T1 | Alumni mentee can browse mentors and filter by availability | E2E / Integration | P1 |
| T2 | Alumni mentee can send request with message and goals | E2E / Integration | P1 |
| T3 | Duplicate request is blocked (backend + frontend) | Unit + E2E | P1 |
| T4 | Request to unavailable/at-capacity mentor is blocked | Unit + E2E | P1 |
| T5 | Alumni mentee can cancel pending request | E2E | P1 |
| T6 | Alumni mentee can see active mentors in `MyMentorsPanel` | E2E | P1 |
| T7 | Alumni mentee can open chat with mentor | E2E | P1 |
| T8 | Alumni mentee can schedule video session **via RPC only** (no direct writes) | E2E + Security | **P0** |
| T9 | Alumni mentee can end mentorship **with mandatory reason** | E2E | P1 |
| T10 | Alumni mentee can submit feedback after session | E2E | P1 |
| T11 | Alumni can apply to become mentor (blocked if student) | E2E | P1 |
| T12 | Alumni mentor applicant sees status updates | E2E | P2 |
| T13 | RLS policies prevent cross-user data access | Security / Unit | **P0** |
| T14 | Direct table writes from frontend are rejected (simulate bypass) | Security | **P0** |
| T15 | Availability toggle uses RPC, not direct update | E2E + Security | **P0** |

---

## 9. Readiness Assessment

### Role Readiness: 60% (Founder UAT) / 0% (Enterprise/Audit-Grade)

| Dimension | Score | Blockers |
|-----------|-------|----------|
| **Happy Path Functionality** | 75% | Missing reschedule/cancel session, missing mentee settings, missing feedback CTA |
| **Security** | 30% | **P0: Two direct frontend writes (schedule modal + availability toggle)**. `mentorship_toggle_availability` missing SECURITY DEFINER. |
| **RLS Correctness** | 70% | `sessions_history` UPDATE policy too broad. `mentorship_messages` (deprecated) policy unclear. |
| **Audit / History** | 10% | No general mentorship audit trail. No actor+reason logging for accept/reject/end. |
| **UI / UX Completeness** | 55% | Missing message/goals display, missing reason fields, missing session history list, placeholder settings |
| **Test Coverage** | 0% | Zero automated tests for any mentorship flow. |
| **Documentation** | 60% | Good inline comments and deprecation warnings. Missing test documentation. |

### Fix Mode Safety Assessment

**Fix Mode is BLOCKED until the following P0 items are resolved:**

1. **S1:** `ScheduleVideoSessionModal.jsx` direct write → must use `schedule_mentorship_video_session` RPC.
2. **S2:** `MyMentorshipPage.jsx` direct write → must use `mentorship_toggle_availability` RPC.
3. **F3:** Verify or add `SECURITY DEFINER` to `mentorship_toggle_availability`.

**After P0 resolution, Fix Mode is SAFE to proceed** for Phase 2 (UX completion) and Phase 3 (audit/observability) in parallel with the Super Admin agent, provided:
- Shared dependencies (`mentorship_audit_log` table, `schedule_mentorship_video_session` RPC changes) are coordinated.
- Both agents agree on canonical RPC signatures before modifying them.

---

## 10. Shared Dependencies with Super Admin Agent

The following items **overlap** with Super Admin scope and must be coordinated:

| Dependency | Why Shared | Coordination |
|------------|------------|--------------|
| `mentorship_audit_log` table | Both admin actions and mentor/mentee lifecycle actions need to write to the same audit table. | Super Admin agent creates the table. This agent writes frontend calls to log actions. |
| `schedule_mentorship_video_session` RPC | Alumni/Mentee uses it for scheduling. Super Admin may need admin override version. | Do not change signature without notifying both agents. |
| `mentorship_toggle_availability` RPC | Alumni/Mentee uses it. Super Admin may need admin force-unavailable. | Super Admin agent owns the RPC. This agent only consumes it. |
| `admin_update_mentor_status` RPC | Super Admin owns it, but Alumni/Mentee is affected as the applicant receiving the status change. | Super Admin agent fixes JWT claim path bug. This agent does not touch it. |
| `sessions_history` RLS policy fix | Both roles need secure feedback columns. | Super Admin agent may own schema migrations. This agent requests the column-level policy fix. |

---

## 11. Handoff Packet for Fix Mode

### Context to Preserve
- Alumni/Mentee is a **dual-role** user. They can act as mentee (browse, request, chat) AND as mentor applicant/approved mentor (profile, availability, requests received).
- The `MentorshipHub.jsx` + `MentorshipTabs.jsx` handle dual-role tab switching via URL query params (`?tab=find|mentee|mentor|requests|settings`).
- All mentorship writes should go through `api/mentorshipApi.ts` or `services/mentorship.ts` RPC wrappers.
- `ScheduleVideoSessionModal.jsx` is the **only** component in the Alumni/Mentee path that bypasses the RPC layer.
- `MyMentorshipPage.jsx` is a **legacy page** that coexists with the new hub/panel architecture. It has the direct availability toggle write.

### Files to Touch in Fix Mode (Ordered by Priority)
1. `frontend/src/components/Mentorship/ScheduleVideoSessionModal.jsx` — P0 direct write fix
2. `frontend/src/pages/mentorship/MyMentorshipPage.jsx` — P0 direct write fix
3. `frontend/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` — reason fields, feedback CTA
4. `frontend/src/components/Mentorship/cards/MentorshipRequestCard.jsx` — show message/goals
5. `frontend/src/components/Mentorship/panels/RequestsPanel.jsx` — reject reason
6. `frontend/src/components/Mentorship/panels/MentorshipSettingsPanel.jsx` — mentee settings
7. `frontend/src/components/Mentorship/panels/MyMentorsPanel.jsx` — session history integration
8. New migration: `mentorship_toggle_availability` SECURITY DEFINER (if needed)
9. New migration: `mentorship_audit_log` table + triggers (coordinated with Super Admin)
10. Test files: `frontend/src/components/Mentorship/__tests__/` (new directory)

### Rollback Notes
- All P0 fixes are **reversible**: replacing direct writes with RPC calls is a pure refactor.
- If `schedule_mentorship_video_session` RPC fails, the modal can fall back to toast error + no state change.
- `MyMentorshipPage.jsx` availability toggle can be disabled entirely if RPC is unavailable.

---

*Generated with FADOS V4 Discovery Mode. Do not claim production readiness. Awaiting P0 resolution before Fix Mode approval.*
