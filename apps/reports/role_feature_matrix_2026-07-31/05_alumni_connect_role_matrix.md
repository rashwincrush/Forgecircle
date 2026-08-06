# Alumni Connect — Role × Feature Matrix & Flows

**Scope:** This matrix covers the `alumni_connect` package only. It describes which tenant roles can access which modules/features and what they can do inside each one. Features gated to other packages (`placements_enabled`, `companies_enabled`, `outcome_evidence_center_enabled`, `alumni_giving_enabled`) are excluded from the matrix but noted where a role still holds the underlying permission.

**Package-level change (2026-08-08):** The `alumni_connect` package now excludes the `placement_officer` role via `packages.metadata.excluded_roles`. This is enforced in `can_access_feature()`, `get_app_context()`, and `get_entitled_features()`. As a result, `placement_officer` cannot access any `alumni_connect` feature in an `alumni_connect` tenant, but remains active in `placements` and `complete_campus` tenants.

**Sources:**
- `public.packages` + `public.package_features` — package boundary for `alumni_connect`.
- `public.role_permissions` + `public.permission_catalog` — canonical tenant role permissions.
- `apps/reports/role_feature_matrix_2026-07-31/role_feature_matrix.json` — UI modules, routes, and access levels per role.
- `apps/reports/role_feature_matrix_2026-07-31/demo-walkthroughs/*` — role-specific demo intros and per-module flows.

**Note on data quality:** `role_feature_matrix.json` does not contain a full entry for `institute_admin` and under-maps `institute_owner` (only dashboard, events, groups, alumni-giving, news, admin-console, i18n). The matrix below corrects both using live `public.role_permissions` so that `institute_admin` and `institute_owner` show their actual admin-level access to all Alumni Connect modules.

---

## 1. Roles involved in Alumni Connect

| # | Role | Display name | What they are |
|---|---|---|---|
| 1 | `alumni` | Alumni | Graduates who network, mentor, refer jobs, and engage with the community. |
| 2 | `student` | Student | Current students who consume opportunities and request mentorship. |
| 3 | `admin` | Program Admin | Day-to-day program manager who approves content, moderates, and runs the community. |
| 4 | `institute_admin` | Institute Admin | Institutional admin with full Alumni Connect + tenant governance rights. |
| 5 | `institute_owner` | Institute Owner | Top authority; full admin rights + ownership transfer / tenant-wide settings. |
| 6 | `employer` | Employer | External recruiter/hiring partner who posts jobs, creates events, and manages company profile. |

---

## 2. Feature / Module × Role matrix

Legend: **Full** = create / manage / moderate; **Read** = view / list / consume; **Own** = read/edit only their own data; **Partial** = some sub-features; **—** = not accessible.

### 2.1 Core engagement modules

| Module | Sub-modules (routes) | Alumni | Student | Program Admin | Institute Admin | Institute Owner | Employer |
|---|---|---|---|---|---|---|---|
| **Home / Dashboard** | `/dashboard` | Read | Read | Read | Read | Read | Read |
| **Alumni Directory** | `/directory` | Read (view/search/connect) | Read (view/search) | Read (view/search) | Read | Read | — |
| **Jobs & Opportunities** | `/jobs`, `/jobs?source=campus`, `/jobs?source=employer`, `/jobs?source=alumni`, `/jobs/saved`, `/jobs/alerts`, `/jobs/post`, `/jobs/manage` | View + Post referrals | View + Apply | Full (view/post/manage/approve) | Full | Full | Full (post/manage/view applications) |
| **Mentorship** | `/mentorship`, `/mentorship/find`, `/mentorship/my-requests`, `/mentorship/requests-to-me` | Request / be a mentee | Request / be a mentee | Manage program | Manage program | Manage program | — |
| **Events** | `/events`, `/events/create`, `/events/my-registrations`, `/events/hosted` | Read / RSVP | Read / RSVP | Full (create/approve/manage) | Full | Full | Full (create) |
| **Groups** | `/groups`, `/groups/:id/manage` | Read / Join | Read / Join | Full (create/moderate) | Full | Full | Read / Join |
| **Messaging** | `/messages` | Send | Send | Send | Send | Send | Send |
| **News** | `/news`, `/admin/news` | Read | Read | Full (create/manage) | Full | Full | Read |
| **Notifications** | `/notifications` | Read | Read | Full (manage settings/send) | Full | Full | Read |
| **Privacy Center** | `/privacy-center` | Own | Own | Full (manage tenant consent + own) | Full | Full | Own |
| **Profile** | `/profile` | Own | Own | Own | Own | Own | Own + company profile |
| **Admin Console** | `/admin/*` (users, approvals, reports, settings, CSV, etc.) | — | — | Full | Full | Full | — |

### 2.2 What each role can do inside each module

| Module | Alumni | Student | Admin / Institute Admin / Institute Owner | Employer |
|---|---|---|---|---|
| **Alumni Directory** | Search by year, company, industry, location; view profiles; connect/bookmark. | Same as alumni. | Same as alumni + can moderate profiles and approve directory entries. | — |
| **Jobs** | View all job sources; save jobs; set alerts; post alumni/referral jobs. | View all job sources; save; set alerts; **apply** to jobs. | View all jobs; post; manage approvals; see applicants (when package includes job applications). | Post jobs; manage own jobs; view applications for own jobs. |
| **Mentorship** | Find mentors; send mentee requests; view my mentorships. | Same as alumni. | Match mentees/mentors; manage approvals; view all mentorships. | — |
| **Events** | Browse; RSVP; view my registrations; submit feedback. | Same as alumni. | Create/approve/reject events; manage attendees; export feedback CSV. | Create events; manage own events; use events for recruiting. |
| **Groups** | Browse groups; join/leave; post/comment (if group allows). | Same as alumni. | Create/approve/moderate groups; remove members; set admin-only posts. | Browse/join groups. |
| **Messaging** | DM other members; group chats; read receipts. | Same as alumni. | DM any member; admin announcement channels. | DM students/alumni; company group chats. |
| **News** | Read announcements and achievements. | Same as alumni. | Publish/edit news; manage categories; view analytics. | Read. |
| **Notifications** | Receive and view notifications. | Same as alumni. | Configure notification templates; send broadcast notifications. | Receive/view. |
| **Privacy Center** | Request data export/deletion; manage consent. | Same as alumni. | Manage tenant privacy policy; process DPDP/GDPR requests. | Own data + company data. |
| **Profile** | Edit own profile; manage social links; upload avatar. | Same as alumni. | Edit own profile; moderate other profiles. | Edit own profile + company profile. |
| **Admin Console** | — | — | User management; profile approvals; content moderation; analytics; CSV import/export; settings; mentor approvals. | — |

---

## 3. End-to-end role flows

### 3.1 Alumni flow

1. **Login** → lands on `/alumni-dashboard`.
2. **Discover** → `/directory` to find batchmates, filter by company/location, view profiles, send connection requests.
3. **Opportunities** → `/jobs` to browse campus, employer, and alumni-referral jobs; save jobs; set `/jobs/alerts`.
4. **Refer** → from `/jobs/post` create an alumni/referral job for students.
5. **Mentor / be mentored** → `/mentorship` to find a mentor or become one; manage requests.
6. **Engage** → `/events` to RSVP; `/groups` to join batch/interest groups; `/messages` to DM.
7. **Stay updated** → `/news` and `/notifications`.
8. **Settings** → `/profile` and `/privacy-center`.

### 3.2 Student flow

1. **Login** → lands on `/student-dashboard`.
2. **Browse alumni** → `/directory` to find mentors and industry connections.
3. **Find jobs** → `/jobs` (campus/employer/alumni-referral); save; apply.
4. **Request mentorship** → `/mentorship/find` and send mentee request.
5. **Engage** → RSVP to `/events`; join `/groups`; `/messages` with mentors/alumni.
6. **News / Notifications** → keep up with campus and alumni updates.
7. **Profile / Privacy** → manage own data and consent.

### 3.3 Program Admin / Institute Admin / Institute Owner flow

1. **Login** → `/admin-dashboard` or `/super-admin-dashboard`.
2. **Admin Console** → `/admin/users` (manage/approve members), `/admin/worklist` (pending approvals), `/admin/reports` (content reports), `/admin/settings` (tenant config).
3. **Content moderation** → `/admin/events/moderation`, `/admin/groups`, `/admin/news`, `/admin/mentor-approvals`.
4. **Community building** → create `/events`, `/news`, `/groups`; manage `/mentorship` program.
5. **Jobs** → post/approve jobs; manage job postings.
6. **Analytics** → `/admin/analytics` and `/admin/insights` to track engagement.
7. **Governance** → Institute Admin / Owner also manage tenant members (`tenant.members.manage`, `tenant.members.assign_admin`) and settings; Owner can transfer ownership.

### 3.4 Employer flow

1. **Login** → `/employer-dashboard`.
2. **Company profile** → `/company` to manage company info and team.
3. **Jobs** → `/jobs/post`, `/jobs/manage`, `/jobs/:jobId/applicants` to post and track applications.
4. **Events** → `/events/create` for hiring/campus events.
5. **Networking** → `/groups` and `/messages` to engage with the community.
6. **News/Notifications** → stay updated.

---

## 4. Permission-to-feature mapping gaps

These are worth fixing in the canonical source so the matrix stays in sync:

- `institute_admin` is missing from `role_feature_matrix.json`.
- `institute_owner` in `role_feature_matrix.json` is under-mapped (missing directory, jobs, mentorship, messaging, notifications, profile).
- `02_role_module_summary.md` shows `Student` Directory = `None`, but both `role_feature_matrix.json` and `public.role_permissions` grant `directory.alumni.view` to students.
- `app_core_enabled` and `profiles_enabled`/`support_assistant_enabled` feature-permission requirement keys do not cleanly map to the UI manifest keys (`access:dashboard`, `profile.settings.access`, etc.).

---

## 5. Summary

- **Alumni / Students are the consumers:** directory, jobs, mentorship, events, groups, messaging, news, notifications, privacy, profile.
- **Admin / Institute Admin / Institute Owner are the governors:** all of the above + admin console + content moderation + approvals + analytics + member management.
- **Employers are external talent partners:** company profile, job posting/management, events, groups, messaging, news, notifications.
- **Placement Officers are NOT part of Alumni Connect.** They are package-excluded via `packages.metadata.excluded_roles` in `alumni_connect` and can only operate in `placements` or `complete_campus` packages.
- **Alumni Connect does NOT include:** formal job applications, employer job board, placement drives, company CRM, outcome evidence, or alumni giving. Those live in `placements`, `companies`, `alumni_giving`, or `complete_campus` packages.
