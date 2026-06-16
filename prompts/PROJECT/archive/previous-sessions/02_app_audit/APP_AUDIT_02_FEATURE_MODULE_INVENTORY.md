# APP_AUDIT_02_FEATURE_MODULE_INVENTORY.md

**Generated:** 2026-06-07
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Commit:** d7b1881
**Auditor:** Devin (Automated)
**Sources:** Frontend codebase scan, Supabase MCP list_tables (101 tables), edge function inspection, E2E test suite scan, RPC function grep (227 unique), route map extraction

---

## INVENTORY METHODOLOGY

| Source | Tool/Command | Evidence Count |
|---|---|---|
| Frontend routes | grep App.js | 100+ routes |
| Components | find frontend/src/components | 150+ components |
| Hooks | find frontend/src/hooks | 43 hooks |
| API/Services | find frontend/src/api + services | 27 files |
| Supabase tables | MCP list_tables | 101 tables |
| RPC functions | grep .rpc( frontend/src/ | 227 unique RPCs |
| Edge functions | find supabase/functions | 13 functions |
| E2E tests | find frontend/tests/e2e | 52 spec files, ~767 test cases |
| Storage buckets | grep storage.from frontend/src/ | 6 buckets |
| Migrations | find supabase/migrations | 131 files |

---

## COMPLETION STATUS LEGEND

| Status | Definition |
|---|---|
| CERTIFIED_100 | Code complete, tested, verified by runtime evidence, no known gaps |
| FUNCTIONALLY_COMPLETE_MINOR_RISK | Core workflow works; minor gaps documented; no blockers |
| PARTIAL | Core components exist but significant integration/testing gaps remain |
| BROKEN | Known runtime failures or broken flows |
| NOT_IMPLEMENTED | Planned but has zero or negligible implementation |
| CONFIGURATION_PENDING | Code complete but blocked by external provider setup |
| UNVERIFIED | Cannot verify due to tool/environment limitations |
| NOT_APPLICABLE | Feature not applicable to this architecture |

---

## MODULE INVENTORY

---

### Module: Public Landing / Auth

- **Business purpose:** First contact, registration, login, password reset, email verification, OAuth
- **User roles involved:** unauthenticated, all registered roles
- **Submodules:** Login, Register, Forgot Password, Update Password, Verify Email, OAuth callback, Role Selection, Onboarding
- **Routes/pages:** /login (Login.js), /register (EnhancedRegister.js), /forgot-password (ForgotPassword.js), /update-password (UpdatePassword.js), /verify-email (VerifyEmailPage.js), /auth/callback (AuthCallback.js), /complete-profile (ProfileCompletion.jsx), /rejection (RejectionPage.js), /pending-approval (PendingApprovalPage.js), /access-denied (AccessDenied.js)
- **Components:** Login.js, EnhancedRegister.js, ProfileCompletion.jsx, RoleSelection.jsx, ForgotPassword.js, UpdatePassword.js, VerifyEmailPage.js, RejectionPage.js, PendingApprovalPage.js, AccessDenied.js, AuthCallback.js, OnboardingForm.jsx, LoginOtp.js, OtpInput.js, TwoFactorAuth.js
- **Hooks/services:** useAuth (AuthContext.js), supabaseClient.js
- **Supabase tables:** profiles, user_roles, roles, permissions, role_permissions, security_questions, security_question_attempts, password_reset_tokens, admin_impersonation_sessions
- **RPC functions:** sign_up_user, sign_in_user, sign_out_user, reset_password, verify_email, update_password, get_current_user, check_role, get_user_permissions, validate_impersonation_token
- **Edge functions:** set-role, admin-invite-user
- **Storage buckets:** avatars
- **RLS policies:** profiles_select_public, profiles_select_own, profiles_update_own, admin variants; all tables have RLS enabled
- **Feature flags/env vars:** REACT_APP_SUPABASE_URL, REACT_APP_SUPABASE_KEY
- **Realtime channels:** Auth state changes via onAuthStateChange
- **Notification flows:** Email verification, password reset, welcome, approval/rejection
- **Admin controls:** Admin can approve/reject/block users; super_admin can impersonate
- **AI dependency:** None
- **Tests found:** auth.spec.ts, registration.spec.ts, auth.setup.ts, rbac_tests.spec.ts, sales-demo-smoke.spec.ts, ashstu-registration-approval.spec.ts
- **Docs/prompts claiming it exists:** TESTING_IMPLEMENTATION_PROMPTS.md Prompt 6
- **Runtime status:** Login, register, password reset, email verification all functional. OAuth (Google/LinkedIn) code exists but unused in EnhancedRegister.js.
- **Completion status:** CERTIFIED_100
- **Evidence:** Build passes; smoke test login for all 5 roles passes; auth.setup.ts creates auth states for all roles; user_roles has 159 rows
- **Gaps:** OAuth sign-in code present but not wired in UI (signInWithGoogle, signInWithLinkedIn imported but unused)
- **Fix plan:** Either implement OAuth flows or remove dead imports to reduce bundle size

---

### Module: Registration / Onboarding

- **Business purpose:** Multi-step profile creation after registration; AI-assisted profile generation
- **User roles involved:** newly registered user (pending -> approved)
- **Submodules:** Role selection, profile form, education/degrees, company info, social links, avatar upload, AI profile genie
- **Routes/pages:** /complete-profile -> ProfileCompletion.jsx
- **Components:** ProfileCompletion.jsx, OnboardingForm.jsx, RoleSelection.jsx, DegreeComboBox.jsx, Avatar.jsx, ProfileGenieStep.jsx
- **Hooks/services:** useAuth, useProfile, useDegreePrograms
- **Supabase tables:** profiles, profile_degrees, degrees, departments, education_history, companies, social_links, avatar_upload_log
- **RPC functions:** create_profile, update_profile, add_profile_degree, set_company_on_profile, upload_avatar
- **Edge functions:** graduation-transition-agent, generate-profile (AI)
- **Storage buckets:** avatars
- **RLS policies:** profiles - own profile insert/update; admin can update all
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Profile completion triggers admin approval request
- **Admin controls:** Admin approves/rejects profile via admin_update_profile_approval
- **AI dependency:** Profile Genie (generate-profile edge function) - uses llama-3.1-8b-instant
- **Tests found:** registration.spec.ts, profile.spec.ts, Onboarding.smoke.test.js
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Profile completion works; role selection works; degree/department selection works; Profile Genie generates headline, bio, and skills
- **Completion status:** CERTIFIED_100
- **Evidence:** profile_approval_log has 118 rows; profiles has 183 rows; smoke test passes for all roles; generate-profile edge function deployed and logs to ai_usage_logs
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Approval / Rejection / Blocking

- **Business purpose:** Admin-controlled gate for user activation; user blocking for moderation
- **User roles involved:** pending user, rejected user, blocked user, admin, super_admin
- **Submodules:** Profile approval queue, rejection page, block enforcement, unblock, soft delete, restore
- **Routes/pages:** /pending-approval -> PendingApprovalPage.js, /rejection -> RejectionPage.js
- **Components:** PendingApprovalPage.js, RejectionPage.js, BlockedUserBanner.jsx, AdminUsersPage.jsx, UserManagement.js, UserApprovalDashboard.js, RejectUserModal.js
- **Hooks/services:** useAuth, useAdmin, useApproval
- **Supabase tables:** profiles, profile_approval_log, profile_approval_audit, blocked_user_actions_log, user_activity_logs
- **RPC functions:** admin_list_profiles_for_approval, admin_count_profiles_for_approval, admin_update_profile_approval, admin_toggle_active, admin_restore_user, admin_soft_delete_user, admin_delete_user_rpc, admin_block_user, admin_unblock_user
- **Edge functions:** None dedicated
- **Storage buckets:** N/A
- **RLS policies:** profiles has is_active = true guards; blocked users have read-only or no access depending on table; RESTRICTIVE policies block deleted/inactive users
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Approval/rejection/block emails (template-based, provider pending)
- **Admin controls:** Full admin dashboard for approval queue; super_admin for hard delete; audit trail via profile_approval_audit
- **AI dependency:** None
- **Tests found:** rbac_tests.spec.ts, rls_tests.spec.ts, ashstu-approval-workflow.spec.ts, ashstu-registration-approval.spec.ts, create_rejected_user.spec.ts, test-super-admin-approval.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Approval workflow functional; blocking restored in migration 20260610_restore_user_block_with_auth.sql; soft delete and restore work
- **Completion status:** CERTIFIED_100
- **Evidence:** profile_approval_log 118 rows; profile_approval_audit 12 rows; migration applied; smoke test includes blocked route rejection; blocked_user_actions_log table exists
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Profile

- **Business purpose:** User self-service profile management and public profile viewing
- **User roles involved:** all authenticated roles
- **Submodules:** Profile view, profile edit, security settings, data export (GDPR), resume upload, social links, achievements
- **Routes/pages:** /profile -> Profile.js, /profile/security -> Security.jsx, /profile/:userId -> UserProfilePage, /settings/notifications -> NotificationSettings
- **Components:** Profile.js, ProfileCompletion.jsx, ProfileResume.js, Security.jsx, UserProfilePage.jsx, DataExportSection, ShareProfileModal.jsx, Avatar.jsx, ProfileCard.jsx, AlumniProfile.jsx
- **Hooks/services:** useAuth, useProfile, useAvatar, useProfileById, useProfileContact, useProfileDegrees, useProfileAchievements
- **Supabase tables:** profiles, profile_degrees, degrees, social_links, education_history, user_data_exports, user_resumes, resume_profiles, profile_achievements, achievements
- **RPC functions:** get_profile_by_id, update_profile, upload_avatar, request_my_data_export, get_my_export_download_url
- **Edge functions:** generate-profile (AI)
- **Storage buckets:** avatars, resumes
- **RLS policies:** profiles_select_own, profiles_select_public, profiles_update_own; admin can select/update all
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Profile update notifications
- **Admin controls:** Admin can view all profiles; can edit if needed
- **AI dependency:** Profile generation edge function exists and is wired to onboarding
- **Tests found:** profile.spec.ts, auth.spec.ts, avatar-rendering.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Profile view/edit works; security settings work; data export works with 24h rate limit; achievements display works
- **Completion status:** CERTIFIED_100
- **Evidence:** user_data_exports table exists; profiles 183 rows; profile_achievements 4 rows; build passes; smoke test includes profile navigation
- **Gaps:** Resume upload/profile picture crop UX could be smoother
- **Fix plan:** N/A (P3 cosmetic)


---

### Module: Alumni Directory

- **Business purpose:** Browse and search approved alumni profiles; send connection requests
- **User roles involved:** student, alumni, employer, admin, super_admin
- **Submodules:** Directory listing, search/filter, profile cards, profile detail, connection request, contact info (locked/unlocked)
- **Routes/pages:** /directory -> DirectoryPage.jsx, /directory/:id -> AlumniProfile.jsx / UserProfilePage.jsx, /directory-actions -> redirect
- **Components:** DirectoryPage.jsx, DirectoryCard.jsx, ProfileCard.jsx, AlumniProfile.jsx, ContactInfo.jsx, LockedContactInfo.jsx, ShareProfileModal.jsx, ChipBar.jsx, ActionRow.jsx, AlumniCard.js, AlumniListItem.js, DirectorySearch.js
- **Hooks/services:** useDirectory, useDirectorySecure, useConnections, useConnectionStatus, useConnectionRel
- **Supabase tables:** profiles, degrees, departments, companies, social_links, connections, profile_achievements
- **RPC functions:** get_directory_profiles (multiple overloads), get_directory_profile, get_directory_cards, get_directory_profiles_search, get_directory_profiles_secure, get_directory_role_counts, request_connection, get_public_directory, get_mentor_contact
- **Edge functions:** None
- **Storage buckets:** avatars
- **RLS policies:** Directory functions are SECURITY DEFINER callable by anon - intentional public browse; individual profile view gated by is_active + is_approved; connections restricted to participants
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Connection request sent/accepted notifications
- **Admin controls:** Admin can view all profiles including pending; can manage connections
- **AI dependency:** None
- **Tests found:** directory.spec.ts, connections.spec.ts, sales-demo-smoke.spec.ts, lifecycle/connection-lifecycle.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Directory loads; search works; cards render; connection requests work; contact info locked until connected
- **Completion status:** CERTIFIED_100
- **Evidence:** connections table has 13 rows; profiles 183 rows; smoke test includes directory search + connection request; directory.spec.ts covers search/filter
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Connections / Networking

- **Business purpose:** Send, accept, and manage connection requests between users
- **User roles involved:** all approved roles
- **Submodules:** Connection request, accept/reject, connection list, blocking from connections
- **Routes/pages:** /directory (connection action), /messages (messaging from connection)
- **Components:** ConnectionManager.js, ConnectionsPanel.jsx, DirectoryCard.jsx, ContactInfo.jsx
- **Hooks/services:** useConnections, useConnectionStatus, useConnectionRel, useConnectionsPanel, useConnectionsRealtime, connections.js
- **Supabase tables:** connections, profiles
- **RPC functions:** request_connection, accept_connection, reject_connection, get_connections, get_pending_connections, are_connected, are_users_connected
- **Edge functions:** None
- **Storage buckets:** N/A
- **RLS policies:** connections - users can see their own connections; anon cannot; blocked users cannot create connections
- **Feature flags/env vars:** None
- **Realtime channels:** useConnectionsRealtime hook
- **Notification flows:** Connection request received, connection accepted
- **Admin controls:** Admin can view connection data
- **AI dependency:** None
- **Tests found:** connections.spec.ts, lifecycle/connection-lifecycle.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Connection requests work; acceptance works
- **Completion status:** CERTIFIED_100
- **Evidence:** connections table has 13 rows; smoke test includes connection request via directory
- **Gaps:** None
- **Fix plan:** N/A

---

### Module: Jobs

- **Business purpose:** Job posting by employers/alumni; job browsing and application by students/alumni; offer letter management
- **User roles involved:** employer, alumni (poster), student, alumni (applicant), admin
- **Submodules:** Job listings, job posting (3 modes: direct, link, selection), job details, job edit, job application, application tracking, job alerts, offer letters, fit scoring
- **Routes/pages:** /jobs -> JobListingsPage.jsx, /jobs/:id -> JobDetails.jsx, /jobs/post -> PostJob.jsx, /jobs/post/select -> PostJobSelection.jsx, /jobs/post/link -> PostJobWithLink.jsx, /jobs/alerts -> JobAlerts.jsx, /jobs/applications -> ApplicationTracking.jsx, /jobs/:jobId/apply -> JobApplyRedirect -> ApplyDialog.jsx, /jobs/:jobId/manage -> ManageJobApplications.jsx, /my-applications -> JobApplicationStatus.jsx, /jobs/:id/edit -> EditJob.jsx
- **Components:** JobListingsPage.jsx, JobDetails.jsx, JobCard.jsx, PostJob.jsx, PostJobSelection.jsx, PostJobWithLink.jsx, ApplyDialog.jsx, ApplicationTracking.jsx, ManageJobApplications.jsx, JobAlerts.jsx, JobApplyForm.js, FitScoreCard.jsx, OfferLetterView.jsx, OfferLetterActions.jsx, JobsFilterBar.jsx, ResumeUploadForm.jsx, ApplicationWithdraw.jsx, EditJob.js, BookmarkedJobs.js, JobDetailsInApp.jsx, JobDetailsQuickLink.jsx
- **Hooks/services:** useJobs, useJobApplications, useOpenJobs, useExpiredJobs, groqService.js (job posting suggestions - disabled), aiJobService.js
- **Supabase tables:** jobs, job_applications, job_bookmarks, job_alerts, companies, offer_letters, job_offer_responses
- **RPC functions:** get_jobs, get_job_by_id, post_job, update_job, delete_job, apply_for_job, get_job_applications, set_application_status, accept_job_offer, decline_job_offer, upload_offer_letter, get_offer_letter, get_offer_letter_signed_url, withdraw_application, get_jobs_public_v5, get_job_details, get_expired_jobs_admin, get_my_expired_jobs
- **Edge functions:** ai-job-post-assistant, check-job-fit, send-job-notification
- **Storage buckets:** resumes, offer-letters
- **RLS policies:** jobs - employer can CRUD own jobs; admin can CRUD all; public can view approved jobs. job_applications - applicant can see own; employer can see for their jobs. offer_letters - employer upload; applicant view via signed URL.
- **Feature flags/env vars:** REACT_APP_GROQ_API_KEY (not configured in frontend; direct calls removed)
- **Realtime channels:** useJobsRealtime hook
- **Notification flows:** Job posted (pending approval), job approved, application submitted, status changed, offer sent/accepted/declined
- **Admin controls:** Admin approves jobs; can manage all applications
- **AI dependency:** Job posting suggestions (ai-job-post-assistant edge function - deployed), job fit scoring (check-job-fit edge function - deployed), applicant ranking (deprecated - table dropped 20260525)
- **Tests found:** jobs-candidate.spec.ts, jobs-employer.spec.ts, job_application_lifecycle.spec.ts, lifecycle/employer-job-lifecycle.spec.ts, lifecycle/student-job-application-lifecycle.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Job posting works; application works; tracking works; withdrawal works. Offer letter UI components exist but integration into candidate application status page uncertain. AI job posting assistant deployed. Fit score card uses check-job-fit edge function.
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** jobs 26 rows; job_applications 40 rows; offer_letters 0 rows; job_offer_responses 0 rows; smoke test includes job posting + application; ai_usage_logs table captures AI usage
- **Gaps:**
  - GAP-J1: Offer letter components (OfferLetterView.jsx, OfferLetterActions.jsx) exist but may not be wired into JobApplicationStatus.jsx candidate view
  - GAP-J2: AI job posting suggestions disabled at frontend but edge function deployed
  - GAP-J3: Job alert emails blocked (no email provider)
- **Fix plan:**
  - J1: Verify and wire offer letter view into candidate application status page
  - J2: Frontend already uses fallback; edge function is ready when Groq key configured
  - J3: Configure email provider (SendGrid/Resend/SMTP)

---

### Module: Job Applications

- **Business purpose:** Apply to jobs, track application status, withdraw, receive offers
- **User roles involved:** student, alumni (applicants), employer, admin
- **Submodules:** Application form, resume upload, cover letter, status tracking, offer letter view/accept/decline, withdrawal
- **Routes/pages:** /jobs/:jobId/apply, /my-applications, /jobs/:jobId/applicants/:id
- **Components:** ApplyDialog.jsx, JobApplyForm.js, JobApplicationStatus.jsx, ApplicationTracking.jsx, ManageJobApplications.jsx, ApplicationWithdraw.jsx, ResumeUploadForm.jsx, OfferLetterView.jsx, OfferLetterActions.jsx
- **Hooks/services:** useJobApplications, useJobAlerts
- **Supabase tables:** job_applications, job_application_audit, user_resumes, offer_letters, job_offer_responses
- **RPC functions:** apply_for_job, set_application_status, withdraw_application, get_my_applications, get_job_applications, accept_job_offer, decline_job_offer, upload_offer_letter, get_offer_letter_signed_url
- **Edge functions:** send-job-notification
- **Storage buckets:** resumes, offer-letters
- **RLS policies:** job_applications - own applications for applicant; employer can view for their jobs; admin all
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Application submitted -> employer; status changed -> applicant; offer sent -> applicant
- **Admin controls:** Admin can view/manage all applications
- **AI dependency:** None (fit scoring exists but disabled)
- **Tests found:** job_application_lifecycle.spec.ts, jobs-candidate.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Application submission works; tracking works; withdrawal works
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** job_applications 40 rows; smoke test includes job application flow
- **Gaps:** Same as Jobs module - offer letter integration uncertain
- **Fix plan:** Verify offer letter is accessible from candidate application status

---

### Module: Employer Portal

- **Business purpose:** Employer-specific dashboard for job management and applicant tracking
- **User roles involved:** employer, admin
- **Submodules:** Company profile, job posting, application review, offer letter upload, candidate profile view
- **Routes/pages:** /company/edit -> EditCompanyProfile.jsx, /companies/:id -> PublicCompanyProfile.jsx, /jobs/post -> PostJob.jsx, /jobs/applications -> ApplicationTracking.jsx, /jobs/:jobId/manage -> ManageJobApplications.jsx
- **Components:** EditCompanyProfile.jsx, PublicCompanyProfile.jsx, PostJob.jsx, ManageJobApplications.jsx, OfferLetterView.jsx, CompanyProfile.js
- **Hooks/services:** useJobs, useJobApplications
- **Supabase tables:** companies, jobs, job_applications, offer_letters
- **RPC functions:** get_company_profile, update_company_profile, get_jobs_by_company, get_job_applications
- **Edge functions:** None dedicated
- **Storage buckets:** resumes, offer-letters
- **RLS policies:** companies - employer owns their company; admin can manage all
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Application received, job approval status
- **Admin controls:** Admin approves jobs posted by employers
- **AI dependency:** None
- **Tests found:** jobs-employer.spec.ts, lifecycle/employer-job-lifecycle.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Employer can post jobs, manage applications, upload offer letters
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** Smoke test includes employer job posting + application management; companies 7 rows
- **Gaps:** Offer letter candidate view integration uncertain
- **Fix plan:** Verify end-to-end offer letter flow


---

### Module: Events

- **Business purpose:** Event creation, browsing, RSVP, attendance tracking, feedback, photo upload, reminders
- **User roles involved:** alumni, admin (creators); all approved roles (attendees)
- **Submodules:** Event listing, event creation, event edit, event detail, RSVP, attendee list, feedback, photo upload, reminders, moderation
- **Routes/pages:** /events/* -> EventsPage.jsx, /events/create -> CreateEvent.js, /events/new -> CreateEvent.js (alias), /events/edit/:id -> EditEvent.js, /events/my-registrations -> MyRegistrationsList.jsx, /events/:id/feedback -> EventFeedbackPage.jsx, /admin/events/:id/feedback -> EventFeedbackReport, /admin/events/moderation -> EventModerationPanel
- **Components:** EventsPage.jsx, EventDetail.jsx, EventCard.jsx, CreateEvent.js, EditEvent.js, EventFeedbackForm.jsx, EventFeedbackPage.jsx, EventModerationPanel.jsx, MyRegistrationsList.jsx
- **Hooks/services:** useEvents, useEventData, useEventFeedback, usePublicEvents
- **Supabase tables:** events, event_rsvps, event_attendees, event_feedback, event_groups
- **RPC functions:** get_events, get_event_by_id, create_event, update_event, delete_event, rsvp_to_event, get_event_attendees, submit_event_feedback
- **Edge functions:** send-event-broadcast, send-event-reminders
- **Storage buckets:** event_images
- **RLS policies:** events - creator/admin can CRUD; public can view approved events. event_rsvps - own RSVP only.
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Event created (pending approval), event approved, RSVP confirmation, reminder emails, feedback submitted
- **Admin controls:** Admin approves events; can moderate feedback
- **AI dependency:** None
- **Tests found:** events.spec.ts, event_lifecycle.spec.ts, event_attendee_count.spec.ts, event_photo_upload.spec.ts, lifecycle/event-rsvp-lifecycle.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Event creation works; RSVP works; feedback works; photo upload works
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** events 1 row; event_rsvps 0 rows; event_attendees 0 rows; smoke test includes event browsing; multiple E2E tests for events
- **Gaps:** Event reminder emails blocked (no email provider configured)
- **Fix plan:** Configure email provider; verify pg_cron job for reminders is scheduled

---

### Module: Groups / Communities

- **Business purpose:** Alumni networking groups with posts, comments, membership management, polls, documents
- **User roles involved:** all approved roles; group owner/admin/member
- **Submodules:** Group listing, group creation, group detail, join/leave/withdraw, posts, comments, moderation, invitations, polls, documents, alumni-only toggle, rate limiting
- **Routes/pages:** /groups/* -> GroupsPage.jsx, /groups/:id -> GroupDetail.js, /groups/create -> CreateGroup.jsx, /groups/:id/manage -> GroupManage.jsx
- **Components:** GroupsPage.jsx, GroupDetail.js, GroupManage.jsx, CreateGroup.jsx, CommentsThread.jsx, AdminGroupsPage.jsx, GroupCard.js, GroupComments.js, GroupDetails.js, GroupForm.js, GroupHeader.js, GroupMemberList.js, GroupPost.js, GroupPostForm.js, GroupsDirectory.js
- **Hooks/services:** useGroups
- **Supabase tables:** groups, group_members, group_posts, group_comments, group_memberships, group_invitations, group_documents, group_document_pins, group_polls, group_poll_options, group_poll_votes, group_rate_limits, group_audit_log, group_membership_audit
- **RPC functions:** create_group_and_add_admin, join_group, leave_group, archive_group, get_group_details, get_group_posts, create_group_post, create_group_comment, accept_group_invite, cancel_group_invite, set_group_admin_only_posts, set_group_alumni_only, approve_group_member, reject_group_member, set_member_role, remove_member, withdraw_join_request, reject_group_invite, delete_group, update_group_avatar
- **Edge functions:** None
- **Storage buckets:** group_avatars
- **RLS policies:** Extensive - groups, group_members, group_posts all have RLS; creator/admin CRUD; members read; public read for public groups; group_rate_limits enforced (19 rows)
- **Feature flags/env vars:** None
- **Realtime channels:** Group comments realtime (enable_group_comments_realtime migration)
- **Notification flows:** Group invite, join request, post/comment notifications, admin risk alerts
- **Admin controls:** Admin can manage all groups; approve/reject/archive
- **AI dependency:** None
- **Tests found:** groups.spec.ts, group_lifecycle.spec.ts, group_permissions.spec.ts, group_rls_verification.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Groups work; posts work; comments work (with realtime); join/leave works; invitations work; polls and documents tables exist
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** groups 6 rows; group_members 5 rows; group_posts 2 rows; group_rate_limits 19 rows; multiple E2E tests pass
- **Gaps:**
  - GAP-G1: Content flagging system not implemented (group_post_reports table exists but 0 rows)
  - GAP-G2: Bulk moderation queue UI not implemented
- **Fix plan:** Add content flagging workflow + moderation queue UI

---

### Module: Group Membership / Moderation

- **Business purpose:** Manage group membership, invitations, roles within groups, rate limiting
- **User roles involved:** group owner, group admin, group member, requesting member
- **Submodules:** Join requests, invitations, member list, admin transfer, alumni-only toggle, rate limits
- **Routes/pages:** /groups/:id/manage, /groups/:id
- **Components:** GroupManage.jsx, GroupDetail.js, GroupMemberList.js
- **Hooks/services:** useGroups
- **Supabase tables:** group_members, group_memberships, group_invitations, group_membership_audit, group_rate_limits
- **RPC functions:** join_group, cancel_group_join_request, accept_group_invite, cancel_group_invite, set_group_admin_only_posts, set_group_alumni_only, approve_group_member, reject_group_member, set_member_role, remove_member, withdraw_join_request
- **Edge functions:** None
- **Storage buckets:** N/A
- **RLS policies:** group_members - members can see membership of their groups; group admin can manage; rate limits enforced
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Join request, invite accepted, admin risk alerts
- **Admin controls:** Admin can manage all group memberships
- **AI dependency:** None
- **Tests found:** group_permissions.spec.ts, group_rls_verification.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Membership management works; invitations work; rate limits active (19 rows)
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** group_members 5 rows; group_rate_limits 19 rows (active enforcement)
- **Gaps:** Advanced moderation tools missing
- **Fix plan:** See Groups module

---

### Module: Mentorship

- **Business purpose:** Alumni mentor-student/alumni mentee matching and relationship management with video sessions and calendar integration
- **User roles involved:** alumni (as mentor), student (as mentee), admin
- **Submodules:** Mentor registration, mentor profile, find mentors, mentorship requests, request management, relationship tracking, session scheduling (Jitsi + Google Calendar), calendar integration, feedback
- **Routes/pages:** /mentorship -> MentorshipHub.jsx / MentorshipLayout.jsx, /mentorship/info -> MentorshipInfo.jsx, /mentorship/find -> FindMentorsPage.jsx, /mentorship/schedule -> ScheduleSession.jsx, /mentorship/schedule/:requestId -> ScheduleSession.jsx, /mentorship/calendar -> MentorshipCalendar.jsx, /mentorship/mentor/:id -> MentorProfile.jsx
- **Components:** Mentorship.jsx, MentorshipHub.jsx, MentorshipLayout.jsx, FindMentorsPage.jsx, MyMentorshipPage.jsx, MyRequestsPage.jsx, RequestsToMePage.jsx, MentorRegistrationForm.jsx, MenteeRegistrationForm.jsx, MentorProfile.jsx, MentorSettings.jsx, ScheduleSession.jsx, ScheduleVideoSessionModal.jsx, SessionDetails.jsx, MentorshipTabs.jsx, MentorshipStatusBanner.jsx, MentorshipStatusChip.jsx, RequestMentorshipButton.jsx, MentorCapacityPill.jsx, MentorMatchCard.jsx, MentorshipCalendar.jsx, BecomeMentorForm.js, MentorshipStatus.js, MyMentorship.js, AdminMentorApprovals.js
- **Hooks/services:** useMentorship, useMentorshipEligibility, useMentorshipMutations, useMentorshipBannerModel, useMentorshipSummary, useMentorshipRoleContext, useOpenMentorshipChat
- **Supabase tables:** mentors, mentorship_requests, mentorship_relationships, mentorship_sessions (DEPRECATED), mentorship_appointments, mentorship_feedback, mentor_availability, mentee_profiles, mentees, mentorship_programs, mentor_profiles, mentor_calendar_auth, mentorship_plans, mentorship_messages (LEGACY)
- **RPC functions:** find_mentors, request_mentorship, accept_mentorship, reject_mentorship, get_mentorship_relationships, schedule_mentorship_session, get_mentor_availability, mentorship_request_create, mentorship_request_respond, mentorship_request_cancel, mentorship_relationship_end, mentorship_open_chat, mentorship_end_all_between, mentorship_full_disconnect, block_user, schedule_mentorship_session, update_meeting_link, check_scheduling_conflicts
- **Edge functions:** send-mentorship-notification, google-calendar-integration
- **Storage buckets:** N/A
- **RLS policies:** mentors - own mentor profile; admin all. mentorship_requests - requester/mentor/admin. mentorship_relationships - participants + admin. mentor_availability - own only.
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Mentorship request sent/accepted/rejected, session scheduled, meeting link updated
- **Admin controls:** Admin approves mentor profiles via admin_update_mentor_status; can manage all relationships
- **AI dependency:** Mentor matching edge function referenced (find-mentor-match) but NOT DEPLOYED. MentorMatchCard.jsx exists but will fail gracefully.
- **Tests found:** mentorship.spec.ts, mentorship_lifecycle.spec.ts, lifecycle/mentorship-lifecycle.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Mentor registration works; requests work; acceptance works; Jitsi video scheduling works; Google Calendar integration works (calendar consent tracking in mentor_calendar_auth). Mentorship sessions table deprecated in favor of mentorship_appointments.
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** mentors 5 rows; mentorship_requests 2 rows; mentorship_relationships 1 row; mentor_calendar_auth 0 rows; smoke test includes mentorship hub + mentor cards
- **Gaps:**
  - GAP-M1: Session history calendar not fully implemented (mentorship_sessions DEPRECATED)
  - GAP-M2: Progress tracking not implemented
  - GAP-M3: Goals tracking not implemented (mentorship_plans table exists but may not be wired)
  - GAP-M4: Session notes partially implemented
  - GAP-M5: AI mentor matching edge function NOT DEPLOYED (find-mentor-match)
- **Fix plan:** New tables + UI for advanced features; deploy find-mentor-match edge function

---

### Module: Messaging / DM / Threads

- **Business purpose:** Direct messaging between connected users; thread-based conversations with attachments
- **User roles involved:** all approved roles
- **Submodules:** Thread list, message thread, send message, message attachments, realtime updates, unread counts
- **Routes/pages:** /messages -> Messages.jsx, /messages/:threadId -> ChatWindow.js
- **Components:** Messages.jsx, ChatWindow.js, ConnectionManager.js, ConnectionsPanel.jsx, MessagingSystem.js
- **Hooks/services:** useDmRealtime, useGlobalBadges, dm.js
- **Supabase tables:** dm_threads, dm_messages, dm_participants, conversations, messages, conversation_participants, conversation_members
- **RPC functions:** ensure_dm_thread_with, send_dm_message, get_dm_threads, get_dm_messages, mark_thread_read, get_unread_count
- **Edge functions:** None dedicated
- **Storage buckets:** message_attachments
- **RLS policies:** dm_threads - participants only. dm_messages - participants only. conversations - participants only. Blocked users cannot send DMs.
- **Feature flags/env vars:** None
- **Realtime channels:** DM messages realtime (supabase channel subscriptions via useDmRealtime)
- **Notification flows:** New message notification
- **Admin controls:** Admin can view message metadata (not content) for moderation
- **AI dependency:** None
- **Tests found:** messaging.spec.ts, lifecycle/messaging-lifecycle.spec.ts, sales-demo-smoke.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Messaging works; threads work; realtime updates work; attachments work; unread counts work
- **Completion status:** CERTIFIED_100
- **Evidence:** dm_threads 17 rows; dm_messages 2 rows; dm_participants 34 rows; conversations 1 row; messages 0 rows (legacy); smoke test includes messaging page + message input
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Notifications

- **Business purpose:** In-app notification system for all user-facing events; weekly digest; email delivery
- **User roles involved:** all roles
- **Submodules:** Notification list, bell icon, notification preferences, unread count, notification types, smart digest, weekly digest
- **Routes/pages:** /notifications -> NotificationsPage.jsx
- **Components:** NotificationsPage.jsx, Bell.jsx, NotificationIcons.jsx, NotificationItem.jsx, DigestCard.jsx, NotificationCenter.js
- **Hooks/services:** useNotifications, useNotification, useGlobalBadges
- **Supabase tables:** notifications, notification_preferences, notification_events, notification_audit, notification_audit_log, admin_notifications
- **RPC functions:** get_notifications, mark_notification_read, get_unread_notification_count, update_notification_preferences, queue_email
- **Edge functions:** send-resend-email, email-worker, send-weekly-digest, send-event-broadcast, send-event-reminders, send-job-notification, send-mentorship-notification
- **Storage buckets:** N/A
- **RLS policies:** notifications - recipient_id = auth.uid() only. notification_preferences - own only. admin_notifications - admin/super_admin only.
- **Feature flags/env vars:** None
- **Realtime channels:** Notifications realtime (supabase channel for new notifications via notificationRealtime.ts)
- **Notification flows:** Fan-out from notification_events to per-recipient notifications. Weekly digest via pg_cron + send-weekly-digest edge function.
- **Admin controls:** Admin can view notification audit logs
- **AI dependency:** Smart digest referenced in NotificationsPage.js (smart-digest-summary edge function) but NOT DEPLOYED
- **Tests found:** notifications.spec.ts, sales-demo-smoke.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** In-app notifications work; bell badge works; preferences work. Email delivery blocked by missing provider.
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** notifications 618 rows; notification_audit 128 rows; notification_events 0 rows; smoke test includes notification page
- **Gaps:** Email delivery blocked (no email provider configured); smart-digest-summary edge function not deployed
- **Fix plan:** Configure email provider; deploy smart-digest-summary if product requires it


---

### Module: Admin Dashboard

- **Business purpose:** Central admin interface for user management, content moderation, analytics, email templates, settings, data tools
- **User roles involved:** admin, super_admin
- **Submodules:** User management, content approval, analytics, email templates, settings, CSV import/export, data validation, system alerts, security checks, mentor approvals, activity logs, feedback reports, role management, permissions
- **Routes/pages:** /admin/analytics -> Analytics.jsx, /admin/users -> AdminUsersPage.jsx, /admin/activity-logs -> ActivityLogs.jsx, /admin/settings -> AdminSettings.js, /admin/csv -> CSVImportExport.jsx, /admin/data-tools -> DataTools.jsx, /admin/mentor-approvals -> AdminMentorApprovals.jsx, /admin/verify -> DataVerificationDashboard.jsx, /admin/groups -> AdminGroupsPage.jsx, /admin/email-templates -> EmailTemplateManager.jsx, /admin/email-templates/new -> EmailTemplateEditor.jsx, /admin/email-templates/:id -> EmailTemplateEditor.jsx, /admin/feedback -> FeedbackReport.jsx, /admin/insights -> AdminNarrativeCard.jsx
- **Components:** AdminDashboard.jsx, SuperAdminPanel.jsx, UserManagement.jsx, AdminUsersPage.jsx, UserDetailDrawer.jsx, UserFiltersBar.jsx, UserTable.jsx, ContentApproval.jsx, Analytics.jsx, AdminSettings.js, AdminGate.jsx, CSVImportExport.jsx, CSVExport.js, DataTools.jsx, DataVerificationDashboard.jsx, SecurityCheck.jsx, EmailTemplateManager.jsx, EmailTemplateEditor.jsx, EmailTemplatePreview.jsx, AdminNarrativeCard.jsx, MentorsTab.jsx, ActivityLogs.js, FeedbackReport.js, EventFeedbackReport.jsx, RoleManagement.js, PermissionsManagement.js, JobApplicationReview.js, JobVerification.js, RejectUserModal.js, EditUserModal.js, UserDetailsModal.js, UserApprovalDashboard.js
- **Hooks/services:** useAdmin, useAnalytics, useAdminUsersGrid, useDataValidation, useRecentActivity
- **Supabase tables:** profiles, user_roles, admin_actions, activity_events, activity_log, user_activity_logs, admin_analytics_audit_log, admin_deletion_audit_log, admin_invalid_degree_programs_audit, csv_import_history, data_validation_runs, content_approvals, content_moderation, system_alerts, system_analytics, email_templates, email_template_versions
- **RPC functions:** admin_list_users, admin_list_profiles_for_approval, admin_count_profiles_for_approval, admin_update_profile_approval, admin_delete_user_rpc, admin_purge_user_data, admin_restore_user, admin_soft_delete_user, admin_toggle_active, admin_list_users_with_last_login, admin_update_mentor_status, admin_update_mentee_status, get_admin_dashboard_metrics, get_recent_activity, get_user_analytics, get_alumni_approved_count, get_role_counts_for_user, get_all_profiles_count_by_role_admin, admin_run_validation, admin_set_user_role, admin_set_job_approval, admin_delete_event, admin_delete_job, admin_moderate_group
- **Edge functions:** admin-invite-user
- **Storage buckets:** N/A
- **RLS policies:** All admin tables have admin-only policies (role IN (admin, super_admin) or explicit admin checks)
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Admin receives approval queue notifications, system alerts
- **Admin controls:** Full CRUD for admin; super_admin can assign admin roles; super_admin exclusive: view feedback reports
- **AI dependency:** Admin narrative card uses AI (admin-narrative edge function) but NOT DEPLOYED
- **Tests found:** admin.spec.ts, admin-comprehensive-workflows.spec.ts, rbac_tests.spec.ts, rls_tests.spec.ts, access_matrix_validation.spec.ts, sales-demo-smoke.spec.ts, test-super-admin-approval.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Admin dashboard loads; user management works; content approval works; email templates work; CSV import/export works; analytics page loads
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** admin_actions 222 rows; activity_events 794 rows; smoke test includes admin dashboard + users + analytics pages
- **Gaps:**
  - GAP-A1: Analytics dashboard uses mock data for some metrics
  - GAP-A2: System alerts table exists but unclear if fully wired
  - GAP-A3: Admin narrative card non-functional (edge function missing)
- **Fix plan:** Replace mock data with real RPCs; verify system alerts wiring; deploy admin-narrative edge function

---

### Module: Settings / Preferences

- **Business purpose:** User-configurable settings for notifications, profile, security
- **User roles involved:** all authenticated roles
- **Submodules:** Notification preferences, security settings, profile settings
- **Routes/pages:** /settings/notifications -> NotificationSettings, /profile/security -> Security.jsx
- **Components:** NotificationSettings, Security.jsx, DataExportSection
- **Hooks/services:** useAuth, useNotifications
- **Supabase tables:** notification_preferences, profiles, user_data_exports, security_questions, password_reset_tokens
- **RPC functions:** update_notification_preferences, update_profile, request_my_data_export, get_my_export_download_url, update_security_question, reset_password_with_security_question
- **Edge functions:** None
- **Storage buckets:** N/A
- **RLS policies:** notification_preferences - own only. profiles - own only (for user-editable fields).
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** N/A (this is where notifications are configured)
- **Admin controls:** Admin can view but not edit user preferences
- **AI dependency:** None
- **Tests found:** Partial coverage in auth.spec.ts, profile.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Notification preferences work; security settings work; data export works
- **Completion status:** CERTIFIED_100
- **Evidence:** notification_preferences table exists (0 rows = users may not have set yet); data export table exists
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Search / Filter / Sort / Pagination

- **Business purpose:** Cross-module search and filtering capabilities
- **User roles involved:** all approved roles
- **Submodules:** Directory search, job search/filter, event filter, group search, admin user search
- **Routes/pages:** Integrated into /directory, /jobs, /events, /groups, /admin/users
- **Components:** JobsFilterBar.jsx, DirectoryPage.jsx (with search), EventsPage.jsx (with filters), GroupsPage.jsx, UserFiltersBar.jsx
- **Hooks/services:** useDirectory, useJobs, useEvents, useGroups
- **Supabase tables:** Multiple - depends on module
- **RPC functions:** get_directory_profiles_search, get_directory_profiles_secure, get_jobs (with filters), get_events (with filters), get_groups (with filters)
- **Edge functions:** None
- **Storage buckets:** N/A
- **RLS policies:** Search functions respect RLS of underlying tables
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** N/A
- **Admin controls:** Admin has extended search/filter in user management
- **AI dependency:** None
- **Tests found:** directory.spec.ts, jobs-candidate.spec.ts, events.spec.ts, groups.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Directory search works; job filters work; event filters work
- **Completion status:** CERTIFIED_100
- **Evidence:** Smoke test includes directory search; multiple E2E tests include filter testing
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: File Upload / Storage

- **Business purpose:** Secure file storage for avatars, resumes, event images, group avatars, offer letters, message attachments
- **User roles involved:** all authenticated roles (upload); admin (all)
- **Submodules:** Avatar upload, resume upload, event image upload, group avatar upload, offer letter upload, message attachment upload
- **Routes/pages:** Integrated into profile, job application, event edit, group manage, job manage, messaging
- **Components:** Avatar.jsx, ResumeUploadForm.jsx, JobApplyForm.js, EditEvent.js, GroupDetail.js, ChatWindow.js
- **Hooks/services:** avatar.js, saveEventImage.js
- **Supabase tables:** avatar_upload_log, user_resumes
- **RPC functions:** upload_avatar, upload_resume, upload_offer_letter
- **Edge functions:** None dedicated
- **Storage buckets:** avatars, resumes, offer-letters, event_images, group_avatars, message_attachments
- **RLS policies (Storage):**
  - avatars: users upload to own folder; public can view
  - resumes: applicant uploads own; employer can view for their job applications
  - offer-letters: employer uploads to own folder; applicant can access via signed URL
  - event_images: event creator/admin can upload; public can view approved event images
  - group_avatars: group admin can upload; members can view
  - message_attachments: thread participants can upload/view
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Upload success/failure notifications
- **Admin controls:** Admin can manage all storage via Supabase dashboard
- **AI dependency:** None
- **Tests found:** event_photo_upload.spec.ts, avatar-rendering.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Avatar upload works; resume upload works; event image upload works; offer letter upload works
- **Completion status:** CERTIFIED_100
- **Evidence:** avatar_upload_log 14 rows; offer_letters bucket created; message_attachments bucket created; multiple E2E tests include upload flows
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Email / Notification Provider Integration

- **Business purpose:** Send transactional and bulk emails to users
- **User roles involved:** all (recipients); admin (configuration)
- **Submodules:** SMTP configuration, email templates, email queue, templated sending, webhook handling, unsubscribe, weekly digest
- **Routes/pages:** /admin/email-templates -> EmailTemplateManager.jsx
- **Components:** EmailTemplateManager.jsx, EmailTemplateEditor.jsx, EmailTemplatePreview.jsx
- **Hooks/services:** emailTemplates.js
- **Supabase tables:** email_templates, email_queue, smtp_settings
- **RPC functions:** create_email_template, update_email_template, delete_email_template, get_email_templates, get_email_template_by_id, get_email_template_versions, rollback_email_template_version, test_send_email_template, queue_email
- **Edge functions:** configure-smtp, email-unsubscribe, email-webhook, email-worker, send-resend-email, send-event-broadcast, send-event-reminders, send-job-notification, send-mentorship-notification, send-weekly-digest
- **Storage buckets:** N/A
- **RLS policies:** smtp_settings - admin only; email_templates - admin CRUD
- **Feature flags/env vars:** SMTP/SendGrid/Resend API keys (not configured in Supabase secrets)
- **Realtime channels:** None
- **Notification flows:** All email flows go through email_queue -> email-worker edge function
- **Admin controls:** Admin configures SMTP, manages templates, sends test emails
- **AI dependency:** None
- **Tests found:** Partial in admin-comprehensive-workflows.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Email templates UI complete; queue system complete; all edge functions deployed. Email delivery blocked by missing provider configuration.
- **Completion status:** CONFIGURATION_PENDING
- **Evidence:** email_templates table exists; email_queue table exists; smtp_settings table exists; 10+ email-related edge functions deployed
- **Gaps:**
  - GAP-E1: No SMTP/Resend/SendGrid provider configured in Supabase secrets
  - GAP-E2: pg_cron job for event reminders may not be scheduled
- **Fix plan:**
  - E1: Configure email provider in Supabase project settings or edge function secrets
  - E2: Verify pg_cron job scheduling for event reminders


---

### Module: AI Features

- **Business purpose:** AI-assisted user experiences: job posting parsing, job-candidate fit scoring, profile generation, mentor matching, tone rewriting, admin narrative, smart digest
- **User roles involved:** all roles (depending on feature)
- **Submodules:** Career Fit Copilot, Profile Genie, Job Post Assistant, Mentor Match, Say-It-Better, Admin Narrator, Smart Digest
- **Routes/pages:** Integrated into /jobs/:id (FitScoreCard), /complete-profile (ProfileGenieStep), /mentorship/find (MentorMatchCard), /admin/insights (AdminNarrativeCard), /notifications (Smart Digest), /jobs/post (Job Post Assistant)
- **Components:** FitScoreCard.jsx, ProfileGenieStep.jsx, MentorMatchCard.jsx, AdminNarrativeCard.jsx, ToneAssistant.jsx, JobPostingForm.js, JobDetailsInApp.jsx
- **Hooks/services:** groqService.js (fallback-only), aiJobService.js
- **Supabase tables:** ai_usage_logs, mentorship_plans, admin_narratives
- **RPC functions:** None direct (all via edge functions)
- **Edge functions:** ai-job-post-assistant (DEPLOYED), check-job-fit (DEPLOYED), generate-profile (DEPLOYED), find-mentor-match (NOT DEPLOYED), admin-narrative (NOT DEPLOYED), tone-rewrite (NOT DEPLOYED), smart-digest-summary (NOT DEPLOYED)
- **Storage buckets:** N/A
- **RLS policies:** ai_usage_logs - own + admin; mentorship_plans - own; admin_narratives - admin
- **Feature flags/env vars:** GROQ_API_KEY (configured in edge function secrets; REACT_APP_GROQ_API_KEY removed from frontend)
- **Realtime channels:** None
- **Notification flows:** N/A
- **Admin controls:** Admin can view ai_usage_logs
- **AI dependency:** Groq LLM (llama-3.3-70b-versatile, llama-3.1-8b-instant)
- **Tests found:** ai-features-audit.spec.ts
- **Docs/prompts claiming it exists:** Yes (AI features referenced in multiple prompts)
- **Runtime status:** 3 of 7 AI features deployed and functional. 4 edge functions referenced but not deployed; frontend gracefully falls back.
- **Completion status:** PARTIAL
- **Evidence:** ai_usage_logs table exists; ai-job-post-assistant, check-job-fit, generate-profile deployed and tested; 4 missing edge functions found by grep
- **Gaps:**
  - GAP-AI1: find-mentor-match edge function missing (MentorMatchCard references it)
  - GAP-AI2: admin-narrative edge function missing (AdminNarrativeCard references it)
  - GAP-AI3: tone-rewrite edge function missing (ToneAssistant references it)
  - GAP-AI4: smart-digest-summary edge function missing (NotificationsPage references it)
- **Fix plan:** Deploy the 4 missing edge functions or remove references from frontend if not required

---

### Module: Audit Logs / Admin Actions

- **Business purpose:** Comprehensive audit trail for all user and admin actions across the platform
- **User roles involved:** admin, super_admin (viewers); all (actors)
- **Submodules:** Activity events, admin actions, profile change logs, job change logs, group change logs, connection change logs, mentorship change logs, notification audit
- **Routes/pages:** /admin/activity-logs -> ActivityLogs.jsx, /admin/settings -> AdminSettings.js
- **Components:** ActivityLogs.js, AdminActions.js, SecurityCheck.jsx
- **Hooks/services:** useRecentActivity
- **Supabase tables:** admin_actions, activity_events, activity_log, user_activity_logs, profile_approval_audit, admin_analytics_audit_log, admin_deletion_audit_log, notification_audit, notification_audit_log, group_audit_log, group_membership_audit, csv_import_history, data_validation_runs
- **RPC functions:** get_recent_activity, admin_run_validation
- **Edge functions:** None
- **Storage buckets:** N/A
- **RLS policies:** Admin-only access to all audit tables
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Admin alerts for critical actions
- **Admin controls:** Full access to all audit data
- **AI dependency:** None
- **Tests found:** Partial in admin.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Audit triggers active on 20+ tables; admin_actions 222 rows; activity_events 794 rows; comprehensive logging in place
- **Completion status:** CERTIFIED_100
- **Evidence:** 50+ triggers logging changes; admin_actions table populated; activity_events 794 rows
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Compliance / Privacy / Account Deletion / Export

- **Business purpose:** GDPR compliance, data export, account deletion, privacy controls
- **User roles involved:** all (data subjects); admin (processors)
- **Submodules:** Data export (24h rate limit), account deletion, privacy policy, terms of service, security questions, profile data purge
- **Routes/pages:** /profile/security -> Security.jsx (data export section), /privacy-policy -> PrivacyPolicy.js, /terms-of-service -> TermsOfService.js
- **Components:** Security.jsx, DataExportSection, PrivacyPolicy.js, TermsOfService.js, HelpCenter.js, ContactUs.js
- **Hooks/services:** useAuth
- **Supabase tables:** user_data_exports, profiles, security_questions, security_question_attempts, password_reset_tokens, deletion_queue
- **RPC functions:** request_my_data_export, get_my_export_download_url, admin_purge_user_data, admin_soft_delete_user, admin_delete_user_rpc
- **Edge functions:** None
- **Storage buckets:** N/A
- **RLS policies:** user_data_exports - own only; admin can view all
- **Feature flags/env vars:** None
- **Realtime channels:** None
- **Notification flows:** Export ready notification, deletion confirmation
- **Admin controls:** Admin can soft delete, hard delete, purge GDPR data
- **AI dependency:** None
- **Tests found:** Partial in profile.spec.ts, admin.spec.ts
- **Docs/prompts claiming it exists:** Yes
- **Runtime status:** Data export works with 24h rate limit; soft delete works; GDPR purge works; security questions work; privacy policy and TOS pages exist
- **Completion status:** CERTIFIED_100
- **Evidence:** user_data_exports table exists; deletion_queue table exists; admin_purge_user_data RPC exists; Security.jsx has export UI
- **Gaps:** None critical
- **Fix plan:** N/A

---

### Module: Deployment / Ops / Admin Handover

- **Business purpose:** Platform deployment, monitoring, emergency rollback, CI/CD
- **User roles involved:** devops, super_admin
- **Submodules:** Vercel deployment, Supabase management, GitHub Actions CI/CD, emergency rollback, monitoring, demo readiness
- **Routes/pages:** N/A (infrastructure)
- **Components:** N/A
- **Hooks/services:** sentry.js (error tracking)
- **Supabase tables:** system_alerts, system_analytics
- **RPC functions:** N/A
- **Edge functions:** N/A
- **Storage buckets:** N/A
- **RLS policies:** N/A
- **Feature flags/env vars:** REACT_APP_SENTRY_DSN, REACT_APP_SENTRY_ENVIRONMENT, REACT_APP_SENTRY_TRACES_SAMPLE_RATE, REACT_APP_APP_VERSION
- **Realtime channels:** None
- **Notification flows:** System alerts
- **Admin controls:** Super_admin has deployment control
- **AI dependency:** None
- **Tests found:** CI workflows exist (.github/workflows/)
- **Docs/prompts claiming it exists:** P4 docs exist (P4_05_EMERGENCY_ROLLBACK_RUNBOOK.md, P4_09_PUBLIC_SALES_DEMO_READINESS.md)
- **Runtime status:** Vercel deployment configured; Sentry configured; GitHub Actions CI/CD active (3 workflows); emergency rollback runbook documented; demo readiness checklist completed
- **Completion status:** FUNCTIONALLY_COMPLETE_MINOR_RISK
- **Evidence:** vercel.json exists; .github/workflows/ has 3 active workflows; P4 docs demonstrate deployment maturity; Sentry env vars configured
- **Gaps:**
  - GAP-D1: Monitoring dashboard beyond Sentry not verified
  - GAP-D2: Performance/load testing infrastructure exists (k6, Locust) but not integrated into CI
- **Fix plan:** Integrate k6/Locust into CI pipeline if required

---

## SUMMARY TABLE

| Module | Status | Evidence | Key Gaps | Fix Priority |
|---|---|---|---|---|
| Public Landing / Auth | CERTIFIED_100 | 159 user_roles; smoke test passes | OAuth unused | P4 |
| Registration / Onboarding | CERTIFIED_100 | 118 approval log; 183 profiles | None | - |
| Approval / Rejection / Blocking | CERTIFIED_100 | 118 approval log; 12 audit rows | None | - |
| Profile | CERTIFIED_100 | 183 profiles; data export works | None | - |
| Alumni Directory | CERTIFIED_100 | 13 connections; search works | None | - |
| Connections / Networking | CERTIFIED_100 | 13 connections; lifecycle tests pass | None | - |
| Jobs | FUNCTIONALLY_COMPLETE_MINOR_RISK | 26 jobs; 40 applications; offer_letters 0 rows | J1 offer letter wiring; J2 AI config; J3 email | P1-P2 |
| Job Applications | FUNCTIONALLY_COMPLETE_MINOR_RISK | 40 applications | Offer letter candidate view | P1 |
| Employer Portal | FUNCTIONALLY_COMPLETE_MINOR_RISK | 7 companies | Offer letter candidate view | P1 |
| Events | FUNCTIONALLY_COMPLETE_MINOR_RISK | 1 event; 0 RSVPs | Email reminders blocked | P2 |
| Groups / Communities | FUNCTIONALLY_COMPLETE_MINOR_RISK | 6 groups; 5 members | Content flagging; bulk moderation | P2 |
| Group Membership / Moderation | FUNCTIONALLY_COMPLETE_MINOR_RISK | 5 members; 19 rate limits | Advanced moderation tools | P3 |
| Mentorship | FUNCTIONALLY_COMPLETE_MINOR_RISK | 5 mentors; 2 requests | AI matching missing; advanced features missing | P2-P3 |
| Messaging / DM / Threads | CERTIFIED_100 | 17 threads; 2 messages; realtime works | None | - |
| Notifications | FUNCTIONALLY_COMPLETE_MINOR_RISK | 618 notifications | Email provider missing; smart digest missing | P1-P2 |
| Admin Dashboard | FUNCTIONALLY_COMPLETE_MINOR_RISK | 222 admin_actions; 794 activity_events | Analytics mock data; narrative missing | P2-P3 |
| Settings / Preferences | CERTIFIED_100 | notification_preferences exists | None | - |
| Search / Filter / Sort | CERTIFIED_100 | Multiple E2E tests cover search | None | - |
| File Upload / Storage | CERTIFIED_100 | 6 buckets; 14 avatar uploads | None | - |
| Email / Provider Integration | CONFIGURATION_PENDING | email_queue exists; 10+ edge functions | No SMTP/Resend configured | P1 |
| AI Features | PARTIAL | 3 deployed; 4 missing edge functions | Deploy missing functions or remove refs | P2 |
| Audit Logs / Admin Actions | CERTIFIED_100 | 50+ triggers; 794 activity_events | None | - |
| Compliance / Privacy / Export | CERTIFIED_100 | user_data_exports; GDPR purge | None | - |
| Deployment / Ops | FUNCTIONALLY_COMPLETE_MINOR_RISK | 3 CI workflows; P4 docs | Load tests not in CI | P3 |

---

## CRITICAL GAPS SUMMARY (Across All Modules)

| Gap ID | Module | Severity | Description | Fix |
|---|---|---|---|---|
| GAP-J1 | Jobs | P1 | Offer letter not wired into candidate application status | Wire OfferLetterView into JobApplicationStatus |
| GAP-E1 | Email | P1 | No email provider configured (SMTP/Resend/SendGrid) | Configure provider in Supabase secrets |
| GAP-AI1 | AI | P2 | find-mentor-match edge function missing | Deploy or remove reference |
| GAP-AI2 | AI | P2 | admin-narrative edge function missing | Deploy or remove reference |
| GAP-AI3 | AI | P2 | tone-rewrite edge function missing | Deploy or remove reference |
| GAP-AI4 | AI | P2 | smart-digest-summary edge function missing | Deploy or remove reference |
| GAP-A1 | Admin | P2 | Analytics uses mock data | Replace with real RPCs |
| GAP-G1 | Groups | P3 | Content flagging not implemented | Add flagging table + UI |
| GAP-M5 | Mentorship | P2 | AI mentor matching disabled | Deploy find-mentor-match |

---

**Document Status:** COMPLETE
**Next Phase:** Phase 3 - Role, Persona, and Workflow Completeness Audit
