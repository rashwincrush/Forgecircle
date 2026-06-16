# Stage 1: Feature and Schema Inventory
**ForgeCircle Golden Dataset Regression Suite**

Generated: 2026-06-05
Project ID: sjksibkuxvduuuvakwqx

---

## 1. ROUTES INVENTORY

### Public Routes (No Auth Required)
- `/` - Landing page (redirects to HomePage)
- `/home` - Landing page
- `/login` - Login page
- `/register` - Registration page
- `/forgot-password` - Password reset
- `/verify-email` - Email verification
- `/terms-of-service` - Terms of Service
- `/privacy-policy` - Privacy Policy
- `/help` - Help Center
- `/contact` - Contact Us
- `/about` - About Page
- `/update-password` - Password update
- `/auth/callback` - Auth callback

### Authenticated Routes

#### Core Navigation
- `/dashboard` - Role-specific dashboard (AlumniDashboard for student/alumni/employer, AdminDashboard for admin/super_admin)
- `/profile` - Profile settings
- `/profile/security` - Security settings
- `/settings/notifications` - Notification settings

#### Directory Module
- `/directory` - Alumni directory (hidden for employers)
- `/directory/:id` - Individual alumni profile
- `/directory-actions` - Redirects to /directory

#### Events Module
- `/events/*` - Events hub
- `/events/` - Events list
- `/events/new` - Create event (requires events:create permission)
- `/events/create` - Create event (redirects to /events/new)
- `/events/:id` - Event detail
- `/events/:id/edit` - Edit event (requires events:create permission)
- `/events/:id/feedback` - Event feedback
- `/events/my-registrations` - My event registrations
- `/admin/events/:id/feedback` - Admin event feedback report
- `/admin/events/moderation` - Event moderation panel

#### Jobs Module
- `/jobs` - Job listings
- `/jobs/alerts` - Job alerts
- `/jobs/post` - Post job (requires approved-employer guard)
- `/jobs/post/select` - Post job selection
- `/jobs/post/link` - Post job with link
- `/jobs/create` - Create job (redirects to /jobs/post)
- `/jobs/applications` - Application tracking
- `/jobs/applications/:id` - Application tracking
- `/jobs/:jobId/apply` - Apply redirect (redirects to job details)
- `/jobs/:jobId/application-success` - Application success redirect
- `/jobs/:id` - Job details
- `/jobs/:id/edit` - Edit job
- `/jobs/edit/:id` - Edit job (legacy)
- `/jobs/:jobId/manage` - Manage job applications
- `/jobs/:id/applications` - Manage job applications
- `/jobs/:jobId/applicants/:id` - Applicant profile
- `/my-applications` - My application status

#### Mentorship Module
- `/mentorship` - Mentorship hub (canonical route with query params)
- `/mentorship/info` - Mentorship information
- `/mentorship/find` - Find mentors (redirects to /mentorship?tab=find)
- `/mentorship/my-requests` - My requests (redirects to /mentorship?tab=requests&sub=sent)
- `/mentorship/requests-to-me` - Requests to me (redirects to /mentorship?tab=requests&sub=received)
- `/mentorship/requests` - Requests (redirects to /mentorship?tab=requests&sub=sent)
- `/mentorship/me` - My mentorships (redirects to /mentorship?tab=mentee)
- `/mentorship/my-mentorships` - My mentorships (redirects to /mentorship?tab=mentee)
- `/mentorship/become-mentor` - Become mentor (redirects to /mentorship?tab=settings&mode=mentor)
- `/mentorship/become-mentee` - Become mentee (redirects to /mentorship?tab=settings&mode=mentee)
- `/mentorship/mentor/:id` - Mentor profile
- `/mentorship/mentor-settings` - Mentor settings (redirects to /mentorship?tab=settings&mode=mentor)

#### Groups Module
- `/groups/*` - Groups hub (hidden for employers)
- `/groups/` - Groups list
- `/groups/new` - Create group (requires groups:create permission)
- `/groups/:id` - Group detail
- `/groups/:id/manage` - Manage group (requires group admin)

#### Messages Module
- `/messages` - Messaging system

#### Admin Module
- `/admin/analytics` - Analytics dashboard
- `/admin/users` - User management
- `/admin/activity-logs` - Activity logs
- `/admin/settings` - Admin settings hub
- `/admin/csv` - CSV import/export
- `/admin/data-tools` - Data validation tools
- `/admin/events/:id/feedback` - Event feedback report
- `/admin/mentor-approvals` - Mentorship approvals
- `/admin/verify` - Data verification dashboard
- `/admin/groups` - Admin groups page
- `/admin/email-templates` - Email template manager
- `/admin/email-templates/new` - New email template
- `/admin/email-templates/:id` - Edit email template
- `/admin/feedback` - Feedback reports
- `/admin/insights` - Institutional insights

#### Other
- `/complete-profile` - Profile completion
- `/rejection` - Account rejection page
- `/pending-approval` - Pending approval page
- `/profile-completion` - Profile completion (duplicate)
- `/access-denied` - Access denied page

---

## 2. MODULES AND SUBMODULES

### Directory Module
**Status:** IMPLEMENTED
**Submodules:**
- Directory listing with search and filters
- Individual profile view
- Connection actions (request, accept, decline, remove)
- Share profile
- Message integration

**Buttons/Actions:**
- Connect button
- Accept connection
- Decline connection
- Remove connection
- Share profile
- Message button
- Search input
- Filter chips

### Events Module
**Status:** IMPLEMENTED
**Submodules:**
- Events list/calendar
- Event detail view
- Event creation/editing
- RSVP management
- Feedback submission
- Volunteer signup
- My registrations
- Event moderation (admin)

**Buttons/Actions:**
- Attend Event (RSVP)
- Cancel registration
- Volunteer checkbox
- Submit feedback
- Create event
- Edit event
- Delete event
- Export volunteers (admin)
- View attendees

### Jobs Module
**Status:** IMPLEMENTED
**Submodules:**
- Job listings
- Job details
- Job posting (3 methods: form, selection, link)
- Job application (in-app)
- Application tracking
- Job management (employer)
- Job alerts
- Bookmarked jobs

**Buttons/Actions:**
- Apply now
- Edit job
- Manage applications
- Connect with employer
- Bookmark job
- Post job
- Withdraw application
- Accept/reject offer

### Mentorship Module
**Status:** IMPLEMENTED
**Submodules:**
- Mentor directory
- Find mentors
- My requests (sent)
- Requests to me (received)
- My mentorships (active)
- Mentor profile
- Become mentor/mentee
- Mentor settings
- Session scheduling
- Admin mentor approvals

**Buttons/Actions:**
- Request mentorship
- Accept request
- Decline request
- Cancel request
- Schedule session
- View mentor profile
- Become mentor
- Become mentee

### Groups Module
**Status:** IMPLEMENTED
**Submodules:**
- Groups list
- Group detail
- Create group
- Manage group
- Group membership
- Comments/discussions

**Buttons/Actions:**
- Create group
- Join group
- Leave group
- Manage group
- Post comment

### Messages Module
**Status:** IMPLEMENTED
**Submodules:**
- Conversation list
- Chat window
- Connections panel
- New conversation
- Message attachments

**Buttons/Actions:**
- Send message
- Start conversation
- Switch between Chats/Connections tabs
- Disconnect

### Admin Module
**Status:** IMPLEMENTED
**Submodules:**
- User management (approvals, rejections, blocking)
- Content approval
- System administration (super admin assignment)
- Security check
- Reports & data management
- CSV import/export
- Data validation tools
- Analytics
- Activity logs
- Email template management
- Event moderation
- Mentorship approvals
- Data verification
- Groups management
- Feedback reports

**Buttons/Actions:**
- Approve user
- Reject user
- Block user
- Unblock user
- Delete user
- Change role
- Assign super admin
- Revoke super admin
- Export CSV
- Import CSV
- Run data validation
- View feedback reports
- Approve content
- Reject content

---

## 3. DATABASE TABLES INVENTORY

### Core Tables
- **profiles** - User profiles (114 rows)
  - Key columns: id, email, first_name, last_name, role, is_admin, is_employer, is_mentor, mentor_status, mentee_status, alumni_verification_status
  - Roles: student, alumni, employer, admin, super_admin, mentor

- **event_attendees** - Event RSVPs
  - Key columns: id, event_id, user_id, attendance_status, wants_to_volunteer

- **event_feedback** - Event feedback
  - Key columns: id, event_id, user_id, rating, comments

- **events** - Events
  - Key columns: id, title, description, start_date, end_date, venue, location, event_type, organizer_id

- **jobs** - Job postings
  - Key columns: id, title, description, posted_by, status, application_deadline, salary_min, salary_max

- **job_applications** - Job applications
  - Key columns: id, job_id, applicant_id, status, cover_letter, resume_url

- **job_alerts** - Job alerts
  - Key columns: id, user_id, criteria, is_active

- **groups** - Groups
  - Key columns: id, name, description, creator_id, is_private

- **group_memberships** - Group memberships
  - Key columns: id, group_id, user_id, role, status

- **connections** - User connections
  - Key columns: id, requester_id, receiver_id, status, pending_side

- **mentorship_relationships** - Active mentorships
  - Key columns: id, mentor_id, mentee_id, status, start_date, end_date

- **mentorship_requests** - Mentorship requests
  - Key columns: id, mentor_id, mentee_id, status, message

- **dm_threads** - Direct message threads
  - Key columns: id, created_by

- **dm_messages** - Direct messages
  - Key columns: id, thread_id, sender_id, content

- **dm_participants** - Thread participants
  - Key columns: id, thread_id, user_id, can_send

- **notifications** - User notifications
  - Key columns: id, user_id, type, title, body, is_read

### Supporting Tables
- **profile_approval_audit** - Approval audit log
- **mentor_calendar_auth** - Google OAuth for mentor calendar
- **mentorship_goals** - Mentorship goals
- **mentorship_progress** - Mentorship progress tracking
- **mentorship_session_feedback** - Session feedback
- **user_data_deletion_requests** - GDPR deletion requests
- **job_alert_matches** - Job alert matches
- **email_queue** - Email queue
- **email_templates** - Email templates
- **offer_letters** - Offer letters
- **sessions_history** - Mentorship sessions
- **ai_usage_logs** - AI feature usage logs

---

## 4. BUTTONS/ACTIONS PER ROLE

### Student Role
**Can Access:**
- Dashboard (AlumniDashboard)
- Directory
- Events (view, RSVP, feedback)
- Jobs (view, apply)
- Mentorship (request mentorship, view requests)
- Groups (view, join)
- Messages (if connected)
- Profile settings

**Cannot Access:**
- Post jobs
- Create events
- Admin functions
- Groups creation

### Alumni Role
**Can Access:**
- Dashboard (AlumniDashboard)
- Directory
- Events (view, RSVP, feedback, create if admin)
- Jobs (view, apply)
- Mentorship (become mentor, request mentorship)
- Groups (view, join, create)
- Messages (if connected)
- Profile settings

**Cannot Access:**
- Post jobs (unless employer)
- Admin functions (unless admin)

### Employer Role
**Can Access:**
- Dashboard (AlumniDashboard)
- Jobs (view, post, manage applications)
- Events (view, RSVP)
- Mentorship (view only)
- Messages (if connected)
- Profile settings
- Company profile edit

**Cannot Access:**
- Directory (redirected to jobs)
- Groups (redirected to events)
- Create events
- Admin functions

### Admin Role
**Can Access:**
- Dashboard (AdminDashboard)
- All user-facing features
- Admin settings (Users, Content, System, Security)
- User management (approve, reject, block)
- Content approval
- Event moderation
- Mentorship approvals
- Data tools
- CSV import/export

**Cannot Access:**
- Super admin exclusive functions

### Super Admin Role
**Can Access:**
- All admin features
- System administration (super admin assignment)
- Feedback reports
- All data management tools
- Role changes for any user

---

## 5. IMPLEMENTATION STATUS CLASSIFICATION

### Implemented and Testable
- ✅ Authentication (login, register, password reset)
- ✅ Profile management
- ✅ Directory with search and filters
- ✅ Connection requests/acceptance/decline
- ✅ Events (list, detail, RSVP, feedback)
- ✅ Jobs (listings, details, in-app application)
- ✅ Job posting (3 methods)
- ✅ Job application tracking
- ✅ Mentorship hub with tabs
- ✅ Mentorship requests
- ✅ Groups (list, detail, create)
- ✅ Messaging (threads, send messages)
- ✅ Admin user management
- ✅ Admin content approval
- ✅ Admin settings hub
- ✅ Notifications

### Partially Implemented
- ⚠️ Job alerts (UI exists, backend partially implemented)
- ⚠️ Mentorship session scheduling (UI exists, Google Meet integration partial)
- ⚠️ Offer letters (UI exists, workflow partial)
- ⚠️ Volunteer coordination (checkbox exists, workflow partial)

### UI Present but Backend Missing
- ❌ None identified

### Backend Present but UI Missing
- ❌ mentorship_goals table (no UI)
- ❌ mentorship_progress table (no UI)
- ❌ mentorship_session_feedback table (no UI)
- ❌ user_data_deletion_requests (no UI)

### Future Features
- 🔮 Advanced analytics
- 🔮 AI-powered job matching
- 🔮 Video integration in mentorship
- 🔮 Advanced group features

### Broken Product Flows
- ⚠️ None identified during inventory (requires runtime testing)

---

## 6. DATA-TESTID SELECTORS

### Authentication
- `login-email-input`
- `login-password-input`
- `login-submit-button`
- `login-error-message`
- `rejection-message`

### Navigation
- `nav-dashboard`
- `nav-directory`
- `nav-events`
- `nav-jobs`
- `nav-mentorship`
- `nav-groups`
- `nav-messages`
- `logout-button`
- `desktop-main-nav`
- `mobile-main-nav`

### Directory
- `directory-card`
- `directory-search-input`
- `connection-request-button`
- `connection-accept-button`
- `connection-reject-button`
- `connection-remove-button`

### Messages
- `messages-page`
- `thread-row`
- `message-send-button`
- `disconnect-cancel`
- `disconnect-confirm`

### Common
- `avatar-skeleton`
- `avatar-initials`
- `message-input`

---

## 7. PERMISSIONS SYSTEM

### Permission Keys
- `access:dashboard`
- `view:alumni_directory`
- `access:events`
- `events:create`
- `view:jobs`
- `post:jobs`
- `apply:jobs`
- `view:job_applications`
- `request:mentorship`
- `access:groups`
- `groups:create`
- `message:users`
- `access:profile_settings`
- `access:all`
- `approve_users`
- `approve_content`
- `manage_settings`
- `view:feedback_reports`

### Role-Permission Mapping
- **student**: access:dashboard, view:alumni_directory, access:events, view:jobs, apply:jobs, request:mentorship, access:groups, message:users, access:profile_settings
- **alumni**: access:dashboard, view:alumni_directory, access:events, events:create, view:jobs, apply:jobs, request:mentorship, access:groups, groups:create, message:users, access:profile_settings
- **employer**: access:dashboard, access:events, view:jobs, post:jobs, view:job_applications, message:users, access:profile_settings
- **admin**: All permissions except super_admin exclusive
- **super_admin**: All permissions

---

## 8. CLEANUP STRATEGY CONSIDERATIONS

### Tables to Clean (E2E_RUN_ID tagged)
- profiles (email pattern: e2e_*)
- event_attendees
- event_feedback
- events (created_by E2E users)
- jobs (posted_by E2E users)
- job_applications
- job_alerts
- groups (creator_id E2E users)
- group_memberships
- connections
- mentorship_relationships
- mentorship_requests
- dm_threads
- dm_messages
- dm_participants
- notifications (user_id E2E users)
- offer_letters
- sessions_history

### Tables to Skip (System/Reference)
- profile_approval_audit (keep for audit trail)
- email_queue (auto-processed)
- email_templates (system)
- ai_usage_logs (analytics)

### Cleanup Approach
1. Delete dependent records first (messages, applications, RSVPs)
2. Delete parent records (jobs, events, groups)
3. Delete profiles last (due to FK constraints)
4. Use E2E_RUN_ID in email or metadata for identification
5. Use transaction for atomic cleanup

---

## 9. SEED DATA REQUIREMENTS

### Per Role (4-5 records each)
- **Students**: 5 profiles with student role
- **Alumni**: 5 profiles with alumni role (some as mentors)
- **Employers**: 5 profiles with employer role + company profiles
- **Admins**: 2 profiles with admin role
- **Super Admin**: 1 profile with super_admin role

### Per Module (4-5 records each)
- **Events**: 5 events (2 upcoming, 2 past, 1 ongoing)
- **Jobs**: 5 jobs (2 open, 2 closed, 1 draft)
- **Groups**: 5 groups (2 public, 3 private)
- **Mentorship**: 5 approved mentors, 5 mentorship requests, 2 active relationships

### Relationships
- 10 connection requests (5 pending, 3 accepted, 2 declined)
- 10 job applications (3 pending, 2 accepted, 2 rejected, 3 withdrawn)
- 10 event RSVPs (5 going, 3 attended, 2 cancelled)
- 5 group memberships
- 5 message threads with messages

---

## 10. NEXT STEPS

Stage 1 complete. Proceed to:
- Stage 2: Create FORGECIRCLE_E2E_GOLDEN_DATA_CONTRACT.md
- Stage 3: Implement seed/cleanup scripts
- Stage 4: Write P0 role lifecycle tests
- Stage 5: Button coverage tests
- Stage 6: Generate test report
