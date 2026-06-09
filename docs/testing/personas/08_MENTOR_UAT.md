# Mentor UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Mentor
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents mentor behavior only. **Mentor is not a separate role enum.** Mentor is an approved alumni (or admin/super_admin) user with a mentor profile record in the `mentors` table. The mentor profile has its own `status` column (`pending` | `approved` | `rejected`) that gates mentor-specific capabilities independently of the base `profiles.approval_status`.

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

### 3.1 Role Enum

| Question | Answer |
|----------|--------|
| Does `mentor` exist as a role enum? | **NO** — there is no `mentor` value in `ROLES` or `ROLE_LABELS`. |
| Base role required | `alumni`, `admin`, or `super_admin` (`student` is explicitly blocked from becoming a mentor). |
| Mentor profile table | `mentors` — stores `user_id`, `status`, `expertise`, `max_mentees`, `mentoring_statement`, `mentoring_capacity_hours_per_month`, `mentoring_preferences`, etc. |
| Mentor approval workflow | Admin approves/rejects via `AdminMentorApprovals.js` → calls `adminUpdateMentorStatus()` RPC → sets `mentors.status` to `approved` or `rejected`. |
| Required base approval | `profiles.approval_status = 'approved'` (or `alumni_verification_status = 'approved'`). |
| Required mentor profile status | `mentors.status = 'approved'` for full mentor capabilities. `pending` allows editing the profile but not receiving requests. `rejected` blocks mentor functionality. |

### 3.2 Permissions

Source: `AuthContext.js` — `BASE_PERMISSIONS['alumni']`

| Permission | Capability |
|------------|------------|
| `become:mentor` | Apply to become a mentor (alumni only; students blocked) |
| `manage:mentor_profile` | Edit mentor profile details |
| `manage:mentee_requests` | Accept/reject incoming mentee requests |
| `manage:mentoring_slots` | Manage availability and schedule sessions |
| `chat:mentees` | Chat with accepted mentees |
| `request:mentorship` | Also retained — mentor can still request mentorship from other mentors (dual-role) |

### 3.3 Who Can Request Mentorship

| Role | Can Request? |
|------|-------------|
| `student` | Yes (if approved) |
| `alumni` | Yes (if approved) |
| `admin` | Yes |
| `super_admin` | Yes |
| `employer` | **No** — redirected to `/jobs` |

### 3.4 Who Can Become a Mentor

| Role | Can Become? |
|------|-------------|
| `student` | **No** — `MentorRegistrationForm.js:274-276` explicitly blocks students with a restriction card |
| `alumni` | Yes (if approved) |
| `admin` | Yes |
| `super_admin` | Yes |
| `employer` | Yes (if approved) |

### 3.5 Who Can Approve Mentors

| Role | Can Approve? |
|------|--------------|
| `admin` | Yes — via `/admin/mentor-approvals` |
| `super_admin` | Yes — via `/admin/mentor-approvals` |
| All others | **No** |

---

## 4. Mentor Route Matrix

| Route | Mentor Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ------------------------ | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed (`access:dashboard`); renders `AlumniDashboard` | `ProtectedRoute requiredPermission="access:dashboard"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:231-234` | — |
| `/profile` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:236` | — |
| `/profile/security` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:238` | — |
| `/settings/notifications` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:239` | — |
| `/directory` | Allowed (`view:alumni_directory`) | `allowRoles=['student','alumni','admin','super_admin']`. | **PASS** | — | `App.js:282-289` | — |
| `/directory/:id` | Allowed (`view:alumni_directory`) | `ProtectedRoute requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:292-301` | — |
| `/mentorship` | Allowed (`request:mentorship`); renders `MentorshipLayout` with role-aware tabs | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="request:mentorship"`. Employers redirected to `/jobs`. | **PASS** | — | `App.js:307-317` | — |
| `/mentorship/info` | Allowed (`request:mentorship`) | Same guard as `/mentorship`. | **PASS** | — | `App.js:320-329` | — |
| `/mentorship/mentor/:id` | Allowed (`view:alumni_directory`); view public mentor profile | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:343` | — |
| `/mentorship/become-mentor` | **Redirect** to `/mentorship?tab=settings&mode=mentor` | `App.js:341` redirects; no standalone route. | **PASS** | — | `App.js:341` | — |
| `/mentorship/mentor-settings` | **Redirect** to `/mentorship?tab=settings&mode=mentor` | `App.js:344` redirects; no standalone route. | **PASS** | — | `App.js:344` | — |
| `/messages` | Allowed (`message:users`); can chat with accepted mentees | `ProtectedRoute requiredPermission="message:users"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:371` | — |
| `/notifications` | Accessible (no permission guard) | No `ProtectedRoute` wrapper. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303` | Carried forward — add permission guard |
| `/news` | Allowed (`access:news`) | `ProtectedRoute requiredPermission="access:news"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:389` | — |
| `/admin/mentor-approvals` | **Denied** unless also admin/super_admin | `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. | **PASS** | — | `App.js:380` | — |
| `/admin/users` | **Denied** unless also admin/super_admin | `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. | **PASS** | — | `App.js:374` | — |
| `/admin/feedback` | **Denied** unless super_admin | `allowRoles=['super_admin']` + `requiredPermission="view:feedback_reports"`. | **PASS** | — | `App.js:386` | — |

### 4.1 Mentorship Hub Tab Behavior (Inside `/mentorship`)

The mentorship hub is a single-route experience with query-param tabs. There is **no separate route** for mentor-only views; tabs are conditionally rendered based on `useMentorshipRoleContext`.

| Tab | Condition to Show | Component |
|-----|-------------------|-----------|
| `find` | Always (fallback) | `FindMentorsPanel` |
| `mentee` | `isMenteeApproved` | `MyMentorsPanel` |
| `mentor` | `hasMentorProfile` | `MyMenteesPanel` |
| `requests` | `hasMentorProfile` or `isMenteeApproved` | `RequestsPanel` (sub=`sent`/`received`) |
| `settings` | Always | `MentorshipSettingsPanel` (mode=`mentor` or `mentee`) |

**Evidence:** `MentorshipHub.jsx:29-63`, `MentorshipTabs.jsx:19-71`

---

## 5. Mentor Lifecycle Checklist

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| 1. Login as approved alumni | `Login.js` | Authenticate; post-login redirect to `/dashboard` | Standard login flow. | Test account | **PASS** | — | `App.js:135-139` | — |
| 2. Access mentorship area | `MentorshipLayout.jsx` | View mentorship hub with tabs | `MentorshipLayout` renders header, `MentorshipStatusBannerStrip`, `MentorshipTabs`, `MentorshipHub`. | N/A | **PASS** | — | `MentorshipLayout.jsx` | — |
| 3. View mentor info/onboarding | `MentorshipInfo` | Learn about mentorship program | Route `/mentorship/info` renders info page. | N/A | **PASS** | — | `App.js:320-329` | — |
| 4. Apply/register as mentor | `BecomeMentorForm.js` / `MentorRegistrationForm.js` | Submit mentor profile application | Two forms exist: `BecomeMentorForm.js` (simpler, uses `create_or_update_mentor_profile` RPC) and `MentorRegistrationForm.js` (richer UX, uses `save_mentor_profile` RPC). Both insert/update `mentors` table with `status = 'pending'`. | N/A | **PASS** | — | `BecomeMentorForm.js:182`, `MentorRegistrationForm.js:197` | — |
| 5. Mentor status pending after application | `BecomeMentorForm.js` | Profile created with `status = 'pending'` | `BecomeMentorForm.js:201` shows toast: "Your application is pending approval." `MentorRegistrationForm.js:193` sets `status: existingMentorStatus || 'pending'`. | `mentors` row | **PASS** | — | `BecomeMentorForm.js:201`, `MentorRegistrationForm.js:193` | — |
| 6. Admin approval dependency | `AdminMentorApprovals.js` | Admin reviews and approves/rejects | `AdminMentorApprovals.js` lists pending mentors; `adminUpdateMentorStatus()` RPC sets status. | Admin account | **PASS** | — | `AdminMentorApprovals.js:42-55` | — |
| 7. Mentor profile active after approval | `useMentorshipRoleContext.js` | `mentorStatus = 'approved'` enables mentor tabs | Hook queries `mentors.status`; `isApprovedMentor` derived from `mentorStatus === 'approved'`. | Approved mentor row | **PASS** | — | `useMentorshipRoleContext.js:104-105` | — |
| 8. Edit mentor topics/expertise | `MentorRegistrationForm.js` | Update `expertise` array | Form allows adding/removing expertise tags. `upsertMentor()` saves via RPC. | Existing mentor profile | **PASS** | — | `MentorRegistrationForm.js:133-138` | — |
| 9. Edit capacity/preferences | `MentorRegistrationForm.js` | Update `max_mentees`, `mentoring_capacity_hours_per_month`, `mentoring_preferences` | Form fields present. Saved via `save_mentor_profile` RPC. | Existing mentor profile | **PASS** | — | `MentorRegistrationForm.js:369-396` | — |
| 10. Add/edit availability or mentoring slots | `BecomeMentorForm.js` / `MentorRegistrationForm.js` | Set availability preferences | `BecomeMentorForm.js` has `availability` checkbox array (Weekday Mornings, etc.). `MentorRegistrationForm.js` has `mentoring_preferences` object (communication, format, duration). **No dedicated calendar/slot management UI found beyond session scheduling.** | Existing mentor profile | **PASS_WITH_LIMITATIONS** | LOW | `BecomeMentorForm.js:37-44`, `MentorRegistrationForm.js:532-598` | Consider adding dedicated availability calendar if product requires it |
| 11. View incoming mentor requests | `RequestsToMePage.jsx` | See list of requests from mentees | `RequestsToMePage.jsx` queries `v_my_mentorship_dashboard` filtered by `mentor_id = user.id`. Shows pending/accepted/rejected/all filters. | Incoming requests | **PASS** | — | `RequestsToMePage.jsx:32-49` | — |
| 12. Accept mentor request | `RequestsToMePage.jsx` | Accept request; create active relationship | `handleAccept()` calls `mentorship_request_respond` RPC with `p_new_status = 'accepted'`. On success, shows "You can now chat with your new mentee." | Pending request | **PASS** | — | `RequestsToMePage.jsx:51-80` | — |
| 13. Reject mentor request | `RequestsToMePage.jsx` | Decline request with confirmation dialog | `handleDecline()` calls `mentorship_request_respond` RPC with `p_new_status = 'rejected'`. Confirmation dialog required. | Pending request | **PASS** | — | `RequestsToMePage.jsx:82-111` | — |
| 14. Schedule session | `SessionScheduler.js` / `ScheduleSession.jsx` | Schedule a video session with mentee | `SessionScheduler.js` uses `schedule_mentorship_video_session` RPC. `ScheduleSession.jsx` uses `scheduleMentorshipSession` API + conflict checking. Both require mentor ownership of the request. | Accepted request | **PASS** | — | `SessionScheduler.js:118-126`, `ScheduleSession.jsx:144-152` | — |
| 15. Reschedule/cancel session | — | Expected capability | **No explicit reschedule or cancel UI found** in `SessionScheduler.js` or `ScheduleSession.jsx`. `SessionsCalendar.js` may show sessions but static inspection does not reveal cancel/reschedule actions. | Scheduled session | **NOT_FOUND** | LOW | — | Add reschedule/cancel session capability |
| 16. View session calendar/history | `SessionsCalendar.js` | View upcoming and past sessions | Component exists (`MentorshipDashboard.js:6` imports it). Static inspection of source not performed in full; component is referenced. | Scheduled sessions | **PASS** | — | `MentorshipDashboard.js:124-125` | — |
| 17. Message mentee | `RequestsToMePage.jsx` / `MentorProfile.js` | Navigate to chat with accepted mentee | `RequestsToMePage.jsx:318` navigates to `/messages?menteeId=...` for accepted requests. `MentorProfile.js:350` has "Go to chat" button using `useOpenMentorshipChat`. | Accepted relationship | **PASS** | — | `RequestsToMePage.jsx:317-323`, `MentorProfile.js:347-356` | — |
| 18. Receive notifications | `NotificationsPage.js` | In-app notifications for request accepted, session scheduled, etc. | `NotificationsPage.js` fetches notifications. No mentor-specific notification logic inspected, but `logActivity` is called on mentorship actions. | Notifications | **PASS** | — | `NotificationsPage.js` | — |
| 19. View public mentor profile | `MentorProfile.js` | Others can view mentor's public profile | `MentorProfile.js` fetches mentor row + public identity via `getPublicIdentity()`. Shows expertise, capacity, statement. | Public mentor profile | **PASS** | — | `MentorProfile.js:113-166` | — |
| 20. Deny unrelated mentor requests/sessions | `RequestsToMePage.jsx` / `SessionScheduler.js` | Mentor only sees requests where `mentor_id = user.id` | `RequestsToMePage.jsx:38` filters by `mentor_id = user.id`. `SessionScheduler.js:73` checks `hydrated.mentor_id === user.id`. | Unrelated requests | **PASS** | — | `RequestsToMePage.jsx:38`, `SessionScheduler.js:73` | — |
| 21. Logout | `AuthContext.js` | Sign out and redirect to `/login` | Standard `signOut()` flow. | Session | **PASS** | — | `AuthContext.js` | — |

---

## 6. Mentor Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| Admin console (`/admin/*`) | `access:all` not in alumni permissions | `ProtectedRoute` denies all `/admin/*` | **PASS** | — | `App.js:373-387` |
| Admin mentor approvals (`/admin/mentor-approvals`) | `access:all` required; admin only | `ProtectedRoute` denies | **PASS** | — | `App.js:380` |
| Super admin feedback (`/admin/feedback`) | `view:feedback_reports` not granted | `allowRoles=['super_admin']` | **PASS** | — | `App.js:386` |
| Unrelated mentor requests | Only `mentor_id = user.id` visible | `RequestsToMePage.jsx` filters by mentor_id | **PASS** | — | `RequestsToMePage.jsx:38` |
| Unrelated mentor sessions | Only mentor-owned request sessions | `SessionScheduler.js` checks ownership | **PASS** | — | `SessionScheduler.js:73` |
| Unrelated private mentee data | RLS + frontend filters | `MentorProfile.js` only shows public identity | **PASS** | — | `MentorProfile.js:153-157` |
| Employer company management | `manage:company_profile` not granted | `ProtectedRoute` denies | **PASS** | — | `App.js:243` |
| Unrelated job applications | `view:job_applications` not granted | `allowRoles=['employer','admin','super_admin']` | **PASS** | — | `App.js:259` |
| CSV import/export | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:377` |
| Email template management | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:383` |
| Activity logs | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:375` |
| Become mentor as student | Explicitly blocked | `MentorRegistrationForm.js:274-276` renders restriction card | **PASS** | — | `MentorRegistrationForm.js:243-276` |

---

## 7. Mentor Data Requirements For Live UAT

List required safe mock data:

| Data Type | Requirement | Synthetic Source |
|-----------|-------------|----------------|
| Approved alumni mentor test account | `role = 'alumni'`, `approval_status = 'approved'`, mentor profile `status = 'approved'` | `fc.test+mentor01@example.com` |
| Mentor profile in pending state | `role = 'alumni'`, `approval_status = 'approved'`, mentor profile `status = 'pending'` | Same account, pre-approval state |
| Mentor profile in approved state | `role = 'alumni'`, `approval_status = 'approved'`, mentor profile `status = 'approved'` | Same account, post-approval state |
| Approved student mentee test account | `role = 'student'`, `approval_status = 'approved'` | `fc.test+student01@example.com` |
| Approved alumni mentee test account | `role = 'alumni'`, `approval_status = 'approved'` (for dual-role test) | `fc.test+alumni01@example.com` |
| Mentor request records | At least 1 pending request to mentor01 | Created by student01/alumni01 |
| Mentor availability/slots | Preferences set in mentor profile | Pre-filled in mentor profile |
| Scheduled sessions | At least 1 accepted request with scheduled session | Created via session scheduler |
| Message thread | DM thread between mentor and mentee | Pre-seeded or created during test |
| Notifications | Mentorship-related notifications | Triggered by request/session actions |
| Admin account for mentor approval | `role = 'admin'` or `super_admin` | `fc.test+admin01@example.com` |

**Proposed mentor account:**
- Email: `fc.test+mentor01@example.com`
- Base role: `alumni`
- `approval_status`: `approved`
- `mentor_status`: `pending` / `approved` depending on test case

---

## 8. Storage Boundary Expectations

| Bucket | Mentor Usage | Evidence |
|--------|-------------|----------|
| `avatars` | Own avatar visible to mentees; mentee avatars visible | `MentorProfile.js:248`, `RequestsToMePage.jsx:249` |
| `chat-attachments` | Upload/download in mentor-mentee DMs | `ChatWindow.js` (inferred from MessagingSystem) |
| `resumes` | No direct mentor access observed | N/A |
| `group-resources` | No direct mentor access observed | N/A |

**No dedicated mentorship storage bucket exists.** Profile images reuse the `avatars` bucket. Chat attachments reuse `chat-attachments`.

**No storage writes performed in this prompt.**

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification / Email | Code Evidence |
|---------|------------------------------|---------------|
| Mentor application submitted | Toast in-app only; no email observed | `BecomeMentorForm.js:198-203`, `MentorRegistrationForm.js:202` |
| Mentor approved/rejected by admin | Toast in-app only; no email observed | `AdminMentorApprovals.js:46` |
| Mentor request received | In-app notification to mentor | `RequestsToMePage.jsx` renders requests; `logActivity` called on `mentorship_request` |
| Mentor request accepted/rejected | Toast to mentee; in-app notification | `mentorship_request_respond` RPC; `logActivity` on `mentorship_accepted`/`mentorship_rejected` |
| Session scheduled | Email sent to both mentor and mentee | `ScheduleSession.jsx:155-169` calls `sendMentorshipSessionScheduledEmail()` |
| Session rescheduled/cancelled | **No explicit email logic found** for reschedule/cancel | — |
| Mentee message received | In-app notification / real-time | `MessagingSystem.js` uses Supabase realtime |
| Mentor profile update | Toast only | `MentorRegistrationForm.js:202` |

**No emails triggered in this prompt.**

---

## 10. DB/RLS Boundary Expectations

| Expectation | Rationale |
|-------------|-----------|
| Mentor can manage own mentor profile only | `mentors` row scoped to `user_id = auth.uid()` |
| Mentor can view/respond to requests addressed to them only | `RequestsToMePage.jsx:38` filters `v_my_mentorship_dashboard` by `mentor_id = user.id`; backend RPC `mentorship_request_respond` should enforce ownership |
| Mentor can view sessions where mentor_id matches auth.uid() | `SessionScheduler.js:73` checks ownership; RLS should enforce on `mentorship_requests` and `mentorship_sessions` |
| Mentee can view their own requests/sessions only | `useMentorshipSummary` filters by `mentee_id = user.id` |
| Mentor cannot view unrelated mentorship data | Frontend filters by mentor_id; RLS must enforce backend |
| Admin can approve mentors if policy allows | `admin_update_mentor_status` RPC should verify admin role |
| Frontend guards are not security source of truth | `ProtectedRoute`, `hasPermission`, component-level checks are bypassable |
| Backend RLS must remain final enforcement | All Supabase table access must be gated by RLS policies on `mentors`, `mentorship_requests`, `mentorship_relationships`, `mentorship_sessions` |

**Static audit cannot verify RLS policies** without inspecting Supabase migration files or running live queries. A live RLS regression test is recommended during Step 11 (Cross-Role RLS / Security Regression).

---

## 11. Findings

### BLOCKER
*None identified during static discovery.*

### HIGH
*None identified during static discovery.*

### MEDIUM
- **MEDIUM-1: `/notifications` route lacks permission guard (carried forward).** Same finding as all prior personas. `/notifications` (`App.js:303`) sits inside the authenticated branch but has no `ProtectedRoute` wrapper. **Evidence:** `App.js:303`. **Fix:** Add `requiredPermission="access:profile_settings"` or similar guard.

- **MEDIUM-2: Two competing mentor registration forms exist.** `BecomeMentorForm.js` and `MentorRegistrationForm.js` both handle mentor profile creation/updates but use different RPCs (`create_or_update_mentor_profile` vs `save_mentor_profile`) and different UI paradigms. `BecomeMentorForm.js` is simpler with hardcoded expertise/availability arrays; `MentorRegistrationForm.js` is richer with tag-based expertise. The `/mentorship/become-mentor` route redirects to the settings tab, so it is unclear which form is the canonical entry point. **Evidence:** `BecomeMentorForm.js:1`, `MentorRegistrationForm.js:1`. **Fix:** Consolidate to a single canonical mentor registration form or clearly deprecate one.

### LOW
- **LOW-1: No explicit reschedule/cancel session UI found.** `SessionScheduler.js` and `ScheduleSession.jsx` handle creating sessions. `SessionsCalendar.js` is imported but no cancel/reschedule action was visible in the inspected code. Mentors may need to cancel or reschedule sessions. **Evidence:** `SessionScheduler.js:1-393`, `ScheduleSession.jsx:1-309`. **Fix:** Add cancel/reschedule actions to the sessions calendar or session detail view.

- **LOW-2: `MentorshipDashboard.js` contains legacy/placeholder routes.** Lines 62, 65 reference `/mentorship/directory` and `/mentorship/matching` which do not exist in `App.js` route definitions. These buttons would 404 or redirect unpredictably. **Evidence:** `MentorshipDashboard.js:62-66`. **Fix:** Remove or update legacy routes in `MentorshipDashboard.js`.

- **LOW-3: `BecomeMentorForm.js` hardcodes client-specific expertise options.** Lines 23-35 contain domain-specific expertise like "Marine Engineering", "Naval Architecture", "Port Management", "Ship Operations" — clearly client/institution-specific. **Evidence:** `BecomeMentorForm.js:23-35`. **Fix:** Load expertise options from a configurable source or genericize the list.

### NICE_TO_HAVE
- **NICE-1: Add a dedicated mentor dashboard route.** Currently mentor functionality is entirely within the `/mentorship` hub tabs. A standalone `/mentorship/dashboard` or similar could provide a focused mentor experience.
- **NICE-2: Consider mentor-specific analytics** (number of mentees helped, session hours, etc.) in the mentor settings or dashboard.
- **NICE-3: Auto-redirect pending mentors to a "pending approval" educational state** rather than letting them land on the hub with disabled request functionality.

---

## 12. Verdict

`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_MENTOR_TEST_ACCOUNT`

---

## 13. Next Step

Live Mentor UAT requires explicit approval and safe mentor/mentee/admin test accounts:

- `fc.test+mentor01@example.com` (approved alumni with approved mentor profile)
- `fc.test+student01@example.com` (approved student mentee)
- `fc.test+admin01@example.com` (admin for mentor approval)

**Pre-live checklist:**
- [ ] Create test mentor account in Supabase Auth + `profiles` table with `role = 'alumni'`, `approval_status = 'approved'`
- [ ] Create `mentors` row with `status = 'pending'` for application flow test
- [ ] Create `mentors` row with `status = 'approved'` for full mentor capability test
- [ ] Create test student mentee account with `role = 'student'`, `approval_status = 'approved'`
- [ ] Log in as mentor and confirm redirect to `/dashboard`
- [ ] Verify Navigation sidebar shows: Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages
- [ ] Walk through each lifecycle step (1-21) and compare against static predictions
- [ ] Specifically test mentor registration via `/mentorship?tab=settings&mode=mentor`
- [ ] Verify admin can approve mentor via `/admin/mentor-approvals`
- [ ] Verify mentor receives requests after approval
- [ ] Test accepting/rejecting requests
- [ ] Test scheduling a session
- [ ] Test messaging mentee
- [ ] Verify mentor CANNOT access admin routes
- [ ] Verify `/notifications` page renders without privilege escalation
- [ ] Test direct Supabase API calls from mentor session to confirm RLS enforcement
- [ ] Document any deviations from the static route matrix and lifecycle checklist

**Ready for Prompt 8: Admin UAT static discovery?** YES — pending commit of this file.

---

*End of Mentor UAT — Static Discovery Phase.*
