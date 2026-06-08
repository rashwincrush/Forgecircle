# STANDALONE PRODUCT CAPABILITY MAP

**Date:** 2026-06-09
**Canonical:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Branch:** `rescue/clean-product-snapshot-20260609`
**Mode:** Discovery Only

---

## 1. Roles

| Role | Description | Access Level |
|------|-------------|--------------|
| public visitor | Not logged in | Landing page, login, register, about, contact, terms, privacy |
| applicant/registering user | Filled registration form | Pending approval page, verify email |
| pending user | Awaiting admin approval | `/pending-approval`, limited dashboard preview |
| rejected user | Admin rejected registration | `/rejection`, can re-register |
| student | Current student | Profile, directory (limited), events, groups, mentorship |
| alumni | Graduated alumni | Full directory, jobs, events, groups, mentorship, messaging |
| mentor | Approved mentor | Mentorship requests, schedule sessions, mentor directory |
| employer | Company/organization | Post jobs, manage applications, company profile |
| admin | Moderator | Content approval, user management, event/group moderation |
| super_admin | Platform owner | All admin features + settings, email templates, analytics |

---

## 2. Module Inventory

### 2.1 Auth Module

| Component | File | Purpose |
|-----------|------|---------|
| Login | `components/Auth/Login.js` | Email/password + social login |
| Register | `components/Auth/EnhancedRegister.js` | Multi-step registration with role selection |
| VerifyEmail | `components/Auth/VerifyEmailPage.js` | Email verification flow |
| PendingApproval | `components/Auth/PendingApprovalPage.js` | Post-registration approval waiting |
| Rejection | `pages/RejectionPage.jsx` | Rejected user message |
| EmployerGuard | `components/Auth/EmployerGuard.js` | Employer-only route protection |
| RoleSelection | `components/Auth/RoleSelection.jsx` | Role picker during registration |
| ProfileGenie | `components/Auth/ProfileGenieStep.jsx` | AI-assisted profile creation |
| PasswordReset | `components/Auth/PasswordResetPage.js` | Forgot password flow |
| SecurityQuestion | `components/Auth/SecurityQuestionReset.jsx` | Security Q&A password recovery |

**Routes:** `/login`, `/register`, `/verify-email`, `/pending-approval`, `/rejection`, `/forgot-password`, `/update-password`, `/auth/callback`, `/complete-profile`

**Backend:** `set-role` edge function, `admin-invite-user`, Supabase Auth

### 2.2 Approval Module

| Feature | Status | UI | DB | RLS |
|---------|--------|-----|-----|-----|
| Admin approve user | COMPLETE | `UserApprovalDashboard.js` | `profiles.approval_status` | YES |
| Admin reject user | COMPLETE | `UserApprovalDashboard.js` | `profiles.approval_status` | YES |
| Auto-notify on approval | COMPLETE | Notification bell | `notifications` table | YES |
| Block rejected users | COMPLETE | `AdminSettings.js` | `profiles.blocked` | YES |

### 2.3 Profile Module

| Component | File | Purpose |
|-----------|------|---------|
| Profile | `components/Auth/Profile.js` | View/edit own profile |
| ProfileSecurity | `components/Auth/ProfileSecurity.js` | Security settings |
| PublicProfile | `components/Profile/PublicProfile.js` | View other user's profile |
| ProfileCard | `components/Directory/ProfileCard.js` | Directory card display |
| Avatar | `components/common/Avatar.jsx` | Avatar with initials fallback |

**Tables:** `profiles`, `profile_degrees`, `profile_achievements`, `education_history`, `social_links`

### 2.4 Directory Module

| Component | File | Purpose |
|-----------|------|---------|
| Directory | `components/Directory/AlumniDirectory.js` | Main directory with search/filter |
| ProfileCard | `components/Directory/ProfileCard.js` | Individual profile card |
| DirectoryActions | `components/Directory/DirectoryActions.js` | Bulk actions on directory |

**Routes:** `/directory`, `/directory/:id`

### 2.5 Jobs Module (37 components — most feature-rich)

| Component | File | Purpose |
|-----------|------|---------|
| JobListings | `components/Jobs/JobListingsPage.js` | Public job listings |
| PostJob | `components/Jobs/PostJob.js` | Create new job posting |
| ManageApplications | `components/Jobs/ManageJobApplications.js` | Employer view applications |
| ApplicationTracking | `components/Jobs/ApplicationTracking.js` | Applicant track status |
| ApplicationCard | `components/Jobs/ApplicationCard.js` | Application card UI |
| JobDetail | `components/Jobs/JobDetailPage.js` | Single job view |
| JobFilters | `components/Jobs/JobFilters.jsx` | Filter sidebar |
| CompanyTeamMgmt | `components/Jobs/CompanyTeamManagement.js` | Employer team management |
| JobAlerts | `components/Jobs/JobAlertsPage.js` | Saved job alerts |
| OfferLetter | `components/Jobs/OfferLetterModal.jsx` | Offer letter display |

**Application Status Workflow:** `submitted` → `under_review` → `shortlisted` → `interviewing` → `offered` → `hired` | `rejected` | `withdrawn`

**Routes:** `/jobs`, `/jobs/:id`, `/jobs/:jobId/apply`, `/jobs/applications`, `/jobs/post`, `/jobs/create`, `/jobs/:jobId/manage`, `/jobs/:jobId/applicants/:id`, `/jobs/alerts`

**Tables:** `jobs`, `job_applications`, `job_offers`, `companies`, `company_admins`

### 2.6 Events Module

| Component | File | Purpose |
|-----------|------|---------|
| EventsList | `components/Events/EventsList.js` | Browse events |
| EventDetail | `components/Events/EventDetail.js` | Single event view |
| CreateEvent | `components/Events/CreateEvent.js` | Create new event |
| MyRegistrations | `components/Events/MyRegistrations.js` | User's RSVPs |
| EventFeedback | `components/Events/EventFeedback.js` | Post-event feedback |

**Routes:** `/events`, `/events/:id`, `/events/create`, `/events/my-registrations`

**Tables:** `events`, `event_attendees`, `event_feedback`, `event_groups`

### 2.7 Groups Module

| Component | File | Purpose |
|-----------|------|---------|
| GroupList | `components/Groups/GroupList.js` | Browse groups |
| GroupDetail | `components/Groups/GroupDetail.js` | Single group view |
| CreateGroup | `components/Groups/CreateGroup.js` | Create group |
| GroupMembers | `components/Groups/GroupMembers.js` | Member management |
| GroupResources | `components/Groups/GroupResourcesTab.jsx` | Resources tab |
| GroupPolls | `components/Groups/GroupPollsTab.jsx` | Polls tab |

**Routes:** `/groups/*`, `/groups/:id/manage`

**Tables:** `groups`, `group_members`, `group_memberships`, `group_posts`, `group_comments`, `group_resources`, `group_polls`, `group_poll_options`, `group_poll_votes`

### 2.8 Mentorship Module (41 components)

| Component | File | Purpose |
|-----------|------|---------|
| MentorshipHub | `components/Mentorship/MentorshipHub.jsx` | Central mentorship hub |
| FindMentors | `components/Mentorship/MentorMatching.js` | Find and match with mentors |
| MentorDirectory | `components/Mentorship/MentorDirectory.js` | Browse mentors |
| MentorshipDashboard | `components/Mentorship/MentorshipDashboard.js` | Dashboard for mentees |
| MentorshipRequests | `components/Mentorship/MentorshipRequestsDashboard.js` | Manage requests |
| ScheduleSession | `components/Mentorship/ScheduleSession.jsx` | Schedule meeting |
| MentorshipChat | `components/Mentorship/MentorshipChat.js` | Chat with mentor/mentee |
| BecomeMentor | `components/Mentorship/BecomeMentorForm.js` | Apply to be mentor |
| MenteeRegistration | `components/Mentorship/MenteeRegistrationForm.js` | Register as mentee |
| AdminMentorApprovals | `components/Mentorship/AdminMentorApprovals.js` | Admin approve mentors |

**Routes:** `/mentorship`, `/mentorship/find`, `/mentorship/me`, `/mentorship/requests`, `/mentorship/become-mentor`, `/mentorship/become-mentee`, `/mentorship/mentor/:id`

**Tables:** `mentor_profiles`, `mentorship_relationships`, `mentorship_requests`, `mentorship_sessions`, `mentorship_schedule_audit`, `mentorship_messages`

### 2.9 Messaging Module

| Component | File | Purpose |
|-----------|------|---------|
| MessagingSystem | `components/Messages/MessagingSystem.js` | Main messaging UI |
| ChatWindow | `components/Messages/ChatWindow.js` | Conversation view |
| ConversationList | `components/Messages/ConversationList.js` | DM list |
| ConnectionsPanel | `components/Messages/ConnectionsPanel.jsx` | Connections sidebar |
| MessageBubble | `components/Messages/MessageBubble.js` | Individual message |

**Routes:** `/messages`

**Tables:** `messages`, `conversations`, `conversation_participants`, `connections`

### 2.10 Notifications Module

| Component | File | Purpose |
|-----------|------|---------|
| NotificationBell | `components/Notifications/NotificationBell.js` | Bell icon + badge |
| NotificationsPage | `components/Notifications/NotificationsPage.js` | Full notifications list |
| NotificationsPanel | `components/Notifications/NotificationsPanel.jsx` | Dropdown panel |
| DigestCard | `components/Notifications/DigestCard.jsx` | Weekly digest card |

**Routes:** `/notifications`, `/settings/notifications`

**Tables:** `notifications`, `notification_preferences`, `notification_events`

### 2.11 Admin Module (36 components)

| Component | File | Purpose |
|-----------|------|---------|
| AdminDashboard | `components/Admin/Dashboard.js` | Admin home |
| UserApproval | `components/Admin/UserApprovalDashboard.js` | Approve/reject users |
| AdminSettings | `components/Admin/AdminSettings.js` | Platform settings |
| Analytics | `components/Admin/Analytics.js` | Usage analytics |
| ActivityLogs | `components/Admin/ActivityLogs.js` | Audit trail viewer |
| ContentApproval | `components/Admin/ContentApproval.js` | Moderate content |
| EmailTemplates | `components/Admin/email/EmailTemplateManager.jsx` | Manage email templates |
| EmailTemplateEditor | `components/Admin/email/EmailTemplateEditor.jsx` | Edit templates |
| CSVImportExport | `components/Admin/CSVImportExport.js` | Bulk user import/export |
| SecurityCheck | `components/Admin/SecurityCheck.jsx` | Security audit panel |

**Routes:** `/admin/users`, `/admin/settings`, `/admin/analytics`, `/admin/activity-logs`, `/admin/email-templates`, `/admin/csv`, `/admin/verify`, `/admin/feedback`, `/admin/groups`, `/admin/news`, `/admin/mentor-approvals`

### 2.12 Landing Page

| Route | File | Purpose |
|-------|------|---------|
| `/` | `landing-page/app/page.tsx` | Marketing homepage |
| `/login` | `landing-page/app/login/page.tsx` | Login redirect |

**Tech:** Next.js 16, Turbopack, static generation

---

## 3. Database Tables

### Core Tables
- `profiles` — User profiles with approval status
- `auth.users` — Supabase Auth users
- `user_roles` — Role assignments

### Jobs
- `jobs` — Job postings
- `job_applications` — Applications with full status workflow
- `job_offers` — Offer letters
- `companies` — Company profiles
- `company_admins` — Company admin relationships

### Events
- `events` — Event listings
- `event_attendees` — RSVPs
- `event_feedback` — Post-event feedback

### Groups
- `groups` — Group listings
- `group_members` — Memberships
- `group_posts` — Posts
- `group_comments` — Comments
- `group_resources` — Shared resources
- `group_polls`, `group_poll_options`, `group_poll_votes` — Polls

### Mentorship
- `mentor_profiles` — Mentor listings
- `mentorship_relationships` — Active mentorships
- `mentorship_requests` — Pending requests
- `mentorship_sessions` — Scheduled sessions

### Messaging
- `messages` — Direct messages
- `conversations` — Conversation threads
- `conversation_participants` — Thread members
- `connections` — Connection requests

### Notifications
- `notifications` — Notification records
- `notification_preferences` — User preferences
- `notification_events` — Event log

### Security/Audit
- `activity_logs` — Admin audit trail
- `admin_impersonation_sessions` — Impersonation tracking
- `blocked_user_actions_log` — Blocked user attempts
- `sessions_history` — Login history
- `registration_rate_limits` — Signup rate limiting
- `security_questions`, `security_question_attempts` — Password recovery

### Other
- `news`, `news_categories`, `news_views` — News/blog
- `email_templates`, `email_template_versions` — Email templates
- `email_queue` — Outbound email queue
- `smtp_settings` — SMTP configuration
- `user_data_exports` — GDPR exports
- `admin_narratives` — Admin narrative records
- `ai_usage_logs` — AI feature usage

---

## 4. Edge Functions (23)

| Function | Purpose |
|----------|---------|
| `admin-invite-user` | Admin invite by email |
| `admin-narrative` | AI admin narrative generation |
| `ai-job-post-assistant` | Groq-powered job posting help |
| `check-job-fit` | AI job-applicant matching |
| `configure-smtp` | SMTP configuration |
| `email-unsubscribe` | Unsubscribe handler |
| `email-webhook` | Inbound email webhook |
| `email-worker` | Async email processing |
| `find-mentor-match` | AI mentor matching |
| `generate-profile` | AI profile generation |
| `google-calendar-integration` | Calendar event sync |
| `graduation-transition-agent` | Career transition coach (on hold) |
| `process-email-action` | Email action processing |
| `send-event-broadcast` | Event broadcast emails |
| `send-event-reminders` | Cron: event reminders |
| `send-job-notification` | Job application notifications |
| `send-mentorship-notification` | Mentorship notifications |
| `send-resend-email` | Resend email wrapper |
| `send-weekly-digest` | Weekly notification digest |
| `set-role` | Role assignment (guarded) |
| `tone-rewrite` | AI text rewriting |

---

## 5. Gaps (Verified Missing)

| Gap | Impact | Source Available? | Portable? |
|-----|--------|-----------------|-----------|
| Notification batching/deduplication | MEDIUM | Tenant (institution_id) | Needs rewrite |
| Advanced rate limiting (IP-based, tenant) | LOW | Tenant (institution_id) | Needs rewrite |
| Feature flags system | LOW | Tenant (institution_id) | Needs rewrite |
| Institution directory display helpers | LOW | Tenant (generic) | Yes |
| Test coverage (only 5 files in canonical) | MEDIUM | Tenant (17 files, 7 immediate) | Partial |
| E2E tests | HIGH | Evidence vault (archived) | Needs review |

---

**CAPABILITY MAP COMPLETE.**
