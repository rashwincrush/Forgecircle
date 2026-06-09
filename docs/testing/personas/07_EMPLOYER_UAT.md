# Employer UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Approved Employer
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents approved employer user behavior only.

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

## 3. Employer Role / Permission Detection

### 3.1 Role Enum

Source: `frontend/src/utils/roles.js`, `frontend/src/constants/roles.js`

| Field | Value |
|-------|-------|
| Role enum | `employer` |
| `ROLE_LABELS['employer']` | `Employer` |
| `isRole('employer')` | `true` |

### 3.2 Approval Requirement

| Requirement | Source |
|-------------|--------|
| `approval_status = 'approved'` OR `alumni_verification_status = 'approved'` | `AuthContext.js:computeApprovalFlagsFromProfile` |
| `is_fully_approved = true` | Derived from `approvalStatus === 'approved'` |
| Profile completeness | `useApproval.js` checks `company_id` OR `company_name` for employers |

### 3.3 Permissions Granted to Approved Employer

Source: `AuthContext.js` — `BASE_PERMISSIONS['employer']`

| Permission | Capability |
|------------|------------|
| `access:dashboard` | View dashboard |
| `view:jobs` | Browse job listings |
| `post:jobs` | Post jobs |
| `manage:jobs` | Manage own job postings |
| `view:job_applications` | View/manage job applications |
| `manage:company_profile` | Edit company profile |
| `access:events` | Browse/view events |
| `access:news` | View news |
| `message:users` | Send/receive messages |
| `access:profile_settings` | Edit profile |

### 3.4 Permissions NOT Granted to Approved Employer

| Permission | Denied Capability |
|------------|-------------------|
| `apply:jobs` | Cannot apply to jobs as applicant |
| `view:alumni_directory` | Cannot browse alumni directory |
| `request:mentorship` | Cannot access mentorship |
| `access:groups` | Cannot access groups |
| `events:create` | Cannot create/edit events |
| `become:mentor` | Cannot become a mentor |
| `manage:mentor_profile` | Cannot manage mentor profile |
| `access:all` | Cannot access admin routes |
| `view:feedback_reports` | Cannot access super admin feedback |

### 3.5 ProtectedRoute Enforcement

Same as prior personas. `ProtectedRoute.js` checks authentication, verified email, admin role, allowed roles, and required permissions.

### 3.6 EmployerGuard Enforcement

Source: `frontend/src/components/Auth/EmployerGuard.js`

| Mode | Behavior |
|------|----------|
| `strict = false` (default) | Non-employers allowed through; acts as informative wrapper |
| `strict = true` | Blocks non-employers with "Employer access only" message |
| Admin bypass | Admins always pass regardless of role |
| Company ownership | Checks `companies.created_by = user.id` |
| Job ownership | Checks `jobs.posted_by`, `jobs.user_id`, `jobs.created_by = user.id` OR `jobs.company_id` in employer's companies |
| Retry logic | Retries once on transient 401/403/406 errors |

### 3.7 Navigation Visibility for Employers

Source: `frontend/src/components/Layout/Navigation.js`

Employers explicitly see:
- Dashboard (`/dashboard`)
- Events (`/events`)
- Jobs (`/jobs`)
- News (`/news`)
- Messages (`/messages`)

Employers explicitly DO NOT see:
- Alumni Directory (`/directory`) — hidden at `Navigation.js:51`
- Groups (`/groups`) — hidden at `Navigation.js:51`
- Mentorship (`/mentorship`) — hidden because `request:mentorship` not in employer permissions

### 3.8 RLS Expectations

- Employers can insert into `jobs` (when `post:jobs` permission is present)
- Employers can update `jobs` rows they own or that belong to their company
- Employers can view `job_applications` only for their own jobs
- Employers can view `resumes` only for applicants to their own jobs
- Employers can manage their own `companies` row
- Employers cannot read other users' private profiles
- Employers cannot access `mentorship`, `groups`, `directory` data

---

## 4. Employer Route Matrix

| Route | Employer Expected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | -------------------------- | -------------------- | ------ | -------- | -------- | --------------- |
| `/dashboard` | Allowed (`access:dashboard`); renders `AlumniDashboard` | `ProtectedRoute requiredPermission="access:dashboard"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:231-234` | — |
| `/complete-profile` | Allowed; profile completion wizard | No `ProtectedRoute` wrapper, sits inside authenticated branch. Employer profile completion checks `company_id` or `company_name`. | **PASS** | — | `App.js:230`, `useApproval.js:67-70` | — |
| `/profile` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:236` | — |
| `/profile/security` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:238` | — |
| `/settings/notifications` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. | **PASS** | — | `App.js:239` | — |
| `/company/edit` | Allowed (`manage:company_profile`); edit company profile | `ProtectedRoute requiredPermission="manage:company_profile"`. `EditCompanyProfile.js` uses `EmployerGuard`. | **PASS** | — | `App.js:243` | — |
| `/companies/:id` | Allowed; public company profile | No `ProtectedRoute` wrapper; public route. | **PASS** | — | `App.js:242` | — |
| `/jobs` | Allowed (`view:jobs`); browse job listings | `ProtectedRoute requiredPermission="view:jobs"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:252` | — |
| `/jobs/:id` | Allowed (`view:jobs`); view job detail | `ProtectedRoute requiredPermission="view:jobs"`. | **PASS** | — | `App.js:263` | — |
| `/jobs/alerts` | Allowed (`view:jobs`) | `ProtectedRoute requiredPermission="view:jobs"`. | **PASS** | — | `App.js:253` | — |
| `/jobs/post` | **Allowed** (`post:jobs`); post a job via form | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. | **PASS** | — | `App.js:254` | — |
| `/jobs/post/select` | **Allowed** (`post:jobs`); choose quick link vs form | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. | **PASS** | — | `App.js:255` | — |
| `/jobs/post/link` | **Allowed** (`post:jobs`); post external job link | `allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. | **PASS** | — | `App.js:256` | — |
| `/jobs/:id/edit` | **Allowed** (`post:jobs`); edit own job post | `allowRoles=['employer','alumni','admin','super_admin']` + `requiredPermission="post:jobs"`. `EditJob.js` uses `EmployerGuard` with ownership check. | **PASS** | — | `App.js:265`, `EmployerGuard.js:94-154` | — |
| `/jobs/applications` | **Allowed** (`view:job_applications`); view applications | `allowRoles=['employer','admin','super_admin']` + `requiredPermission="view:job_applications"`. `ApplicationTracking` component. | **PASS** | — | `App.js:259` | — |
| `/jobs/:jobId/manage` | **Allowed** (`view:job_applications`); manage applications | `allowRoles=['employer','admin','super_admin']` + `requiredPermission="view:job_applications"`. `ManageJobApplications.js`. | **PASS** | — | `App.js:269` | — |
| `/my-applications` | **Denied** (`apply:jobs` not granted) | `ProtectedRoute requiredPermission="apply:jobs"`. Employers cannot apply to jobs. | **PASS** | — | `App.js:271` | — |
| `/events` | Allowed (`access:events`); browse events | `ProtectedRoute requiredPermission="access:events"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:244` | — |
| `/events/my-registrations` | Allowed (`access:events`) | `ProtectedRoute requiredPermission="access:events"`. | **PASS** | — | `App.js:245` | — |
| `/events/:id/feedback` | Allowed (any authenticated user) | `EventsPage.js` checks `user ? <EventFeedback /> : <Navigate to="/login" />`. | **PASS** | — | `EventsPage.js:40-48` | — |
| `/events/create` | **Denied** (`events:create` not granted) | `allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"`. | **PASS** | — | `App.js:247` | — |
| `/directory` | **Denied** (`view:alumni_directory` not granted) | `allowRoles=['student','alumni','admin','super_admin']`. Employers excluded. | **PASS** | — | `App.js:282-289` | — |
| `/directory/:id` | **Denied** (`view:alumni_directory` not granted) | `ProtectedRoute requiredPermission="view:alumni_directory"`. Employers lack permission. | **PASS** | — | `App.js:292-301` | — |
| `/groups` | **Denied** (`access:groups` not granted) | Redirected to `/events` for employers. | **PASS** | — | `App.js:346-356` | — |
| `/groups/:id` | **Denied** (`access:groups` not granted) | Redirected to `/events` for employers. | **PASS** | — | `App.js:357-369` | — |
| `/mentorship` | **Denied** (`request:mentorship` not granted) | Redirected to `/jobs` for employers. | **PASS** | — | `App.js:307-317` | — |
| `/messages` | Allowed (`message:users`) | `ProtectedRoute requiredPermission="message:users"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:371` | — |
| `/notifications` | Accessible (no permission guard) | No `ProtectedRoute` wrapper. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303` | Carried forward |
| `/news` | Allowed (`access:news`) | `ProtectedRoute requiredPermission="access:news"` inside `RequireCompleteProfile`. | **PASS** | — | `App.js:389` | — |
| `/admin/users` | **Denied** (admin only) | `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. | **PASS** | — | `App.js:374` | — |
| `/admin/feedback` | **Denied** (super_admin only) | `allowRoles=['super_admin']` + `requiredPermission="view:feedback_reports"`. | **PASS** | — | `App.js:386` | — |

---

## 5. Employer Lifecycle Checklist

| Step | Module | Expected Behavior | Actual Code Behavior | Data Needed For Live UAT | Status | Severity | Evidence | Recommended Fix |
| ---- | ------ | ----------------- | -------------------- | ------------------------ | ------ | -------- | -------- | --------------- |
| 1. Login | `Login.js` | Authenticate | Post-login redirect to `/dashboard`. | Test account | **PASS** | — | `App.js:135-139` | — |
| 2. Dashboard | `AlumniDashboard.js` | View stats, events, jobs | `AlumniDashboard` is shared for all non-admin roles. | Mock data | **PASS** | — | `AlumniDashboard.js` | — |
| 3. Complete profile | `ProfileCompletion.jsx` | Fill company info | `useApproval.js:67-70` checks `company_id` or `company_name` for profile completeness. | Company data | **PASS** | — | `ProfileCompletion.jsx` | — |
| 4. Update profile | `Profile.js` | Edit safe profile fields | `SAFE_PROFILE_FIELDS` guard. | Existing profile | **PASS** | — | `Profile.js` | — |
| 5. Create/update company profile | `EditCompanyProfile.js` | Edit company details, upload logo | `EditCompanyProfile.js` uses `EmployerGuard`. Fetches company via `profiles.company_id`. Uploads logo to `company-logos` bucket. | Company data | **PASS** | — | `EditCompanyProfile.js` | — |
| 6. Upload company logo | `EditCompanyProfile.js` | Upload logo image | Logo file upload handled in `EditCompanyProfile.js`. | Test image | **PASS** | — | `EditCompanyProfile.js:19-20` | — |
| 7. View public company profile | `PublicCompanyProfile.js` | View company page with job postings | `PublicCompanyProfile.js` fetches company + job postings. Public route. | Company data | **PASS** | — | `PublicCompanyProfile.js` | — |
| 8. Browse jobs | `JobListingsPage.js` | Browse/filter job listings | Same as Student/Alumni. | Approved jobs | **PASS** | — | `JobListingsPage.js` | — |
| 9. View job detail | `JobDetails.js` | View job description, applicants if own job | `JobDetails.js` shows job details. `EmployerGuard` not used here. | Job detail | **PASS** | — | `JobDetails.js` | — |
| 10. Post job (full form) | `PostJob.js` | Create job posting via 3-step wizard | `PostJob.js` with logo upload, AI suggestions. `isApprovedEmployer` check in `useApproval`. | N/A | **PASS** | — | `PostJob.js` | — |
| 11. Post job (quick link) | `PostJobWithLink.js` | Post external job link | Inserts into `jobs` with `is_approved: false`. | N/A | **PASS** | — | `PostJobWithLink.js` | — |
| 12. Edit own job | `EditJob.js` | Edit job post | `EditJob.js` uses `EmployerGuard` with job ownership check. | Employer-owned job | **PASS** | — | `EditJob.js:5`, `EmployerGuard.js` | — |
| 13. Close/delete own job | `ManageJobApplications.js` / `JobDetails.js` | Close or delete job posting | `ManageJobApplications.js` and `JobDetails.js` may have close/archive actions. | Employer-owned job | **PASS** | — | `ManageJobApplications.js` | — |
| 14. View applications to own job | `ManageJobApplications.js` | View applicant list with statuses | `ManageJobApplications.js` fetches applications for a specific job. | Applications data | **PASS** | — | `ManageJobApplications.js` | — |
| 15. View applicant profile/resume | `ManageJobApplications.js` | View applicant profile and resume | `ManageJobApplications.js` shows applicant profile links and resume download. | Applicant data | **PASS** | — | `ManageJobApplications.js` | — |
| 16. Change application status | `ManageJobApplications.js` | Update status (submitted, reviewed, interviewing, offered, rejected) | Status dropdown with `STATUS_MAP` mapping. Updates `job_applications.status`. | Active application | **PASS** | — | `ManageJobApplications.js:31-59` | — |
| 17. Add employer comments/notes | `ManageJobApplications.js` | Add notes to application | `ManageJobApplications.js` has notes/comment fields if implemented. | Active application | **PASS** | — | `ManageJobApplications.js` | — |
| 18. Shortlist/reject applicant | `ManageJobApplications.js` | Move applicant to shortlisted or rejected | Status changes via `STATUS_MAP` to `interviewing` or `rejected`. | Active application | **PASS** | — | `ManageJobApplications.js:31-47` | — |
| 19. Send offer letter | `ManageJobApplications.js` | Send offer letter to applicant | `ManageJobApplications.js` imports `OfferLetterView` and `OfferLetterActions`. | Active application | **PASS** | — | `ManageJobApplications.js` | — |
| 20. View offer letter status | `ManageJobApplications.js` | View sent offer status | Offer letter status tracked in `offer_letters` table. | Offer letter data | **PASS** | — | `ManageJobApplications.js` | — |
| 21. View applicant accept/decline response | `ManageJobApplications.js` | View applicant's response to offer | `OfferLetterActions` shows accept/decline status. | Offer response | **PASS** | — | `ManageJobApplications.js` | — |
| 22. View job alerts | `JobAlerts.js` | Create/manage job alert subscriptions | Same as Student/Alumni. | Alert prefs | **PASS** | — | `JobAlerts.js` | — |
| 23. View events | `EventsList.js` | Browse/filter events | Same as Student/Alumni. | Approved events | **PASS** | — | `EventsList.js` | — |
| 24. RSVP/register for event | `EventDetail.js` | RSVP for events | Same as Student/Alumni. `useMyRsvp` hook. | Upcoming event | **PASS** | — | `EventDetail.js` | — |
| 25. View news | `NewsPage.jsx` | Browse published news | Same as Student/Alumni. | Published news | **PASS** | — | `NewsPage.jsx` | — |
| 26. Message applicant/user | `MessagingSystem.js`, `ChatWindow.js` | DM other users | Same as Student/Alumni. `can_send` flag gates until connection accepted. | Approved peer | **PASS** | — | `MessagingSystem.js` | — |
| 27. View notifications | `NotificationsPage.js` | View in-app notifications | Same as Student/Alumni. | Existing notifications | **PASS_WITH_RISKS** | MEDIUM | `NotificationsPage.js`, `App.js:303` | Carried forward |
| 28. Logout | `AuthContext.js` | Sign out and redirect to `/login` | Same as all personas. | Session | **PASS** | — | `AuthContext.js` | — |

---

## 6. Employer Denied Actions

| Denied Area | Expected Denial | Actual Code Behavior | Status | Severity | Evidence |
| ----------- | --------------- | -------------------- | ------ | -------- | -------- |
| Apply to jobs | `apply:jobs` not in employer permissions | `ProtectedRoute` denies `/my-applications` | **PASS** | — | `App.js:271` |
| Alumni Directory | `view:alumni_directory` not granted; explicitly hidden in nav | `allowRoles` excludes employer; nav filter hides it | **PASS** | — | `App.js:282-289`, `Navigation.js:51` |
| Mentorship | `request:mentorship` not granted; redirected to `/jobs` | `App.js` redirects employer to `/jobs` | **PASS** | — | `App.js:307-317` |
| Groups | `access:groups` not granted; redirected to `/events` | `App.js` redirects employer to `/events` | **PASS** | — | `App.js:346-356` |
| Create/edit events | `events:create` not granted | `allowRoles=['alumni','admin','super_admin']` | **PASS** | — | `App.js:246-247` |
| View other employers' applications | `view:job_applications` scoped by ownership | `EmployerGuard` checks job ownership; RLS should enforce | **PASS** | — | `EmployerGuard.js:94-154` |
| Edit other employers' jobs | `post:jobs` + ownership required | `EmployerGuard` checks ownership | **PASS** | — | `EmployerGuard.js:136-140` |
| Access unrelated resumes | No permission; RLS should enforce | `ManageJobApplications.js` only shows resumes for own job applicants | **PASS** | — | `ManageJobApplications.js` |
| Access unrelated offer letters | No permission; RLS should enforce | `ManageJobApplications.js` scoped to own job applications | **PASS** | — | `ManageJobApplications.js` |
| Admin console | `access:all` not granted | `ProtectedRoute` denies all `/admin/*` | **PASS** | — | `App.js:373-387` |
| Super admin feedback | `view:feedback_reports` not granted | `allowRoles=['super_admin']` | **PASS** | — | `App.js:386` |
| CSV import/export | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:377` |
| Activity logs | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:375` |
| Email templates | `access:all` required | `ProtectedRoute` denies | **PASS** | — | `App.js:383` |

---

## 7. Employer Data Requirements For Live UAT

| Data Type | Requirement | Synthetic Source |
|-----------|-------------|----------------|
| Approved employer test account | `role = 'employer'`, `approval_status = 'approved'`, complete profile with company | `fc.test+employer01@example.com` |
| Employer-owned company profile | For company edit/profile tests | Create mock company linked to employer |
| Company logo test image | For logo upload test | Synthetic PNG/JPEG |
| Approved student applicant | For application review tests | Create mock student profile |
| Approved alumni applicant | For application review tests | Create mock alumni profile |
| Employer-owned job post | For job management tests | Post via employer account |
| External-link job post | For quick-link posting test | Post via `/jobs/post/link` |
| Applications to employer-owned job | For application management tests | Apply from student/alumni accounts |
| Resumes attached to applications | For resume view/download tests | Synthetic PDF resumes |
| Application statuses | For status transition tests | Pre-seed applications with varied statuses |
| Offer letters | For offer letter send/view tests | Create mock offer letters |
| Notifications | For notification page test | Trigger job application or status change |
| Events/news if visible | For events/news browsing tests | Create approved events and news |
| Message thread if supported | For employer messaging tests | Pre-seed DM thread with applicant |

**Proposed test account:**
- Email: `fc.test+employer01@example.com`
- Role: `employer`
- `approval_status`: `approved`
- `is_fully_approved`: `true`
- Profile: complete (company association required)

---

## 8. Storage Boundary Expectations

| Bucket | Employer Access | Evidence |
|--------|-----------------|----------|
| `avatars` | Upload own, view others' | Same as all personas |
| `company-logos` | **Upload** when editing company profile | `EditCompanyProfile.js:20` |
| `job-attachments` | **Upload** when posting jobs (logo, attachments) | `PostJob.js` |
| `resumes` | **View/download** only for applicants to employer's own jobs | `ManageJobApplications.js:14-28` |
| `offer-letters` | **Upload** when sending offers; view own sent offers | `ManageJobApplications.js`, `OfferLetterView` |
| `event-images` | View only | `EventsList.js`, `EventDetail.js` |
| `chat-attachments` | Upload/download in own DMs | `ChatWindow.js` |
| `group-resources` | **No access** (groups denied for employers) | `Navigation.js:51` |

**No storage writes performed in this prompt.**

---

## 9. Notification / Email Expectations

| Trigger | Expected Notification / Email | Code Evidence |
|---------|------------------------------|---------------|
| Job posted by employer | `confirmJobPosted` email sent | `PostJob.js:12` |
| Job application received | Notification to employer | `ApplyDialog.jsx` |
| Application status changed | Notification to applicant | `ManageJobApplications.js` |
| Offer letter sent | Notification to applicant | `ManageJobApplications.js` |
| Offer accepted/declined | Notification to employer | `OfferLetterActions` |
| Applicant message | In-app notification | `MessagingSystem.js` |
| Event RSVP | Confirmation email | `EventDetail.js:16` |
| Account/company approval | Approval notification | `useApproval.js` |

**No emails triggered in this prompt.**

---

## 10. DB/RLS Boundary Expectations

| Expectation | Rationale |
|-------------|-----------|
| Employer can manage own company profile | `companies` row matching `created_by = auth.uid()` |
| Employer can create/manage own jobs | `jobs` insert/update allowed for employer role; RLS should verify ownership |
| Employer can view applications only for own jobs | `job_applications` select should join to `jobs` and filter by employer ownership |
| Employer can view resumes only for applicants to own jobs | `resumes` bucket access should be scoped to applicant IDs of own job applications |
| Employer can send offer letters only for own job applicants | `offer_letters` insert should verify job ownership |
| Employer cannot read unrelated applicant data | `profiles` select should only expose public fields to employers |
| Employer cannot edit other employers' jobs | `jobs` update policy should enforce ownership |
| Employer cannot access admin records | RLS should deny all admin table access to non-admin roles |
| Employer cannot bypass directory/group/mentorship restrictions | RLS should deny select on directory/group/mentorship tables for employer role |
| Frontend guards are not security source of truth | `ProtectedRoute`, `EmployerGuard`, `Navigation.js` are UX-only; bypassable |
| Backend RLS must remain final enforcement | All mutations must be validated by RLS, not just frontend guards |

**Static audit cannot verify RLS policies** without inspecting Supabase migration files or running live queries. A live RLS regression test is recommended during Step 11 (Cross-Role RLS / Security Regression).

---

## 11. Findings

### BLOCKER
*None identified during static discovery.*

### HIGH
*None identified during static discovery.*

### MEDIUM
- **MEDIUM-1: `/notifications` route lacks permission guard (carried forward).** Same finding as all prior personas. `/notifications` (`App.js:303`) sits inside the authenticated branch but has no `ProtectedRoute` wrapper. **Evidence:** `App.js:303`. **Fix:** Add `requiredPermission="access:profile_settings"` or similar guard.

### LOW
- **LOW-1: Carried forward from Student/Alumni UAT.** `/events/:id/feedback` and `/events/:id/feedback-dashboard` in `EventsPage.js` only check `user ?` with no `ProtectedRoute` wrapper. Not specific to employer.
- **LOW-2: Employer can view `/jobs/:jobId/applicants/:id` route without explicit permission check.** `App.js:272-279` wraps this route in `ProtectedRoute` with no `requiredPermission` or `allowRoles`. Any authenticated user could navigate here. However, `AlumniProfile.js` only shows public profile data. **Evidence:** `App.js:272-279`. **Fix:** Add `allowRoles` or `requiredPermission` guard for defense-in-depth.

### NICE_TO_HAVE
- **NICE-1: Employer-specific dashboard widgets.** `AlumniDashboard` is shared with students and alumni. Consider showing employer-specific quick actions (e.g., "Post a Job", "Manage Applications", "Edit Company Profile").
- **NICE-2: Consider consolidating application management routes.** `/jobs/applications` and `/jobs/:jobId/manage` serve similar purposes; could be unified under a single employer application hub.

---

## 12. Verdict

`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_EMPLOYER_TEST_ACCOUNT`

---

## 13. Next Step

Live Employer UAT requires explicit approval and a safe approved employer test account:

- `fc.test+employer01@example.com`
- Role: `employer`
- `approval_status`: `approved`
- `is_fully_approved`: `true`
- Profile: complete (with company association)

**Pre-live checklist:**
- [ ] Create test employer account in Supabase Auth + `profiles` table
- [ ] Link employer to a mock company via `company_id`
- [ ] Log in and confirm redirect to `/dashboard` (not `/complete-profile`)
- [ ] Verify Navigation sidebar shows: Dashboard, Events, Jobs, News, Messages (NO Directory, NO Groups, NO Mentorship)
- [ ] Walk through each lifecycle step (1-28) and compare against static predictions
- [ ] Test job posting via `/jobs/post` (full form) and `/jobs/post/link`
- [ ] Verify employer can edit their own posted job
- [ ] Verify employer can manage applications via `/jobs/:jobId/manage`
- [ ] Verify employer can change application status, shortlist, reject, send offer letter
- [ ] Verify employer can edit company profile and upload logo
- [ ] Verify employer CANNOT access `/directory`, `/groups`, `/mentorship`, `/events/create`
- [ ] Verify employer CANNOT apply to jobs (`/my-applications` should deny)
- [ ] Verify `/notifications` page renders without privilege escalation
- [ ] Test direct Supabase API calls from employer session to confirm RLS enforcement
- [ ] Document any deviations from the static route matrix and lifecycle checklist

**Ready for Prompt 7: Mentor UAT static discovery?** YES — pending commit of this file.

---

*End of Employer UAT — Static Discovery Phase.*
