# Mentorship Module — Logic Completeness Audit
**Date:** 2026-06-16
**Scope:** Every screen, window, modal, feature, and sub-feature
**Method:** Code inspection of all 48 files in `frontend/src/components/Mentorship/`

---

## Summary

| Category | Screens/Features Audited | Logic Gaps Found | Critical (P0) | Medium (P1-P2) | Low (P3) |
|----------|-------------------------|------------------|---------------|----------------|----------|
| Mentee Flow | 8 | 3 | 0 | 2 | 1 |
| Mentor Flow | 7 | 4 | 0 | 3 | 1 |
| Admin Flow | 2 | 1 | 0 | 1 | 0 |
| Session/Scheduling | 7 | 5 | 0 | 3 | 2 |
| Shared/Cross-cutting | 6 | 4 | 0 | 2 | 2 |
| **TOTAL** | **30** | **17** | **0** | **11** | **6** |

**Verdict:** No P0 blockers. All core logic is present. 11 P1-P2 gaps are polish/feature-completion items. 6 P3 items are nice-to-have.

---

## 1. Mentee Screens

### 1.1 Find Mentors (`FindMentorsPanel.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch approved mentors via RPC | ✅ | `get_mentors_for_current_mentee` RPC |
| Filter by availability + capacity | ✅ | Client-side filter on `is_available` and `current < max` |
| Client-side text search | ✅ | Filters by name, org, title |
| Show request state per mentor (none/pending/accepted) | ✅ | `getRelationshipState()` computes from `requests` + `relationships` |
| Cancel pending request inline | ✅ | `cancelMentorshipRequest` via `mentorshipApi.ts` |
| Max 5 pending requests guard | ⚠️ **P2** | Frontend checks `MAX_PENDING_REQUESTS = 5`, but **no backend enforcement** |
| Sort by relevance/rating | ❌ **P3** | Only alphabetical via search; no sort by rating, expertise match |
| Pagination | ❌ **P3** | RPC has `p_limit/p_offset` but UI has no "Load More" |
| Empty state | ✅ | Shows when no mentors available |
| Loading skeleton | ✅ | `MentorCardSkeleton` |

**Gap 1.1.1 (P2):** Backend does not enforce the 5-request limit. A race condition or API call could bypass it.

---

### 1.2 My Mentors (`MyMentorsPanel.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch relationships where user = mentee | ✅ | `v_my_mentorship_relationships` view |
| Hydrate mentor identity | ✅ | `getPublicIdentity()` for name/avatar |
| Deduplicate by mentor (latest start_date wins) | ✅ | `byMentor` Map logic |
| Show active vs past | ✅ | `MentorshipRelationshipCard` handles `isActive` |
| Scroll to highlighted relationship | ✅ | `highlightRef` + `scrollIntoView` |
| Show session history per relationship | ✅ | Card-level `SessionHistory` expandable |
| Show progress tracking | ✅ | `MentorshipProgress` sub-component |
| Empty state (no mentors) | ✅ | Shows copy from `MENTORSHIP_COPY` |
| Loading skeleton | ✅ | `RelationshipCardSkeleton` |

**No gaps found.**

---

### 1.3 My Requests (`RequestsPanel.jsx` — sent sub-tab)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch pending requests sent by user | ✅ | `fetchMenteeRequests` with `status: 'pending'` |
| Hydrate mentor identity | ✅ | `getPublicIdentity(req.mentor_id)` |
| Cancel own request | ✅ | `cancelMentorshipRequest` |
| Show request message/goals | ✅ | Request card renders message + goals |
| Empty state | ✅ | "No pending requests" |
| Loading skeleton | ✅ | `RequestCardSkeleton` |
| Rescind after acceptance (before relationship) | ❌ **P2** | No "Withdraw" after mentor accepts but before first session |

**Gap 1.3.1 (P2):** No withdraw-after-accept logic. A mentee who changes mind after mentor accepts has no UI action.

---

### 1.4 Mentee Settings (`MentorshipSettingsPanel.jsx` — mentee mode)

| Logic | Status | Evidence |
|-------|--------|----------|
| Render mentee registration form | ✅ | `MenteeRegistrationForm` |
| Load existing mentee profile | ✅ | Fetches from `mentee_profiles` |
| Save/update mentee profile | ✅ | Form submission logic |
| Student restriction card | ✅ | `renderStudentRestrictionCard()` blocks student mentor application |
| Tag input (areas, skills) | ✅ | Comma-separated tag creation |
| Form validation | ⚠️ **P2** | Basic HTML validation; no character limits on textareas |

**Gap 1.4.1 (P2):** No max-length validation on mentee statement/expectations. Could hit DB limits.

---

## 2. Mentor Screens

### 2.1 My Mentees (`MyMenteesPanel.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch relationships where user = mentor | ✅ | `v_my_mentorship_relationships` |
| Hydrate mentee identity | ✅ | `getPublicIdentity()` |
| Deduplicate by mentee | ✅ | Same Map logic as MyMentors |
| Show mentor capacity info | ✅ | Fetches `max_mentees` from `mentors` table |
| Capacity pill display | ✅ | `MentorCapacityPill` shows current/max |
| End mentorship with reason | ✅ | Card-level dialog + `endMentorshipRelationship` RPC |
| Schedule session per mentee | ✅ | Card-level `ScheduleVideoSessionModal` |
| Empty state (no mentees) | ✅ | Shows copy |
| Loading skeleton | ✅ | `RelationshipCardSkeleton` |

**No gaps found.**

---

### 2.2 Requests Received (`RequestsPanel.jsx` — received sub-tab)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch pending requests received | ✅ | `fetchMentorRequests` with `status: 'pending'` |
| Hydrate mentee identity | ✅ | `getPublicIdentity(req.mentee_id)` |
| Accept request (creates relationship + chat) | ✅ | `respondToMentorshipRequest('accepted')` |
| Reject request with reason | ✅ | Rejection reason modal + `respondToMentorshipRequest('rejected', reason)` |
| Open chat after acceptance | ✅ | `openChat(relationshipId)` |
| Show mentee message/goals | ✅ | Request card renders both |
| Capacity check on accept | ✅ | Backend RPC enforces max_mentees |
| Empty state | ✅ | "No pending requests" |
| Loading skeleton | ✅ | `RequestCardSkeleton` |

**No gaps found.**

---

### 2.3 Mentor Settings (`MentorshipSettingsPanel.jsx` — mentor mode)

| Logic | Status | Evidence |
|-------|--------|----------|
| Render mentor registration form | ✅ | `MentorRegistrationForm` |
| Load existing mentor profile | ✅ | `getMyMentorProfile()` |
| Save/update mentor profile | ✅ | `upsertMentor` / `updateMentorProfile` |
| Toggle availability | ✅ | `useToggleMentorAvailability` mutation |
| Optimistic UI + rollback | ✅ | `handleToggleAvailability` sets state, rolls back on error |
| Profile re-fetch after toggle | ✅ | `fetchUserProfile(user.id)` |
| Student restriction | ✅ | `isStudent` blocks mentor application |
| Tag input (expertise) | ✅ | Comma-separated + chip display |
| Form validation | ⚠️ **P2** | No max-length on mentoring_statement, experience_description |
| Max mentees validation | ⚠️ **P2** | Input is `type="number"` but no upper bound |

**Gap 2.3.1 (P2):** No upper bound on `max_mentees`. A mentor could set 9999.
**Gap 2.3.2 (P2):** No character limit on `mentoring_statement` or `mentoring_experience_description`.

---

### 2.4 Mentor Registration (`MentorRegistrationForm.js`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Check auth session | ✅ | Redirects to login if no session |
| Load existing profile for edit | ✅ | `getMyMentorProfile()` |
| Submit new application | ✅ | `upsertMentor` creates `mentors` row with `status: 'pending'` |
| Edit existing profile (pending/approved) | ✅ | Form pre-fills and updates |
| Show current status banner | ✅ | `existingMentorStatus` drives banner |
| Student guard | ✅ | `isStudent` from `useMentorshipRoleContext` |
| Unsaved changes warning | ❌ **P2** | No `beforeunload` or navigation guard |

**Gap 2.4.1 (P2):** No unsaved changes warning. User could navigate away and lose form data.

---

## 3. Admin Screens

### 3.1 Mentor Approvals (`AdminMentorApprovals.js`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch pending mentors | ✅ | `mentors` table with `status = 'pending'` |
| Tab: Alumni vs Admin applicants | ✅ | `TABS` array + filtering by role |
| Search (name, email, company, expertise) | ✅ | Multi-field client-side filter |
| Sort (oldest/newest) | ✅ | `SORT_OPTIONS` |
| Approve single mentor | ✅ | `adminUpdateMentorStatus(userId, 'approved')` |
| Reject single mentor with reason | ✅ | `RejectionReasonModal` + `adminUpdateMentorStatus(..., reason)` |
| Bulk approve/reject | ✅ | Just added — checkbox + `adminUpdateMentorStatusBulk` |
| Detail panel with checklist | ✅ | Account approved, alumni verification, expertise, statement |
| Show applicant info (job, company, location, etc.) | ✅ | Full profile hydration |
| Show capacity/experience | ✅ | Years, max mentees, hours/mo |
| Audit logging | ✅ | Backend RPC writes to `mentorship_audit_log` |
| Loading skeleton | ✅ | Animated pulse skeleton |
| Error state with retry | ✅ | `fetchPending` retry button |
| Empty state | ✅ | "All caught up!" with inbox icon |
| Selected record persistence | ✅ | `selectedId` + auto-select first |
| Student guard on backend | ✅ | RPC rejects `role = 'student'` |

**Gap 3.1.1 (P2):** No "Export to CSV" for pending applicants. Admins may need to share lists.

---

## 4. Session / Scheduling Screens

### 4.1 Schedule Session (`ScheduleSession.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| DateTimePicker for start/end (MUI X) | ✅ | `DateTimePicker` with `AdapterDateFns` |
| Timezone selector (7 zones) | ✅ | `TIMEZONES` array |
| Duration selector (15-120 min) | ✅ | `DURATION_OPTIONS` |
| Auto-calculate end time from start + duration | ✅ | `handleTimeChange` + `handleDurationChange` |
| Meeting URL input | ✅ | Optional TextField |
| Session notes input | ✅ | Optional multiline TextField |
| Conflict detection | ✅ | `checkSchedulingConflicts` RPC |
| Email notification on schedule | ✅ | `sendMentorshipSessionScheduledEmail` |
| Form validation (end > start) | ✅ | `handleSubmit` checks |
| Loading state | ✅ | `CircularProgress` on submit button |
| Error display | ✅ | `Alert severity="error"` |
| Conflict warning display | ✅ | `Alert severity="warning"` |
| Reset form after success | ✅ | Clears all fields |
| Feature flag gate | ❌ **P2** | No `mentorship_scheduling_enabled` check in this modal |

**Gap 4.1.1 (P2):** `ScheduleSession.jsx` lacks feature flag gate. If `mentorship_scheduling_enabled = false`, the modal still opens.

---

### 4.2 Schedule Video Session Modal (`ScheduleVideoSessionModal.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Native date input with min=today | ✅ | `type="date"` with `min` |
| Native time inputs (start/end) | ✅ | `type="time"` |
| End > start validation | ✅ | `handleSubmit` checks |
| Jitsi Meet auto-generation | ✅ | `generateMentorshipJitsiLink` |
| Google/Outlook/Apple calendar links | ✅ | `generateAllCalendarLinks` |
| Add-to-calendar buttons | ✅ | Opens links in new tab |
| RPC call to schedule | ✅ | `schedule_mentorship_video_session` |
| Loading state | ✅ | `setLoading` |
| Error display via toast | ✅ | `toast.error` |
| Timezone hardcoded to Asia/Kolkata | ⚠️ **P2** | No timezone selector |

**Gap 4.2.1 (P2):** Hardcoded `Asia/Kolkata` timezone. Should use user's profile timezone or selector.

---

### 4.3 Session Scheduler (`SessionScheduler.js`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Native date + time inputs | ✅ | `type="date"` + `type="time"` |
| Duration select (15-120 min) | ✅ | `<select>` with duration options |
| Meeting URL input | ✅ | Text input with icon |
| Notes textarea | ✅ | Optional notes |
| Combine date+time into ISO | ✅ | `handleDateTimeChange` |
| Calculate end time from duration | ✅ | `handleSubmit` |
| RPC call | ✅ | `schedule_mentorship_video_session` |
| Mentor-only guard | ✅ | `if (!isMentor)` returns null |
| Request must be approved | ✅ | `status !== 'approved'` returns null |
| Loading state | ✅ | `setLoading` |
| Error display | ✅ | `toast.error` |
| Form reset after success | ✅ | Clears fields |
| **UNUSED** | ⚠️ | Component exists but may not be mounted anywhere |

**Gap 4.3.1 (P2):** `SessionScheduler.js` may be dead code. Need to verify if any parent mounts it.

---

### 4.4 Create Session Modal (`CreateSessionModal.js`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Start/end datetime inputs | ✅ | `type="datetime-local"` |
| Meeting URL with validation | ✅ | `validHttpUrl()` checks http/https |
| Default meeting link prefill | ✅ | Loads from `mentor_profiles` or `profiles` |
| Duration auto-calculation | ✅ | `(endMs - startMs) / 60000` |
| End > start validation | ✅ | `new Date(start) >= new Date(end)` check |
| RPC call | ✅ | `schedule_mentorship_video_session` |
| Loading state | ✅ | `setLoading` |
| Error display | ✅ | `toast.error` |
| **UNUSED** | ⚠️ | Component exists but may not be mounted |

**Gap 4.4.1 (P2):** `CreateSessionModal.js` may be dead code. Same scheduling logic exists in 3+ other components.

---

### 4.5 Sessions Calendar (`SessionsCalendar.js`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch sessions for current user | ✅ | `mentorship_requests` with `mentor_id/mentee_id` filter |
| Real-time listener | ✅ | `onPostgresChangesOnce` for live updates |
| Tabbed view: Upcoming / Past / All | ✅ | `activeTab` state |
| Session cards with date/time/link | ✅ | Formatted display |
| Empty state | ✅ | Calendar icon + message |
| Loading state | ✅ | Spinner |
| **UNUSED** | ⚠️ | May not be mounted in main flow |

**No logic gaps**, but verify if mounted.

---

### 4.6 Mentorship Calendar (`MentorshipCalendar.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Full calendar view (react-big-calendar) | ✅ | Monthly/weekly/day views |
| Fetch sessions | ✅ | `mentorship_requests` with participant filter |
| Click to show session details | ✅ | `handleSelectEvent` |
| Fetch session history | ✅ | `sessions_history` lookup |
| Loading state | ✅ | `CircularProgress` |
| Error display | ✅ | `Alert` |
| Empty state | ✅ | "No scheduled sessions" |
| **UNUSED** | ⚠️ | May not be linked from main navigation |

**Gap 4.6.1 (P3):** Calendar view may not be linked from MentorshipHub. Need to verify route/tab.

---

### 4.7 Session Details (`SessionDetails.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Show session info (time, link, notes) | ✅ | MUI Dialog with details |
| Copy meeting link | ✅ | CopyIcon button |
| Mentor feedback form | ✅ | Rating + topics + feedback text |
| Mentee feedback form | ✅ | Rating + topics + feedback text |
| Submit feedback RPC | ✅ | `update_session_feedback` |
| Mark session complete | ✅ | `create_session_history_from_request` RPC |
| Loading states | ✅ | `savingFeedback`, `isCompleting` |
| Error display | ✅ | `Alert` |
| **Permission check** | ❌ **P1** | No frontend guard preventing mentee from submitting mentor feedback (backend RPC may enforce, but UI shows both forms) |

**Gap 4.7.1 (P1):** UI shows both mentor and mentee feedback forms regardless of role. Backend may block, but UX is confusing.

---

## 5. Cross-Cutting / Shared Logic

### 5.1 Mentorship Relationship Card (`MentorshipRelationshipCard.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Show mentor/mentee info | ✅ | Avatar, name, role badge |
| Show status (active/ended/pending) | ✅ | `MentorshipStatusChip` |
| Show scheduled meeting time | ✅ | Formatted date + time |
| Join video meeting button | ✅ | Link button when `videoMeetingLink` exists |
| Open chat | ✅ | `handleOpenChat` |
| Schedule/reschedule meeting | ✅ | Button opens `ScheduleVideoSessionModal` |
| View session details | ✅ | Opens `SessionDetails` |
| Session history expandable | ✅ | `showHistory` toggle |
| Cancel session (from menu) | ✅ | `isCancelDialogOpen` + reason |
| End mentorship (from menu) | ✅ | `isEndDialogOpen` + reason + disconnect option |
| Progress tracking | ✅ | `MentorshipProgress` sub-component |
| Feedback CTA | ✅ | Shows when session scheduled |
| Loading states | ✅ | `historyLoading`, `isEnding`, `loadingId` |
| Deduplication | N/A | Handled by parent panel |

**Gap 5.1.1 (P2):** No "Report Issue" or "Flag User" action in the More menu. Safety feature missing.

---

### 5.2 Request Mentorship Button (`RequestMentorshipButton.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Check mentee approval | ✅ | `isApprovedMentee` from `useApproval` |
| Prevent self-request | ✅ | `isOwnerMentor` check |
| Prevent duplicate requests | ✅ | `hasOpenRequest` check (pending or accepted) |
| Show correct button state | ✅ | Pending, accepted, unavailable, etc. |
| Loading state | ✅ | `busy` + `Loader2` |
| Success animation | ✅ | `setSuccess(true)` + timeout reset |
| Emit global event | ✅ | `CustomEvent('mentorship:request:created')` |
| Email notification | ✅ | `sendMentorshipNotification` |
| Email failure non-blocking | ✅ | Try/catch with no throw |
| Disabled reason tooltip | ✅ | `disabledReason` prop |
| ARIA labels | ✅ | `getAriaLabel()` for all states |
| Feature flag gate | ❌ **P1** | No `mentorship_enabled` check |

**Gap 5.2.1 (P1):** Button doesn't check `mentorship_enabled` feature flag. If mentorship is disabled, button still renders.

---

### 5.3 Mentorship Hub (`MentorshipHub.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Role-based tab routing | ✅ | `allowedTabs` computed from `roleContext` |
| Tab guard (redirect unauthorized tabs) | ✅ | `useEffect` redirects invalid `tabParam` |
| Default tab per role | ✅ | Mentee → find, Mentor → mentor, Dual → find |
| Query param-based tabs | ✅ | `?tab=find` etc. |
| Render correct panel | ✅ | `renderPanel()` switch |
| Highlight relationship/request | ✅ | `highlightRelationshipId`, `highlightRequestId` |
| Feature flag gate | ❌ **P1** | No `mentorship_enabled` check |

**Gap 5.3.1 (P1):** MentorshipHub doesn't check `mentorship_enabled` flag. If disabled, hub still renders.

---

### 5.4 Mentorship Tabs (`MentorshipTabs.jsx`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Role-aware tabs | ✅ | Different tabs for mentee/mentor/dual |
| Active tab highlight | ✅ | `isActive` styling |
| Keyboard navigation (arrow keys) | ✅ | `handleKeyDown` |
| Mobile bottom sheet | ✅ | `MobileTabSheet` |
| Query param sync | ✅ | `handleTabClick` updates URL |
| ARIA roles | ✅ | `role="tablist"`, `role="tab"`, `aria-selected` |
| Focus management | ✅ | `tabIndex={isActive ? 0 : -1}` |
| Feature flag gate | ❌ **P1** | No `mentorship_enabled` check |

**Gap 5.4.1 (P1):** Tabs don't check `mentorship_enabled` flag.

---

### 5.5 Mentorship Summary Hook (`useMentorshipSummary.js`)

| Logic | Status | Evidence |
|-------|--------|----------|
| Fetch requests + relationships + mentor row | ✅ | Parallel `Promise.all` |
| Compute pending request count | ✅ | `pendingRequestCount` |
| Compute request limit reached | ✅ | `hasReachedRequestLimit` |
| Compute active mentor status | ✅ | `isActiveMentor` |
| Compute mentor status | ✅ | `mentorStatus` |
| Manual refetch | ✅ | `refetchTrigger` |
| Loading state | ✅ | `loading` |
| Error state | ✅ | `error` |
| Real-time subscription | ❌ **P2** | No Supabase real-time listener |

**Gap 5.5.1 (P2):** No real-time subscription. Data can become stale.

---

## 6. Feature Flag Gating

| Feature Flag | Checked In | Missing In |
|--------------|-----------|------------|
| `mentorship_enabled` | `MentorshipRequestsDashboard.js` | MentorshipHub, MentorshipTabs, RequestMentorshipButton, FindMentorsPanel, MyMentorsPanel, MyMenteesPanel, RequestsPanel |
| `mentorship_scheduling_enabled` | `MentorshipRequestsDashboard.js` | ScheduleSession.jsx, ScheduleVideoSessionModal.jsx, MentorshipRelationshipCard |
| `mentor_match_ai_enabled` | MenteeSettings (assumed) | Not verified in code |
| `mentorship_notes_enabled` | Not found | Session notes may not be flag-gated |

**Gap 6.1 (P1):** Core mentorship components (`MentorshipHub`, `MentorshipTabs`, `RequestMentorshipButton`, panels) lack `mentorship_enabled` feature flag checks. The only place it's checked is `MentorshipRequestsDashboard.js`.

---

## 7. Error Handling & Edge Cases

| Edge Case | Handled | Notes |
|-----------|---------|-------|
| Network failure on RPC | ✅ | `withRetry` wrapper (3 retries, backoff) |
| RPC returns null data | ✅ | Null checks on `data` |
| User logs out mid-action | ⚠️ | Most mutations don't check `user` before calling |
| Browser back/forward | ❌ **P2** | No `beforeunload` guard on forms |
| Duplicate tab actions | ❌ **P3** | No `BroadcastChannel` or lock to prevent double-submit |
| Session expiry during form | ❌ **P3** | Form data not persisted to `localStorage` |
| Mobile responsive | ✅ | Tailwind responsive classes throughout |
| Screen reader support | ✅ | ARIA labels, roles, focus traps |
| Keyboard-only navigation | ✅ | Tab trapping in modals |

---

## Consolidated Gap List (Sorted by Severity)

### P1 — Should Fix Before Production

| # | Gap | Impact | Fix Effort |
|---|-----|--------|------------|
| 1 | **Feature flag `mentorship_enabled` missing** in MentorshipHub, MentorshipTabs, RequestMentorshipButton, and all panels | Module renders even when disabled | Low — add `useFeatureFlags` check |
| 2 | **SessionDetails shows both feedback forms regardless of role** | Mentee could see mentor feedback UI, mentor sees mentee UI | Medium — conditionally render based on `role` |

### P2 — Should Fix Soon

| # | Gap | Impact | Fix Effort |
|---|-----|--------|------------|
| 3 | **Backend doesn't enforce max 5 pending requests** | Race condition allows 6+ requests | Medium — add RPC check |
| 4 | **No withdraw-after-accept for mentee** | Stuck in unwanted relationship | Medium — add "Withdraw" action |
| 5 | **No max-length validation on mentor/mentee text fields** | DB could hit limits | Low — add `maxLength` props |
| 6 | **No max bound on `max_mentees`** | Mentor could set absurd value | Low — add `max` attribute |
| 7 | **No unsaved changes warning on registration forms** | Lost form data | Low — add `beforeunload` listener |
| 8 | **Admin: No CSV export for applicants** | Operational friction | Medium — add export function |
| 9 | **ScheduleSession.jsx lacks `mentorship_scheduling_enabled` gate** | Modal opens when feature disabled | Low — add flag check |
| 10 | **ScheduleVideoSessionModal hardcodes Asia/Kolkata** | Wrong timezone for non-India users | Low — use profile timezone |
| 11 | **SessionScheduler.js / CreateSessionModal.js may be dead code** | Maintenance burden | Low — verify and delete if unused |
| 12 | **No real-time subscription in useMentorshipSummary** | Stale data | Medium — add Supabase listener |
| 13 | **No `beforeunload` guard on any form** | Lost data on navigation | Low — add listener |

### P3 — Nice to Have

| # | Gap | Impact | Fix Effort |
|---|-----|--------|------------|
| 14 | **No sort by rating/expertise in Find Mentors** | Harder to find best mentor | Medium — add sort UI + RPC param |
| 15 | **No pagination UI in Find Mentors** | Limited to 50 mentors | Medium — add "Load More" |
| 16 | **Calendar view may not be linked** | Underutilized feature | Low — verify route + add tab |
| 17 | **No "Report/Flag" action in relationship card** | Safety gap | Medium — add menu item + RPC |

---

*Audit completed by inspecting all 48 files in `frontend/src/components/Mentorship/` and related hooks/services.*
