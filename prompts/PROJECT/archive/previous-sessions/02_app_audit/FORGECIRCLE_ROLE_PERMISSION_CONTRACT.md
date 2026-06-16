# FORGECIRCLE ROLE-PERMISSION CONTRACT
**Version:** 1.0
**Date:** 2026-06-07
**Purpose:** Define exact intended permission matrix for all roles and routes

---

## ROLES DEFINED

| Role | Description |
|------|-------------|
| guest | Unauthenticated visitor |
| pending | User awaiting admin approval |
| rejected | User rejected by admin |
| student | Current student (pre-graduation) |
| alumni | Graduate (post-graduation) |
| employer | Company representative |
| mentor | User with mentor flag (derived from alumni/student) |
| admin | Platform administrator |
| super_admin | Platform super administrator |

---

## PERMISSION STRINGS DEFINED

| Permission | Description |
|------------|-------------|
| access:dashboard | Access to dashboard |
| access:profile_settings | Access to profile settings |
| access:events | Access to events module |
| access:groups | Access to groups module |
| view:jobs | View job listings |
| apply:jobs | Apply to jobs |
| post:jobs | Post/create jobs |
| manage:jobs | Manage own jobs |
| view:job_applications | View job applications (employer only) |
| view:alumni_directory | View alumni/student directory |
| request:mentorship | Request mentorship |
| become:mentor | Register as mentor |
| manage:mentor_profile | Manage mentor profile |
| manage:mentee_requests | Manage mentee requests |
| chat:mentees | Chat with mentees |
| manage:mentoring_slots | Manage mentoring slots |
| message:users | Send/receive messages |
| manage:company_profile | Manage company profile |
| events:create | Create events |
| access:all | Full admin access |
| view:feedback_reports | View feedback reports (super_admin only) |

---

## ROUTE GROUPS

| Route Group | Routes |
|-------------|--------|
| public pages | /, /home, /login, /register, /forgot-password, /verify-email, /terms-of-service, /privacy-policy, /help, /contact, /about |
| auth pages | /login, /register, /forgot-password, /verify-email, /auth/callback |
| dashboard | /dashboard |
| profile | /profile, /profile/security, /settings/notifications, /complete-profile |
| directory | /directory, /directory/:id, /directory-actions |
| jobs list | /jobs, /jobs/alerts |
| job detail | /jobs/:id |
| job apply | /jobs/:jobId/apply (redirects to job detail) |
| job post | /jobs/post, /jobs/post/select, /jobs/post/link, /jobs/create (redirect) |
| job manage | /jobs/:id/edit, /jobs/edit/:id |
| employer applicants | /jobs/:jobId/manage, /jobs/:id/applications, /jobs/applications, /my-applications |
| company profile | /companies/:id, /company/edit |
| events list | /events/* |
| event create | /events/create, /events/new, /events/edit/:id |
| event manage | /events/my-registrations, /events/:id/feedback |
| groups list | /groups/* |
| group create | /groups/:id/manage |
| group manage | /groups/:id/manage |
| mentorship browse | /mentorship, /mentorship/info, /mentorship/find (redirect) |
| mentorship request | /mentorship/my-requests (redirect), /mentorship/requests-to-me (redirect) |
| mentor settings | /mentorship/become-mentor (redirect), /mentorship/mentor-settings (redirect) |
| messages | /messages |
| notifications | /notifications |
| admin users | /admin/users, /admin/activity-logs |
| admin analytics | /admin/analytics, /admin/insights |
| admin content approval | /admin/events/moderation, /admin/mentor-approvals, /admin/verify |
| admin mentor approvals | /admin/mentor-approvals |
| super admin panel | /admin/settings, /admin/csv, /admin/data-tools, /admin/groups, /admin/email-templates/* |
| reports/export | /admin/csv, /admin/data-tools |
| settings | /profile/security, /settings/notifications |

---

## ROLE-PERMISSION MATRIX

### GUEST (Unauthenticated)

| Route Group | Access | Notes |
|-------------|--------|-------|
| public pages | ALLOW | Full access |
| auth pages | ALLOW | Full access |
| dashboard | BLOCK | Redirect to login |
| profile | BLOCK | Redirect to login |
| directory | BLOCK | Redirect to login |
| jobs list | BLOCK | Redirect to login |
| job detail | BLOCK | Redirect to login |
| job apply | BLOCK | Redirect to login |
| job post | BLOCK | Redirect to login |
| job manage | BLOCK | Redirect to login |
| employer applicants | BLOCK | Redirect to login |
| company profile | BLOCK | Redirect to login |
| events list | BLOCK | Redirect to login |
| event create | BLOCK | Redirect to login |
| event manage | BLOCK | Redirect to login |
| groups list | BLOCK | Redirect to login |
| group create | BLOCK | Redirect to login |
| group manage | BLOCK | Redirect to login |
| mentorship browse | BLOCK | Redirect to login |
| mentorship request | BLOCK | Redirect to login |
| mentor settings | BLOCK | Redirect to login |
| messages | BLOCK | Redirect to login |
| notifications | BLOCK | Redirect to login |
| admin users | BLOCK | Redirect to login |
| admin analytics | BLOCK | Redirect to login |
| admin content approval | BLOCK | Redirect to login |
| admin mentor approvals | BLOCK | Redirect to login |
| super admin panel | BLOCK | Redirect to login |
| reports/export | BLOCK | Redirect to login |
| settings | BLOCK | Redirect to login |

---

### PENDING USER (Awaiting Approval)

| Route Group | Access | Notes |
|-------------|--------|-------|
| public pages | ALLOW | Full access |
| auth pages | ALLOW | Can login |
| dashboard | BLOCK | Redirect to /pending-approval |
| profile | BLOCK | Redirect to /pending-approval |
| directory | BLOCK | Redirect to /pending-approval |
| jobs list | BLOCK | Redirect to /pending-approval |
| job detail | BLOCK | Redirect to /pending-approval |
| job apply | BLOCK | Redirect to /pending-approval |
| job post | BLOCK | Redirect to /pending-approval |
| job manage | BLOCK | Redirect to /pending-approval |
| employer applicants | BLOCK | Redirect to /pending-approval |
| company profile | BLOCK | Redirect to /pending-approval |
| events list | BLOCK | Redirect to /pending-approval |
| event create | BLOCK | Redirect to /pending-approval |
| event manage | BLOCK | Redirect to /pending-approval |
| groups list | BLOCK | Redirect to /pending-approval |
| group create | BLOCK | Redirect to /pending-approval |
| group manage | BLOCK | Redirect to /pending-approval |
| mentorship browse | BLOCK | Redirect to /pending-approval |
| mentorship request | BLOCK | Redirect to /pending-approval |
| mentor settings | BLOCK | Redirect to /pending-approval |
| messages | BLOCK | Redirect to /pending-approval |
| notifications | BLOCK | Redirect to /pending-approval |
| admin users | BLOCK | Redirect to /pending-approval |
| admin analytics | BLOCK | Redirect to /pending-approval |
| admin content approval | BLOCK | Redirect to /pending-approval |
| admin mentor approvals | BLOCK | Redirect to /pending-approval |
| super admin panel | BLOCK | Redirect to /pending-approval |
| reports/export | BLOCK | Redirect to /pending-approval |
| settings | BLOCK | Redirect to /pending-approval |

---

### REJECTED USER

| Route Group | Access | Notes |
|-------------|--------|-------|
| public pages | ALLOW | Full access |
| auth pages | ALLOW | Can login |
| dashboard | BLOCK | Redirect to /rejection |
| profile | BLOCK | Redirect to /rejection |
| directory | BLOCK | Redirect to /rejection |
| jobs list | BLOCK | Redirect to /rejection |
| job detail | BLOCK | Redirect to /rejection |
| job apply | BLOCK | Redirect to /rejection |
| job post | BLOCK | Redirect to /rejection |
| job manage | BLOCK | Redirect to /rejection |
| employer applicants | BLOCK | Redirect to /rejection |
| company profile | BLOCK | Redirect to /rejection |
| events list | BLOCK | Redirect to /rejection |
| event create | BLOCK | Redirect to /rejection |
| event manage | BLOCK | Redirect to /rejection |
| groups list | BLOCK | Redirect to /rejection |
| group create | BLOCK | Redirect to /rejection |
| group manage | BLOCK | Redirect to /rejection |
| mentorship browse | BLOCK | Redirect to /rejection |
| mentorship request | BLOCK | Redirect to /rejection |
| mentor settings | BLOCK | Redirect to /rejection |
| messages | BLOCK | Redirect to /rejection |
| notifications | BLOCK | Redirect to /rejection |
| admin users | BLOCK | Redirect to /rejection |
| admin analytics | BLOCK | Redirect to /rejection |
| admin content approval | BLOCK | Redirect to /rejection |
| admin mentor approvals | BLOCK | Redirect to /rejection |
| super admin panel | BLOCK | Redirect to /rejection |
| reports/export | BLOCK | Redirect to /rejection |
| settings | BLOCK | Redirect to /rejection |

---

### STUDENT (Approved)

| Route Group | Access | Permission Required | Notes |
|-------------|--------|-------------------|-------|
| public pages | ALLOW | - | Full access |
| auth pages | ALLOW | - | Can login |
| dashboard | ALLOW | access:dashboard | Student dashboard |
| profile | ALLOW | access:profile_settings | Own profile only |
| directory | ALLOW | view:alumni_directory | Browse alumni/students |
| jobs list | ALLOW | view:jobs | View job listings |
| job detail | ALLOW | view:jobs | View job details |
| job apply | ALLOW | apply:jobs | Apply to jobs |
| job post | **BLOCK** | post:jobs | **STUDENT CANNOT POST JOBS** |
| job manage | **BLOCK** | manage:jobs | **STUDENT CANNOT MANAGE JOBS** |
| employer applicants | **BLOCK** | view:job_applications | **STUDENT CANNOT VIEW APPLICANTS** |
| company profile | ALLOW | - | View public company profiles |
| events list | ALLOW | access:events | View events |
| event create | **BLOCK** | events:create | **STUDENT CANNOT CREATE EVENTS** |
| event manage | ALLOW | access:events | View own registrations |
| groups list | ALLOW | access:groups | View/join groups |
| group create | **BLOCK** | - | **STUDENT CANNOT CREATE GROUPS** |
| group manage | **BLOCK** | - | **STUDENT CANNOT MANAGE GROUPS** |
| mentorship browse | ALLOW | request:mentorship | Browse mentors |
| mentorship request | ALLOW | request:mentorship | Request mentorship |
| mentor settings | ALLOW | become:mentor | Register as mentor |
| messages | ALLOW | message:users | Send/receive messages |
| notifications | ALLOW | - | View notifications |
| admin users | **BLOCK** | access:all | **STUDENT CANNOT ACCESS ADMIN** |
| admin analytics | **BLOCK** | access:all | **STUDENT CANNOT ACCESS ADMIN** |
| admin content approval | **BLOCK** | access:all | **STUDENT CANNOT ACCESS ADMIN** |
| admin mentor approvals | **BLOCK** | access:all | **STUDENT CANNOT ACCESS ADMIN** |
| super admin panel | **BLOCK** | access:all | **STUDENT CANNOT ACCESS SUPER ADMIN** |
| reports/export | **BLOCK** | access:all | **STUDENT CANNOT ACCESS ADMIN** |
| settings | ALLOW | access:profile_settings | Profile settings |

---

### ALUMNI (Approved)

| Route Group | Access | Permission Required | Notes |
|-------------|--------|-------------------|-------|
| public pages | ALLOW | - | Full access |
| auth pages | ALLOW | - | Can login |
| dashboard | ALLOW | access:dashboard | Alumni dashboard |
| profile | ALLOW | access:profile_settings | Own profile only |
| directory | ALLOW | view:alumni_directory | Browse alumni/students |
| jobs list | ALLOW | view:jobs | View job listings |
| job detail | ALLOW | view:jobs | View job details |
| job apply | ALLOW | apply:jobs | Apply to jobs |
| job post | ALLOW | post:jobs | **ALUMNI CAN POST JOBS** |
| job manage | ALLOW | manage:jobs | Manage own jobs |
| employer applicants | **BLOCK** | view:job_applications | **ALUMNI CANNOT VIEW APPLICANTS** |
| company profile | ALLOW | - | View public company profiles |
| events list | ALLOW | access:events | View events |
| event create | ALLOW | events:create | **ALUMNI CAN CREATE EVENTS** |
| event manage | ALLOW | access:events | Manage own events |
| groups list | ALLOW | access:groups | View/join groups |
| group create | ALLOW | - | **ALUMNI CAN CREATE GROUPS** |
| group manage | ALLOW | - | Manage own groups |
| mentorship browse | ALLOW | request:mentorship | Browse mentors |
| mentorship request | ALLOW | request:mentorship | Request mentorship |
| mentor settings | ALLOW | become:mentor | Register as mentor |
| messages | ALLOW | message:users | Send/receive messages |
| notifications | ALLOW | - | View notifications |
| admin users | **BLOCK** | access:all | **ALUMNI CANNOT ACCESS ADMIN** |
| admin analytics | **BLOCK** | access:all | **ALUMNI CANNOT ACCESS ADMIN** |
| admin content approval | **BLOCK** | access:all | **ALUMNI CANNOT ACCESS ADMIN** |
| admin mentor approvals | **BLOCK** | access:all | **ALUMNI CANNOT ACCESS ADMIN** |
| super admin panel | **BLOCK** | access:all | **ALUMNI CANNOT ACCESS SUPER ADMIN** |
| reports/export | **BLOCK** | access:all | **ALUMNI CANNOT ACCESS ADMIN** |
| settings | ALLOW | access:profile_settings | Profile settings |

---

### EMPLOYER (Approved)

| Route Group | Access | Permission Required | Notes |
|-------------|--------|-------------------|-------|
| public pages | ALLOW | - | Full access |
| auth pages | ALLOW | - | Can login |
| dashboard | ALLOW | access:dashboard | Employer dashboard |
| profile | ALLOW | access:profile_settings | Own profile only |
| directory | **BLOCK** | view:alumni_directory | **EMPLOYER CANNOT ACCESS DIRECTORY** |
| jobs list | ALLOW | view:jobs | View job listings |
| job detail | ALLOW | view:jobs | View job details |
| job apply | **BLOCK** | apply:jobs | **EMPLOYER CANNOT APPLY TO JOBS** |
| job post | ALLOW | post:jobs | **EMPLOYER CAN POST JOBS** |
| job manage | ALLOW | manage:jobs | Manage own jobs |
| employer applicants | ALLOW | view:job_applications | **EMPLOYER CAN VIEW APPLICANTS** |
| company profile | ALLOW | manage:company_profile | Manage company profile |
| events list | ALLOW | access:events | View events |
| event create | **BLOCK** | events:create | **EMPLOYER CANNOT CREATE EVENTS** |
| event manage | ALLOW | access:events | View own registrations |
| groups list | **BLOCK** | access:groups | **EMPLOYER CANNOT ACCESS GROUPS** |
| group create | **BLOCK** | - | **EMPLOYER CANNOT CREATE GROUPS** |
| group manage | **BLOCK** | - | **EMPLOYER CANNOT MANAGE GROUPS** |
| mentorship browse | **BLOCK** | request:mentorship | **EMPLOYER CANNOT ACCESS MENTORSHIP** |
| mentorship request | **BLOCK** | request:mentorship | **EMPLOYER CANNOT REQUEST MENTORSHIP** |
| mentor settings | **BLOCK** | become:mentor | **EMPLOYER CANNOT BE MENTOR** |
| messages | ALLOW | message:users | Send/receive messages (limited) |
| notifications | ALLOW | - | View notifications |
| admin users | **BLOCK** | access:all | **EMPLOYER CANNOT ACCESS ADMIN** |
| admin analytics | **BLOCK** | access:all | **EMPLOYER CANNOT ACCESS ADMIN** |
| admin content approval | **BLOCK** | access:all | **EMPLOYER CANNOT ACCESS ADMIN** |
| admin mentor approvals | **BLOCK** | access:all | **EMPLOYER CANNOT ACCESS ADMIN** |
| super admin panel | **BLOCK** | access:all | **EMPLOYER CANNOT ACCESS SUPER ADMIN** |
| reports/export | **BLOCK** | access:all | **EMPLOYER CANNOT ACCESS ADMIN** |
| settings | ALLOW | access:profile_settings | Profile settings |

---

### ADMIN

| Route Group | Access | Permission Required | Notes |
|-------------|--------|-------------------|-------|
| public pages | ALLOW | - | Full access |
| auth pages | ALLOW | - | Can login |
| dashboard | ALLOW | access:all | Admin dashboard |
| profile | ALLOW | access:all | Own profile only |
| directory | ALLOW | access:all | Browse all users |
| jobs list | ALLOW | access:all | View all jobs |
| job detail | ALLOW | access:all | View job details |
| job apply | **BLOCK** | - | **ADMIN SHOULD NOT APPLY TO JOBS** |
| job post | ALLOW | access:all | Can post jobs if needed |
| job manage | ALLOW | access:all | Can manage any job |
| employer applicants | ALLOW | access:all | Can view applicants |
| company profile | ALLOW | access:all | Can manage companies |
| events list | ALLOW | access:all | View all events |
| event create | ALLOW | events:create | Can create events |
| event manage | ALLOW | access:all | Can manage any event |
| groups list | ALLOW | access:all | View all groups |
| group create | ALLOW | access:all | Can create groups |
| group manage | ALLOW | access:all | Can manage any group |
| mentorship browse | ALLOW | access:all | Browse mentors |
| mentorship request | ALLOW | access:all | Can request mentorship |
| mentor settings | ALLOW | access:all | Can be mentor |
| messages | ALLOW | access:all | Send/receive messages |
| notifications | ALLOW | - | View notifications |
| admin users | ALLOW | access:all | **ADMIN CAN ACCESS USER MANAGEMENT** |
| admin analytics | ALLOW | access:all | **ADMIN CAN ACCESS ANALYTICS** |
| admin content approval | ALLOW | access:all | **ADMIN CAN APPROVE CONTENT** |
| admin mentor approvals | ALLOW | access:all | **ADMIN CAN APPROVE MENTORS** |
| super admin panel | **BLOCK** | view:feedback_reports | **ADMIN CANNOT ACCESS SUPER ADMIN PANEL** |
| reports/export | ALLOW | access:all | Can export data |
| settings | ALLOW | access:all | All settings |

---

### SUPER ADMIN

| Route Group | Access | Permission Required | Notes |
|-------------|--------|-------------------|-------|
| public pages | ALLOW | - | Full access |
| auth pages | ALLOW | - | Can login |
| dashboard | ALLOW | access:all | Super admin dashboard |
| profile | ALLOW | access:all | Own profile only |
| directory | ALLOW | access:all | Browse all users |
| jobs list | ALLOW | access:all | View all jobs |
| job detail | ALLOW | access:all | View job details |
| job apply | **BLOCK** | - | **SUPER ADMIN SHOULD NOT APPLY TO JOBS** |
| job post | ALLOW | access:all | Can post jobs if needed |
| job manage | ALLOW | access:all | Can manage any job |
| employer applicants | ALLOW | access:all | Can view applicants |
| company profile | ALLOW | access:all | Can manage companies |
| events list | ALLOW | access:all | View all events |
| event create | ALLOW | events:create | Can create events |
| event manage | ALLOW | access:all | Can manage any event |
| groups list | ALLOW | access:all | View all groups |
| group create | ALLOW | access:all | Can create groups |
| group manage | ALLOW | access:all | Can manage any group |
| mentorship browse | ALLOW | access:all | Browse mentors |
| mentorship request | ALLOW | access:all | Can request mentorship |
| mentor settings | ALLOW | access:all | Can be mentor |
| messages | ALLOW | access:all | Send/receive messages |
| notifications | ALLOW | - | View notifications |
| admin users | ALLOW | access:all | **SUPER ADMIN CAN ACCESS USER MANAGEMENT** |
| admin analytics | ALLOW | access:all | **SUPER ADMIN CAN ACCESS ANALYTICS** |
| admin content approval | ALLOW | access:all | **SUPER ADMIN CAN APPROVE CONTENT** |
| admin mentor approvals | ALLOW | access:all | **SUPER ADMIN CAN APPROVE MENTORS** |
| super admin panel | ALLOW | view:feedback_reports | **SUPER ADMIN CAN ACCESS SUPER ADMIN PANEL** |
| reports/export | ALLOW | access:all | Can export data |
| settings | ALLOW | access:all | All settings |

---

## CRITICAL PRODUCT POLICY DECISIONS

1. **Student Job Posting:** Student CANNOT post jobs (BLOCK /jobs/post)
2. **Student Event Creation:** Student CANNOT create events (BLOCK /events/create)
3. **Student Group Creation:** Student CANNOT create groups (BLOCK /groups/:id/manage)
4. **Employer Directory Access:** Employer CANNOT access directory (BLOCK /directory)
5. **Employer Groups Access:** Employer CANNOT access groups (BLOCK /groups/*)
6. **Employer Mentorship Access:** Employer CANNOT access mentorship (BLOCK /mentorship/*)
7. **Alumni Job Posting:** Alumni CAN post jobs (ALLOW /jobs/post)
8. **Alumni Event Creation:** Alumni CAN create events (ALLOW /events/create)
9. **Alumni Group Creation:** Alumni CAN create groups (ALLOW /groups/:id/manage)
10. **Admin Access:** Admin can access all admin routes except super-admin-only
11. **Super Admin Access:** Super admin can access all routes including super-admin-only

---

## P0 ACCESS CONTROL GAPS IDENTIFIED

Based on the certification report, the following P0 gaps need to be fixed:

1. **Student can access /jobs/post** - Should be BLOCKED
2. **Student can access restricted pages** - Should be BLOCKED
3. **Employer can access restricted pages** - Should be BLOCKED (directory, groups, mentorship)
4. **Employer can access student/alumni features** - Should be BLOCKED
5. **Cross-role access matrix failures** - Should be BLOCKED
6. **Super admin routing issues** - Should be FIXED

---

**Contract Status:** DEFINED
**Next Phase:** Reproduce P0 failures
