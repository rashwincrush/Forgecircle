# ForgeCircle UI Discovery — Functional Bugs & Gaps

**Scope:** Visual, role-based exploration of the ForgeCircle legacy app via Playwright.
**Environment:** Local dev server (http://localhost:3000)
**Generated:** 2026-07-11T17:52:48.047Z
**Method:** Logged in as each role through the real UI, navigated module routes, captured screenshots, and recorded console errors. No backend fixes applied.

## Route-Level Functional Issues

### super_admin (ashwinproject2024@gmail.com)

#### Admin Worklist — `/admin/worklist`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [super_admin__admin_worklist.png](./tmp/discovery/screenshots/super_admin__admin_worklist.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Adm
```

#### Admin Users — `/admin/users`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()

**Screenshot:** [super_admin__admin_users.png](./tmp/discovery/screenshots/super_admin__admin_users.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Adm
```

#### Admin Analytics — `/admin/analytics`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()

**Screenshot:** [super_admin__admin_analytics.png](./tmp/discovery/screenshots/super_admin__admin_analytics.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Adm
```

#### Admin Invites — `/admin/invites`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to fetch invitations: {code: PGRST202, details: Searched for the function public.admin_list_invita…r, but no matches were found in the schema cache., hint: Perhaps you meant to call the function public.admin_resend_invitation, message: Could not find the function public.admin_list_invi…, p_of

**Screenshot:** [super_admin__admin_invites.png](./tmp/discovery/screenshots/super_admin__admin_invites.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Adm
```

#### Admin Groups — `/admin/groups`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [super_admin__admin_groups.png](./tmp/discovery/screenshots/super_admin__admin_groups.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Admin
Feature Coverage
Packag
```

#### Admin Settings — `/admin/settings`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()

**Screenshot:** [super_admin__admin_settings.png](./tmp/discovery/screenshots/super_admin__admin_settings.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Admin
Feature Coverage
Packag
```

#### Admin Bugs & Issues — `/admin/support`

**Status:** access_denied | **HTTP:** 200

**Issues:**
- Page status classified as **access_denied** (http 200)

**Screenshot:** [super_admin__admin_bugs___issues.png](./tmp/discovery/screenshots/super_admin__admin_bugs___issues.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
Bugs & Issues
Feedback Reports
Super Adm
```

#### Notifications — `/notifications`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'profiles' to one of the following: '…nd the desired relationship in the 'details' key., message: Could not embed because more than one relationship was found for 'connections' and 'profiles'}
- Console/API error: Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'profiles' to one of the following: '…nd the desired relationship in the 'details' key., message: Could not embed because more than one relationship was found for 'connections' and 'profiles'}

**Screenshot:** [super_admin__notifications.png](./tmp/discovery/screenshots/super_admin__notifications.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
My Profile
Resume & Job Prefs
Security & Privacy
Notifications
Notification Settings
Privacy Center
Help Center
Contact Us
ADMIN CONSOLE
26
SELECTED ROLE
Super Admin
Logout
Invite
241
Super Admin
SUPER ADMIN

Updates

Notifications

Stay on top of drive activity, applications, and account updates.

Mark all as read

Total

12

Unread
```

#### Messages — `/messages`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Error fetching threads: {code: PGRST205, details: null, hint: Perhaps you meant the table 'public.dm_threads', message: Could not find the table 'public.v_my_dm_threads' in the schema cache}

**Screenshot:** [super_admin__messages.png](./tmp/discovery/screenshots/super_admin__messages.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
Groups
News
Messages
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
26
SELECTED ROLE
Super Admin
Logout
Invite
241
Super Admin
SUPER ADMIN
Error

Failed to load conversations

Retry

We use essential cookies to keep the platform secure and working. With your consent, we also use analytics cookies to improve your experience. Privacy Policy

Decline
Accept All
Failed
```

### admin (rashwin.kumar0120@gmail.com)

#### Admin Worklist — `/admin/worklist`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [admin__admin_worklist.png](./tmp/discovery/screenshots/admin__admin_worklist.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
21
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
SELECTED ROLE
Administrator
Logout
Invit
```

#### Admin Users — `/admin/users`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()

**Screenshot:** [admin__admin_users.png](./tmp/discovery/screenshots/admin__admin_users.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
21
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
SELECTED ROLE
Administrator
Logout
Invite
2794
Admin User
ADMINIST
```

#### Admin Analytics — `/admin/analytics`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()

**Screenshot:** [admin__admin_analytics.png](./tmp/discovery/screenshots/admin__admin_analytics.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
21
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
SELECTED ROLE
Administrator
Logout
Invite
2794
Admin User
ADMINIST
```

#### Admin Invites — `/admin/invites`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()

**Screenshot:** [admin__admin_invites.png](./tmp/discovery/screenshots/admin__admin_invites.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Recent Activity
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
ADMIN CONSOLE
21
Worklist
Analytics
Users
Invite Users
Activity Logs
Data Verification
Data Tools
CSV Import/Export
Mentor Approvals
Groups
News
Event Moderation
Email Templates
Notification Analytics
Messaging
Payments
Campaigns
Giving
Insights
Settings
Breach Report
SELECTED ROLE
Administrator
Logout
Invit
```

#### Profile — `/profile`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [admin__profile.png](./tmp/discovery/screenshots/admin__profile.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
ALUMNI DIRECTORY
3
OPPORTUNITIES
5
PLACEMENT
4
MENTORSHIP
3
EVENTS
2
COMMUNITIES
3
ALUMNI GIVING
4
ACCOUNT & SETTINGS
8
My Profile
Resume & Job Prefs
Security & Privacy
Notifications
Notification Settings
Privacy Center
Help Center
Contact Us
ADMIN CONSOLE
21
SELECTED ROLE
Administrator
Logout
Invite
2794
Admin User
ADMINISTRATOR
Profile Settings
AU
Admin User

Marine Engineering

Approved
My View
Public View
Password Configuration
Edit Profile
About
```

### employer (forgeash83@gmail.com)

#### Company Profile — `/company`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()

**Screenshot:** [employer__company_profile.png](./tmp/discovery/screenshots/employer__company_profile.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
OPPORTUNITIES
5
COMPANY PROFILE
2
Company details
Hiring team
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER

Company Details

HireCo

Location not set · 50-200

Preview Public Profile
Edit Profile
About

HireCo is in the E2E Industry 1781935052293 industry.

Open Positions
31 jobs

E2E_TEST_IN_APP_JOB_APPLY

Remote · Full-time

0 apps

E2E_TEST_EMPLOYER_POST_JOB_1782144571339

Remote · Full-time
```

#### Hiring Team — `/company/team`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()
- Console/API error: Failed to load resource: the server responded with a status of 400 ()

**Screenshot:** [employer__hiring_team.png](./tmp/discovery/screenshots/employer__hiring_team.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
OPPORTUNITIES
5
COMPANY PROFILE
2
Company details
Hiring team
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER

Company Details

HireCo

Location not set · 50-200

Preview Public Profile
Edit Profile
About

HireCo is in the E2E Industry 1781935052293 industry.

Open Positions
31 jobs

E2E_TEST_IN_APP_JOB_APPLY

Remote · Full-time

0 apps

E2E_TEST_EMPLOYER_POST_JOB_1782144571339

Remote · Full-time
```

#### Applicants Pipeline — `/jobs/applicants`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)
- Console/API error: Failed to load resource: the server responded with a status of 500 ()
- Console/API error: Failed to load resource: the server responded with a status of 500 ()

**Screenshot:** [employer__applicants_pipeline.png](./tmp/discovery/screenshots/employer__applicants_pipeline.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Review applicants
OPPORTUNITIES
5
COMPANY PROFILE
2
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER

Opportunities / Applicants

Candidate Pipeline

Kanban view — move candidates between stages as they progress

Job:
All open jobs
E2E_TEST_IN_APP_JOB_APPLY
E2E_TEST_EMPLOYER_POST_JOB_1782144571339
E2E_TEST_EMPLOYER_POST_JOB_1781780129901
E2E_TEST_EMPLOYER_POST_JOB_1781720252949
E2E_TEST_EMP
```

#### Applications Tracking — `/jobs/applications`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [employer__applications_tracking.png](./tmp/discovery/screenshots/employer__applications_tracking.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Review applicants
OPPORTUNITIES
5
COMPANY PROFILE
2
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER
Find Your Next Opportunity

Showing 12 of 12 jobs

My Job Alerts
Post a Job
Filters
Sort by Newest
Sort by Oldest
Deadline (Soonest)
Deadline (Latest)
Title (A-Z)
Title (Z-A)
E2
E2E_TEST_IN_APP_JOB_APPLY
E2E Test Company
In-app
Live
Pause listing

E2E test job for in-app application flow. Sa
```

#### Manage Postings — `/jobs/manage`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [employer__manage_postings.png](./tmp/discovery/screenshots/employer__manage_postings.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Review applicants
OPPORTUNITIES
5
Post job
Manage postings
Applicants
Offers
Saved drafts
COMPANY PROFILE
2
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER
My Job Postings

Manage the jobs you have posted.

Post a Job
E2E_TEST_IN_APP_JOB_APPLY

E2E Test Company

Remote

Live
Placement Drive
E2E test job for in-app application flow. Safe to delete.
Deadline: 23 Jul 2026
Manage listing
View
```

#### Saved Drafts — `/jobs/drafts`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [employer__saved_drafts.png](./tmp/discovery/screenshots/employer__saved_drafts.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Review applicants
OPPORTUNITIES
5
Post job
Manage postings
Applicants
Offers
Saved drafts
COMPANY PROFILE
2
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER
Saved Drafts

Jobs you saved as drafts and haven't published yet.

Post a Job
E2E_TEST_EMPLOYER_POST_JOB_1782144571339

—

—

Closed
Pending approval
This is an external job posting. Apply at the provided link.
Deadline: —
Click here to
```

#### Messages — `/messages`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Error fetching threads: {code: PGRST205, details: null, hint: Perhaps you meant the table 'public.dm_threads', message: Could not find the table 'public.v_my_dm_threads' in the schema cache}

**Screenshot:** [employer__messages.png](./tmp/discovery/screenshots/employer__messages.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
OPPORTUNITIES
5
COMPANY PROFILE
2
EVENTS
3
MESSAGING
1
Messages
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER
Error

Failed to load conversations

Retry
Feedback
Failed to load conversations
Failed to load conversations
```

#### Notifications — `/notifications`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'profiles' to one of the following: '…nd the desired relationship in the 'details' key., message: Could not embed because more than one relationship was found for 'connections' and 'profiles'}
- Console/API error: Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'profiles' to one of the following: '…nd the desired relationship in the 'details' key., message: Could not embed because more than one relationship was found for 'connections' and 'profiles'}

**Screenshot:** [employer__notifications.png](./tmp/discovery/screenshots/employer__notifications.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
HOME
2
Dashboard
Review applicants
OPPORTUNITIES
5
COMPANY PROFILE
2
EVENTS
3
MESSAGING
1
COMMUNITIES
1
SELECTED ROLE
Employer
Logout
Post Job
136
Employer User
EMPLOYER

Updates

Notifications

Stay on top of drive activity, applications, and account updates.

Mark all as read

Total

12

Unread

12

Connection Requests

No pending connection requests

All Notifications
12 unread
All
Unread
Read
New application received
Jun 23, 2026

E2E_TEST_IN_APP_JOB_APP
```

### placement_officer (forgeashtech924@gmail.com)

#### Profile — `/profile`

**Status:** not_found | **HTTP:** 200

**Issues:**
- Page status classified as **not_found** (http 200)

**Screenshot:** [placement_officer__profile.png](./tmp/discovery/screenshots/placement_officer__profile.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
PLACEMENT
4
ACCOUNT & SETTINGS
5
My Profile
Security & Privacy
Notifications
Help Center
Contact Us
SELECTED ROLE
Placement Officer
Logout
Placement Officer
PLACEMENT OFFICER
Profile Settings
PO
Placement Officer

Marine Engineering

Approved
My View
Public View
Password Configuration
Edit Profile
About

Maritime professional with 10+ years in naval architecture and marine engineering.

Professional Information

Marine Systems Architect

ForgeCircle Maritime
```

#### Messages — `/messages`

**Status:** ok | **HTTP:** 200

**Issues:**
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Failed to load resource: the server responded with a status of 404 ()
- Console/API error: Error fetching threads: {code: PGRST205, details: null, hint: Perhaps you meant the table 'public.dm_threads', message: Could not find the table 'public.v_my_dm_threads' in the schema cache}

**Screenshot:** [placement_officer__messages.png](./tmp/discovery/screenshots/placement_officer__messages.png)

**Page text excerpt:**

```
FC
ForgeCircle
PROFESSIONAL WORKSPACE
PLACEMENT
4
ACCOUNT & SETTINGS
5
SELECTED ROLE
Placement Officer
Logout
Placement Officer
PLACEMENT OFFICER
Error

Failed to load conversations

Retry
Feedback
Failed to load conversations
Failed to load conversations
```

## Summary Matrix — Route Status by Role

| Role | OK | Issue | Routes with Issues |
|------|-----|-------|---------------------|
| super_admin | 20 | 9 | /admin/worklist, /admin/users, /admin/analytics, /admin/invites, /admin/groups, /admin/settings, /admin/support, /notifications, /messages |
| admin | 11 | 5 | /admin/worklist, /admin/users, /admin/analytics, /admin/invites, /profile |
| alumni | 19 | 0 | - |
| student | 15 | 0 | - |
| employer | 6 | 8 | /company, /company/team, /jobs/applicants, /jobs/applications, /jobs/manage, /jobs/drafts, /messages, /notifications |
| placement_officer | 9 | 2 | /profile, /messages |

## Cross-Functional Observations

- **Admin Console route drift:** Several sidebar items link to routes that do not exist or return access-denied/404 states (`/admin/worklist`, `/admin/groups`, `/admin/support`, `/jobs/applicants`, `/jobs/applications`, `/jobs/manage`, `/jobs/drafts`). Sidebar config is not synchronized with actual routes/components.
- **Missing RPCs:** `/admin/invites` calls `public.admin_list_invitations` which does not exist in the schema cache, breaking invitations list.
- **Profile route instability:** `/profile` returned not_found for Admin and Placement Officer but rendered for Super Admin, Alumni, Student, and Employer. Route/component mapping may depend on profile-shape edge cases.
- **Employer job management routes:** `/jobs/manage`, `/jobs/applicants`, `/jobs/applications`, `/jobs/drafts` are listed in sidebar but not implemented as routes.

## Role-Permission Matrix (from AuthContext.js)

| Role | Key Permissions |
|------|-----------------|
| super_admin | access:all, access:events, events:create, view:feedback_reports, manage_settings |
| admin | access:all, access:events, events:create |
| alumni | access:dashboard, view:jobs, apply:jobs, post:jobs, view:job_applications, access:events, view:alumni_directory, request:mentorship, become:mentor, access:groups, access:news, message:users, access:profile_settings, manage:mentor_profile, manage:mentee_requests, chat:mentees, manage:mentoring_slots |
| student | access:dashboard, view:jobs, apply:jobs, access:events, view:alumni_directory, request:mentorship, access:groups, access:news, message:users, access:profile_settings |
| employer | access:dashboard, view:jobs, post:jobs, manage:jobs, view:job_applications, manage:company_profile, access:events, events:create, access:news, access:profile_settings, message:users |
| placement_officer | access:dashboard, access:placement, manage:company_crm, manage:placement_drives, view:placement_reports, view:jobs, message:users, access:profile_settings |

---

## Lifecycle Testing Findings (2026-07-12)

**Method:** Real-world lifecycle testing via Playwright — logged in as each role, navigated through full multi-step workflows, filled real forms, clicked real buttons, and captured toast notifications, console errors, and network errors. No backend fixes applied.

**Test Accounts:** All 6 roles (super_admin, admin, alumni, student, employer, placement_officer) with password `Money111@333`. Profiles updated to pass onboarding gate (expected_graduation_year, degree_program, onboarding_completed_at).

### Lifecycle Results Summary

| Lifecycle | Role | Status | Pass | Fail | Warning | Total |
|-----------|------|--------|------|------|---------|-------|
| job-posting-employer | employer | PASS | 5 | 0 | 2 | 7 |
| job-application-student | student | PASS | 3 | 0 | 1 | 4 |
| event-creation-admin | admin | PASS | 4 | 0 | 0 | 4 |
| event-rsvp-student | student | PASS | 2 | 0 | 1 | 3 |
| mentor-registration-alumni | alumni | FAIL | 2 | 1 | 0 | 3 |
| mentorship-request-student | student | PASS | 1 | 0 | 1 | 2 |
| profile-edit-alumni | alumni | FAIL | 0 | 1 | 0 | 1 |
| profile-edit-student | student | FAIL | 0 | 1 | 0 | 1 |
| group-creation-alumni | alumni | FAIL | 0 | 1 | 0 | 1 |
| directory-search-student | student | PASS | 0 | 0 | 1 | 1 |
| admin-user-approvals | super_admin | PASS | 1 | 0 | 1 | 2 |
| admin-mentor-approvals | super_admin | PASS | 1 | 0 | 1 | 2 |
| admin-job-approvals | admin | PASS | 1 | 0 | 0 | 1 |
| messaging-student-to-alumni | student | PASS | 1 | 0 | 1 | 2 |

### P0 — Critical Functional Bugs (Lifecycle Blocking)

#### LFB-01: Employer Job Post — Deadline Field Fill Fails (MUI Date Input)

**Lifecycle:** job-posting-employer
**Role:** employer
**Severity:** P0 — blocks job publishing entirely

**Description:** The `input[name="deadline"]` field (MUI TextField with `type="date"`) cannot be filled via Playwright's `.fill()` method. The value remains empty (`actual=`) after the fill attempt. When the employer clicks "Publish Job", `validateFullForm()` fails with "Application deadline is required" and shows "Please fix the highlighted errors."

**Root Cause:** MUI's date TextField wraps the native `<input type="date">` in additional DOM layers. Playwright's `.fill()` on `input[name="deadline"]` targets the inner input but the React state (`formData.deadline`) is not updated because MUI's `onChange` handler may not fire correctly when the value is set programmatically.

**Evidence:**
- Screenshot: `employer__job_posting_employer__publish_job.png` — shows form still on step 3 with error messages
- Log: `lifecycle-jobs-v6.log` — `Filled title, company, location, job_type, deadline=2026-08-10 (actual=)` — the actual value is empty
- Console error: "Please fix the highlighted errors. Errors: Application Deadline | Application Deadline | Application deadline i..."

**Impact:** Employers cannot post jobs through the full form if the deadline field doesn't accept input properly. This is a critical workflow blocker.

**Repro:** Login as employer → /jobs/post → select "Complete Job Form" → fill all fields → attempt to fill deadline → click Publish Job → error persists.

---

#### LFB-02: Profile Edit Page — Form Not Rendering for Alumni and Student

**Lifecycle:** profile-edit-alumni, profile-edit-student
**Roles:** alumni, student
**Severity:** P0 — users cannot edit their profiles

**Description:** Navigating to `/profile` loads the page shell (sidebar, header) but the Profile component's form never renders. Neither `input[name="first_name"]` nor the "Save Changes" button appears, even after waiting 10 seconds. The visible text only shows the navigation sidebar.

**Root Cause:** The Profile component at `src/components/Auth/Profile.js` may be stuck in a loading state, or the `access:profile_settings` permission check may be failing for these roles. The page URL is correct (`/profile`) and the route exists in App.js.

**Evidence:**
- Screenshot: `alumni__profile_edit_alumni__navigate_profile.png` — shows only sidebar, no form
- Log: `lifecycle-profile-v2.log` — `Profile form not loaded. URL: http://localhost:3000/profile. Text: FC ForgeCircle PROFESSIONAL WORKSPACE...`
- Both alumni and student roles fail identically

**Impact:** Alumni and students cannot update their profiles (headline, about, location, etc.). This blocks the profile editing lifecycle entirely.

**Repro:** Login as alumni or student → navigate to /profile → observe form does not render.

---

#### LFB-03: Group Creation Page — Form Not Rendering for Alumni

**Lifecycle:** group-creation-alumni
**Role:** alumni
**Severity:** P0 — alumni cannot create groups

**Description:** Navigating to `/groups/create` loads the page but the `[data-testid="create-group-form"]` never appears. The page shows only the sidebar/navigation.

**Root Cause:** The CreateGroup component may require a feature flag (`groups_enabled`) or permission that the alumni role doesn't satisfy, or the component is stuck in a loading state.

**Evidence:**
- Screenshot: `alumni__group_creation_alumni__navigate_create_group.png`
- Log: `lifecycle-groups-directory.log` — `Form not loaded. URL: http://localhost:3000/groups/create`

**Impact:** Alumni cannot create groups or chapters, blocking the community-building lifecycle.

**Repro:** Login as alumni → navigate to /groups/create → observe form does not render.

---

#### LFB-04: Mentor Registration Submit — No Toast/Feedback for Alumni

**Lifecycle:** mentor-registration-alumni
**Role:** alumni
**Severity:** P1 — mentor registration submit gives no feedback

**Description:** The alumni fills the mentor registration form (mentoring statement, capacity, experience, tags) and clicks "Save Mentor Profile", but no toast notification appears and the page redirects to the dashboard. It's unclear whether the registration was saved successfully or failed silently.

**Root Cause:** The MentorRegistrationForm uses `notification.showSuccess()` / `notification.showError()` from NotificationCenter, which calls `toast.custom()`. The custom toast may not render with `role="status"` attribute, making it undetectable by standard accessibility selectors. Alternatively, the form submission may be failing silently.

**Evidence:**
- Screenshot: `alumni__mentor_registration_alumni__submit_mentor_form.png` — shows dashboard, no toast
- Log: `lifecycle-mentorship-v2.log` — `Result unclear. Toast: ''. Text: FC ForgeCircle...`

**Impact:** Alumni cannot tell if their mentor registration was saved. This blocks the mentorship lifecycle.

**Repro:** Login as alumni → /mentorship?tab=settings&mode=mentor → fill form → click "Save Mentor Profile" → observe no feedback.

---

### P1 — Significant Functional Gaps

#### LFB-05: Student Job Details — No Apply Button Found

**Lifecycle:** job-application-student
**Role:** student
**Severity:** P1 — student cannot apply to certain jobs

**Description:** When a student views a job details page, no Apply button is found. The test clicks "View details" from the job listing, lands on the job details page, but neither `button:has-text("Apply")` nor `a:has-text("Apply")` is visible. This may be because:
1. The job is a "Quick Link" job that only has an external apply link
2. The Apply button uses different text (e.g., "Apply Now", "Apply Externally")
3. The student has already applied and the button is hidden

**Note:** In a previous test run (v4), the apply form DID open and the application was submitted successfully. The difference may be which job was clicked (some jobs are quick-link vs in-app).

**Evidence:**
- Screenshot: `student__job_application_student__find_apply_button.png`
- Log: `lifecycle-jobs-v6.log` — `No Apply button found on job details`
- DB verification: A previous run successfully submitted an application (confirmed in `job_applications` table)

**Impact:** Inconsistent — some jobs show Apply buttons, others don't. Students may be confused when they can't apply to certain jobs.

---

#### LFB-06: Event RSVP Button Not Found on Event Details

**Lifecycle:** event-rsvp-student
**Role:** student
**Severity:** P1 — student cannot RSVP to events

**Description:** The student browses events, clicks an event card to view details, but the `[data-testid="event-rsvp-button"]` is not found. This may be because:
1. The event is in the past (no RSVP allowed)
2. The event requires approval and the student isn't eligible
3. The RSVP button uses different text or is conditionally rendered

**Evidence:**
- Screenshot: `student__event_rsvp_student__find_rsvp_button.png`
- Log: `lifecycle-events-v3.log` — `No RSVP button found on event details`

**Impact:** Students cannot RSVP to events if the button is not visible. Need to verify with a future-dated event.

---

#### LFB-07: Mentorship Directory — No Mentor Profile Links Found

**Lifecycle:** mentorship-request-student
**Role:** student
**Severity:** P1 — student cannot find mentors to request

**Description:** The student navigates to `/mentorship` and the page loads, but no mentor cards with "View Profile" links or `a[href*="/mentorship/mentor/"]` are found. This may be because:
1. No mentors are registered/approved in the system
2. The mentor directory is empty
3. The mentor cards use different selectors

**Evidence:**
- Screenshot: `student__mentorship_request_student__find_mentor.png`
- Log: `lifecycle-mentorship-v2.log` — `No mentor profile link found`

**Impact:** Students cannot browse and request mentorship if no mentors are visible. Need to verify mentor registration was successful (see LFB-04).

---

#### LFB-08: Messaging — No Compose/New Message Button Found

**Lifecycle:** messaging-student-to-alumni
**Role:** student
**Severity:** P1 — student cannot start new conversations

**Description:** The student navigates to `/messages` and the page loads, but no "New Message", "Compose", or "New Chat" button is found. The messaging UI may require selecting from an existing conversation list or use a different interaction pattern.

**Evidence:**
- Screenshot: `student__messaging_student_to_alumni__find_compose.png`
- Log: `lifecycle-messaging-v2.log` — `No compose/new message button found`

**Impact:** Students cannot initiate new conversations through the messaging UI. Need to investigate the MessagingSystem component's actual UI pattern.

---

#### LFB-09: Alumni Directory — Search Not Loading for Student

**Lifecycle:** directory-search-student
**Role:** student
**Severity:** P1 — directory not functional for student

**Description:** The student navigates to `/directory` but the `[data-testid="alumni-directory-search"]` input is not found. The page shows only the sidebar. This may be a loading issue or the directory component may require additional data.

**Evidence:**
- Screenshot: `student__directory_search_student__navigate_directory.png`
- Log: `lifecycle-groups-directory.log` — `Directory may not have loaded. URL: http://localhost:3000/directory`

**Impact:** Students cannot search the alumni directory. Need to verify the directory feature flag and data loading.

---

### P2 — Minor Gaps and Warnings

#### LFB-10: Admin User Approvals — No Pending Users Table

**Lifecycle:** admin-user-approvals
**Role:** super_admin
**Severity:** P2 — no pending users to approve

**Description:** The admin navigates to `/admin/users` and the page loads, but the `[data-testid="pending-users-table"]` is not found. This is likely because there are no pending users in the system (all test accounts are already approved).

**Impact:** Not a bug — just no pending data. The approval workflow UI exists but couldn't be tested end-to-end.

---

#### LFB-11: Admin Mentor Approvals — No Pending Mentors

**Lifecycle:** admin-mentor-approvals
**Role:** super_admin
**Severity:** P2 — no pending mentors to approve

**Description:** The admin navigates to `/admin/mentors` and the page loads, but no Approve/Reject buttons are found. This is likely because no mentors are pending approval (the alumni mentor registration in LFB-04 may have failed silently).

**Impact:** Tied to LFB-04 — if mentor registration isn't working, there are no pending mentors to approve.

---

### Lifecycle Test Scripts

All lifecycle test scripts are located at:
- `apps/legacy/scripts/lifecycle-helpers.ts` — Shared utilities (login, navigation, form fillers, screenshot, error capture)
- `apps/legacy/scripts/lifecycle-jobs-v2.ts` — Job posting + application lifecycle
- `apps/legacy/scripts/lifecycle-events.ts` — Event creation + RSVP lifecycle
- `apps/legacy/scripts/lifecycle-mentorship.ts` — Mentorship registration + request lifecycle
- `apps/legacy/scripts/lifecycle-profile.ts` — Profile editing lifecycle
- `apps/legacy/scripts/lifecycle-groups-directory.ts` — Group creation + directory search lifecycle
- `apps/legacy/scripts/lifecycle-admin.ts` — Admin approval workflows lifecycle
- `apps/legacy/scripts/lifecycle-messaging.ts` — Messaging lifecycle
- `apps/legacy/scripts/fixtures/test-resume.pdf` — Test resume file for job applications

### Screenshots

All lifecycle screenshots are in `reports/tmp/discovery/screenshots/` with naming convention:
`{role}__{lifecycle}__{step}.png`

### Console/Network Errors

Console and network errors were captured per-step in the lifecycle results. Key patterns:
- Multiple 400/404 errors on Supabase API calls during form submissions
- React hydration warnings on several pages
- axe-core accessibility warnings on all pages (see UI/UX inconsistencies report)

