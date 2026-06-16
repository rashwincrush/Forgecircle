# Routes Inventory - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05  
**Total Routes:** 70+  
**Total Pages:** 21

---

## Public Routes (No Authentication Required)

| Route Path | Component | Description | UI Elements |
|------------|-----------|-------------|-------------|
| `/` | HomePage | Landing page | Logo, navigation, hero section, features |
| `/home` | HomePage | Landing page (alias) | Same as above |
| `/login` | Login | User login form | Email input, password input, submit button, forgot password link |
| `/forgot-password` | ForgotPassword | Password reset request | Email input, submit button |
| `/register` | EnhancedRegister | User registration | Name, email, password, role selection, graduation year, degree, department |
| `/verify-email` | VerifyEmailPage | Email verification | Verification code input, resend button |
| `/auth/callback` | AuthCallback | OAuth callback handler | Loading state |
| `/about` | AboutPage | About the platform | Static content, back button |
| `/terms-of-service` | TermsOfService | Terms of service | Static content |
| `/privacy-policy` | PrivacyPolicy | Privacy policy | Static content |
| `/help` | HelpCenter | Help center FAQ | FAQ accordion, links to register/login/contact |
| `/contact` | ContactUs | Contact form | Name, email, role, subject, message inputs, submit button |

---

## Authenticated Routes (Login Required)

### Core User Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/dashboard` | AlumniDashboard / AdminDashboard | All roles | `access:dashboard` | `profiles` (read), `notifications` (read), activity stats | Dashboard widgets, stats cards, activity feed |
| `/profile` | Profile | All roles | `access:profile_settings` | `profiles` (read/update), `degrees` (read/update), avatar upload | Profile form, avatar upload, degree inputs, social links |
| `/profile/security` | Security | All roles | `access:profile_settings` | `profiles` (read/update), `security_questions` (read/update), `user_data_exports` (read/create) | Password form, security question form, data export button |
| `/settings/notifications` | NotificationSettings | All roles | `access:profile_settings` | `notification_preferences` (read/upsert), `profiles` (read/update) | Toggle switches for notification groups, digest frequency buttons |
| `/update-password` | UpdatePassword | All roles | None | `auth.updateUser` (Supabase Auth) | Current password, new password, confirm password inputs |
| `/complete-profile` | ProfileCompletion | All roles | None | `profiles` (read/update) | Profile completion form |
| `/profile-completion` | ProfileCompletion | All roles | None | Same as above | Same as above |

### Directory Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/directory` | DirectoryPage | alumni, student, admin, super_admin | `view:alumni_directory` | `directory_profiles_public` (read), `connections` (read/create) | Search input, filter bar, profile cards, connection buttons |
| `/directory/:id` | AlumniProfile | alumni, student, admin, super_admin | `view:alumni_directory` | `directory_profiles_public` (read), `connections` (read/create/update), `contact_info` (read) | Profile details, connection request/accept/reject buttons, contact info (locked/unlocked) |
| `/profile/:userId` | UserProfilePage | admin, super_admin | `view:alumni_directory` | `directory_profiles_public` (read), `adminUsersUpdateProfileApproval`, `adminUsersToggleActive`, `adminUsersSoftDelete`, `adminUsersPurgeData`, `adminUsersDeleteAuthUser` | Profile details, admin action buttons (approve, reject, block, soft delete, purge, delete auth) |

### Jobs Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/jobs` | JobsPage | All roles | `view:jobs` | `jobs` (read), `job_applications` (read) | Filter bar, job cards, load more button |
| `/jobs/:id` | JobDetails | All roles | `view:jobs` | `jobs` (read), `job_applications` (read/create), `companies` (read) | Job details, apply button, bookmark button |
| `/jobs/:id/edit` | EditJob | employer (approved) | `post:jobs` | `jobs` (read/update) | Job edit form |
| `/jobs/edit/:id` | EditJob | employer (approved) | `post:jobs` | Same as above | Same as above (legacy route) |
| `/jobs/post` | PostJob | employer (approved) | `post:jobs` | `jobs` (create), `companies` (read) | Job creation form |
| `/jobs/post/select` | PostJobSelection | employer (approved) | `post:jobs` | `companies` (read) | Company selection, job creation form |
| `/jobs/post/link` | PostJobWithLink | employer (approved) | `post:jobs` | `jobs` (create) | External job link form |
| `/jobs/create` | PostJob | employer (approved) | `post:jobs` | Same as /jobs/post | Redirect to /jobs/post |
| `/jobs/applications` | ApplicationTracking | All roles | `apply:jobs` | `job_applications` (read) | Application list, status filters |
| `/jobs/applications/:id` | ApplicationTracking | All roles | `apply:jobs` | Same as above | Same as above |
| `/jobs/:jobId/apply` | JobApplyRedirect | All roles | `apply:jobs` | None | Redirect to job details |
| `/jobs/:jobId/application-success` | JobDetails | All roles | `apply:jobs` | None | Redirect to /jobs/applications |
| `/jobs/:jobId/manage` | ManageJobApplications | employer | `view:job_applications` | `job_applications` (read/update), `profiles` (read) | Application list, accept/reject buttons |
| `/jobs/:id/applications` | ManageJobApplications | employer | `view:job_applications` | Same as above | Same as above |
| `/my-applications` | JobApplicationStatus | All roles | `apply:jobs` | `job_applications` (read) | Application status cards |
| `/jobs/:jobId/applicants/:id` | AlumniProfile | employer | `view:alumni_directory` | `directory_profiles_public` (read) | Applicant profile view |
| `/jobs/alerts` | JobAlerts | All roles | `view:jobs` | `job_alerts` (read/create/update), `jobs` (read) | Alert creation form, alert list |
| `/companies/:id` | PublicCompanyProfile | All roles | None | `companies` (read), `jobs` (read) | Company details, job listings |
| `/company/edit` | EditCompanyProfile | employer | `manage:company_profile` | `companies` (read/update) | Company edit form |

### Events Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/events/*` | EventsPage (nested routes) | All roles | `access:events` | `events` (read/create/update), `event_attendees` (read/create/update) | Event list, event details, registration forms |
| `/events/` | EventsList | All roles | `access:events` | `events` (read) | Event cards, filter bar |
| `/events/new` | CreateEvent | admin, super_admin | `events:create` | `events` (create) | Event creation form |
| `/events/create` | CreateEvent | admin, super_admin | `events:create` | Same as above | Same as above |
| `/events/:id` | EventDetail | All roles | `access:events` | `events` (read), `event_attendees` (read/create/update) | Event details, register/unregister buttons |
| `/events/:id/edit` | EditEvent | admin, super_admin | `events:create` | `events` (read/update) | Event edit form |
| `/events/:id/feedback` | EventFeedback | All roles | `access:events` | `event_feedback` (create) | Feedback form (rating, comments) |
| `/events/my-registrations` | MyRegistrationsList | All roles | `access:events` | `event_attendees` (read) | Registered events list |
| `/admin/events/:id/feedback` | EventFeedbackReport | admin, super_admin | `access:all` | `event_feedback` (read) | Feedback report table |
| `/admin/events/moderation` | EventModerationPanel | admin, super_admin | `access:all` | `events` (read/update) | Moderation queue, approve/reject buttons |

### Groups Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/groups/*` | GroupsPage (nested routes) | alumni, student, admin, super_admin | `access:groups` | `groups` (read/create/update), `group_members` (read/create/update/delete) | Group list, group details, member management |
| `/groups/` | GroupsList | alumni, student, admin, super_admin | `access:groups` | `groups` (read) | Group cards, filter bar |
| `/groups/new` | CreateGroup | alumni, admin, super_admin | `groups:create` | `groups` (create) | Group creation form |
| `/groups/:id` | GroupDetail | alumni, student, admin, super_admin | `access:groups` | `groups` (read), `group_members` (read/create/update/delete), `group_posts` (read/create) | Group details, join/leave buttons, posts, comments |
| `/groups/:id/manage` | GroupManage | group admin, site admin | `access:groups` | `groups` (read/update), `group_members` (read/update/delete), `group_invitations` (create), `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc` | Group settings, member management, pending requests, approve/reject/archive buttons |
| `/admin/groups` | AdminGroupsPage | admin, super_admin | `access:all` | `groups` (read), `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc`, `deleteGroupRpc` | Group admin table, approve/reject/archive/delete buttons, filters |

### Mentorship Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/mentorship` | MentorshipLayout | All roles | `request:mentorship` | `get_mentors_for_current_mentee` (RPC), `mentorship_requests` (read/create/update), `mentorship_relationships` (read) | Tab navigation (find, requests, mentee, settings) |
| `/mentorship/info` | MentorshipInfo | All roles | `request:mentorship` | None | Static content, links to mentorship features |
| `/mentorship/find` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=find |
| `/mentorship/my-requests` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=requests&sub=sent |
| `/mentorship/requests-to-me` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=requests&sub=received |
| `/mentorship/requests` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=requests&sub=sent |
| `/mentorship/me` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=mentee |
| `/mentorship/my-mentorships` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=mentee |
| `/mentorship/become-mentor` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=settings&mode=mentor |
| `/mentorship/become-mentee` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=settings&mode=mentee |
| `/mentorship/mentor/:id` | MentorProfile | All roles | `view:alumni_directory` | `v_mentors_public` (read), `mentorship_requests` (create) | Mentor profile, request mentorship button |
| `/mentorship/mentor-settings` | MentorshipLayout (redirect) | All roles | `request:mentorship` | Same as above | Redirect to /mentorship?tab=settings&mode=mentor |

### Messages Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/messages` | Messages | All roles | `message:users` | `dm_threads` (read/create), `dm_participants` (read/create), `dm_messages` (read/create) | Conversation list, chat window, message input, new conversation modal |

### Notifications Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/notifications` | NotificationsPage | All roles | None | `notifications` (read/update) | Notification list, mark as read buttons, filter tabs |

### Admin Routes

| Route Path | Component | Required Role | Permission | API Calls | UI Elements |
|------------|-----------|--------------|------------|----------|-------------|
| `/admin/analytics` | Analytics | admin, super_admin | `access:all` | Various analytics RPCs | Analytics charts, stats cards |
| `/admin/users` | AdminUsersPage | admin, super_admin | `access:all` | `profiles` (read/update), `adminUsersUpdateProfileApproval`, `adminUsersToggleActive`, `adminUsersSoftDelete` | User table, approve/reject/block/soft delete buttons, filters |
| `/admin/activity-logs` | ActivityLogs | admin, super_admin | `access:all` | `activity_events` (read), `admin_actions` (read) | Activity log table, filters |
| `/admin/settings` | AdminSettings | admin, super_admin | `access:all` | Various admin settings RPCs | Settings forms, toggle switches |
| `/admin/csv` | CSVImportExport | admin, super_admin | `access:all` | CSV import/export RPCs | File upload, download buttons |
| `/admin/data-tools` | DataTools | admin, super_admin | `access:all` | Various data tools RPCs | Data validation, cleanup tools |
| `/admin/events/:id/feedback` | EventFeedbackReport | admin, super_admin | `access:all` | `event_feedback` (read) | Feedback report table |
| `/admin/mentor-approvals` | AdminMentorApprovals | admin, super_admin | `access:all` | `profiles` (read/update), `adminUpdateMentorStatus` | Mentor approval queue, approve/reject buttons |
| `/admin/verify` | DataVerificationDashboard | admin, super_admin | `access:all` | Data verification RPCs | Verification dashboard, validation tools |
| `/admin/groups` | AdminGroupsPage | admin, super_admin | `access:all` | `groups` (read), `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc`, `deleteGroupRpc` | Group admin table, approve/reject/archive/delete buttons |
| `/admin/email-templates` | EmailTemplateManager | admin, super_admin | `access:all` | `email_templates` (read/create/update/delete) | Email template list, create/edit buttons |
| `/admin/email-templates/new` | EmailTemplateEditor | admin, super_admin | `access:all` | `email_templates` (create) | Email template form |
| `/admin/email-templates/:id` | EmailTemplateEditor | admin, super_admin | `access:all` | `email_templates` (read/update) | Email template form |
| `/admin/feedback` | FeedbackReport | admin, super_admin | `view:feedback_reports` | `user_feedback` (read) | Feedback report table |
| `/admin/insights` | AdminNarrativeCard | admin, super_admin | `access:all` | Admin insights RPCs | Institutional insights cards |

---

## Special Routes

| Route Path | Component | Description | UI Elements |
|------------|-----------|-------------|-------------|
| `/rejection` | RejectionPage | Account rejection page | Rejection message, contact support link |
| `/pending-approval` | PendingApprovalPage | Pending approval page | Approval pending message |
| `/access-denied` | AccessDenied | Access denied page | Access denied message |
| `*` | Navigate to /dashboard | Catch-all redirect | None |

---

## Route Guards

### ProtectedRoute
- Wraps authenticated routes
- Checks `requiredPermission` against user permissions
- Redirects to `/access-denied` if permission missing

### RequireCompleteProfile
- Checks if user has completed their profile
- Redirects to `/complete-profile` if incomplete

### ApprovedGuard
- Checks if employer is approved
- Shows skeleton while checking
- Redirects or blocks access if not approved

### RequireGroupAdmin
- Checks if user is group admin or site admin
- Redirects to group detail if not authorized

---

## Role-Based Route Access Summary

| Role | Accessible Routes |
|------|-------------------|
| **student** | Dashboard, profile, directory, jobs (view/apply), events, groups, mentorship, messages, notifications, settings |
| **alumni** | All student routes + jobs (post if approved), groups (create), mentorship (become mentor) |
| **employer** | Dashboard, profile, jobs (view/post/manage), companies, events, messages, notifications, settings. Redirected from directory and groups |
| **admin** | All user routes + all admin routes (except super_admin-only) |
| **super_admin** | All routes including data purge, auth user deletion, permanent group deletion |

---

## Legacy Routes (Redirects)

| Legacy Route | Redirects To |
|--------------|--------------|
| `/jobs/create` | `/jobs/post` |
| `/jobs/edit/:id` | `/jobs/:id/edit` |
| `/directory-actions` | `/directory` |
| `/mentorship/find` | `/mentorship?tab=find` |
| `/mentorship/my-requests` | `/mentorship?tab=requests&sub=sent` |
| `/mentorship/requests-to-me` | `/mentorship?tab=requests&sub=received` |
| `/mentorship/requests` | `/mentorship?tab=requests&sub=sent` |
| `/mentorship/me` | `/mentorship?tab=mentee` |
| `/mentorship/my-mentorships` | `/mentorship?tab=mentee` |
| `/mentorship/become-mentor` | `/mentorship?tab=settings&mode=mentor` |
| `/mentorship/become-mentee` | `/mentorship?tab=settings&mode=mentee` |
| `/mentorship/mentor-settings` | `/mentorship?tab=settings&mode=mentor` |

---

## Total Count Summary

- **Public Routes:** 12
- **Authenticated Routes:** 58+
- **Admin Routes:** 15
- **Legacy Redirects:** 11
- **Total Unique Routes:** 70+
