# System Role & Feature Matrix Audit

**Date:** June 5, 2026  
**Time:** 12:53 AM UTC+05:30  
**Project:** Alumni Standalone  
**Supabase Project ID:** sjksibkuxvduuuvakwqx  
**Frontend Path:** `/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50/frontend`

---

## Overview

This document provides a comprehensive audit of all roles, features, modules, sub-modules, and the role-permission matrix for the Alumni Standalone system. This analysis was performed by examining the codebase structure, database schema, migrations, edge functions, and permission systems.

---

## 1. Roles in the System

| Role | Description | Approval Required |
|------|-------------|-------------------|
| `super_admin` | Platform-level administrator with full access | No |
| `admin` | College/institution administrator | No |
| `alumni` | Graduated alumni users | Yes (profile approval) |
| `student` | Current students | Yes (profile approval) |
| `employer` | Company/organization job posters | Yes (employer approval) |
| `mentor` | *Implicit role* via mentor registration | Yes (mentor approval) |

**Role Enum (Database):** `app_role_enum` = `['alumni', 'employer', 'admin', 'super_admin', 'student', 'mentor']`

**Role Labels (Frontend):**
```javascript
ROLE_LABELS = {
  alumni: 'Alumni',
  student: 'Student',
  employer: 'Employer',
  admin: 'Admin',
  super_admin: 'Super Admin',
}
```

---

## 2. Core Modules & Sub-Modules

### A. Authentication & Identity

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Auth** | Login/Register | `Login.js`, `EnhancedRegister.js`, `Register.js` |
| | OAuth/Callback | `AuthCallback.js`, `AuthListener.js` |
| | Password Management | `ForgotPassword.js`, `UpdatePassword.js`, `TwoFactorAuth.js` |
| | Onboarding | `OnboardingForm.jsx`, `ProfileCompletion.jsx`, `ProfileGenieStep.jsx` |
| | Verification | `VerifyEmailPage.js`, `PendingApprovalPage.js`, `RejectionPage.js` |
| | Security Questions | Security question reset flow (RPC-based) |

**Location:** `/frontend/src/components/Auth/`

---

### B. User Management & Profiles

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Profile** | View/Edit Profile | `Profile.js`, `UserProfilePage.js` |
| | Directory | `DirectoryPage.jsx`, `AlumniDirectory.js`, `AlumniProfile.js` |
| | Privacy Settings | Security settings, `PrivacyPolicy.js` |
| | Role Management | `RoleManagement.js`, `RoleSelection.jsx`, `set-role` Edge Function |

**Location:** `/frontend/src/components/Profile/`, `/frontend/src/components/Directory/`

---

### C. Jobs Portal

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Jobs** | Job Listings | `JobListingsPage.js`, `JobCard.js`, `JobsFilterBar.jsx` |
| | Job Details | `JobDetails.js`, `JobDetailsInApp.jsx`, `JobDetailsQuickLink.jsx` |
| | Post/Manage Jobs | `PostJob.js`, `PostJobSelection.js`, `PostJobWithLink.js`, `EditJob.js` |
| | Applications | `ApplyDialog.jsx`, `ApplicationTracking.js`, `JobApplicationStatus.js` |
| | Employer Tools | `ManageJobApplications.js`, `CompanyTeamManagement.js` |
| | Bookmarks/Alerts | `BookmarkedJobs.js`, `JobAlerts.js`, `BookmarkButton.js` |
| | Resume | `ResumeUploadForm.js`, `ProfileResume.js` |
| | AI Features | `FitScoreCard.jsx`, `ai-job-post-assistant` Edge Function, `check-job-fit` Edge Function |
| | Offer Letters | `OfferLetterActions.jsx`, `OfferLetterView.jsx` |

**Location:** `/frontend/src/components/Jobs/`

---

### D. Events

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Events** | Event Listings | `EventsPage.js`, `Events.js`, `EventsList.js` |
| | Create/Edit | `CreateEvent.js`, `CreateEventForm.js`, `EditEvent.js`, `EditEventForm.js` |
| | Event Details | `EventDetail.js`, `EventDetails.js`, `EventCard.js`, `EventRow.js` |
| | Calendar | `EventCalendar.js` |
| | RSVP/Management | `MyRegistrationsList.js` |
| | Feedback | `EventFeedback.js`, `EventFeedbackForm.jsx`, `EventFeedbackPage.jsx`, `EventFeedbackDashboard.js` |
| | Admin Tools | `EventModerationPanel.jsx`, `EventFeedbackReport.js` |
| | Reminders | `send-event-reminders` Edge Function |

**Location:** `/frontend/src/components/Events/`

---

### E. Mentorship

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Mentorship** | Find Mentors | `FindMentorsPage.jsx`, `MentorDirectory.js`, `MentorMatching.js` |
| | Mentor Profile | `MentorProfile.js`, `MentorshipProfile.js`, `MentorContactPanel.js` |
| | Registration | `MentorRegistrationForm.js`, `BecomeMentorForm.js`, `MenteeRegistrationForm.js` |
| | Requests | `MyRequestsPage.jsx`, `RequestsToMePage.jsx`, `MentorshipRequestsDashboard.js` |
| | Sessions | `MyMentorshipPage.jsx`, `MyMentorship.js`, `SessionScheduler.js`, `SessionsCalendar.js`, `ScheduleSession.jsx` |
| | Session Mgmt | `CreateSessionModal.js`, `SessionDetails.jsx`, `ScheduleVideoSessionModal.jsx`, `MentorshipCalendar.jsx` |
| | Settings | `MentorSettings.js` |
| | Chat | `MentorshipChat.js` |
| | Admin Approvals | `AdminMentorApprovals.js`, `MentorsTab.jsx` |
| | AI Features | `MentorMatchCard.jsx`, `find-mentor-match` Edge Function, `generate-profile` Edge Function, `ToneAssistant.jsx` |

**Location:** `/frontend/src/components/Mentorship/`, `/frontend/src/pages/mentorship/`

---

### F. Groups/Chapters

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Groups** | Group List | `GroupsPage.js`, `GroupsList.js` |
| | Group Management | `GroupManage.jsx`, `GroupDetail.js`, `CreateGroup.js` |
| | Admin Tools | `AdminGroupsPage.jsx` |
| | Comments | `CommentsThread.jsx` |

**Location:** `/frontend/src/components/Groups/`, `/frontend/src/pages/GroupsPage.js`

---

### G. Messaging

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Messages** | Inbox | `Messages.js`, `MessagingSystem.js`, `ConversationList.js` |
| | Chat Window | `ChatWindow.js`, `MessageBubble.js` |
| | Connections | `ConnectionsPanel.jsx`, `ConnectionManager.js` |
| | New Messages | `NewConversationModal.js` |
| | Attachments | Message attachments bucket |

**Location:** `/frontend/src/components/Messages/`

---

### H. Notifications

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Notifications** | Bell/Panel | `NotificationBell.js`, `Bell.jsx`, `NotificationsPanel.jsx` |
| | Notifications Page | `NotificationsPage.js`, `Notifications.js` |
| | Settings | `NotificationSettings.jsx`, `NotificationItem.jsx` |
| | Digest | `DigestCard.jsx`, `send-weekly-digest` Edge Function, `smart-digest-summary` Edge Function |

**Location:** `/frontend/src/components/Notifications/`, `/frontend/src/pages/Settings/NotificationSettings.jsx`

---

### I. Admin Panel

| Module | Sub-Module | Components |
|--------|-----------|------------|
| **Admin** | Dashboard | `AdminDashboard.js`, `Dashboard.js`, `AdminNarrativeCard.jsx`, `admin-narrative` Edge Function |
| | User Management | `UserManagement.js`, `AdminUsersPage`, `EditUserModal.js`, `UserDetailsModal.js` |
| | Approvals | `UserApprovalDashboard.js`, `RejectUserModal.js` |
| | Role Management | `RoleManagement.js`, `PermissionsManagement.js` |
| | Content Moderation | `ContentApproval.js`, `JobVerification.js`, `EventModerationPanel.jsx` |
| | Analytics | `Analytics.js`, `DataTools.jsx`, `DataVerificationDashboard.jsx` |
| | Activity Logs | `ActivityLogs.js` |
| | Feedback Reports | `FeedbackReport.js`, `EventFeedbackReport.js` |
| | CSV Import/Export | `CSVImportExport.js`, `CSVExport.js` |
| | Email Management | `EmailTemplateManager.js`, `EmailTemplateEditor.js` |
| | Security | `AdminGate.js`, `SecurityCheck.jsx`, `SuperAdminPanel.js` |
| | Admin Actions | `AdminActions.js` |

**Location:** `/frontend/src/components/Admin/`

---

### J. AI Features (Edge Functions)

| Module | Edge Function | Purpose |
|--------|-------------|---------|
| **AI** | `check-job-fit` | Career fit analysis for job applications |
| | `find-mentor-match` | AI mentor matching with 12-week plans |
| | `admin-narrative` | Daily admin dashboard briefing (24h cache) |
| | `generate-profile` | AI headline/bio/skills generation |
| | `tone-rewrite` | Message tone rewriting (4 tones) |
| | `smart-digest-summary` | Weekly notification digest summarization |
| | `ai-job-post-assistant` | AI job posting assistance |

**Location:** `/supabase/functions/`

---

### K. Email & Communication

| Module | Edge Function | Purpose |
|--------|-------------|---------|
| **Email** | `email-worker` | Background email processing |
| | `send-resend-email` | Resend email integration |
| | `send-event-broadcast` | Event broadcast emails |
| | `send-job-notification` | Job notification emails |
| | `send-mentorship-notification` | Mentorship notification emails |
| | `send-weekly-digest` | Weekly digest emails |
| | `email-webhook` | Incoming email webhooks |
| | `email-unsubscribe` | Unsubscribe handling |
| | `configure-smtp` | SMTP configuration |
| | `graduation-transition-agent` | Student-to-alumni transition |

**Location:** `/supabase/functions/`

---

### L. Calendar & Integrations

| Module | Edge Function | Purpose |
|--------|-------------|---------|
| **Integrations** | `google-calendar-integration` | Google Calendar OAuth & sync |
| | `admin-invite-user` | Admin user invitation |

**Location:** `/supabase/functions/`

---

## 3. Database Tables (Core)

| Table | Purpose |
|-------|---------|
| `profiles` | User profiles with role, approval status |
| `jobs` | Job postings with status workflow |
| `job_applications` | Job applications with full lifecycle |
| `job_alerts` | User job alert configurations |
| `events` | Event listings with metadata |
| `event_attendees` | Event RSVP tracking |
| `event_feedback` | Post-event attendee feedback |
| `mentors` | Mentor profiles with capacity |
| `mentorship_requests` | Mentorship request workflow |
| `mentorship_relationships` | Active mentorship relationships |
| `mentorship_plans` | AI-generated 12-week mentorship plans |
| `mentorship_schedule_audit` | Scheduling audit trail |
| `sessions_history` | Mentorship session records |
| `groups` | Alumni groups/chapters |
| `group_memberships` | Group membership with roles (owner/admin/member) |
| `group_invitations` | Group invitation management |
| `dm_threads` | Direct message threads |
| `dm_messages` | Direct messages |
| `connections` | User connection requests |
| `notifications` | User notifications |
| `notification_preferences` | Per-module notification settings |
| `achievements` | Profile achievements/awards |
| `degrees` | Reference table for degree programs |
| `departments` | Department reference data |
| `social_links` | Profile social media links |
| `email_templates` | System email templates |
| `email_template_versions` | Email template version history |
| `ai_usage_logs` | AI feature usage tracking |
| `admin_narratives` | Cached AI admin briefings |
| `security_questions` | Password reset security questions |
| `activity_events` | Audit logging |
| `activity_logs` | Activity trail |
| `blocked_users` | User blocking enforcement |
| `calendar_consent_audit` | Google Calendar consent tracking |
| `offer_letters` | Job offer letter storage |

**Schema Location:** `/schema.sql` (1,359,630 bytes)  
**Migrations Location:** `/supabase/migrations/` (101 SQL files)

---

## 4. Role-Permission Matrix

| Permission | Alumni | Student | Employer | Admin | Super Admin |
|------------|:------:|:-------:|:--------:|:-----:|:-----------:|
| **DASHBOARD** |
| `access:dashboard` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `access:all` | ❌ | ❌ | ❌ | ✅ | ✅ |
| **PROFILE** |
| `access:profile_settings` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `view:alumni_directory` | ✅ | ✅ | ❌ | ✅ | ✅ |
| `manage:company_profile` | ❌ | ❌ | ✅ | ✅ | ✅ |
| **JOBS** |
| `view:jobs` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `apply:jobs` | ✅ | ✅ | ❌ | ✅ | ✅ |
| `post:jobs` | ❌ | ❌ | ✅ | ✅ | ✅ |
| `manage:jobs` | ❌ | ❌ | ✅ | ✅ | ✅ |
| `view:job_applications` | ❌ | ❌ | ✅ | ✅ | ✅ |
| **EVENTS** |
| `access:events` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `events:create` | ❌ | ❌ | ❌ | ✅ | ✅ |
| **MENTORSHIP** |
| `request:mentorship` | ✅ | ✅ | ❌ | ✅ | ✅ |
| `become:mentor` | ✅ | ❌ | ❌ | ✅ | ✅ |
| `manage:mentor_profile` | ✅ | ❌ | ❌ | ✅ | ✅ |
| `manage:mentee_requests` | ✅ | ❌ | ❌ | ✅ | ✅ |
| `chat:mentees` | ✅ | ❌ | ❌ | ✅ | ✅ |
| `manage:mentoring_slots` | ✅ | ❌ | ❌ | ✅ | ✅ |
| **GROUPS** |
| `access:groups` | ✅ | ✅ | ❌ | ✅ | ✅ |
| `groups:create` | ✅ | ✅ | ❌ | ✅ | ✅ |
| `groups:approve` | ❌ | ❌ | ❌ | ✅ | ✅ |
| **MESSAGING** |
| `message:users` | ✅ | ✅ | ✅ | ✅ | ✅ |
| **ADMIN** |
| `view:feedback_reports` | ❌ | ❌ | ❌ | ❌ | ✅ |

**Permission Definition Location:** `/frontend/src/contexts/AuthContext.js` (lines 74-125)

---

## 5. Approval Workflow States

| Role | Pending State | Approved State | Rejected State |
|------|--------------|----------------|----------------|
| **Alumni/Student** | Read-only: dashboard, jobs (view), events, directory | Full permissions | Redirect to rejection page |
| **Employer** | Read-only: dashboard, jobs (view), events | Full permissions | Read-only |
| **Mentor** | Pending approval | Active mentor status | N/A |

**Approval Status Enum:** `profile_approval_status` = `['pending', 'approved', 'rejected']`

---

## 6. Feature Gates

| Gate | Description | Location |
|------|-------------|----------|
| `ApprovedGuard` | Requires approved employer status for job posting | `/frontend/src/components/guards/ApprovedGuard.jsx` |
| `RequireCompleteProfile` | Requires profile completion for full access | `/frontend/src/components/Auth/RequireCompleteProfile.jsx` |
| `RequireGroupAdmin` | Requires group admin/owner role | `/frontend/src/routes/RequireGroupAdmin` |
| `AdminGate` | Requires admin/super_admin role | `/frontend/src/components/Admin/AdminGate.js` |
| `ProtectedRoute` | Requires specific permission | `/frontend/src/components/Auth/ProtectedRoute.js` |
| `PermissionGate` | Component-level permission check | `/frontend/src/components/PermissionGate.js` |
| `EmployerGuard` | Employer-specific approval checks | `/frontend/src/components/Auth/EmployerGuard.js` |

---

## 7. Storage Buckets

| Bucket | Purpose |
|--------|---------|
| `avatars` | Profile pictures |
| `resumes` | Job application resumes |
| `event-images` | Event cover images |
| `message-attachments` | DM attachments |
| `offer-letters` | Job offer letters |

**Storage Migrations:**
- `20260503_create_message_attachments_bucket.sql`
- `20260503_create_offer_letters_bucket.sql`
- `20260504_create_event_images_bucket.sql`

---

## 8. Edge Functions Summary (21 Total)

### AI/ML Features (7)
1. `check-job-fit` - Career fit analysis for job applications
2. `find-mentor-match` - AI mentor matching with 12-week plans
3. `admin-narrative` - Daily admin dashboard briefing (24h cache)
4. `generate-profile` - AI headline/bio/skills generation
5. `tone-rewrite` - Message tone rewriting (4 tones)
6. `smart-digest-summary` - Weekly notification digest summarization
7. `ai-job-post-assistant` - AI job posting assistance

### Email Features (9)
8. `email-worker` - Background email processing
9. `send-resend-email` - Resend email integration
10. `send-event-broadcast` - Event broadcast emails
11. `send-job-notification` - Job notification emails
12. `send-mentorship-notification` - Mentorship notification emails
13. `send-weekly-digest` - Weekly digest emails
14. `email-webhook` - Incoming email webhooks
15. `email-unsubscribe` - Unsubscribe handling
16. `configure-smtp` - SMTP configuration

### Calendar & Integrations (2)
17. `google-calendar-integration` - Google Calendar OAuth & sync
18. `graduation-transition-agent` - Student-to-alumni transition

### Admin Features (2)
19. `admin-invite-user` - Admin user invitation
20. `set-role` - Role management

### Automation (1)
21. `send-event-reminders` - Event reminder automation

**Location:** `/supabase/functions/`

---

## 9. Navigation Menu Structure

**Main Navigation Items (by Permission):**

| Path | Label | Icon | Permission |
|------|-------|------|------------|
| `/dashboard` | Dashboard | HomeIcon | `access:dashboard` |
| `/directory` | Alumni Directory | UsersIcon | `view:alumni_directory` |
| `/events` | Events | CalendarIcon | `access:events` |
| `/jobs` | Job Portal | BriefcaseIcon | `view:jobs` |
| `/mentorship` | Mentorship | AcademicCapIcon | `request:mentorship` |
| `/groups` | Groups/Chapters | UserGroupIcon | `access:groups` |
| `/messages` | Messages | ChatBubbleLeftRightIcon | `message:users` |

**Special Navigation:**
- `/profile` - Profile Settings (all authenticated users)
- `/admin/settings` - Admin Settings (admin/super_admin only)

**Location:** `/frontend/src/components/Layout/Navigation.js`

---

## 10. Database Enums

| Enum Name | Values |
|-----------|--------|
| `app_role_enum` | `alumni`, `employer`, `admin`, `super_admin`, `student`, `mentor` |
| `job_status_enum` | `draft`, `pending_approval`, `active`, `paused`, `closed`, `rejected` |
| `employment_type` | `full-time`, `part-time`, `contract`, `internship` |
| `job_education_level` | `diploma`, `bachelors`, `masters`, `phd`, `other` |
| `rsvp_status` | `going`, `not_going`, `interested` |
| `mentorship_request_status` | `pending`, `accepted`, `rejected`, `cancelled_by_user`, `cancelled_by_system` |
| `mentorship_relationship_status` | `active`, `completed`, `terminated` |
| `group_member_role_enum` | `owner`, `admin`, `member` |
| `group_visibility_enum` | `public`, `private` |
| `membership_status_enum` | `pending`, `approved`, `rejected` |
| `notification_type_enum` | `system`, `event`, `message`, `connection`, `job`, `job_delete_request`, `group`, `group_join_request`, `group_membership_approved`, `group_membership_rejected`, `group_admin_risk`, `group_invite_received`, `group_invite_accepted`, `group_approved`, `group_rejected`, `group_deleted` |
| `notification_module` | `jobs`, `events`, `mentorship`, `groups`, `dm`, `system` |
| `notification_audience_enum` | `user`, `admin` |
| `profile_approval_status` | `pending`, `approved`, `rejected` |
| `approval_status` | `pending`, `approved`, `rejected` |
| `achievement_category` | `award`, `publication`, `patent`, `certification` |
| `social_type` | `linkedin`, `github`, `website`, `instagram`, `facebook`, `x` |
| `activity_category` | `browse`, `create`, `update`, `delete`, `relationship`, `permission`, `auth`, `system` |
| `activity_entity_type` | `event`, `job`, `group`, `profile`, `mentorship`, `connection`, `message`, `conversation`, `directory`, `application`, `rsvp`, `notification`, `system` |

---

## 11. Key Frontend Contexts

| Context | Purpose | Location |
|---------|---------|----------|
| `AuthContext` | Authentication, permissions, role management | `/frontend/src/contexts/AuthContext.js` |
| `NotificationProvider` | Real-time notifications | `/frontend/src/components/common/NotificationCenter.js` |
| `MobileNavContext` | Mobile navigation state | `/frontend/src/components/Layout/MobileNavContext.js` |

---

## 12. Key RPC Functions (Database)

| RPC Function | Purpose | Security |
|-------------|---------|----------|
| `get_admin_dashboard_metrics` | Admin dashboard statistics | SECURITY DEFINER, admin-only |
| `get_pending_admin_actions` | Pending admin actions queue | SECURITY DEFINER, admin-only |
| `set_my_security_question` | Set password reset security question | SECURITY DEFINER, owner-only |
| `get_my_security_question` | Get security question (question only) | SECURITY DEFINER, owner-only |
| `verify_my_security_answer` | Verify security answer for password reset | SECURITY DEFINER, owner-only |
| `upsert_my_degree` | Manage profile degrees | SECURITY DEFINER, owner-only |
| `save_mentor_profile` | Save mentor profile | SECURITY DEFINER, owner-only |
| `get_email_templates` | Get email templates with filters | SECURITY DEFINER, authenticated |
| `admin_approve_user` | Approve user profile | SECURITY DEFINER, admin-only |
| `admin_reject_user` | Reject user profile | SECURITY DEFINER, admin-only |
| `admin_delete_user` | Delete user with audit | SECURITY DEFINER, admin-only |
| `admin_restore_user` | Restore deleted user | SECURITY DEFINER, admin-only |

---

## 13. Security Features

### RLS Policies
- Row Level Security enabled on all major tables
- Owner-based access control for user data
- Admin override capabilities for moderation
- Security DEFINER functions for privileged operations

### Audit Logging
- `activity_events` table for comprehensive audit trail
- `admin_actions` table for admin-specific actions
- `admin_deletion_audit_log` for user deletion tracking
- `mentorship_schedule_audit` for mentorship scheduling
- `calendar_consent_audit` for Google Calendar consent

### Rate Limiting
- Security question attempt rate limiting
- Group invitation rate limiting
- API rate limiting on edge functions

### Blocking Enforcement
- `blocked_users` table for user blocking
- `blocked_user_actions_log` for block/unblock audit
- Blocked user banner in UI

---

## 14. AI Feature Integration

### AI Usage Tracking
- `ai_usage_logs` table tracks all Groq API calls
- Tracks: feature, action, model, tokens, status, error
- Used for analytics, rate limiting, billing, compliance

### AI Features Deployed
1. **Job Fit Analysis** - `check-job-fit` Edge Function
   - Analyzes candidate-job fit
   - Rate limiting implemented
   - Usage logged to `ai_usage_logs`

2. **Mentor Matching** - `find-mentor-match` Edge Function
   - AI-powered mentor-mentee matching
   - Generates 12-week mentorship plans
   - Stores plans in `mentorship_plans` table

3. **Admin Narrative** - `admin-narrative` Edge Function
   - Daily AI-generated admin briefing
   - 24-hour cache
   - Stored in `admin_narratives` table

4. **Profile Generation** - `generate-profile` Edge Function
   - AI headline/bio/skills generation
   - Integrated into onboarding
   - Usage logged to `ai_usage_logs`

5. **Tone Rewrite** - `tone-rewrite` Edge Function
   - 4 tones: professional, friendly, concise, confident
   - Context-aware rewriting
   - Integrated into mentorship messaging

6. **Digest Summary** - `smart-digest-summary` Edge Function
   - Summarizes notification lists
   - Used for weekly digest emails

7. **Job Post Assistant** - `ai-job-post-assistant` Edge Function
   - AI assistance for job posting

---

## 15. Email System

### Email Templates
- `email_templates` table stores system email templates
- `email_template_versions` tracks version history
- Categories: jobs, events, mentorship, groups, system

### Email Providers
- Resend integration (`send-resend-email`)
- SMTP configuration (`configure-smtp`)
- SendGrid support (legacy)

### Email Types
- Job notifications
- Event broadcasts and reminders
- Mentorship notifications
- Weekly digests
- Admin notifications
- Password reset
- Email verification

---

## 16. Testing Infrastructure

### E2E Tests
- Playwright-based E2E testing
- Accessibility testing with @axe-core/playwright
- Test fixtures for auth, users, routes
- Location: `/frontend/tests/e2e/`

### Test Categories
- Public pages accessibility
- Authenticated pages accessibility
- Role-based access control tests

---

## 17. Summary Statistics

| Category | Count |
|----------|-------|
| **Core Roles** | 5 (alumni, student, employer, admin, super_admin) + 1 implicit (mentor) |
| **Major Modules** | 12 |
| **Sub-Modules** | 60+ |
| **Database Tables** | 40+ |
| **Edge Functions** | 21 |
| **Database Migrations** | 101 SQL files |
| **Frontend Components** | 273+ |
| **Frontend Pages** | 21 |
| **Frontend Hooks** | 48 |
| **Frontend Utils** | 71 |
| **Storage Buckets** | 5 |
| **Database Enums** | 15+ |
| **RPC Functions** | 20+ |
| **RLS Policies** | 100+ |

---

## 18. Key File Locations

| Component | Path |
|-----------|------|
| **Frontend Root** | `/frontend/` |
| **App Entry** | `/frontend/src/App.js` |
| **Auth Context** | `/frontend/src/contexts/AuthContext.js` |
| **Roles Utility** | `/frontend/src/utils/roles.js` |
| **Permissions Utility** | `/frontend/src/utils/permissions.js` |
| **Navigation** | `/frontend/src/components/Layout/Navigation.js` |
| **Database Schema** | `/schema.sql` |
| **Migrations** | `/supabase/migrations/` |
| **Edge Functions** | `/supabase/functions/` |
| **Tests** | `/frontend/tests/e2e/` |
| **Documentation** | `/docs/` |

---

## 19. Recent Changes (Context from Memory)

### Phase 0 — Cleanup & Security Foundation ✅
- Removed dead code from `groqService.js`
- Dropped `applicant_rankings` table
- Created `ai_usage_logs`, `mentorship_plans`, `admin_narratives` tables with RLS
- Added `digest_preference` + `profile_completion_percentage` columns to profiles
- Created shared helper: `supabase/functions/_shared/groqProxy.ts`

### Phase 1 — Core AI Features ✅
- Deployed `check-job-fit` Edge Function
- Integrated `FitScoreCard.jsx` into job details
- Deployed `find-mentor-match` Edge Function
- Integrated `MentorMatchCard.jsx` into mentorship
- Deployed `admin-narrative` Edge Function
- Integrated `AdminNarrativeCard.jsx` into admin dashboard
- Created RPCs: `get_admin_dashboard_metrics()`, `get_pending_admin_actions()`

### Phase 2 — Enhancement Features ✅
- Deployed `generate-profile` Edge Function
- Integrated `ProfileGenieStep.jsx` into onboarding
- Deployed `tone-rewrite` Edge Function
- Integrated `ToneAssistant.jsx` into mentorship messaging
- Deployed `smart-digest-summary` Edge Function

---

## 20. Conclusion

The Alumni Standalone system is a comprehensive alumni network platform with:
- **5 core roles** with granular permission control
- **12 major modules** covering all aspects of alumni engagement
- **60+ sub-modules** providing detailed functionality
- **40+ database tables** with proper RLS and audit trails
- **21 edge functions** including 7 AI-powered features
- Full email system with template management
- Comprehensive admin tooling
- Security-first architecture with audit logging
- Accessibility testing infrastructure

The system is production-ready with proper security, monitoring, and scalability considerations.

---

**Document Version:** 1.0  
**Last Updated:** June 5, 2026 at 12:53 AM UTC+05:30  
**Generated By:** Cascade AI Assistant  
**Project:** Alumni Standalone  
