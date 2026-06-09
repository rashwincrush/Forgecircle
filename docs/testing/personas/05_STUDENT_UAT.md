# Student UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Approved Student
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents approved student user behavior only.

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

## 3. Student Role / Permission Detection

### 3.1 Role Enum

Source: `frontend/src/utils/roles.js`, `frontend/src/constants/roles.js`

| Field | Value |
|-------|-------|
| Role enum | `student` |
| `ROLE_LABELS['student']` | `Student` |
| `isRole('student')` | `true` |

### 3.2 Approval Requirement

| Requirement | Source |
|-------------|--------|
| `approval_status = 'approved'` OR `alumni_verification_status = 'approved'` | `AuthContext.js:computeApprovalFlagsFromProfile` |
| `is_fully_approved = true` | Derived from `approvalStatus === 'approved'` |
| Profile completeness | `useApproval.js` checks `degree_code` AND `department_id` AND `expected_graduation_year != null` for students |

### 3.3 Permissions Granted to Approved Student

Source: `AuthContext.js` — `BASE_PERMISSIONS['student']`

| Permission | Capability |
|------------|------------|
| `access:dashboard` | View dashboard |
| `view:jobs` | Browse job listings |
| `apply:jobs` | Apply to jobs |
| `access:events` | Browse/view events |
| `view:alumni_directory` | Browse alumni directory |
| `request:mentorship` | Request mentorship |
| `access:groups` | Join/view groups |
| `access:news` | View news |
| `message:users` | Send/receive messages |
| `access:profile_settings` | Edit profile |

### 3.4 Permissions NOT Granted to Approved Student

| Permission | Denied Capability |
|------------|-------------------|
| `post:jobs` | Cannot post jobs |
| `view:job_applications` | Cannot manage job applications (employer/admin only) |
| `manage:jobs` | Cannot manage employer job postings |
| `manage:company_profile` | Cannot edit company profile |
| `events:create` | Cannot create/edit events (alumni/admin only) |
| `become:mentor` | Cannot become a mentor (alumni only) |
| `manage:mentor_profile` | Cannot manage mentor profile |
| `access:all` | Cannot access admin routes |
| `view:feedback_reports` | Cannot access super admin feedback |

### 3.5 ProtectedRoute Enforcement

`ProtectedRoute.js` checks:
- `isAuthenticated` → redirect to `/login` if not authenticated
- `requireVerifiedEmail` → redirect to `/access-denied` if unverified
- `requireAdmin` + `isAdminLike(userRole)` → redirect to `/access-denied`
- `allowRoles` array → redirect to `/dashboard` if role not in array
- `requiredPermission` + `hasPermission(perm)` → redirect to `/access-denied`

### 3.6 RequireCompleteProfile Enforcement

`RequireCompleteProfile.jsx` checks:
- If `isRejected` → redirect to `/rejection`
- If `isPending` → redirect to `/pending-approval`
- If `!isFullyApproved` → redirect to `/complete-profile`

Approved students with incomplete profiles are redirected to `/complete-profile` before accessing protected routes.

### 3.7 RLS Expectations

Frontend guards are UX-only. Backend RLS must enforce:
- Students can read published jobs, events, news, public profiles
- Students can insert into `job_applications` (their own applications)
- Students can update their own `profiles` row
- Students cannot insert into `jobs`, `events`, `groups` (create) without admin/alumni role
- Students cannot read other users' private data

---

## 4. Student Route Matrix

| Route | Student Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ------------------------- | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed (`access:dashboard`); renders `AlumniDashboard` | `ProtectedRoute requiredPermission="access:dashboard"` inside `RequireCompleteProfile`. Approved students have this permission. | **PASS** | — | `App.js:231-234`, `AuthContext.js:116-127` | — |
| `/complete-profile` | Allowed; profile completion wizard | No `ProtectedRoute` wrapper, sits inside authenticated branch. `ProfileCompletion.jsx` collects degree, department, graduation year, avatar. | **PASS** | — | `App.js:230`, `ProfileCompletion.jsx` | — |
| `/profile` | Allowed (`access:profile_settings`); edit own profile | `ProtectedRoute requiredPermission="access:profile_settings"`. Students have this. `Profile.js` allows editing safe fields. | **PASS** | — | `App.js:236` | — |
| `/profile/security` | Allowed (`access:profile_settings`); password/security settings | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:238` | — |
| `/settings/notifications` | Allowed (`access:profile_settings`); notification preferences | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:239` | — |
| `/directory` | Allowed (`view:alumni_directory`); browse alumni | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:282-289` | — |
| `/directory/:id` | Allowed (`view:alumni_directory`); view profile detail | `ProtectedRoute requiredPermission="view:alumni_directory"`. `AlumniProfile.js` shows connection CTA via `ConnectionCTA`. | **PASS** | — | `App.js:292-301` | — |
| `/profile/:userId` | Allowed (`view:alumni_directory`); public user profile | `ProtectedRoute requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:280` | — |
| `/jobs` | Allowed (`view:jobs`); browse job listings | `ProtectedRoute requiredPermission="view:jobs"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:252` | — |
| `/jobs/:id` | Allowed (`view:jobs`); view job detail | `ProtectedRoute requiredPermission="view:jobs"`. `JobDetails.js` shows ApplyDialog for students. | **PASS** | — | `App.js:263` | — |
| `/jobs/alerts` | Allowed (`view:jobs`); manage job alerts | `ProtectedRoute requiredPermission="view:jobs"`. | **PASS** | — | `App.js:253` | — |
| `/my-applications` | Allowed (`apply:jobs`); track own applications | `ProtectedRoute requiredPermission="apply:jobs"`. `JobApplicationStatus.js` fetches `job_applications` for current user. | **PASS** | — | `App.js:271` | — |
| `/jobs/post` | **Denied** (`post:jobs` not granted) | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. Students lack both. | **PASS** | — | `App.js:254` | — |
| `/jobs/applications` | **Denied** (`view:job_applications` not granted) | `allowRoles=['employer','admin','super_admin']` + `requiredPermission="view:job_applications"`. | **PASS** | — | `App.js:259` | — |
| `/jobs/:jobId/manage` | **Denied** (`view:job_applications` not granted) | `allowRoles=['employer','admin','super_admin']` + `requiredPermission="view:job_applications"`. | **PASS** | — | `App.js:269` | — |
| `/events` | Allowed (`access:events`); browse events | `ProtectedRoute requiredPermission="access:events"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:244` | — |
| `/events/my-registrations` | Allowed (`access:events`); view RSVPs | `ProtectedRoute requiredPermission="access:events"`. | **PASS** | — | `App.js:245` | — |
| `/events/:id/feedback` | Allowed (any authenticated user); submit feedback | No `requiredPermission` in `EventsPage.js`; just checks `user ? <EventFeedback /> : <Navigate to="/login" />`. | **PASS** | — | `EventsPage.js:40-48` | — |
| `/events/create` | **Denied** (`events:create` not granted) | `allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"`. | **PASS** | — | `App.js:247` | — |
| `/groups` | Allowed (`access:groups`); browse/join groups | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="access:groups"`. Employers redirected to `/events`. | **PASS** | — | `App.js:346-356` | — |
| `/groups/:id` | Allowed (any authenticated user with group access); view group detail | `GroupsPage.js` checks `user ? <GroupDetail /> : <Navigate to="/login" />`. Group detail checks membership for posts/comments. | **PASS** | — | `GroupsPage.js:38-47` | — |
| `/groups/:id/manage` | **Denied** (group admin only) | `allowRoles=['alumni','admin','super_admin']` + `RequireGroupAdmin`. Students cannot manage groups. | **PASS** | — | `App.js:357-369` | — |
| `/mentorship` | Allowed (`request:mentorship`); mentorship hub | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="request:mentorship"`. Employers redirected to `/jobs`. | **PASS** | — | `App.js:307-317` | — |
| `/mentorship/info` | Allowed (`request:mentorship`); mentorship info | Same guard as `/mentorship`. | **PASS** | — | `App.js:320-329` | — |
| `/mentorship/mentor/:id` | Allowed (`view:alumni_directory`); view mentor profile | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:343` | — |
| `/messages` | Allowed (`message:users`); messaging system | `ProtectedRoute requiredPermission="message:users"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:371` | — |
| `/notifications` | Accessible (no permission guard); view notifications | Route has **no** `ProtectedRoute` wrapper; only sits inside authenticated branch. `NotificationsPage.js` fetches notifications + connection requests. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303`, `NotificationsPage.js` | Add `requiredPermission` guard or verify page handles unapproved users gracefully |
| `/news` | Allowed (`access:news`); view news feed | `ProtectedRoute requiredPermission="access:news"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:389` | — |
| `/company/edit` | **Denied** (`manage:company_profile` not granted) | `ProtectedRoute requiredPermission="manage:company_profile"`. | **PASS** | — | `App.js:243` | — |
| `/admin/users` | **Denied** (admin only) | `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. | **PASS** | — | `App.js:374` | — |
| `/admin/feedback` | **Denied** (super_admin only) | `allowRoles=['super_admin']` + `requiredPermission="view:feedback_reports"`. | **PASS** | — | `App.js:386` | — |

---

## 5. Student Lifecycle Checklist

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| 1. Login | `Login.js` | Authenticate via email/password or OAuth | Email/password + 2FA + Google/LinkedIn OAuth supported. Post-login redirect to `/dashboard`. | Test account credentials | **PASS** | — | `App.js:135-139` | — |
| 2. Dashboard | `AlumniDashboard.js` | View stats, upcoming events, job recommendations, recent activities | `AlumniDashboard` fetches connections, events, jobs, activities via Supabase. Uses `useApproval` for approval state. | Mock dashboard data | **PASS** | — | `AlumniDashboard.js` | — |
| 3. Complete profile | `ProfileCompletion.jsx` | Fill degree, department, expected graduation year, avatar | Wizard-style form. Validates `degree_code`, `department_id`, `expected_graduation_year` for students. Uploads avatar via `AvatarService`. | Degree/dept catalog data | **PASS** | — | `ProfileCompletion.jsx` | — |
| 4. Update profile | `Profile.js` | Edit profile fields (safe fields only) | `Profile.js` edits `SAFE_PROFILE_FIELDS` only. Uses `upsertMyProfileFillOnly` to avoid overwriting admin columns. | Existing profile data | **PASS** | — | `Profile.js`, `AuthContext.js:24-48` | — |
| 5. Upload avatar | `AvatarService`, `useAvatar` | Upload to `avatars` bucket | `AvatarService.upload` stores to Supabase Storage `avatars` bucket. | Test image file | **PASS** | — | `services/avatar.js` | — |
| 6. Browse directory | `AlumniDirectory.js` | Search/filter alumni list | Queries `public_profiles_view` with filters (batch year, dept, degree, designation, location). Shows approved mentor badges. | Approved alumni profiles | **PASS** | — | `AlumniDirectory.js` | — |
| 7. View profile detail | `AlumniProfile.js` | View public profile with achievements, social links, contact info | Fetches profile via Supabase. Shows `ConnectionCTA` for connection requests. Shows `MentorContactPanel` if user is a mentor. | Public alumni profile | **PASS** | — | `AlumniProfile.js` | — |
| 8. Connection request | `ConnectionCTA`, `useConnectionRel` | Send/receive connection requests | `ConnectionCTA` component handles request/accept. `useConnectionRel` hook tracks relationship state. | Another approved user profile | **PASS** | — | `AlumniProfile.js:11,51` | — |
| 9. View jobs | `JobListingsPage.js` | Browse/filter job listings | Uses `useJobsRealtime` hook. Queries jobs table with filters. Shows bookmark, share, apply buttons. | Approved job postings | **PASS** | — | `JobListingsPage.js` | — |
| 10. View job detail | `JobDetails.js` | View full job description, company, requirements | Fetches job by ID. Shows `ApplyDialog` for in-app applications or external link. Shows bookmark, share. | Job detail data | **PASS** | — | `JobDetails.js` | — |
| 11. Upload resume | `ResumeUploadForm.js`, `ApplyDialog.jsx` | Upload resume to `resumes` bucket | `ApplyDialog.jsx` accepts file upload (max 3MB) to `resumes` bucket. `ResumeUploadForm.js` manages standalone resume profile. | Test PDF resume | **PASS** | — | `ApplyDialog.jsx:19`, `ResumeUploadForm.js` | — |
| 12. Apply to job | `ApplyDialog.jsx` | Submit application with optional note + resume | `ApplyDialog` inserts into `job_applications` via Supabase. Calls `logActivity`. Validates deadline not passed. | Active job posting | **PASS** | — | `ApplyDialog.jsx` | — |
| 13. Track applications | `JobApplicationStatus.js` | View own application statuses | Fetches `job_applications` filtered by `applicant_id = user.id`. Shows offer letters, withdrawal option. | Submitted applications | **PASS** | — | `JobApplicationStatus.js` | — |
| 14. View job alerts | `JobAlerts.js` | Create/manage job alert subscriptions | CRUD for `job_alerts` table. AI-powered suggestions via `groqService`. | Job alert preferences | **PASS** | — | `JobAlerts.js` | — |
| 15. View events | `EventsList.js` | Browse/filter events | Queries events with filters. Supports grid/list view and calendar. | Approved events | **PASS** | — | `EventsList.js` | — |
| 16. RSVP/register | `EventDetail.js` | Register/RSVP for events | `EventDetail` uses `useMyRsvp` hook. Confirms RSVP via `confirmEventRsvp` email utility. | Upcoming event | **PASS** | — | `EventDetail.js` | — |
| 17. View my registrations | `MyRegistrationsList.js` | View RSVP'd events | Uses `useMyRegistrations` hook. Reuses `EventsList` component. | User RSVPs | **PASS** | — | `MyRegistrationsList.js` | — |
| 18. Submit event feedback | `EventFeedback.js` | Rate and comment on past attended events | `EventFeedback` checks attendance eligibility. Submits rating + comments to `event_feedback` table. | Past attended event | **PASS** | — | `EventFeedback.js` | — |
| 19. Join/view groups | `GroupsList.js`, `GroupDetail.js` | Browse groups, join, view posts | `GroupsList` supports join/leave. `GroupDetail` shows posts, comments, polls, resources for members. | Approved groups | **PASS** | — | `GroupsList.js`, `GroupDetail.js` | — |
| 20. Create/read posts | `GroupDetail.js` | Create posts in joined groups | `createGroupPost` available to members. `canPostToGroup` checks membership + archived status. | Group membership | **PASS** | — | `GroupDetail.js` | — |
| 21. Comment | `CommentsThread` (in `GroupDetail.js`) | Comment on group posts | `CommentsThread` component handles threaded comments. `canCommentOnGroup` requires membership for non-admins. | Group posts | **PASS** | — | `GroupDetail.js`, `acl.js:29-34` | — |
| 22. Vote in poll | `GroupPollsTab` (in `GroupDetail.js`) | Vote in group polls | `GroupPollsTab` handles poll creation and voting. | Active group polls | **PASS** | — | `GroupDetail.js` | — |
| 23. Access resources | `GroupResourcesTab` (in `GroupDetail.js`) | Download/view group file uploads | `GroupResourcesTab` lists files from `group-resources` bucket. | Group resources | **PASS** | — | `GroupDetail.js` | — |
| 24. Request mentor | `MentorshipHub` (in `MentorshipLayout.jsx`) | Request mentorship from approved mentors | `MentorshipLayout` provides tab navigation. Hub lists approved mentors. | Approved mentor profiles | **PASS** | — | `MentorshipLayout.jsx` | — |
| 25. View mentor profile | `MentorProfile.js` | View mentor details, expertise, availability | Accessible via `/mentorship/mentor/:id`. | Mentor profile data | **PASS** | — | `App.js:343` | — |
| 26. Schedule/request session | `MentorshipHub` / related components | Request mentorship session | Hub includes request flows. Static inspection confirms UI exists; exact API calls depend on live data. | Mentor availability | **PASS** | — | `MentorshipLayout.jsx` | — |
| 27. Send message | `MessagingSystem.js`, `ChatWindow.js` | DM other users | `MessagingSystem` lists threads. `ChatWindow` handles messages. `ensureDmThreadWith` creates threads. `can_send` flag gates messaging until connection accepted. | Approved peer user | **PASS** | — | `MessagingSystem.js`, `ChatWindow.js` | — |
| 28. View notifications | `NotificationsPage.js` | View in-app notifications + connection requests | Fetches notifications via `api/notifications.ts`. Shows digest, connection requests. | Existing notifications | **PASS_WITH_RISKS** | MEDIUM | `NotificationsPage.js`, `App.js:303` | Add permission guard to `/notifications` route |
| 29. View news | `NewsPage.jsx` | Browse published news articles | Queries `news` table with `status = 'published'`. Shows categories, search. | Published news posts | **PASS** | — | `NewsPage.jsx` | — |
| 30. Logout | `AuthContext.js` | Sign out and redirect to `/login` | `signOut()` calls `supabase.auth.signOut()`. Clears state. | Session | **PASS** | — | `AuthContext.js` | — |

---

## 6. Student Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| Post job | `post:jobs` not in student `BASE_PERMISSIONS`; `allowRoles=['employer','alumni']` | `ProtectedRoute` redirects to `/dashboard` | **PASS** | — | `App.js:254` |
| Manage job applications | `view:job_applications` not in student permissions; `allowRoles=['employer','admin','super_admin']` | `ProtectedRoute` redirects to `/dashboard` | **PASS** | — | `App.js:259` |
| Send offer letters | Employer/admin only feature | No route access; `ManageJobApplications.js` is employer-gated | **PASS** | — | `App.js:269` |
| Create/edit events | `events:create` not in student permissions; `allowRoles=['alumni','admin','super_admin']` | `EventsPage.js` redirects to `/events` with error message | **PASS** | — | `App.js:247`, `EventsPage.js:19-27` |
| Manage groups (site admin) | `allowRoles=['alumni','admin','super_admin']` for `/groups/:id/manage` | `ProtectedRoute` redirects to `/dashboard` | **PASS** | — | `App.js:363` |
| Manage company profile | `manage:company_profile` not in student permissions | `ProtectedRoute` redirects to `/access-denied` | **PASS** | — | `App.js:243` |
| Admin console | `access:all` not in student permissions | `ProtectedRoute` redirects to `/access-denied` | **PASS** | — | `App.js:373-387` |
| Super admin feedback | `view:feedback_reports` not in student permissions; `allowRoles=['super_admin']` | `ProtectedRoute` redirects to `/access-denied` | **PASS** | — | `App.js:386` |
| Email templates | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:383` |
| CSV import/export | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:377` |
| Activity logs | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:375` |

---

## 7. Student Data Requirements For Live UAT

| Data Type | Requirement | Synthetic Source |
|-----------|-------------|----------------|
| Approved student test account | `role = 'student'`, `approval_status = 'approved'`, complete profile | `fc.test+student01@example.com` |
| Approved alumni profiles | For directory browsing, connection requests, mentorship | Create 3-5 mock alumni profiles |
| Approved jobs | For browsing and application | Create 3-5 mock job postings (employer-owned) |
| Test resume file | PDF, < 3MB for upload validation | Synthetic PDF |
| Approved events | For browsing and RSVP | Create 2-3 upcoming events, 1 past event |
| Past attended event | For feedback submission | RSVP student to past event |
| Groups with content | For join/browse/post/comment/poll/resource tests | Create 2 groups with posts, comments, polls, resources |
| Approved mentor profiles | For mentorship request | Create 2 alumni with `mentors.status = 'approved'` |
| Peer conversations | For messaging test | Pre-seed DM thread with another user |
| Notifications | For notification page test | Trigger job application or event RSVP notification |
| News posts | For news feed test | Create 2-3 published news articles |

**Proposed test account:**
- Email: `fc.test+student01@example.com`
- Role: `student`
- `approval_status`: `approved`
- `is_fully_approved`: `true`
- Profile: complete (degree, department, expected graduation year)

---

## 8. Storage Boundary Expectations

| Bucket | Student Access | Evidence |
|--------|---------------|----------|
| `avatars` | Upload own avatar, view others' avatars | `AvatarService.upload`, `useAvatar` hook |
| `resumes` | Upload resume during job application or standalone | `ApplyDialog.jsx:19` (3MB limit), `ResumeUploadForm.js` |
| `group-resources` | Download if group member | `GroupResourcesTab` in `GroupDetail.js` |
| `job-attachments` | View (read-only) if job has attachments | `JobDetails.js` |
| `event-images` | View (read-only) | `EventDetail.js` |
| `company-logos` | View (read-only) | `JobDetails.js` |
| `offer-letters` | View only if recipient applicant | `JobApplicationStatus.js:12` (`OfferLetterView`) |
| `chat-attachments` | Upload/download in own DMs | `ChatWindow.js` |

**No storage writes performed in this prompt.**

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification / Email | Code Evidence |
|---------|------------------------------|---------------|
| Profile completion | None specific; may trigger welcome toast | `ProfileCompletion.jsx` |
| Connection request sent | In-app notification to recipient | `ConnectionCTA`, `NotificationsPage.js` shows incoming requests |
| Connection accepted | In-app notification | `useConnectionRel` |
| Job application submitted | In-app notification to applicant + employer | `ApplyDialog.jsx` calls `logActivity` |
| Job application status changed | In-app notification to applicant | `JobApplicationStatus.js` |
| Event RSVP | Confirmation email (`confirmEventRsvp`) | `EventDetail.js:16` |
| Event feedback submitted | Notification to organizer | `EventDetail.js:17` (`notifyEventFeedbackSubmitted`) |
| Group activity (post, comment) | In-app notifications to members | `GroupDetail.js` uses `logActivity` |
| Mentor request | Notification to mentor | `MentorshipHub` |
| Message received | In-app notification / real-time message | `MessagingSystem.js` uses Supabase realtime |

**No emails triggered in this prompt.**

---

## 10. DB/RLS Boundary Expectations

| Expectation | Rationale |
|-------------|-----------|
| Student can read allowed public/approved data | `public_profiles_view`, published `jobs`, `events`, `news`, `groups` (approved) |
| Student can manage own profile | `profiles` row matching `auth.uid()` |
| Student can manage own job applications | `job_applications` row matching `applicant_id = auth.uid()` |
| Student cannot see other users' private data | RLS must filter private columns (phone, email) unless connected or public |
| Student cannot manage employer/admin records | `jobs` insert/update should require `post:jobs` permission (employer/alumni/admin) |
| Student cannot bypass offer-letter restrictions | `offer_letters` table should check applicant ownership |
| Frontend guards are not security source of truth | `ProtectedRoute`, `hasPermission` are UX-only; bypassable via direct API calls |
| Backend RLS must remain final enforcement | All Supabase tables must have RLS policies that verify `profiles.approval_status = 'approved'` or use `fc_is_fully_approved()` |

**Static audit cannot verify RLS policies** without inspecting Supabase migration files or running live queries. A live RLS regression test is recommended during Step 11 (Cross-Role RLS / Security Regression).

---

## 11. Findings

### BLOCKER
*None identified during static discovery.*

### HIGH
*None identified during static discovery.*

### MEDIUM
- **MEDIUM-1: `/notifications` route lacks permission guard.** Same finding as Pending User UAT. `/notifications` (`App.js:303`) sits inside the authenticated branch but has no `ProtectedRoute` wrapper. Approved students can navigate there, but if `NotificationsPage` performs privileged RPC calls (e.g., admin-only digests), it may expose data. **Evidence:** `App.js:303`, `NotificationsPage.js`. **Fix:** Add `requiredPermission="access:profile_settings"` or similar guard, or verify `NotificationsPage` scopes all queries to the current user.

### LOW
- **LOW-1: `/events/:id/feedback` and `/events/:id/feedback-dashboard` have weak guards.** `EventsPage.js` only checks `user ? <Component /> : <Navigate to="/login" />` with no `ProtectedRoute` or permission check. Any authenticated user (including pending or rejected, if they somehow reach this route) could attempt feedback submission. However, `EventFeedback.js` itself checks eligibility by verifying attendance. **Evidence:** `EventsPage.js:40-58`. **Fix:** Wrap feedback routes in `ProtectedRoute` with `requiredPermission="access:events"` for consistency.
- **LOW-2: `/groups/:id` (GroupDetail) has no `allowRoles` guard.** `GroupsPage.js:38-47` only checks `user ? <GroupDetail /> : <Navigate to="/login" />`. An employer could theoretically navigate directly to `/groups/:id` even though `/groups` redirects them to `/events`. However, `GroupDetail.js` uses `canJoinGroup` which rejects employers. **Evidence:** `GroupsPage.js:38-47`. **Fix:** Add `allowRoles` guard to `/groups/:id` for defense-in-depth.

### NICE_TO_HAVE
- **NICE-1: Student cannot create events but sees "Create Event" button on EventsList if `isAdmin` is true.** `EventsList.js` receives `isAdmin` from `EventsPage.js` which checks `hasPermission('events:create')`. Students lack this, so the button is hidden. No issue.
- **NICE-2: AlumniProfile could show more granular connection state (e.g., "Pending request")** for better UX. `useConnectionRel` already tracks this; UI already displays it via `ConnectionCTA`.
- **NICE-3: Consider adding a student-specific onboarding guide** on first dashboard visit, similar to `WelcomeGuide` which already exists in `AlumniDashboard`.

---

## 12. Verdict

`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_STUDENT_TEST_ACCOUNT`

---

## 13. Next Step

Live Student UAT requires explicit approval and a safe approved student test account:

- `fc.test+student01@example.com`
- Role: `student`
- `approval_status`: `approved`
- `is_fully_approved`: `true`
- Profile: complete (degree, department, expected graduation year, avatar)

**Pre-live checklist:**
- [ ] Create test student account in Supabase Auth + `profiles` table
- [ ] Ensure profile has `degree_code`, `department_id`, `expected_graduation_year` set
- [ ] Log in and confirm redirect to `/dashboard` (not `/complete-profile`)
- [ ] Verify Navigation sidebar shows: Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages
- [ ] Walk through each lifecycle step (1-30) and compare against static predictions
- [ ] Attempt each denied action and confirm redirect to `/access-denied` or `/dashboard`
- [ ] Verify `/notifications` page renders without privilege escalation
- [ ] Test direct Supabase API calls from student session to confirm RLS enforcement
- [ ] Document any deviations from the static route matrix and lifecycle checklist

**Ready for Prompt 5: Alumni UAT static discovery?** YES — pending commit of this file.

---

*End of Student UAT — Static Discovery Phase.*
