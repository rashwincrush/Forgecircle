# Alumni UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Approved Alumni
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents approved alumni user behavior only.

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

## 3. Alumni Role / Permission Detection

### 3.1 Role Enum

Source: `frontend/src/utils/roles.js`, `frontend/src/constants/roles.js`

| Field | Value |
|-------|-------|
| Role enum | `alumni` |
| `ROLE_LABELS['alumni']` | `Alumni` |
| `isRole('alumni')` | `true` |

### 3.2 Approval Requirement

| Requirement | Source |
|-------------|--------|
| `approval_status = 'approved'` OR `alumni_verification_status = 'approved'` | `AuthContext.js:computeApprovalFlagsFromProfile` |
| `is_fully_approved = true` | Derived from `approvalStatus === 'approved'` |
| Profile completeness | `useApproval.js` checks `degree_code` AND `department_id` AND (`graduation_year != null` OR `expected_graduation_year != null`) |

### 3.3 Permissions Granted to Approved Alumni

Source: `AuthContext.js` — `BASE_PERMISSIONS['alumni']`

| Permission | Capability |
|------------|------------|
| `access:dashboard` | View dashboard |
| `view:jobs` | Browse job listings |
| `apply:jobs` | Apply to jobs |
| `post:jobs` | **Post jobs** (alumni + employer only) |
| `access:events` | Browse/view events |
| `events:create` | **Create/edit events** (alumni + admin + super_admin only) |
| `view:alumni_directory` | Browse alumni directory |
| `request:mentorship` | Request mentorship as mentee |
| `become:mentor` | **Apply to become a mentor** |
| `manage:mentor_profile` | **Manage mentor profile** |
| `manage:mentee_requests` | **Manage incoming mentee requests** |
| `chat:mentees` | **Chat with mentees** |
| `manage:mentoring_slots` | **Manage mentoring availability slots** |
| `access:groups` | Join/view groups |
| `access:news` | View news |
| `message:users` | Send/receive messages |
| `access:profile_settings` | Edit profile |

### 3.4 Permissions NOT Granted to Approved Alumni

| Permission | Denied Capability |
|------------|-------------------|
| `view:job_applications` | Cannot view/manage job applications (employer/admin only) |
| `manage:jobs` | Cannot manage employer job postings broadly |
| `manage:company_profile` | Cannot edit company profile (employer only) |
| `access:all` | Cannot access admin routes |
| `view:feedback_reports` | Cannot access super admin feedback |

### 3.5 ProtectedRoute Enforcement

Same as Student UAT. `ProtectedRoute.js` checks authentication, verified email, admin role, allowed roles, and required permissions.

### 3.6 RequireCompleteProfile Enforcement

Same as Student UAT. Alumni with incomplete profiles are redirected to `/complete-profile`.

### 3.7 RLS Expectations

Same as Student UAT, with these additions:
- Alumni can insert into `jobs` (when `post:jobs` permission is present)
- Alumni can insert into `events` (when `events:create` permission is present)
- Alumni can insert/update `mentors` row for their own profile
- Alumni cannot read other users' `job_applications` rows

---

## 4. Alumni Route Matrix

| Route | Alumni Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ------------------------ | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed (`access:dashboard`); renders `AlumniDashboard` | `ProtectedRoute requiredPermission="access:dashboard"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:231-234` | — |
| `/complete-profile` | Allowed; profile completion wizard | No `ProtectedRoute` wrapper, sits inside authenticated branch. | **PASS** | — | `App.js:230` | — |
| `/profile` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:236` | — |
| `/profile/security` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:238` | — |
| `/settings/notifications` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:239` | — |
| `/directory` | Allowed (`view:alumni_directory`) | `allowRoles=['student','alumni','admin','super_admin']`. | **PASS** | — | `App.js:282-289` | — |
| `/directory/:id` | Allowed (`view:alumni_directory`) | `ProtectedRoute requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:292-301` | — |
| `/profile/:userId` | Allowed (`view:alumni_directory`) | `ProtectedRoute requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:280` | — |
| `/jobs` | Allowed (`view:jobs`) | `ProtectedRoute requiredPermission="view:jobs"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:252` | — |
| `/jobs/:id` | Allowed (`view:jobs`); can view job detail and apply | `ProtectedRoute requiredPermission="view:jobs"`. `JobDetails.js` shows ApplyDialog. | **PASS** | — | `App.js:263` | — |
| `/jobs/alerts` | Allowed (`view:jobs`) | `ProtectedRoute requiredPermission="view:jobs"`. | **PASS** | — | `App.js:253` | — |
| `/my-applications` | Allowed (`apply:jobs`); track own applications | `ProtectedRoute requiredPermission="apply:jobs"`. | **PASS** | — | `App.js:271` | — |
| `/jobs/post` | **Allowed** (`post:jobs`); post a job via form | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. `PostJob.js` 3-step wizard. | **PASS** | — | `App.js:254` | — |
| `/jobs/post/select` | **Allowed** (`post:jobs`); choose quick link vs form | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. | **PASS** | — | `App.js:255` | — |
| `/jobs/post/link` | **Allowed** (`post:jobs`); post external job link | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. `PostJobWithLink.js` inserts into `jobs` with `is_approved: false`. | **PASS** | — | `App.js:256` | — |
| `/jobs/:id/edit` | **Allowed** (`post:jobs`); edit own job post | `allowRoles=['employer','alumni','admin','super_admin']` + `requiredPermission="post:jobs"`. **However, `EditJob.js` wraps with `EmployerGuard` which in strict mode blocks non-employers.** | **PASS_WITH_RISKS** | MEDIUM | `App.js:265`, `EditJob.js:5` | See MEDIUM-2 |
| `/jobs/applications` | **Denied** (`view:job_applications` not granted) | `allowRoles=['employer','admin','super_admin']`. Alumni cannot access. | **PASS** | — | `App.js:259` | — |
| `/jobs/:jobId/manage` | **Denied** (`view:job_applications` not granted) | `allowRoles=['employer','admin','super_admin']`. Alumni cannot manage applications. | **PASS** | — | `App.js:269` | — |
| `/events` | Allowed (`access:events`) | `ProtectedRoute requiredPermission="access:events"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:244` | — |
| `/events/my-registrations` | Allowed (`access:events`) | `ProtectedRoute requiredPermission="access:events"`. | **PASS** | — | `App.js:245` | — |
| `/events/:id/feedback` | Allowed (any authenticated user) | `EventsPage.js` checks `user ? <EventFeedback /> : <Navigate to="/login" />`. | **PASS** | — | `EventsPage.js:40-48` | — |
| `/events/create` | **Allowed** (`events:create`) | `allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"`. `CreateEvent.js` with `allowVolunteering` toggle. | **PASS** | — | `App.js:247` | — |
| `/events/edit/:id` | **Allowed** (`events:create`) | `allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"`. | **PASS** | — | `App.js:246` | — |
| `/groups` | Allowed (`access:groups`) | `allowRoles=['student','alumni','admin','super_admin']`. | **PASS** | — | `App.js:346-356` | — |
| `/groups/:id` | Allowed; view group detail, create posts if member | `GroupsPage.js` checks `user ? <GroupDetail />`. `canPostToGroup` requires membership. | **PASS** | — | `GroupsPage.js:38-47` | — |
| `/groups/:id/manage` | **Allowed** if group admin or site admin | `allowRoles=['alumni','admin','super_admin']` + `RequireGroupAdmin`. Alumni can manage groups they created. | **PASS** | — | `App.js:357-369` | — |
| `/mentorship` | Allowed (`request:mentorship`) | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="request:mentorship"`. | **PASS** | — | `App.js:307-317` | — |
| `/mentorship/info` | Allowed (`request:mentorship`) | Same guard as `/mentorship`. | **PASS** | — | `App.js:320-329` | — |
| `/mentorship/mentor/:id` | Allowed (`view:alumni_directory`); view mentor profile | `allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. | **PASS** | — | `App.js:343` | — |
| `/messages` | Allowed (`message:users`) | `ProtectedRoute requiredPermission="message:users"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:371` | — |
| `/notifications` | Accessible (no permission guard) | No `ProtectedRoute` wrapper. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303` | Carried forward from Student UAT |
| `/news` | Allowed (`access:news`) | `ProtectedRoute requiredPermission="access:news"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:389` | — |
| `/company/edit` | **Denied** (`manage:company_profile` not granted) | `ProtectedRoute requiredPermission="manage:company_profile"`. | **PASS** | — | `App.js:243` | — |
| `/admin/users` | **Denied** (admin only) | `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. | **PASS** | — | `App.js:374` | — |
| `/admin/feedback` | **Denied** (super_admin only) | `allowRoles=['super_admin']` + `requiredPermission="view:feedback_reports"`. | **PASS** | — | `App.js:386` | — |

---

## 5. Alumni Lifecycle Checklist

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| 1. Login | `Login.js` | Authenticate | Same as Student. Post-login redirect to `/dashboard`. | Test account | **PASS** | — | `App.js:135-139` | — |
| 2. Dashboard | `AlumniDashboard.js` | View stats, connections, events, jobs | Same as Student. `AlumniDashboard` is shared for all non-admin roles. | Mock data | **PASS** | — | `AlumniDashboard.js` | — |
| 3. Complete profile | `ProfileCompletion.jsx` | Fill degree, department, graduation year, avatar | Same as Student but checks `graduation_year` OR `expected_graduation_year` for alumni. | Degree/dept data | **PASS** | — | `ProfileCompletion.jsx`, `useApproval.js:80-83` | — |
| 4. Update profile | `Profile.js` | Edit safe profile fields | Same as Student. `SAFE_PROFILE_FIELDS` guard. | Existing profile | **PASS** | — | `Profile.js` | — |
| 5. Upload avatar | `AvatarService` | Upload to `avatars` bucket | Same as Student. | Test image | **PASS** | — | `services/avatar.js` | — |
| 6. Browse directory | `AlumniDirectory.js` | Search/filter alumni | Same as Student. | Approved alumni profiles | **PASS** | — | `AlumniDirectory.js` | — |
| 7. View profile detail | `AlumniProfile.js` | View public profile with connection CTA | Same as Student. `ConnectionCTA` for requests. `MentorContactPanel` if mentor. | Public profile | **PASS** | — | `AlumniProfile.js` | — |
| 8. Send connection request | `ConnectionCTA` | Send request | Same as Student. `useConnectionRel` tracks state. | Peer profile | **PASS** | — | `AlumniProfile.js:11,51` | — |
| 9. Receive/respond to request | `NotificationsPage.js` | View incoming requests, accept/decline | `NotificationsPage.js` shows incoming connection requests. | Incoming request | **PASS** | — | `NotificationsPage.js` | — |
| 10. View jobs | `JobListingsPage.js` | Browse/filter jobs | Same as Student. | Approved jobs | **PASS** | — | `JobListingsPage.js` | — |
| 11. View job detail | `JobDetails.js` | View job, apply or view external link | Same as Student. `ApplyDialog` for in-app applications. | Job detail | **PASS** | — | `JobDetails.js` | — |
| 12. Upload resume | `ApplyDialog.jsx`, `ResumeUploadForm.js` | Upload resume | Same as Student. 3MB limit to `resumes` bucket. | Test PDF | **PASS** | — | `ApplyDialog.jsx:19` | — |
| 13. Apply to job | `ApplyDialog.jsx` | Submit application | Same as Student. Inserts into `job_applications`. | Active job | **PASS** | — | `ApplyDialog.jsx` | — |
| 14. Track applications | `JobApplicationStatus.js` | View own application statuses | Same as Student. Shows offer letters, withdrawal. | Submitted apps | **PASS** | — | `JobApplicationStatus.js` | — |
| 15. View offer letter | `OfferLetterView` (in `JobApplicationStatus.js`) | View received offer letter | `JobApplicationStatus.js:12` imports `OfferLetterView`. Offer letters from `offer-letters` bucket. | Offer letter data | **PASS** | — | `JobApplicationStatus.js` | — |
| 16. Accept/decline offer | `OfferLetterActions` (in `JobApplicationStatus.js`) | Accept or decline offer | `OfferLetterActions` component handles accept/decline. | Received offer | **PASS** | — | `JobApplicationStatus.js:10` | — |
| 17. View job alerts | `JobAlerts.js` | Create/manage job alert subscriptions | Same as Student. | Alert prefs | **PASS** | — | `JobAlerts.js` | — |
| 18. Post job | `PostJob.js` | Create job posting via 3-step wizard | `PostJob.js` 3-step form. Uploads logo to `job-attachments`. Calls `confirmJobPosted` email. Calls `callJobPostAI` for AI suggestions. | N/A | **PASS** | — | `PostJob.js` | — |
| 19. Post job (quick link) | `PostJobWithLink.js` | Post external job link | Inserts into `jobs` with `is_approved: false`, `application_url`, minimal description. | N/A | **PASS** | — | `PostJobWithLink.js` | — |
| 20. Edit/manage own job | `EditJob.js` | Edit own job post | `EditJob.js` imports `EmployerGuard`. **If `strict` is passed, alumni may be blocked even though route allows them.** | Alumni-owned job | **PASS_WITH_RISKS** | MEDIUM | `EditJob.js:5`, `EmployerGuard.js:50-55` | See MEDIUM-2 |
| 21. View applications to own alumni-posted job | — | Should be able to view applications to own job | `App.js:259` restricts `/jobs/applications` to `employer/admin/super_admin` only. Alumni cannot access. | Alumni-owned job with applicants | **DENIED_BY_ROUTE** | MEDIUM | `App.js:259`, `App.js:269` | See MEDIUM-3 |
| 22. View events | `EventsList.js` | Browse/filter events | Same as Student. | Approved events | **PASS** | — | `EventsList.js` | — |
| 23. RSVP/register | `EventDetail.js` | RSVP for events | Same as Student. `useMyRsvp` hook. | Upcoming event | **PASS** | — | `EventDetail.js` | — |
| 24. View my registrations | `MyRegistrationsList.js` | View RSVP'd events | Same as Student. | User RSVPs | **PASS** | — | `MyRegistrationsList.js` | — |
| 25. Volunteer for event | `EventDetail.js` | Mark volunteer interest in RSVP | `EventDetail.js:124-140` `upsertVolunteerRecord` updates `event_rsvps.wants_to_volunteer`. Toggle in RSVP flow. | Event with `allowVolunteering=true` | **PASS** | — | `EventDetail.js:55-57,124-140` | — |
| 26. Create event | `CreateEvent.js` | Create new event | `CreateEvent.js` with `allowVolunteering` toggle. Uploads image to `event-images`. Auto-fills organizer from profile. | N/A | **PASS** | — | `CreateEvent.js` | — |
| 27. Edit own/admin-allowed event | `EditEvent.js` | Edit existing event | `allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"`. | Alumni-created event | **PASS** | — | `App.js:246` | — |
| 28. Submit event feedback | `EventFeedback.js` | Rate/comment on past attended event | Same as Student. Checks attendance eligibility. | Past attended event | **PASS** | — | `EventFeedback.js` | — |
| 29. Join/view groups | `GroupsList.js`, `GroupDetail.js` | Browse, join, view groups | Same as Student. Alumni can create groups. | Approved groups | **PASS** | — | `GroupsList.js`, `GroupDetail.js` | — |
| 30. Create group posts | `GroupDetail.js` | Create posts in joined groups | `createGroupPost` for members. `canPostToGroup` checks membership. | Group membership | **PASS** | — | `GroupDetail.js` | — |
| 31. Comment on posts | `CommentsThread` | Comment on group posts | Same as Student. | Group posts | **PASS** | — | `GroupDetail.js` | — |
| 32. Vote in polls | `GroupPollsTab` | Vote in group polls | Same as Student. | Active polls | **PASS** | — | `GroupDetail.js` | — |
| 33. Upload/download resources | `GroupResourcesTab` | Access group files | Same as Student. `group-resources` bucket. | Group resources | **PASS** | — | `GroupDetail.js` | — |
| 34. Manage group (if creator/admin) | `GroupDetail.js`, `/groups/:id/manage` | Manage group settings, members, approve requests | `RequireGroupAdmin` checks `canManageGroup` (`isSiteAdmin || isCreator || isGroupAdmin`). Alumni who created a group can manage it. | Alumni-created group | **PASS** | — | `App.js:363-369`, `acl.js:19-20` | — |
| 35. Request mentorship | `MentorshipHub` (in `MentorshipLayout.jsx`) | Request mentor | Same as Student. | Approved mentors | **PASS** | — | `MentorshipLayout.jsx` | — |
| 36. Apply/become mentor | `MentorRegistrationForm.js` | Register as mentor | `MentorRegistrationForm.js` collects expertise, capacity, preferences, statement. Checks `getMyMentorProfile`. `useMentorshipRoleContext` provides `isStudent` flag. | N/A | **PASS** | — | `MentorRegistrationForm.js` | — |
| 37. Manage mentor profile | `MentorshipDashboard.js` | Manage mentor profile/availability | `MentorshipDashboard.js` checks `mentors.status === 'approved'`. Redirects unapproved mentors to `/mentorship`. Shows `SessionScheduler`, `SessionsCalendar`. | Approved mentor profile | **PASS** | — | `MentorshipDashboard.js:16-35` | — |
| 38. Add/edit availability | `SessionScheduler` | Schedule mentoring sessions | `SessionScheduler` component in `MentorshipDashboard`. | Approved mentor | **PASS** | — | `MentorshipDashboard.js:5` | — |
| 39. Receive/respond to mentee requests | `MentorshipHub` / dashboard | Handle incoming requests | `MentorshipDashboard` and hub UI handle request management. `manage:mentee_requests` permission present. | Incoming mentee requests | **PASS** | — | `AuthContext.js:84-90` | — |
| 40. Schedule mentorship session | `SessionScheduler`, `SessionsCalendar` | Set up sessions with mentees | Components present in `MentorshipDashboard`. | Active mentorship relationship | **PASS** | — | `MentorshipDashboard.js` | — |
| 41. Send/receive messages | `MessagingSystem.js`, `ChatWindow.js` | DM other users | Same as Student. `can_send` flag gates until connection accepted. | Approved peer | **PASS** | — | `MessagingSystem.js`, `ChatWindow.js` | — |
| 42. View notifications | `NotificationsPage.js` | View in-app notifications + connection requests | Same as Student. | Existing notifications | **PASS_WITH_RISKS** | MEDIUM | `NotificationsPage.js`, `App.js:303` | Carried forward |
| 43. View news | `NewsPage.jsx` | Browse published news | Same as Student. | Published news | **PASS** | — | `NewsPage.jsx` | — |
| 44. Logout | `AuthContext.js` | Sign out and redirect to `/login` | Same as Student. | Session | **PASS** | — | `AuthContext.js` | — |

---

## 6. Alumni Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| Admin console | `access:all` not in alumni permissions | `ProtectedRoute` denies all `/admin/*` | **PASS** | — | `App.js:373-387` |
| Super admin feedback | `view:feedback_reports` not granted | `allowRoles=['super_admin']` | **PASS** | — | `App.js:386` |
| Admin user management | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:374` |
| Admin activity logs | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:375` |
| CSV import/export | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:377` |
| Email templates | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:383` |
| Global analytics/settings | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:373-387` |
| Company profile edit | `manage:company_profile` not granted | `ProtectedRoute` denies | **PASS** | — | `App.js:243` |
| View other employer's applications | `view:job_applications` not granted | `allowRoles=['employer','admin','super_admin']` | **PASS** | — | `App.js:259` |
| View other users' private resumes | No permission; RLS should enforce | `ResumeUploadForm.js` only fetches own `resume_profiles` row | **PASS** | — | `ResumeUploadForm.js:46-50` |
| Access unrelated offer letters | No permission; RLS should enforce | `JobApplicationStatus.js` only fetches `applicant_id = user.id` | **PASS** | — | `JobApplicationStatus.js:47-58` |
| Access unrelated private group resources | Group membership required | `GroupResourcesTab` requires group membership | **PASS** | — | `GroupDetail.js` |
| Access unrelated mentorship sessions | Relationship-based access | `useMentorshipSummary` filters by `mentor_id` or `mentee_id` | **PASS** | — | `MentorProfile.js:40-48` |

---

## 7. Alumni Data Requirements For Live UAT

| Data Type | Requirement | Synthetic Source |
|-----------|-------------|----------------|
| Approved alumni test account | `role = 'alumni'`, `approval_status = 'approved'`, complete profile | `fc.test+alumni01@example.com` |
| Approved student profile | For directory, connection requests | Create 1-2 mock student profiles |
| Approved alumni peer profile | For directory, connection requests | Create 2-3 mock alumni profiles |
| Approved employer/company | For job postings and applications | Create 1 mock employer + company |
| Jobs approved and visible | For browsing and application | Create 3-5 mock job postings |
| Alumni-owned job post | For testing alumni job posting capability | Post via alumni account |
| Job application by alumni | For tracking applications | Apply to existing job |
| Offer letter addressed to alumni applicant | For offer letter acceptance test | Create mock offer letter in `offer-letters` bucket |
| Upcoming events | For RSVP and browsing | Create 2-3 upcoming events |
| Past attended event | For feedback submission | RSVP alumni to past event |
| Volunteer-enabled event | For volunteer flow test | Create event with `allowVolunteering=true` |
| Groups with content | For join/post/comment/poll/resource tests | Create 2 groups with content |
| Mentor profiles | For mentorship request | Create 2 approved mentor profiles |
| Alumni mentor application | For become-mentor flow | Submit mentor registration from alumni account |
| Conversations/messages | For messaging test | Pre-seed DM thread with peer |
| Notifications | For notification page test | Trigger event RSVP or connection request |
| News posts | For news feed test | Create 2-3 published news articles |

**Proposed test account:**
- Email: `fc.test+alumni01@example.com`
- Role: `alumni`
- `approval_status`: `approved`
- `is_fully_approved`: `true`
- Profile: complete (degree, department, graduation year, avatar)

---

## 8. Storage Boundary Expectations

| Bucket | Alumni Access | Evidence |
|--------|--------------|----------|
| `avatars` | Upload own, view others' | Same as Student |
| `resumes` | Upload during job application | Same as Student |
| `job-attachments` | **Upload** when posting jobs (logo, attachments) | `PostJob.js:51` (`logoFile`) |
| `event-images` | **Upload** when creating events (cover image) | `CreateEvent.js:65` (`image`), `saveEventImage.js` |
| `group-resources` | Upload/download if group member/admin | Same as Student |
| `offer-letters` | View only if recipient applicant | Same as Student |
| `chat-attachments` | Upload/download in own DMs | Same as Student |
| `company-logos` | View only (employer-managed) | `JobDetails.js` |

**No storage writes performed in this prompt.**

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification / Email | Code Evidence |
|---------|------------------------------|---------------|
| Connection request/accept | In-app notification | Same as Student |
| Job application submitted | In-app notification to applicant + employer | `ApplyDialog.jsx` |
| Job application status changed | In-app notification to applicant | `JobApplicationStatus.js` |
| **Job posted by alumni** | `confirmJobPosted` email sent | `PostJob.js:12` |
| **Offer letter received** | In-app notification to applicant | `JobApplicationStatus.js:12` |
| **Offer accepted/declined** | Notification to employer | `OfferLetterActions` |
| Event RSVP | Confirmation email | `EventDetail.js:16` |
| Event volunteer action | `wants_to_volunteer` updated in RSVP | `EventDetail.js:124-140` |
| Event feedback | Notification to organizer | `EventDetail.js:17` |
| Group post/comment/poll/resource | In-app notifications to members | `GroupDetail.js` |
| **Mentor request/session** | Notifications to mentor/mentee | `MentorProfile.js:52-80`, `MentorshipDashboard.js` |
| **Mentor profile approved** | Notification to alumni mentor | `MentorshipDashboard.js:16-35` checks status |
| Messages | In-app / real-time | `MessagingSystem.js` |

**No emails triggered in this prompt.**

---

## 10. DB/RLS Boundary Expectations

| Expectation | Rationale |
|-------------|-----------|
| Alumni can read allowed public/approved data | Same as Student |
| Alumni can manage own profile | Same as Student |
| Alumni can manage own job applications | Same as Student |
| **Alumni can post/manage own jobs** | `jobs` insert should allow alumni with `post:jobs` permission; update should allow job owner |
| **Alumni can create/manage own events** | `events` insert/update should allow alumni with `events:create` permission |
| **Alumni can manage own mentor profile** | `mentors` insert/update should allow alumni applicant; only approved mentors get full access |
| Alumni cannot manage admin records | Same as Student |
| Alumni cannot see other users' private data | Same as Student |
| Alumni cannot access unrelated offer letters/resumes | Same as Student |
| Alumni cannot bypass group membership/resource restrictions | Same as Student |
| Frontend guards are not security source of truth | Same as Student |
| Backend RLS must remain final enforcement | All mutations must be validated by RLS, not just frontend `hasPermission` |

**Static audit cannot verify RLS policies** without inspecting Supabase migration files or running live queries. A live RLS regression test is recommended during Step 11 (Cross-Role RLS / Security Regression).

---

## 11. Findings

### BLOCKER
*None identified during static discovery.*

### HIGH
*None identified during static discovery.*

### MEDIUM
- **MEDIUM-2: `EditJob.js` uses `EmployerGuard` which may block alumni from editing their own job posts despite route-level permission.** `App.js:265` explicitly allows alumni (`allowRoles=['employer','alumni','admin','super_admin']`) with `requiredPermission="post:jobs"` to access `/jobs/:id/edit`. However, `EditJob.js` imports and uses `EmployerGuard` (`EditJob.js:5`). In `EmployerGuard.js:50-55`, if `strict` is passed and the user is not an employer, access is denied. **If `EditJob` passes `strict` to `EmployerGuard`, alumni who posted a job would be blocked from editing it.** This creates a discrepancy between the route guard and the component guard. **Evidence:** `App.js:265`, `EditJob.js:5`, `EmployerGuard.js:50-55`. **Fix:** Either remove `EmployerGuard` from `EditJob` and rely on route-level guards + ownership check within the component, or update `EmployerGuard` to also allow alumni who own the job.

- **MEDIUM-3: Alumni cannot view applications to their own posted jobs.** `App.js:259` restricts `/jobs/applications` to `allowRoles=['employer','admin','super_admin']` only. Alumni are explicitly excluded. Even though alumni can post jobs via `/jobs/post`, they have no route to view who applied to those jobs. This is a functional gap: an alumni who posts a job cannot manage or view its applications. **Evidence:** `App.js:259`, `App.js:269`. **Fix:** Either (a) add `alumni` to `allowRoles` for `/jobs/applications` and `/jobs/:jobId/manage` with backend RLS filtering by job owner, or (b) create a separate `/my-job-applications` route scoped to jobs posted by the current alumni user.

### LOW
- **LOW-1: Carried forward from Student UAT.** `/events/:id/feedback` and `/events/:id/feedback-dashboard` in `EventsPage.js` only check `user ?` with no `ProtectedRoute` wrapper. `EventFeedback.js` does its own eligibility check. Not specific to alumni.

### NICE_TO_HAVE
- **NICE-1: Alumni-specific dashboard widgets.** `AlumniDashboard` is shared with students and employers. Consider showing alumni-specific quick actions (e.g., "Post a Job", "Create an Event", "Become a Mentor") for approved alumni.
- **NICE-2: Consider consolidating `/jobs/applications` and `/jobs/:jobId/manage` access rules.** The current dual-route setup (one for application tracking as applicant, one for managing applications as employer) could be unified with ownership-based scoping.

---

## 12. Verdict

`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_ALUMNI_TEST_ACCOUNT`

---

## 13. Next Step

Live Alumni UAT requires explicit approval and a safe approved alumni test account:

- `fc.test+alumni01@example.com`
- Role: `alumni`
- `approval_status`: `approved`
- `is_fully_approved`: `true`
- Profile: complete (degree, department, graduation year, avatar)

**Pre-live checklist:**
- [ ] Create test alumni account in Supabase Auth + `profiles` table
- [ ] Ensure profile has `degree_code`, `department_id`, `graduation_year` set
- [ ] Log in and confirm redirect to `/dashboard` (not `/complete-profile`)
- [ ] Verify Navigation sidebar shows: Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages
- [ ] Walk through each lifecycle step (1-44) and compare against static predictions
- [ ] Specifically test alumni job posting via `/jobs/post` and `/jobs/post/link`
- [ ] Verify alumni can edit their own posted job (or confirm MEDIUM-2)
- [ ] Verify alumni can create an event via `/events/create`
- [ ] Verify alumni can manage a group they created via `/groups/:id/manage`
- [ ] Test mentor registration flow and verify `MentorshipDashboard` access after mentor approval
- [ ] Attempt each denied action and confirm redirect to `/access-denied` or `/dashboard`
- [ ] Verify `/notifications` page renders without privilege escalation
- [ ] Test direct Supabase API calls from alumni session to confirm RLS enforcement
- [ ] Document any deviations from the static route matrix and lifecycle checklist

**Ready for Prompt 6: Employer UAT static discovery?** YES — pending commit of this file.

---

*End of Alumni UAT — Static Discovery Phase.*

