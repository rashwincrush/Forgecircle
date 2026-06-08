# Phase 2 — Feature Inventory by Instance

**Audit Date:** 2026-06-09
**Auditor:** FeatureSourceArchivist OS (FADOS V4)
**Mode:** DISCOVERY ONLY — no files modified

---

## Instance: Alumni-Standalone-CLEAN-RESCUE (Canonical)

**Path:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Branch:** `rescue/clean-product-snapshot-20260609`
**Framework:** React 18 + Supabase (PostgreSQL) + Next.js Landing Page
**Size:** 64M

---

### Modules Found

| Module | Submodule | Feature | Sub-feature | Files | DB Tables | Role(s) | Status Evidence | Notes |
|--------|-----------|---------|-------------|-------|-----------|---------|-----------------|-------|
| **Auth** | Login | Email/Password Login | OTP support, session persistence | `Auth/Login.js`, `Auth/LoginOtp.js` | `auth.users`, `profiles` | all | PRESENT_CONFIRMED | |
| **Auth** | Registration | Enhanced Register | Role selection, onboarding | `Auth/EnhancedRegister.js`, `Auth/Register.js`, `Auth/RoleSelection.jsx`, `Auth/OnboardingForm.jsx` | `profiles` | unauth | PRESENT_CONFIRMED | |
| **Auth** | Password | Forgot/Update Password | Security questions, token reset | `Auth/ForgotPassword.js`, `Auth/UpdatePassword.js`, `Auth/TwoFactorAuth.js` | `security_questions`, `password_reset_tokens` | all | PRESENT_CONFIRMED | |
| **Auth** | Profile | Profile Completion | Resume upload, degrees, achievements | `Auth/ProfileCompletion.jsx`, `Auth/ProfileResume.js`, `Auth/ProfileGenieStep.jsx` | `profile_degrees`, `profile_achievements` | all | PRESENT_CONFIRMED | |
| **Auth** | Guards | ProtectedRoute | Permission-based, role-based | `Auth/ProtectedRoute.js`, `Auth/RequireCompleteProfile.jsx`, `Auth/EmployerGuard.js` | — | all | PRESENT_CONFIRMED | ACL in `utils/acl.js` |
| **Auth** | Status | Approval/Rejection/Blocking | Pending, rejected, read-only, blocked | `Auth/PendingApprovalPage.js`, `Auth/RejectionPage.js`, `common/BlockedUserBanner.js` | `profiles` (status) | all | PRESENT_CONFIRMED | |
| **Dashboard** | Alumni | Role-aware dashboard | Activities, groups widget, welcome guide | `Dashboard/AlumniDashboard.js`, `Dashboard/ActivitiesWidget.jsx`, `Dashboard/MyGroupsWidget.jsx`, `Dashboard/WelcomeGuide.jsx` | — | alumni, student, employer | PRESENT_CONFIRMED | |
| **Dashboard** | Admin | Admin analytics view | Stats, charts, quick actions | `Dashboard/AdminDashboard.js` | — | admin, super_admin | PRESENT_CONFIRMED | |
| **Directory** | Search | Alumni Directory | Filters, grid, cards, secure contact | `Directory/DirectoryPage.jsx`, `Directory/AlumniDirectory.js`, `Directory/AlumniProfile.js`, `Directory/DirectoryGrid.jsx` | `profiles`, `connections` | alumni, student, admin | PRESENT_CONFIRMED | |
| **Directory** | Profile View | Public/Private Profile | Contact info locking, share profile | `Directory/AlumniProfile.js`, `Directory/LockedContactInfo.jsx`, `Directory/ShareProfileModal.jsx` | `profiles` | all auth | PRESENT_CONFIRMED | |
| **Jobs** | Listings | Job Feed | Public jobs feed, filters, bookmarks | `Jobs/JobListingsPage.js`, `Jobs/JobCard.js/jsx/tsx`, `Jobs/JobsFilterBar.jsx`, `Jobs/BookmarkedJobs.js` | `jobs`, `job_applications` | all auth | PRESENT_CONFIRMED | |
| **Jobs** | Details | Job Details | In-app application, ApplyDialog | `Jobs/JobDetails.js`, `Jobs/JobDetailsInApp.jsx`, `Jobs/ApplyDialog.jsx` | `jobs`, `job_applications` | all auth | PRESENT_CONFIRMED | |
| **Jobs** | Posting | Post Job | Form, selection, external link | `Jobs/PostJob.js`, `Jobs/PostJobSelection.js`, `Jobs/PostJobWithLink.js` | `jobs` | employer, alumni | PRESENT_CONFIRMED | |
| **Jobs** | Applications | Application Tracking | Status pipeline, manage apps | `Jobs/ApplicationTracking.js`, `Jobs/JobApplicationStatus.js`, `Jobs/ManageJobApplications.js` | `job_applications` | employer, admin, applicant | PRESENT_CONFIRMED | |
| **Jobs** | Alerts | Job Alerts | Alert preferences | `Jobs/JobAlerts.js` | — | all auth | PRESENT_CONFIRMED | |
| **Jobs** | Admin | Job Verification | Admin review panel | `Jobs/JobAdminPanel.js`, `Admin/JobVerification.js`, `Admin/JobApplicationReview.js` | `jobs` | admin, super_admin | PRESENT_CONFIRMED | |
| **Events** | Listings | Events Page | Calendar, list, card views | `Events/Events.js`, `Events/EventsList.js`, `Events/EventCard.js`, `Events/EventCalendar.js` | `events`, `event_attendees` | all auth | PRESENT_CONFIRMED | |
| **Events** | Management | Create/Edit Event | Form, date picker, priority strip | `Events/CreateEvent.js`, `Events/EditEvent.js`, `Events/CreateEventForm.js`, `Events/EditEventForm.js` | `events` | alumni, admin, super_admin | PRESENT_CONFIRMED | |
| **Events** | Detail | Event Detail | RSVP, feedback | `Events/EventDetail.js`, `Events/EventDetails.js`, `Events/EventFeedbackPage.jsx` | `events`, `event_attendees`, `event_feedback` | all auth | PRESENT_CONFIRMED | |
| **Events** | Registrations | My Registrations | Registration list | `Events/MyRegistrationsList.js` | `event_attendees` | all auth | PRESENT_CONFIRMED | |
| **Events** | Admin | Event Moderation | Admin moderation panel, feedback report | `Events/EventModerationPanel.jsx`, `Admin/EventFeedbackReport.js` | `events`, `event_feedback` | admin, super_admin | PRESENT_CONFIRMED | |
| **Groups** | Listings | Groups Page | Group list, create group | `Groups/GroupsList.js`, `Groups/CreateGroup.js` | `groups` | alumni, student, admin | PRESENT_CONFIRMED | |
| **Groups** | Detail | Group Detail | Posts, comments, membership | `Groups/GroupDetail.js`, `Groups/CommentsThread.jsx` | `groups`, `group_members`, `group_posts` | all auth | PRESENT_CONFIRMED | |
| **Groups** | Manage | Group Management | Admin controls, polls, resources | `pages/GroupManage.jsx`, `pages/AdminGroupsPage.jsx` | `groups`, `group_polls`, `group_resources` | group admin, admin | PRESENT_CONFIRMED | |
| **Mentorship** | Hub | Mentorship Layout | Tab-based hub | `Mentorship/MentorshipLayout.jsx`, `Mentorship/MentorshipHub.jsx`, `Mentorship/MentorshipTabs.jsx` | `mentorship_requests`, `mentorship_relationships` | student, alumni, admin | PRESENT_CONFIRMED | |
| **Mentorship** | Find | Find Mentors | Mentor directory, request button | `Mentorship/MentorDirectory.js`, `Mentorship/FindMentorsPanel.jsx`, `Mentorship/RequestMentorshipButton.jsx` | `mentor_profiles` | student, alumni | PRESENT_CONFIRMED | |
| **Mentorship** | My | My Mentorships | Mentee/mentor views, sessions | `Mentorship/MyMentorsPanel.jsx`, `Mentorship/MyMenteesPanel.jsx`, `Mentorship/MentorshipRelationshipCard.jsx` | `mentorship_relationships` | mentor, mentee | PRESENT_CONFIRMED | |
| **Mentorship** | Requests | Request Management | Sent/received requests | `Mentorship/RequestsPanel.jsx`, `Mentorship/MentorshipRequestCard.jsx` | `mentorship_requests` | all auth | PRESENT_CONFIRMED | |
| **Mentorship** | Settings | Mentor Settings | Capacity, availability, status | `Mentorship/MentorSettings.js`, `Mentorship/MentorshipSettingsPanel.jsx` | `mentor_profiles` | mentor | PRESENT_CONFIRMED | |
| **Mentorship** | Admin | Mentor Approvals | Admin approval panel | `Mentorship/AdminMentorApprovals.js` | `mentor_profiles` | admin, super_admin | PRESENT_CONFIRMED | |
| **Messages** | DM | Direct Messaging | Conversations, real-time | `Messages/Messages.js`, `Messages/ConversationList.js`, `Messages/ChatWindow.js` | `conversations`, `messages` | all auth | PRESENT_CONFIRMED | |
| **Messages** | Connections | Connection Management | Request, accept, list | `Messages/ConnectionManager.js`, `Messages/ConnectionsPanel.jsx` | `connections` | all auth | PRESENT_CONFIRMED | |
| **Notifications** | Bell | Notification Center | Real-time bell, unread count | `common/NotificationCenter.js`, `Notifications/NotificationsPage.js` | `notifications`, `notification_preferences` | all auth | PRESENT_CONFIRMED | |
| **Companies** | Profile | Company Profile | Public view, edit profile | `Companies/PublicCompanyProfile.js`, `Companies/EditCompanyProfile.js` | `companies` | employer | PRESENT_CONFIRMED | |
| **Admin** | Users | User Management | Approval, roles, edit, reject | `Admin/users/AdminUsersPage.jsx`, `Admin/users/UserTable.jsx`, `Admin/users/UserFiltersBar.jsx`, `Admin/UserApprovalDashboard.js`, `Admin/EditUserModal.js`, `Admin/RejectUserModal.js` | `profiles` | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Analytics | System Analytics | Charts, stats | `Admin/Analytics.js` | — | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Data | Data Tools / Verification | CSV import/export, validation | `Admin/CSVImportExport.js`, `Admin/DataTools.jsx`, `Admin/DataVerificationDashboard.jsx` | `csv_import_history`, `data_validation_runs` | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Settings | App Settings / Security | Config, security check | `Admin/AdminSettings.js`, `Admin/AppSettings.js`, `Admin/SecurityCheck.jsx` | — | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Logs | Activity Logs | Audit trail viewer | `Admin/ActivityLogs.js` | `activity_events` | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Email | Email Templates | Template manager, editor, preview | `Admin/email/EmailTemplateManager.jsx`, `Admin/email/EmailTemplateEditor.jsx`, `Admin/email/EmailTemplatePreview.jsx` | `email_templates`, `email_template_versions` | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Narrative | Admin Insights | Narrative cards | `Admin/AdminNarrativeCard.jsx` | `admin_narratives` | admin, super_admin | PRESENT_CONFIRMED | |
| **News** | Feed | News Page | News list, categories, views | `pages/NewsPage.jsx`, `pages/AdminNewsPage.jsx` | `news`, `news_categories`, `news_views` | all auth | PRESENT_CONFIRMED | FADOS V4 add |
| **Pricing** | Plans | Pricing / Upgrade | Plan display, upgrade flow | `pages/PricingPage.js`, `pages/PlanUpgradePage.jsx` | — | all | PRESENT_CONFIRMED | FADOS V4 add |
| **Landing** | Marketing | Landing Page | Hero, FAQ, CTA, HowItWorks | `landing-page/` (Next.js app) | — | unauth | PRESENT_CONFIRMED | Separate Next.js app |
| **Legal** | Static | Terms, Privacy, Help, Contact | Static pages | `pages/TermsOfService.js`, `pages/PrivacyPolicy.js`, `pages/HelpCenter.js`, `pages/ContactUs.js` | — | all | PRESENT_CONFIRMED | |
| **AI** | Groq | AI Job Assistant | Job posting assistant | `services/groqService.js`, `services/aiJobService.js` | `ai_usage_logs` | alumni, employer | PRESENT_CONFIRMED | Groq proxy edge function |
| **AI** | Matching | Mentor Match / Job Fit | Recommendation engine | `supabase/functions/find-mentor-match`, `supabase/functions/check-job-fit`, `supabase/functions/generate-profile` | `groq_applicant_rankings` | all | PRESENT_CONFIRMED | |
| **AI** | Tone | Tone Rewrite | Email tone rewriting | `supabase/functions/tone-rewrite` | — | all | PRESENT_CONFIRMED | |
| **AI** | Transition | Graduation Agent | Transition student to alumni | `supabase/functions/graduation-transition-agent` | — | admin | PRESENT_CONFIRMED | |
| **Email** | SMTP | SMTP Configuration | SMTP settings per tenant | `supabase/functions/configure-smtp` | `smtp_settings` | admin | PRESENT_CONFIRMED | |
| **Email** | Worker | Email Worker | Queue processing | `supabase/functions/email-worker` | `email_queue` | system | PRESENT_CONFIRMED | |
| **Email** | Templates | Template System | Versioned templates | `supabase/functions/email-webhook`, `supabase/functions/email-unsubscribe` | `email_templates`, `email_template_versions` | system | PRESENT_CONFIRMED | |
| **Email** | Digest | Weekly Digest | Automated digest emails | `supabase/functions/send-weekly-digest` | — | system | PRESENT_CONFIRMED | |
| **Email** | Broadcast | Event Broadcast | Mass event emails | `supabase/functions/send-event-broadcast` | — | admin | PRESENT_CONFIRMED | |
| **Email** | Reminders | Event Reminders | Automated reminders | `supabase/functions/send-event-reminders` | — | system | PRESENT_CONFIRMED | |
| **Storage** | Avatars | Avatar Upload | Signed URLs, fallback | `services/avatar.js`, `hooks/useAvatar.js`, `hooks/useSignedImage.js` | `profiles.avatar_url` | all | PRESENT_CONFIRMED | `images` bucket |
| **Storage** | Resumes | Resume Upload | Job application docs | `Jobs/ResumeUploadForm.js` | — | applicant | PRESENT_CONFIRMED | |
| **Testing** | Unit | Component Tests | Avatar, social links validation | `common/__tests__/Avatar.test.jsx`, `services/__tests__/socialLinks.validation.test.js`, `Jobs/__tests__` | — | — | PRESENT_CONFIRMED | Jest/RTL |
| **Testing** | Smoke | Onboarding Smoke | Onboarding flow smoke | `Auth/Onboarding.smoke.test.js` | — | — | PRESENT_CONFIRMED | |
| **Load Testing** | k6 | Performance Tests | Login, jobs, RPC, soak, spike | `k6/` (13 scripts) | — | — | PRESENT_CONFIRMED | k6 load test suite |
| **Security** | RLS | Row-Level Security | Per-table policies | 60+ migration files | all tables | all | PRESENT_CONFIRMED | SECURITY DEFINER |
| **Security** | Blocking | User Blocking | Blocked user enforcement | `common/BlockedUserBanner.js`, migrations | `blocked_user_actions_log` | admin | PRESENT_CONFIRMED | |

---

## Instance: Alumni Standalone

**Path:** `/Users/ashwin/Desktop/AI Projects/Alumni Standalone`
**Branch:** `29-dec-2025`
**Framework:** React 18 + Supabase
**Size:** 1.9G

---

### Modules Found

| Module | Submodule | Feature | Sub-feature | Files | DB Tables | Role(s) | Status Evidence | Notes |
|--------|-----------|---------|-------------|-------|-----------|---------|-----------------|-------|
| **Auth** | Login | Email/Password Login | Basic OTP | `Auth/Login.js`, `Auth/LoginOtp.js` | `auth.users`, `profiles` | all | PRESENT_CONFIRMED | Older MUI-based |
| **Auth** | Registration | Enhanced Register | Role selection | `Auth/EnhancedRegister.js`, `Auth/Register.js` | `profiles` | unauth | PRESENT_CONFIRMED | |
| **Auth** | Password | Forgot/Update Password | Security questions | `Auth/ForgotPassword.js`, `Auth/UpdatePassword.js` | `security_questions` | all | PRESENT_CONFIRMED | |
| **Auth** | Profile | Profile Completion | Degrees, achievements | `Auth/ProfileCompletion.jsx` | `profile_degrees`, `profile_achievements` | all | PRESENT_CONFIRMED | |
| **Auth** | Guards | ProtectedRoute | Role/permission guards | `Auth/ProtectedRoute.js`, `Auth/RequireCompleteProfile.jsx` | — | all | PRESENT_CONFIRMED | |
| **Auth** | Status | Approval/Rejection | Pending, rejected | `Auth/PendingApprovalPage.js`, `Auth/RejectionPage.js` | `profiles` | all | PRESENT_CONFIRMED | |
| **Dashboard** | Alumni | Dashboard | Activities widget | `Dashboard/AlumniDashboard.js` | — | alumni, student, employer | PRESENT_CONFIRMED | |
| **Dashboard** | Admin | Admin view | Stats | `Dashboard/AdminDashboard.js` | — | admin, super_admin | PRESENT_CONFIRMED | |
| **Directory** | Search | Alumni Directory | Filters, cards | `Directory/DirectoryPage.jsx`, `Directory/AlumniProfile.js` | `profiles` | all | PRESENT_CONFIRMED | |
| **Jobs** | Listings | Job Feed | Bookmarks, filters | `Jobs/JobListingsPage.js`, `Jobs/BookmarkedJobs.js` | `jobs` | all | PRESENT_CONFIRMED | |
| **Jobs** | Details | Job Details | Apply form | `Jobs/JobDetails.js`, `Jobs/JobApplyForm.js` | `jobs`, `job_applications` | all | PRESENT_CONFIRMED | |
| **Jobs** | Posting | Post Job | Form, link | `Jobs/PostJob.js`, `Jobs/PostJobWithLink.js` | `jobs` | employer, alumni | PRESENT_CONFIRMED | |
| **Jobs** | Applications | Application Tracking | Status | `Jobs/ApplicationTracking.js`, `Jobs/ManageJobApplications.js` | `job_applications` | employer, applicant | PRESENT_CONFIRMED | |
| **Events** | Listings | Events Page | Calendar, list | `Events/Events.js`, `Events/EventCalendar.js` | `events` | all | PRESENT_CONFIRMED | |
| **Events** | Management | Create/Edit Event | Form | `Events/CreateEvent.js`, `Events/EditEvent.js` | `events` | alumni, admin | PRESENT_CONFIRMED | |
| **Events** | Detail | Event Detail | RSVP | `Events/EventDetail.js` | `events`, `event_attendees` | all | PRESENT_CONFIRMED | |
| **Groups** | Listings | Groups Page | List, create | `Groups/GroupsList.js`, `Groups/CreateGroup.js` | `groups` | alumni, student, admin | PRESENT_CONFIRMED | |
| **Groups** | Detail | Group Detail | Posts | `Groups/GroupDetail.js` | `groups`, `group_members` | all | PRESENT_CONFIRMED | |
| **Groups** | Manage | Group Management | Admin | `pages/GroupManage.jsx` | `groups` | group admin | PRESENT_CONFIRMED | |
| **Mentorship** | Hub | Mentorship Layout | Tabs | `Mentorship/MentorshipLayout.jsx` | `mentorship_requests` | student, alumni, admin | PRESENT_CONFIRMED | |
| **Mentorship** | Find | Find Mentors | Directory | `Mentorship/MentorDirectory.js` | `mentor_profiles` | student, alumni | PRESENT_CONFIRMED | |
| **Mentorship** | My | My Mentorships | Cards | `Mentorship/MyMentorsPanel.jsx`, `Mentorship/MyMenteesPanel.jsx` | `mentorship_relationships` | mentor, mentee | PRESENT_CONFIRMED | |
| **Mentorship** | Requests | Request Management | Sent/received | `Mentorship/RequestsPanel.jsx` | `mentorship_requests` | all | PRESENT_CONFIRMED | |
| **Mentorship** | Admin | Mentor Approvals | Admin panel | `Mentorship/AdminMentorApprovals.js` | `mentor_profiles` | admin, super_admin | PRESENT_CONFIRMED | |
| **Messages** | DM | Direct Messaging | Conversations | `Messages/Messages.js`, `Messages/ChatWindow.js` | `conversations`, `messages` | all | PRESENT_CONFIRMED | |
| **Notifications** | Bell | Notification Center | Bell, page | `Notifications/NotificationsPage.js`, `Notifications.js` | `notifications` | all | PRESENT_CONFIRMED | |
| **Companies** | Profile | Company Profile | Public, edit | `Companies/PublicCompanyProfile.js`, `Companies/EditCompanyProfile.js` | `companies` | employer | PRESENT_CONFIRMED | |
| **Admin** | Users | User Management | Approval, roles | `Admin/UserApprovalDashboard.js`, `Admin/UserManagement.js`, `Admin/RoleManagement.js` | `profiles` | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Analytics | System Analytics | Stats | `Admin/Analytics.js` | — | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Data | CSV Import/Export | Data tools | `Admin/CSVImportExport.js`, `Admin/DataTools.jsx`, `Admin/DataVerificationDashboard.jsx` | `csv_import_history` | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Settings | App Settings | Config | `Admin/AdminSettings.js`, `Admin/AppSettings.js` | — | admin, super_admin | PRESENT_CONFIRMED | |
| **Admin** | Logs | Activity Logs | Audit | `Admin/ActivityLogs.js` | `activity_events` | admin, super_admin | PRESENT_CONFIRMED | |
| **Legal** | Static | Terms, Privacy, Help, Contact | Static | `pages/TermsOfService.js`, `pages/PrivacyPolicy.js`, `pages/HelpCenter.js`, `pages/ContactUs.js` | — | all | PRESENT_CONFIRMED | |
| **Archive** | Backend | FastAPI Server | Python backend | `archive/backend/server.py`, `archive/backend/routers/` | — | — | PRESENT_CONFIRMED | Not active |
| **Archive** | Mobile | Capacitor Mobile App | iOS/Android shell | `archive/mobile/capacitor.config.ts`, `archive/mobile/package.json` | — | — | PRESENT_CONFIRMED | Not integrated |
| **Archive** | Docs | Documentation | Project docs | `archive/docs/` | — | — | PRESENT_CONFIRMED | |
| **Email** | Basic | Send Email Edge Function | Simple send | `supabase/functions/send-email` | — | system | PRESENT_CONFIRMED | Only basic function |
| **AI** | — | AI Features | — | — | — | — | MISSING | No AI services |
| **News** | — | News Module | — | — | — | — | MISSING | No news pages |
| **Pricing** | — | Pricing / Plans | — | — | — | — | MISSING | No pricing pages |
| **Landing** | — | Separate Landing App | — | — | — | — | MISSING | No `landing-page/` dir |
| **Email Templates** | — | Template Manager | — | — | — | — | MISSING | No email admin UI |
| **Admin Narrative** | — | Insights Cards | — | — | — | — | MISSING | No narrative component |
| **k6 Tests** | — | Load Tests | — | — | — | — | MISSING | No k6 directory |
| **Security Questions** | — | Security Q&A Reset | — | `hooks/useSecurityQuestion.js` | `security_questions` | all | PRESENT_CONFIRMED | Present in both |

---

## Instance: Alumni Tenant

**Path:** `/Users/ashwin/Desktop/AI Projects/Alumni Tenant`
**Branch:** `update-to-11-dec`
**Framework:** React 18 + FastAPI (archive) + Supabase (multi-tenant)
**Size:** 3.5G (421 uncommitted changes)

---

### Modules Found

| Module | Submodule | Feature | Sub-feature | Files | DB Tables | Role(s) | Status Evidence | Notes |
|--------|-----------|---------|-------------|-------|-----------|---------|-----------------|-------|
| **Auth** | Login | Email/Password Login | OTP, 2FA | `Auth/Login.js`, `Auth/LoginOtp.js`, `Auth/TwoFactorAuth.js` | `auth.users`, `profiles` | all | PRESENT_CONFIRMED | |
| **Auth** | Registration | Enhanced Register | Role selection, onboarding | `Auth/EnhancedRegister.js`, `Auth/OnboardingForm.jsx`, `Auth/ProfileCompletion.jsx` | `profiles` | unauth | PRESENT_CONFIRMED | |
| **Auth** | Password | Forgot/Update Password | Security questions | `Auth/ForgotPassword.js`, `Auth/UpdatePassword.js` | `security_questions` | all | PRESENT_CONFIRMED | |
| **Auth** | Guards | ProtectedRoute + TenantRouteGuard | Multi-plane routing | `Auth/ProtectedRoute.js`, `Auth/TenantRouteGuard.js` | — | all | PRESENT_CONFIRMED | |
| **Auth** | Status | Approval/Rejection | Pending, rejected | `Auth/PendingApprovalPage.js`, `Auth/RejectionPage.js` | `profiles` | all | PRESENT_CONFIRMED | |
| **Tenant** | Console | Product Owner Plane | Tenant creation, management, health | `Admin/AdminTenantsPage.jsx`, `Admin/TenantConsolePage.jsx`, `Admin/TenantManagePage.jsx`, `Admin/TenantSetupWizard.jsx`, `Admin/TenantCreatePage.jsx` | `institutions`, `console_admins` | product_owner | PRESENT_CONFIRMED | `/product-owner/*` |
| **Tenant** | Institute Owner | Institute Owner Plane | User mgmt, settings, onboarding | `Admin/InstituteOwnerDashboard.jsx`, `Admin/InstituteOwnerUsersIndex.jsx`, `Admin/InstituteOwnerOnboarding.jsx`, `Admin/InstituteOwnerSettings.jsx` | `institutions`, `institution_owner_memberships` | institute_owner | PRESENT_CONFIRMED | `/institute-owner/:id/*` |
| **Tenant** | Portal Admin | Portal Admin Plane | Moderation, approvals, data tools | `Admin/TenantUsersPage.jsx`, `Admin/DataTools.jsx` | — | portal_admin, institute_owner | PRESENT_CONFIRMED | `/portal-admin/:id/*` |
| **Tenant** | Onboarding | TSA Onboarding | Step-by-step tenant setup | `components/TSA/TsaOnboardingShell.jsx`, `components/TSA/StepGoLive.jsx`, `components/TSA/StepLocaleSetup.jsx`, `components/TSA/StepPortalAdmins.jsx` | `institutions` | product_owner, institute_owner | PRESENT_CONFIRMED | |
| **Tenant** | Feature Flags | Institution Features | Kill switches, per-tenant gating | `hooks/useInstitutionFeatures.js`, `hooks/useTsaOnboardingContext.js` | `institution_feature_flags`, `feature_kill_switches` | all | PRESENT_CONFIRMED | |
| **Dashboard** | Alumni | Role-aware dashboard | Activities, groups widget | `Dashboard/AlumniDashboard.js` | — | alumni, student, employer, mentor | PRESENT_CONFIRMED | |
| **Dashboard** | Admin | Admin view | Stats | `Dashboard/AdminDashboard.js` | — | admin | PRESENT_CONFIRMED | |
| **Directory** | Search | Alumni Directory | Filters, secure contact | `Directory/DirectoryPage.jsx`, `Directory/AlumniProfile.js` | `profiles` | all | PRESENT_CONFIRMED | Feature-gated |
| **Jobs** | Listings | Job Feed | Filters, bookmarks | `Jobs/JobListingsPage.js`, `Jobs/BookmarkedJobs.js` | `jobs` | all | PRESENT_CONFIRMED | Feature-gated |
| **Jobs** | Details | Job Details | In-app application | `Jobs/JobDetails.js`, `Jobs/ApplyDialog.jsx` | `jobs`, `job_applications` | all | PRESENT_CONFIRMED | |
| **Jobs** | Offers | Offer Letters | Send offer, respond | `Jobs/SendOfferModal.jsx`, `Jobs/OfferResponse.jsx` | `offer_letters` | employer | PRESENT_CONFIRMED | |
| **Jobs** | Posting | Post Job | Form, link | `Jobs/PostJob.js`, `Jobs/PostJobWithLink.js` | `jobs` | employer, alumni | PRESENT_CONFIRMED | |
| **Jobs** | Applications | Application Tracking | Status pipeline | `Jobs/ApplicationTracking.js`, `Jobs/ManageJobApplications.js` | `job_applications` | employer, applicant | PRESENT_CONFIRMED | |
| **Events** | Listings | Events Page | Calendar, list | `Events/Events.js`, `Events/EventCalendar.js` | `events` | all | PRESENT_CONFIRMED | Feature-gated |
| **Events** | Management | Create/Edit Event | Form | `Events/CreateEvent.js`, `Events/EditEvent.js` | `events` | alumni, admin | PRESENT_CONFIRMED | |
| **Events** | Detail | Event Detail | RSVP | `Events/EventDetail.js` | `events`, `event_attendees` | all | PRESENT_CONFIRMED | |
| **Groups** | Listings | Groups Page | List, create | `Groups/GroupsList.js`, `Groups/CreateGroup.js` | `groups` | all | PRESENT_CONFIRMED | Feature-gated |
| **Groups** | Detail | Group Detail | Posts, comments, polls, resources | `Groups/GroupDetail.js`, `Groups/GroupPollsTab.jsx`, `Groups/GroupResourcesTab.jsx` | `groups`, `group_members`, `group_posts`, `group_polls`, `group_resources` | all | PRESENT_CONFIRMED | |
| **Groups** | Manage | Group Management | Admin | `pages/GroupManage.jsx` | `groups` | group admin | PRESENT_CONFIRMED | |
| **Mentorship** | Hub | Mentorship Layout | Tabs | `Mentorship/MentorshipLayout.jsx` | `mentorship_requests` | student, alumni, admin | PRESENT_CONFIRMED | Feature-gated |
| **Mentorship** | Find | Find Mentors | Directory | `Mentorship/MentorDirectory.js`, `Mentorship/FindMentorsPanel.jsx` | `mentor_profiles` | student, alumni | PRESENT_CONFIRMED | |
| **Mentorship** | My | My Mentorships | Cards | `Mentorship/MyMentorsPanel.jsx`, `Mentorship/MyMenteesPanel.jsx` | `mentorship_relationships` | mentor, mentee | PRESENT_CONFIRMED | |
| **Mentorship** | Requests | Request Management | Sent/received | `Mentorship/RequestsPanel.jsx` | `mentorship_requests` | all | PRESENT_CONFIRMED | |
| **Mentorship** | Admin | Mentor Approvals | Admin panel | `Mentorship/AdminMentorApprovals.js` | `mentor_profiles` | admin | PRESENT_CONFIRMED | |
| **Messages** | DM | Direct Messaging | Conversations | `Messages/Messages.js`, `Messages/ChatWindow.js` | `conversations`, `messages` | all | PRESENT_CONFIRMED | Feature-gated |
| **Notifications** | Bell | Notification Center | Bell, batching | `Notifications/NotificationsPage.js`, `Notifications/NotificationsPanel.jsx`, `Notifications/Bell.jsx` | `notifications`, `notification_batches` | all | PRESENT_CONFIRMED | Feature-gated |
| **Companies** | Profile | Company Profile | Public, edit | `Companies/PublicCompanyProfile.js`, `Companies/EditCompanyProfile.js` | `companies` | employer | PRESENT_CONFIRMED | |
| **Admin** | Users | User Management | Approval, roles | `Admin/UserApprovalDashboard.js`, `Admin/UserManagement.js`, `Admin/RoleManagement.js` | `profiles`, `role_permissions` | portal_admin, institute_owner | PRESENT_CONFIRMED | |
| **Admin** | Analytics | System Analytics | Stats | `Admin/Analytics.js` | — | admin | PRESENT_CONFIRMED | |
| **Admin** | Data | Data Tools / Verification | CSV ingest | `Admin/DataTools.jsx`, `Admin/DataVerificationDashboard.jsx`, `Admin/AlumniRosterIngest.jsx` | `csv_import_history`, `data_validation_runs`, `alumni_ingest_runs` | portal_admin, institute_owner | PRESENT_CONFIRMED | |
| **Admin** | Settings | App Settings | Config | `Admin/AdminSettings.js`, `Admin/AppSettings.js` | — | admin | PRESENT_CONFIRMED | |
| **Admin** | Logs | Activity Logs | Audit trail | `Admin/ActivityLogs.js` | `admin_audit_log`, `admin_audit_log_archive` | admin | PRESENT_CONFIRMED | |
| **Admin** | Security | Security Check | Audit tools | `Admin/SecurityCheck.jsx` | — | admin | PRESENT_CONFIRMED | |
| **Legal** | Static | Terms, Privacy, Help, Contact, About | Static | `pages/TermsOfService.js`, `pages/PrivacyPolicy.js`, `pages/HelpCenter.js`, `pages/ContactUs.js`, `pages/AboutPage.js` | — | all | PRESENT_CONFIRMED | |
| **News** | Feed | News Page | News list | `pages/NewsPage.jsx` | `news` | all | PRESENT_CONFIRMED | |
| **Monitoring** | Health | Health Dashboard | System checks | `Admin/HealthDashboard.jsx` | `system_health_checks`, `uptime_logs`, `monitoring_metrics` | product_owner | PRESENT_CONFIRMED | |
| **Monitoring** | Alerts | Alert System | Alert rules, triggered alerts | — | `alert_rules`, `triggered_alerts` | product_owner | DB_ONLY | Migration evidence only |
| **Cross-Tenant** | Discovery | Tenant Discovery | Visibility, collaboration | — | `tenant_discovery_settings`, `tenant_collaboration_requests` | product_owner | PARTIAL | Migration evidence only |
| **Cross-Tenant** | Sharing | Event/Mentorship Sharing | Shared resources | — | `cross_tenant_event_shares`, `shared_resource_library` | product_owner | DB_ONLY | Migration tables exist |
| **RBAC** | Enterprise | Role Permissions | Granular permissions | `hooks/useAuth.js` (permissions) | `role_permissions`, `user_permissions` | all | PRESENT_CONFIRMED | |
| **Rate Limiting** | System | Rate Limit Tracker | Config, enforcement | — | `rate_limit_tracker`, `rate_limit_configs` | system | DB_ONLY | Migration evidence |
| **Cron** | Scheduled | pg_cron Jobs | Notifications, cleanup | — | `notification_batches` | system | BACKEND_ONLY | Migration evidence |
| **Data Export** | GDPR | Data Export/Import | Purge, backup | — | `data_export_requests`, `data_import_requests`, `tenant_backups` | admin | DB_ONLY | Migration evidence |
| **Testing** | Vitest | Unit Tests | Components, hooks, utils | 13 test files | — | — | PRESENT_CONFIRMED | Vitest + Playwright |
| **Backend** | FastAPI | Python API | Groups router, health | `archive/backend/server.py`, `archive/backend/routers/groups.py` | — | — | ARCHIVE_ONLY | In archive/ |
| **Edge Functions** | Tenant | set-role, admin-invite, CSV ingest, owner create | Role assignment, bulk import | `supabase/functions/set-role`, `supabase/functions/admin-invite-user`, `supabase/functions/alumni-ingest-csv`, `supabase/functions/create-and-assign-institute-owner` | — | admin | PRESENT_CONFIRMED | |
| **AI** | — | AI Features | — | — | — | — | MISSING | No AI services found |
| **Pricing** | — | Pricing / Plans | — | — | — | — | MISSING | No pricing pages |
| **Landing** | — | Separate Landing App | — | — | — | — | MISSING | No `landing-page/` dir |
| **Email Templates** | — | Template Manager UI | — | — | — | — | MISSING | No email admin UI |
| **Email Worker** | — | Email Queue System | — | — | — | — | MISSING | No email_worker function |

---

*End of Phase 2. No files were modified during this inventory.*
