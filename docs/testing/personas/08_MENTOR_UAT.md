# Mentor UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Mentor
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents mentor behavior only. The Mentor persona is **not** a standalone role enum; it is an approved alumni user with an approved mentor profile (`mentors.status = 'approved'`). This document maps the complete mentor lifecycle from static code inspection.

---

## 2. Safety Checks

| Check | Result |
|-------|--------|
| Branch checked | `test/aggressive-persona-page-audit-20260609` |
| Git status checked | Clean working tree |
| Dev server started | **NO** |
| Login attempted | **NO** |
| DB writes | **NONE** |
| Seed scripts executed | **NONE** |
| `.env` printed | **NO** |
| App code changed | **NO** |

---

## 3. Mentor Identity Model

### 3.1 Role Enum Verification

Source: `frontend/src/utils/roles.js`, `frontend/src/constants/roles.js`, `frontend/src/contexts/AuthContext.js`

| Question | Answer |
|----------|--------|
| Does `mentor` exist as a role enum? | **NO** — canonical roles are `alumni`, `student`, `employer`, `admin`, `super_admin` |
| How is mentor implemented? | Approved alumni + `mentors` table row with `status = 'approved'` |
| Required base role | `alumni` (students are explicitly blocked from becoming mentors) |
| Required base approval | `approval_status = 'approved'` (fully approved alumni) |
| Mentor profile table | `mentors` — columns include `user_id`, `status`, `expertise`, `max_mentees`, `mentoring_statement`, `availability`, `mentoring_capacity_hours_per_month`, `mentoring_preferences`, etc. |

### 3.2 Mentor Approval Workflow

| Step | Component / RPC | Behavior |
|------|-----------------|----------|
| 1. Apply | `MentorRegistrationForm.js` or legacy `BecomeMentorForm.js` | Alumni fills expertise, statement, capacity, preferences |
| 2. Insert | `upsertMentor` service / `create_or_update_mentor_profile` RPC | Creates row in `mentors` with `status = 'pending'` |
| 3. Pending UI | `MentorRegistrationForm.js` / `BecomeMentorForm.js` | Shows "Pending review" banner; allows editing while pending |
| 4. Admin review | `/admin/mentor-approvals` → `AdminMentorApprovals.js` | Admin views pending mentors, approves or rejects |
| 5. Approval | `adminUpdateMentorStatus` RPC (`admin_update_mentor_status`) | Sets `mentors.status = 'approved'` or `'rejected'` |
| 6. Active mentor | `useMentorshipRoleContext` / `MentorshipTabs` | Tabs switch to show "My Mentees", "Requests", etc. |

### 3.3 Mentor-Specific Permissions

Source: `AuthContext.js` — `BASE_PERMISSIONS['alumni']`

| Permission | Capability |
|------------|------------|
| `become:mentor` | Apply to become a mentor |
| `manage:mentor_profile` | Edit mentor profile (expertise, capacity, statement) |
| `manage:mentee_requests` | Accept/reject incoming mentorship requests |
| `manage:mentoring_slots` | Manage availability and schedule sessions |
| `chat:mentees` | Open DM chat with mentees via unified `/messages` |

### 3.4 Who Can Request Mentorship

| Role | Can Request? | Evidence |
|------|--------------|----------|
| `student` | Yes (as mentee) | `request:mentorship` in `BASE_PERMISSIONS['student']` |
| `alumni` | Yes (as mentee) | `request:mentorship` in `BASE_PERMISSIONS['alumni']` |
| `employer` | **No** | Redirected to `/jobs` on `/mentorship` route |
| `admin` / `super_admin` | Yes | `request:mentorship` granted via role |

### 3.5 Who Can Become a Mentor

| Role | Can Become Mentor? | Evidence |
|------|-------------------|----------|
| `student` | **No** | `MentorshipSettingsPanel.jsx:103` renders student restriction card; `MentorRegistrationForm.js:243` blocks students |
| `alumni` | Yes | `become:mentor` permission in `BASE_PERMISSIONS['alumni']` |
| `employer` | No (blocked by role) | No `become:mentor` permission; `/mentorship` redirects to `/jobs` |
| `admin` / `super_admin` | Yes (via alumni profile or admin queue) | `AdminMentorApprovals.js:125-132` shows admin mentor requests queue |

### 3.6 Who Can Approve Mentors

| Role | Can Approve? | Evidence |
|------|--------------|----------|
| `admin` | Yes | `/admin/mentor-approvals` uses `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"` |
| `super_admin` | Yes | Same guard as admin |
| `alumni` / `student` / `employer` | **No** | Route blocked by `ProtectedRoute` |

---

## 4. Mentor Route Matrix

| Route | Mentor Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ------------------------ | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed (`access:dashboard`) | `ProtectedRoute requiredPermission="access:dashboard"` inside `RequireCompleteProfile`. Approved alumni have this. | **PASS** | — | `App.js:231-234` | — |
| `/profile` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:236` | — |
| `/profile/security` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:238` | — |
| `/settings/notifications` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:239` | — |
| `/directory` | Allowed (`view:alumni_directory`) | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:282-289` | — |
| `/directory/:id` | Allowed (`view:alumni_directory`) | `ProtectedRoute requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:292-301` | — |
| `/mentorship` | Allowed (`request:mentorship`) | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="request:mentorship"`. Renders `MentorshipLayout` → `MentorshipHub`. Employers redirected to `/jobs`. | **PASS** | — | `App.js:307-317` | — |
| `/mentorship/info` | Allowed (`request:mentorship`) | Same guard as `/mentorship`. Renders `MentorshipInfo`. | **PASS** | — | `App.js:320-329` | — |
| `/mentorship/mentor/:id` | Allowed (`view:alumni_directory`) | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. Renders `MentorProfile`. | **PASS** | — | `App.js:343` | — |
| `/mentorship/become-mentor` | Redirects to `/mentorship?tab=settings&mode=mentor` | `Navigate to="/mentorship?tab=settings&mode=mentor"`. No standalone component. | **PASS** | — | `App.js:341` | — |
| `/mentorship/mentor-settings` | Redirects to `/mentorship?tab=settings&mode=mentor` | Same redirect as above. | **PASS** | — | `App.js:344` | — |
| Mentor dashboard route | **NO_SEPARATE_ROUTE_COMPONENT_LEVEL_FEATURE** | `MentorshipDashboard.js` exists as a component but is **not routed directly** in `App.js`. It may be used inside the hub or is legacy. | **PASS_WITH_RISKS** | MEDIUM | `MentorshipDashboard.js:1`, `App.js` (no direct route) | Confirm whether `MentorshipDashboard.js` is still used; if not, remove to avoid confusion |
| Mentor profile manage | `/mentorship?tab=settings&mode=mentor` | `MentorshipSettingsPanel` renders `MentorRegistrationForm` when `mode=mentor`. | **PASS** | — | `MentorshipSettingsPanel.jsx:102-146` | — |
| Mentor availability | `/mentorship?tab=settings&mode=mentor` | `MentorshipSettingsPanel` shows "Accepting mentees" toggle + `toggleMentorAvailability` RPC. | **PASS** | — | `MentorshipSettingsPanel.jsx:119-142` | — |
| Mentor sessions/calendar | **NO_SEPARATE_ROUTE_COMPONENT_LEVEL_FEATURE** | `MentorshipCalendar.jsx` is a component. Reached via hub tab or `/mentorship` with appropriate tab param. Also `SessionsCalendar.js` / `SessionScheduler.js` inside `MentorshipDashboard`. | **PASS** | — | `MentorshipCalendar.jsx`, `App.js` | — |
| `/messages` | Allowed (`message:users`) | `ProtectedRoute requiredPermission="message:users"`. Mentor opens chat via `useOpenMentorshipChat` → navigates here with `conversationId` + `source=mentorship`. | **PASS** | — | `App.js:371`, `useOpenMentorshipChat.js:45-51` | — |
| `/notifications` | Accessible (no permission guard) | Route has no `requiredPermission`; sits inside authenticated branch. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303` | Add `requiredPermission` or verify `NotificationsPage` handles mentor gracefully |
| `/news` | Allowed (`access:news`) | `ProtectedRoute requiredPermission="access:news"`. Alumni have this. | **PASS** | — | `App.js:389` | — |
| `/admin/mentor-approvals` | **Denied** unless also admin | `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. | **PASS** | — | `App.js:380` | — |
| `/admin/users` | **Denied** unless also admin | Same admin guard. | **PASS** | — | `App.js:376` | — |
| `/admin/feedback` | **Denied** unless super admin | `isSuperAdminOnly` or `view:feedback_reports` permission. | **PASS** | — | `App.js:383` | — |

---

## 5. Mentor Lifecycle Checklist

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| 1. Login as approved alumni | `AuthContext.js` / `App.js` | Alumni with `approval_status = 'approved'` logs in, lands on `/dashboard` | `ProtectedRoute` + `RequireCompleteProfile` allow access. | `fc.test+mentor01@example.com` with role `alumni`, approval `approved` | **PASS** | — | `AuthContext.js:146-148`, `App.js:231-234` | — |
| 2. Access mentorship area | `MentorshipLayout.jsx` / `App.js` | Mentor navigates to `/mentorship`, sees hub with role-aware tabs | `MentorshipLayout` renders header, `MentorshipStatusBannerStrip`, `MentorshipTabs`, `MentorshipHub`. | Same account | **PASS** | — | `MentorshipLayout.jsx:18-61` | — |
| 3. View mentor info/onboarding | `/mentorship/info` | Mentor can view info page | `MentorshipInfo` component rendered at `/mentorship/info`. | Same account | **PASS** | — | `App.js:320-329` | — |
| 4. Apply/register as mentor | `MentorshipSettingsPanel` → `MentorRegistrationForm` | Alumni fills form, submits mentor application | `MentorRegistrationForm.js:153-212` validates and calls `upsertMentor`. Status defaults to `pending` if new. | Same account | **PASS** | — | `MentorRegistrationForm.js:193`, `services/mentors.js` | — |
| 5. Mentor status pending after application | `MentorRegistrationForm.js` / `BecomeMentorForm.js` | UI shows "Pending review" banner | Both forms render pending status banner. `MentorRegistrationForm.js:214-241` shows status pill. | Mentor profile with `status = 'pending'` | **PASS** | — | `MentorRegistrationForm.js:214-241`, `BecomeMentorForm.js:227-242` | — |
| 6. Admin approval dependency | `AdminMentorApprovals.js` | Admin must approve mentor application before mentor can receive requests | `AdminMentorApprovals.js` fetches `mentors.status = 'pending'`, calls `adminUpdateMentorStatus`. | Admin account + pending mentor profile | **PASS** | — | `AdminMentorApprovals.js:42-55` | — |
| 7. Mentor profile active after approval | `useMentorshipRoleContext.js` | Tabs update to show "My Mentees", "Requests" | `hasMentorProfile = true`, `mentorStatus = 'approved'`, `isDualRole` computed. | Approved mentor profile | **PASS** | — | `useMentorshipRoleContext.js:103-107` | — |
| 8. Edit mentor topics/expertise | `MentorRegistrationForm.js` | Mentor can edit and re-save profile | Form loads existing data, calls `upsertMentor` on submit. Status preserved as existing. | Approved mentor account | **PASS** | — | `MentorRegistrationForm.js:67-91`, `handleSubmit` | — |
| 9. Edit capacity/preferences | `MentorRegistrationForm.js` | `max_mentees`, `mentoring_capacity_hours_per_month`, `mentoring_preferences` editable | Form includes all these fields. | Approved mentor account | **PASS** | — | `MentorRegistrationForm.js:32-40` | — |
| 10. Add/edit availability | `MentorshipSettingsPanel.jsx` | Toggle "Accepting mentees" + legacy availability arrays in form | Checkbox toggle uses `toggleMentorAvailability` RPC. `BecomeMentorForm.js` has `availability` array but `MentorRegistrationForm` does not expose it. | Approved mentor account | **PASS_WITH_RISKS** | LOW | `MentorshipSettingsPanel.jsx:119-142`, `useMentorshipMutations.js:98-115` | Availability array editing is inconsistent between forms; unify in `MentorRegistrationForm` |
| 11. View incoming mentor requests | `RequestsPanel.jsx` (sub=received) | Mentor sees requests where `mentor_id = user.id` | `RequestsPanel.jsx:43-45` calls `fetchMentorRequests` with `status: 'pending'`. | Mentor account + incoming request records | **PASS** | — | `RequestsPanel.jsx:43-45`, `lib/queries/mentorship.js` | — |
| 12. Accept mentor request | `RequestsPanel.jsx` / `api/mentorshipApi.js` | Click accept → `respondToMentorshipRequest('accepted')` | `handleAccept` calls `respondToMentorshipRequest`, then `openChat(relationshipId)`. | Pending request to mentor | **PASS** | — | `RequestsPanel.jsx:82-99` | — |
| 13. Reject mentor request | `RequestsPanel.jsx` / `api/mentorshipApi.js` | Click reject → `respondToMentorshipRequest('rejected')` | `handleReject` calls `respondToMentorshipRequest` with `'rejected'`. | Pending request to mentor | **PASS** | — | `RequestsPanel.jsx:101-113` | — |
| 14. Schedule session | `ScheduleSession.jsx` / `mentorshipApi.js` | Mentor (or mentee) schedules video session | `ScheduleSession.jsx:115-189` calls `scheduleMentorshipSession` RPC. Checks conflicts. | Accepted request with relationship | **PASS** | — | `ScheduleSession.jsx`, `mentorshipApi.js:103-115` | — |
| 15. Reschedule/cancel session | `SessionDetails.jsx` / `mentorshipApi.js` | Update meeting link or end relationship | `updateMeetingLink` RPC for link updates. `endMentorshipRelationship` RPC to end. | Scheduled session | **PASS** | — | `mentorshipApi.js:117-127`, `services/mentorship.js:174-183` | — |
| 16. View session calendar/history | `MentorshipCalendar.jsx` | Calendar shows accepted sessions where user is mentor or mentee | Fetches from `mentorship_requests` where `mentor_id` OR `mentee_id` = user.id, `status='accepted'`, `is_video_session_scheduled=true`. | Scheduled sessions | **PASS** | — | `MentorshipCalendar.jsx:27-71` | — |
| 17. Message mentee | `useOpenMentorshipChat.js` | Opens unified DM at `/messages?conversationId=...&source=mentorship` | Calls `mentorship_open_chat` RPC, navigates to `/messages`. | Active mentorship relationship | **PASS** | — | `useOpenMentorshipChat.js:23-71` | — |
| 18. Receive notifications | Notifications system | Mentor receives in-app notifications for requests, approvals, sessions | `send-mentorship-notification` edge function exists. In-app notification hooks present. | Notifications table rows | **PASS** | — | `supabase/functions/send-mentorship-notification/index.js` | — |
| 19. View public mentor profile | `/mentorship/mentor/:id` | Anyone with `view:alumni_directory` can view approved mentor's public profile | `MentorProfile.js` fetches mentor row + public identity. Shows request CTA if approved mentee. | Public mentor profile | **PASS** | — | `MentorProfile.js:113-193` | — |
| 20. Deny unrelated mentor requests/sessions | RLS + frontend views | Mentor only sees requests addressed to them | `v_my_mentorship_dashboard` filters by `mentor_id = user.id`. `v_my_mentorship_requests` filters by `mentee_id = user.id`. | RLS verification | **PASS** | — | `MentorshipRequestsDashboard.js:89-101` | — |
| 21. Logout | `AuthContext.js` / `Navigation.js` | Standard sign-out | `signOut()` from `AuthContext`. | Any account | **PASS** | — | `Navigation.js:56-62` | — |

---

## 6. Mentor Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| Admin console (`/admin/*`) | Redirect to `/access-denied` or `/dashboard` | `ProtectedRoute allowRoles=['admin','super_admin']` + `requiredPermission="access:all"` | **PASS** | — | `App.js:376-381` |
| Admin mentor approvals (`/admin/mentor-approvals`) | Redirect to `/access-denied` | Same admin guard. `AdminMentorApprovals.js` does not have its own role check beyond route guard. | **PASS** | — | `App.js:380` |
| Super admin feedback (`/admin/feedback`) | Redirect to `/access-denied` | `isSuperAdminOnly` or `view:feedback_reports` required. | **PASS** | — | `App.js:383` |
| Unrelated mentor requests | Cannot view | `v_my_mentorship_dashboard` filters by `mentor_id = user.id`. Frontend `RequestsPanel` only shows received requests for current user. | **PASS** | — | `MentorshipRequestsDashboard.js:97-101` |
| Unrelated mentor sessions | Cannot view | `MentorshipCalendar.jsx` uses `.or(mentor_id.eq.${user.id},mentee_id.eq.${user.id})`. Mentor sees only their own sessions. | **PASS** | — | `MentorshipCalendar.jsx:48` |
| Unrelated private mentee data | Cannot view | RLS on `profiles` + `alumni_directory_public` view restricts. `MentorProfile.js` uses `getPublicIdentity` which only exposes public fields. | **PASS** | — | `MentorProfile.js:153-157` |
| Employer company management | No permission | `manage:company_profile` not in alumni permissions. | **PASS** | — | `AuthContext.js:76-92` |
| Unrelated job applications | No permission | `view:job_applications` not in alumni permissions. | **PASS** | — | `AuthContext.js:76-92` |
| CSV import/export | No permission | Admin-only route `/admin/csv`. | **PASS** | — | `App.js:377` |
| Email template management | No permission | Admin-only route `/admin/email-templates`. | **PASS** | — | `App.js:384-386` |
| Activity logs | No permission | Admin-only route `/admin/activity-logs`. | **PASS** | — | `App.js:378` |

---

## 7. Mentor Data Requirements For Live UAT

### 7.1 Required Safe Mock Data

| Data Type | Needed For | Safe to Create? |
|-----------|------------|-----------------|
| Approved alumni mentor test account | Steps 1-21 | Requires account creation + approval |
| Mentor profile in pending state | Steps 4-6 | Requires mentor application submission |
| Mentor profile in approved state | Steps 7-21 | Requires admin approval action |
| Approved student mentee test account | Steps 11-14, 17, 19 | Requires account creation + approval |
| Approved alumni mentee test account | Steps 11-14, 17, 19 (dual-role test) | Requires account creation + approval |
| Mentor request records (pending) | Steps 11-13 | Requires mentee to send request |
| Mentor request records (accepted) | Steps 14-17 | Requires mentor to accept |
| Mentor availability/slots | Step 10 | Requires profile toggle or form save |
| Scheduled sessions | Steps 14-16 | Requires accepted request + scheduling |
| Message thread | Step 17 | Requires active relationship + chat open |
| Notifications | Step 18 | Requires request/approval/session events |
| Admin account for mentor approval | Step 6 | Requires existing admin or super admin |

### 7.2 Proposed Test Accounts

| Account | Role | Base Approval | Mentor Status | Purpose |
|---------|------|-------------|---------------|---------|
| `fc.test+mentor01@example.com` | `alumni` | `approved` | `pending` | Test mentor application + pending state |
| `fc.test+mentor02@example.com` | `alumni` | `approved` | `approved` | Test full mentor lifecycle |
| `fc.test+student01@example.com` | `student` | `approved` | — | Test mentee sending requests |
| `fc.test+alumni01@example.com` | `alumni` | `approved` | — | Test alumni mentee + dual role |
| `fc.test+admin01@example.com` | `admin` | `approved` | — | Test mentor approval workflow |

**Important:** Use only synthetic test data. No real AMET/client data.

---

## 8. Storage Boundary Expectations

Mentorship module does **not** use dedicated storage buckets. Profile images are reused from:

| Bucket | Reused For | Ownership Boundary |
|--------|-----------|-------------------|
| `avatars` | Mentor/mentee profile photos | User owns their own avatar via `profiles.avatar_url` |
| `resumes` | Resume uploads (if mentor requests mentee resume) | User owns their own resume |

No mentorship-specific storage writes were observed in the inspected components.

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification | Evidence |
|---------|----------------------|----------|
| Mentor application submitted | In-app notification to admin; possibly email | `send-mentorship-notification` edge function exists |
| Mentor approved/rejected by admin | In-app notification to applicant; email possible | `AdminMentorApprovals.js:46` calls `adminUpdateMentorStatus` |
| Mentor request received | In-app notification to mentor; real-time Postgres listener | `MentorshipStatus.js:96-117` sets up realtime listeners |
| Mentor request accepted/rejected | In-app notification to mentee; email via `sendMentorshipResponseEmail` | `MentorshipRequestsDashboard.js:174-186` |
| Session scheduled/rescheduled/cancelled | Email to both parties via `sendMentorshipSessionScheduledEmail` | `ScheduleSession.jsx:155-169` |
| Mentee message received | In-app notification via unified `/messages` system | `useOpenMentorshipChat.js` → `/messages` |
| Mentor profile update | No explicit notification observed | — |

**Do not trigger emails during UAT.**

---

## 10. DB/RLS Boundary Expectations

| Expectation | Enforcement Point |
|-------------|-------------------|
| Mentor can manage own mentor profile only | `mentors` table RLS on `user_id = auth.uid()`; `create_or_update_mentor_profile` RPC |
| Mentor can view/respond to requests addressed to them only | `v_my_mentorship_dashboard` filters `mentor_id = auth.uid()`; `mentorship_request_respond` RPC validates caller is the mentor |
| Mentor can view sessions where mentor_id matches auth.uid() | `MentorshipCalendar.jsx` frontend filter; backend RLS on `mentorship_requests` with `.or(mentor_id.eq.,mentee_id.eq.)` |
| Mentee can view their own requests/sessions only | `v_my_mentorship_requests` filters `mentee_id = auth.uid()` |
| Mentor cannot view unrelated mentorship data | RLS on `mentorship_requests`, `mentorship_relationships`, `mentors` tables |
| Admin can approve mentors if policy allows | `admin_update_mentor_status` RPC with admin privilege check |
| Frontend guards are not security source of truth | `ProtectedRoute.js`, component-level checks are UX-only |
| Backend RLS must remain final enforcement | Supabase RLS policies + RPC ownership checks |

---

## 11. Findings

### BLOCKER

None identified for Mentor persona static discovery.

### HIGH

**HIGH-1 — `MentorshipDashboard.js` client-side route guard is UX-only and component is orphaned**
- `MentorshipDashboard.js:17-35` checks mentor approval status and redirects non-approved mentors via `window.location.replace('/mentorship')`. This is client-side only and easily bypassed. More importantly, `MentorshipDashboard.js` is **not directly routed in `App.js`** — it exists as a floating component that may be imported elsewhere or is legacy. If still imported, the redirect logic could cause unexpected navigation loops.
- **Evidence:** `MentorshipDashboard.js:17-35`, `App.js` grep shows no direct route to `MentorshipDashboard`
- **Recommended Fix:** Either route `MentorshipDashboard` explicitly with `ProtectedRoute` guards, or remove it if superseded by `MentorshipHub` + `MentorshipCalendar`.

### MEDIUM

**MEDIUM-1 — Two mentor registration forms exist with different backends (`MentorRegistrationForm.js` vs `BecomeMentorForm.js`)**
- `MentorRegistrationForm.js` uses `upsertMentor` service (direct Supabase insert/update to `mentors` table).
- `BecomeMentorForm.js` uses `create_or_update_mentor_profile` RPC.
- Fields differ: `BecomeMentorForm` collects `availability` array and `preferences` array; `MentorRegistrationForm` collects `mentoring_preferences` object and `mentoring_capacity_hours_per_month` but no `availability` array.
- This creates inconsistency in what data is stored and how mentor profiles are created.
- **Evidence:** `MentorRegistrationForm.js:197`, `BecomeMentorForm.js:182-190`
- **Recommended Fix:** Consolidate on one canonical form (`MentorRegistrationForm`) and one canonical backend path (`create_or_update_mentor_profile` RPC). Remove or deprecate `BecomeMentorForm`.

**MEDIUM-2 — Legacy `MentorshipChat.js` is deprecated but still present in source**
- The component header explicitly warns: "DO NOT route to this component. DO NOT import it in new code." It uses the old `mentorship_messages` table instead of the unified `/messages` system. Presence of this file risks accidental re-import or re-routing in future PRs.
- **Evidence:** `MentorshipChat.js:1-24`
- **Recommended Fix:** Delete `MentorshipChat.js` and any references to `mentorship_messages` table if fully migrated.

**MEDIUM-3 — `MentorshipRequestsDashboard.js` overlaps with new `RequestsPanel.jsx`**
- `MentorshipRequestsDashboard.js` appears to be a legacy MUI-based requests dashboard. The new `RequestsPanel.jsx` uses the modern Tailwind-based design. Both fetch and render mentorship requests. Having both increases maintenance burden and risk of divergence.
- **Evidence:** `MentorshipRequestsDashboard.js:1`, `RequestsPanel.jsx:1`
- **Recommended Fix:** Confirm `MentorshipRequestsDashboard.js` is unused, then remove.

**MEDIUM-4 — `MentorshipStatus.js` may be legacy overlap with `RequestsPanel`**
- `MentorshipStatus.js` is another MUI-based component for viewing mentorship requests with tabs for received/sent. It may overlap with `RequestsPanel` functionality.
- **Evidence:** `MentorshipStatus.js:1-250`
- **Recommended Fix:** Audit whether `MentorshipStatus.js` is still rendered anywhere; remove if redundant.

### LOW

**LOW-1 — `MentorProfile.js` allows self-mentorship request attempt (blocked by toast)**
- `MentorProfile.js:65-68` checks `isSelf` and shows toast error. This is a frontend guard; the backend RPC `mentorship_request_create` should also reject self-requests.
- **Evidence:** `MentorProfile.js:65-68`, `services/mentorship.js:126-135`
- **Recommended Fix:** Verify backend RPC rejects self-requests defensively.

**LOW-2 — `BecomeMentorForm.js` hardcodes expertise options with domain-specific terms**
- Expertise options include "Marine Engineering", "Naval Architecture", "Port Management", "Ship Operations" — these appear client/institution-specific.
- **Evidence:** `BecomeMentorForm.js:23-35`
- **Recommended Fix:** Move expertise options to a configurable table or genericize defaults.

**LOW-3 — `MentorshipCalendar.jsx` fetches `sessions_history` but no RLS verification done**
- The component queries `sessions_history` table. RLS policies on this table were not inspected in this pass.
- **Evidence:** `MentorshipCalendar.jsx:78-84`
- **Recommended Fix:** Verify RLS on `sessions_history` restricts to mentor/mentee of the relevant session.

### NICE_TO_HAVE

- Add a dedicated `/mentorship/calendar` route for direct navigation to the mentorship calendar.
- Add capacity indicator (e.g., "3/5 mentees") to mentor public profile for transparency.
- Consolidate mentorship-related email sending into a single canonical utility to reduce duplication between `ScheduleSession.jsx`, `MentorshipRequestsDashboard.js`, etc.

---

## 12. Verdict

**`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_MENTOR_TEST_ACCOUNT`**

Static code inspection of the Mentor persona is complete. No blockers were found that prevent advancing to live UAT. The mentor lifecycle is well-covered by the new `MentorshipHub` + `MentorshipSettingsPanel` + `RequestsPanel` architecture, with legacy components still present but not blocking.

Live UAT is blocked only by the absence of safe test accounts and mock data. Once test accounts are created and approved by admin, the full mentor journey can be validated end-to-end.

---

## 13. Next Step

Live Mentor UAT requires explicit approval and safe mentor/mentee/admin test accounts:

- `fc.test+mentor01@example.com` (alumni, approved, mentor pending)
- `fc.test+mentor02@example.com` (alumni, approved, mentor approved)
- `fc.test+student01@example.com` (student, approved)
- `fc.test+alumni01@example.com` (alumni, approved, no mentor profile — for dual-role test)
- `fc.test+admin01@example.com` (admin, approved)

Test data needed:
- Mentorship request records (pending + accepted)
- Scheduled video sessions
- Message threads via unified `/messages`
- Notifications

Before live UAT, it is recommended to:
1. Remove or deprecate legacy mentorship components (`MentorshipChat.js`, `MentorshipRequestsDashboard.js`, `MentorshipStatus.js`, `BecomeMentorForm.js` if superseded).
2. Verify backend RPCs reject self-requests and enforce mentor capacity limits.
3. Verify RLS policies on `sessions_history` and any new mentorship tables.

---

**Ready for Prompt 8: Admin UAT static discovery.**
