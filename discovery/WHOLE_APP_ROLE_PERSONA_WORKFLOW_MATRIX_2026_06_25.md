# Whole-App Role / Persona Workflow Matrix

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  

---

## Persona Definitions

| Persona | Role | Approval Status | Notes |
|---------|------|-----------------|-------|
| Super Admin | `super_admin` | `approved` | Full platform access |
| Admin | `admin` | `approved` | Platform administration |
| Placement Officer | `placement_officer` | `approved` | Invite-only; manages placement drives |
| Student | `student` | `approved` | Job seeker, mentorship requester |
| Alumni | `alumni` | `approved` | Directory, mentorship, jobs, groups |
| Employer | `employer` | `approved` | Job poster, application reviewer |
| Mentor | `mentor` (boolean flag) | `approved` | Alumni/student who has mentor profile |
| Pending User | any | `pending` | Limited access until approved |
| Rejected User | any | `rejected` | Empty permission set, rejection page |
| Blocked User | any | `approved` but `is_active=false` | Read-only dashboard, blocked banner |
| Anonymous | none | N/A | Public pages only |

## Matrix

| Persona | Registration Path | Approval Path | Login Destination | Dashboard | Visible Nav | Hidden Nav | Allowed Routes | Blocked Routes | Allowed Workflows | Lifecycle Score | UX Clarity Score | Test Account Needed | E2E Coverage |
|---------|-------------------|---------------|-------------------|-----------|-------------|------------|----------------|----------------|-------------------|-----------------|------------------|---------------------|--------------|
| Super Admin | Invite/admin creation | Auto-approved | `/dashboard` | AdminDashboard | Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages, Admin Console, Worklist, Settings, Support, Messaging Moderation, Alumni Giving admin | Alumni Giving (public), Placement Drives (as admin) | `/admin/*`, all user routes | Public-only marketing pages | Full admin workflow, user mgmt, content moderation, analytics, support, placement oversight | 10/10 | 8/10 | `ashwinproject2024@gmail.com` | Partial (job approval only) |
| Admin | Invite/admin creation | Auto-approved | `/dashboard` | AdminDashboard | Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages, Admin Console, Worklist, Settings, Messaging Moderation, Alumni Giving admin | Alumni Giving (public), `/admin/support` (super_admin only) | `/admin/*` except `/admin/support`, all user routes | `/admin/support` | User mgmt, content moderation, analytics, placement oversight, support | 9/10 | 8/10 | `rashwin.kumar0120@gmail.com` | Partial (job approval only) |
| Placement Officer | Invite-only | Auto-approved | `/dashboard` | PlacementDashboard | Dashboard, Companies, Placement Drives, Jobs, Profile | Directory, Events, Mentorship, Groups, News, Messages, Admin Console | `/admin/companies/*`, `/admin/placement-drives/*`, `/admin/placement-referrals`, `/jobs/post`, `/jobs` | `/admin/users`, `/admin/settings`, `/admin/payments`, `/admin/super-admin`, `/admin/activity-logs`, `/admin/csv`, `/admin/data-tools`, `/admin/verify`, `/admin/support`, `/admin/messaging`, `/admin/worklist`, `/admin/alumni-giving` | Company CRM, placement drives, jobs, eligibility, applicants, interviews, offers, reports | 8/10 | 7/10 | `placement.officer@forgecircle.in` | Yes (newly added) |
| Student | `/register` with role=student | Admin approval | `/dashboard` | AlumniDashboard (shared) | Dashboard, Alumni Directory, Events, Job Portal, Mentorship, Groups/Chapters, News, Messages | Alumni Giving, Admin routes, Placement admin | `/directory`, `/events`, `/jobs`, `/mentorship`, `/groups`, `/news`, `/messages`, `/placement/drives`, `/placement/profile`, `/placement/status`, `/my-applications` | `/admin/*`, `/jobs/post`, `/jobs/manage`, `/jobs/applications`, `/alumni-giving` | Browse jobs, apply, track applications, mentorship as mentee, groups, events, news, messages | 7/10 | 7/10 | `forgeashtech@gmail.com` or `student1@example.com` | Limited |
| Alumni | `/register` with role=alumni | Admin approval | `/dashboard` | AlumniDashboard (shared) | Dashboard, Alumni Directory, Events, Alumni Giving, Job Portal, Mentorship, Groups/Chapters, News, Messages | Admin routes, Placement admin | `/directory`, `/events`, `/alumni-giving`, `/jobs`, `/mentorship`, `/groups`, `/news`, `/messages`, `/jobs/post` | `/admin/*`, `/jobs/manage` (unless employer) | Full alumni directory, job search/apply, mentorship as mentor/mentee, groups, events, giving | 8/10 | 7/10 | `forgeash320@gmail.com` | Limited |
| Employer | `/register` with role=employer | Admin approval | `/dashboard` | AlumniDashboard (shared) | Dashboard, Events, Job Portal, News, Messages | Alumni Directory, Mentorship, Groups, Alumni Giving, Admin routes | `/jobs`, `/jobs/post`, `/jobs/manage`, `/jobs/applications`, `/company/edit`, `/events`, `/news`, `/messages` | `/directory`, `/mentorship`, `/groups`, `/admin/*`, `/alumni-giving` | Post jobs, manage applications, company profile, view events/news | 7/10 | 6/10 | `forgeash83@gmail.com` | Limited (tests skipped) |
| Mentor | boolean `is_mentor` | Approved | `/dashboard` | AlumniDashboard | Same as alumni + Mentorship tabs | Same as alumni | Same as alumni + mentor profile | Same as alumni | Accept mentorship requests, schedule sessions, manage availability | 7/10 | 6/10 | `mentor.approved@forgecircle.in` | Yes (mentorship tests) |
| Pending User | any | `pending` | `/pending-approval` | Limited dashboard | Dashboard, Profile Settings | All feature nav | `/dashboard`, `/profile`, `/profile/security` | All feature routes | Wait for approval, update profile | 5/10 | 5/10 | `alumni.pending@forgecircle.in` | Skipped |
| Rejected User | any | `rejected` | `/rejection` | None | None | All | `/rejection` only | All | View rejection page | 3/10 | 4/10 | `alumni.rejected@forgecircle.in` | Skipped |
| Blocked User | any | `approved` but `is_active=false` | `/dashboard` | AlumniDashboard | Dashboard only | All feature nav | `/dashboard` only | All feature routes | View read-only dashboard | 4/10 | 4/10 | N/A | None |
| Anonymous | N/A | N/A | `/login` | None | None | All | Public routes: `/`, `/login`, `/register`, `/forgot-password`, `/about`, `/help`, `/contact`, `/pricing`, `/terms`, `/privacy` | All authenticated routes | View public marketing pages, register, login | 6/10 | 7/10 | N/A | Yes (public routes) |

## Workflows by Persona

### Super Admin / Admin

1. Login → AdminDashboard
2. Review pending users → approve/reject
3. Manage roles → assign admin/super_admin/placement_officer
4. Moderate jobs/events → approve content
5. View analytics/activity logs
6. Manage support tickets
7. Oversee placement drives (admin access to `/admin/placement-drives/*`)

### Placement Officer

1. Login → PlacementDashboard
2. Create/view companies
3. Create/view placement drives
4. Add eligibility rules
5. Manage applicants
6. Schedule interviews
7. Create/withdraw offers
8. View reports

### Student

1. Register → pending approval
2. Admin approves → login → AlumniDashboard
3. Complete profile
4. Browse jobs → apply
5. Track applications on `/my-applications`
6. Request mentorship
7. Join groups/events
8. View placement drives and status

### Alumni

1. Register → pending approval
2. Admin approves → login → AlumniDashboard
3. Complete profile
4. Browse directory, connect with alumni
5. Apply to jobs, post jobs (if employer hybrid)
6. Become mentor / request mentorship
7. Join groups/events
8. Alumni giving contributions

### Employer

1. Register → pending approval
2. Admin approves → login → AlumniDashboard
3. Complete company profile
4. Post jobs
5. Manage applications
6. Create offer letters
7. View events/news (no directory/mentorship/groups)

### Mentor

1. Alumni/student approved → apply as mentor
2. Admin approves mentor application
3. Set availability, bio, slots
4. Receive mentee requests
5. Accept/reject requests
6. Schedule sessions
7. Record session notes

## Test Account Gaps

| Persona | Canonical Account | Status |
|---------|-------------------|--------|
| Super Admin | `ashwinproject2024@gmail.com` | ✅ |
| Admin | `rashwin.kumar0120@gmail.com` | ✅ |
| Placement Officer | `placement.officer@forgecircle.in` | ✅ |
| Student | `forgeashtech@gmail.com` / `student1@example.com` | ✅ |
| Alumni | `forgeash320@gmail.com` | ✅ |
| Employer | `forgeash83@gmail.com` | ✅ |
| Pending Alumni | `alumni.pending@forgecircle.in` | ✅ |
| Rejected Alumni | `alumni.rejected@forgecircle.in` | ✅ |
| Blocked User | None | ⚠️ Not created |
| Anonymous | N/A | ✅ (default browser) |

## Missing Workflow Tests

| Workflow | Severity | Reason |
|----------|----------|--------|
| Pending → Approved transition | P1 | `alumni-lifecycle.spec.ts` skipped |
| Rejected user flow | P2 | No test account flow beyond rejection page |
| Blocked user read-only dashboard | P2 | No blocked test account |
| Employer full lifecycle | P1 | Tests skipped due to credentials |
| Student dashboard distinctness | P2 | Student shares AlumniDashboard |
| Employer dashboard distinctness | P2 | Employer shares AlumniDashboard |
| Admin approval workflow | P1 | Only job approval tested |
| Super admin-specific workflow | P2 | No dedicated super admin tests |

---

**Evidence source:** Static code reverse-engineering of route guards, Navigation.js, AuthContext.js, and dashboard components. No MCP SQL used as product proof.
