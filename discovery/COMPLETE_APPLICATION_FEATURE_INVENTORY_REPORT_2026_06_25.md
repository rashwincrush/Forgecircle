# Complete Application Feature Inventory Report

**Date:** 2026-06-25  
**Repository:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d`  
**Mode:** Discovery-only. No code, DB, or deployment changes were made.  
**Unsafe artifacts:** `frontend/test-results/`, `frontend/playwright-report/`, and `docs/audits/` were listed by path only and not opened, because the prior E2E artifact safety sweep found visible password values in login-form screenshots.

---

## 1. Executive Summary

**What this app is (proven by code):**  
ForgeCircle Alumni Standalone is a React web application backed by Supabase (PostgreSQL). It provides role-based access for alumni, students, employers, admins, super_admins, and placement_officers. It includes modules for authentication, user approval, directory, jobs, placement, mentorship, events, groups, alumni giving, news, messaging, notifications, support, and admin governance. A FADOS-V4 operating system and a large discovery/report archive are present.

**What it currently does (proven):**
- Public registration/login with email/password and OAuth callback handling.
- Role-based routing and dashboard selection based on `profile.role`.
- Profile completion, editing, and approval workflows (pending/rejected/approved).
- Feature-flagged modules (events, jobs, directory, mentorship, groups, alumni giving, messaging, notifications, news, placements, admin console).
- Placement officer lifecycle with company/drive/job/eligibility/application/interview/offer/report UI and RPCs.
- Admin/super admin panels for user management, settings, CSV import/export, email templates, support, analytics, and super-admin-only controls.

**What is not proven / partial / backend-only:**
- Privacy/GDPR/DPDP features have database foundation tables but no dedicated frontend UI.
- AI features are mostly tier-gated flags and an `ai_usage_logs` table; no working AI integration is proven in the UI.
- Email/WhatsApp/SMS delivery is configured via tables and flags but actual provider integration is not proven.
- Several report RPCs lack `SECURITY DEFINER` and placement_officer access.
- The full E2E sweep (2026-06-26) found 51 failures, 12 P1 issues, and 39 known/pre-existing failures.

**Provenance:** This inventory is built from `frontend/src/App.js`, `frontend/src/lib/roles.js`, `frontend/src/contexts/AuthContext.js`, `frontend/src/hooks/useFeatureFlag.js`, `frontend/src/components/Auth/ProtectedRoute.js`, `frontend/src/components/Auth/RequireCompleteProfile.jsx`, the Supabase migration files in `supabase/migrations/`, and the discovery/report files in `discovery/`. It does not rely on the README's marketing claims.

---

## 2. Product Category

| Category | Present? | Evidence |
|----------|----------|----------|
| Alumni platform | Yes | Core directory, alumni dashboard, mentorship, groups <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/App.js" /> |
| Placement/career platform | Yes | Placement drives, eligibility, offers, reports, `placement_officer` role <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Admin/placement" /> |
| Employer/job platform | Yes | Job posting, applications, applicant tracking, company profile <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Jobs" /> |
| Mentorship platform | Yes | Mentor/mentee requests, sessions, scheduling, feedback <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Mentorship" /> |
| Admin/governance platform | Yes | Admin/super admin panels, user approval, role management, audit logs <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Admin" /> |
| Privacy/compliance layer | Partial | Tables exist; no frontend UI proven <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql" /> |

Primary classification: **Alumni + Placement + Employer + Mentorship platform with admin governance.**

---

## 3. Complete Role Inventory

Role enum is defined in `frontend/src/lib/roles.js` lines 4-45.

| Role | Public signup? | Dashboard | Allowed routes (key) | Blocked routes | Permissions | Backend/RLS access | Test coverage | Limitations |
|------|----------------|-----------|----------------------|----------------|-------------|-------------------|---------------|-------------|
| `super_admin` | No | `AdminDashboard` | All `/admin/*`, `/admin/super-admin`, `/admin/support`, `/admin/feedback` | None (effectively) | `access:all`, `events:create`, `view:feedback_reports`, `manage_settings` | All tables/RPCs | E2E whole-app crawl, admin specs | Invite-only / script-created |
| `admin` | No | `AdminDashboard` | `/admin/*` except `/admin/support`, `/admin/feedback`, `/admin/super-admin` | `/admin/super-admin`, `/admin/support`, `/admin/feedback` | `access:all`, `events:create` | Admin tables/RPCs | Admin narrative, admin settings, events | Invite-only / script-created |
| `placement_officer` | No | `PlacementDashboard` | `/admin/companies`, `/admin/placement-drives/*`, `/admin/placement-referrals` | All other `/admin/*` | `access:placement`, `manage:company_crm`, `manage:placement_drives`, `view:placement_reports`, `post:jobs`, `view:jobs` | Placement tables + scoped RPCs | Placement lifecycle, placement officer role closure | Invite-only via `scripts/setup-placement-officer.js` |
| `alumni` | Yes | `AlumniDashboard` | `/directory`, `/jobs`, `/events`, `/mentorship`, `/groups`, `/messages`, `/alumni-giving`, `/news`, `/my-applications` | `/admin/*` | Full base set incl. `post:jobs`, `request:mentorship`, `become:mentor`, `access:groups` | `profiles` via RLS | Alumni lifecycle, directory, jobs, mentorship | Requires approval |
| `student` | Yes | `AlumniDashboard` | `/directory`, `/jobs`, `/events`, `/mentorship`, `/groups`, `/messages`, `/news`, `/placement/*`, `/my-applications` | `/admin/*` | Similar to alumni minus `post:jobs` | `profiles` via RLS | Dashboard role-state, student placement portal | Requires approval; missing `studentTwo` fixture in seed |
| `employer` | Yes | `AlumniDashboard` | `/jobs`, `/jobs/post`, `/jobs/manage`, `/jobs/applications`, `/company/edit`, `/events` | `/directory`, `/groups`, `/mentorship`, `/alumni-giving` | `view:jobs`, `post:jobs`, `manage:company_profile`, `view:job_applications` | `companies` via RLS | Jobs employer actions, company profile | Cannot access directory/groups/mentorship |
| `mentor` | Derived | `AlumniDashboard` | `/mentorship` | None extra | `become:mentor`, `manage:mentor_profile` | `mentor_profiles` via RLS | Mentorship specs | Mentor status is a flag/profile role, not a top-level role enum |
| `pending` | Temporary | Redirect to `/pending-approval` | `/dashboard`, `/profile`, `/complete-profile` | All feature routes | Read-only: `access:dashboard`, `view:jobs`, `access:events`, `view:alumni_directory`, `access:profile_settings` | Minimal | Pending approval tests | Auto-redirect by `RequireCompleteProfile` |
| `rejected` | Temporary | Redirect to `/rejection` | `/rejection` only | All other routes | Empty set | None | Rejected user redirect test | Auto-redirect by `AppContent` when `isRejected` |
| `disabled/inactive` | Blocked | `AlumniDashboard` with banner | `/dashboard` only | All other protected routes | `['access:dashboard']` | Read-only | Blocked user banner | `isReadOnlyAccount` / `isBlocked` in `AuthContext.js` lines 880-941 |

Approval logic is in `frontend/src/contexts/AuthContext.js` lines 141-201 and `frontend/src/components/Auth/RequireCompleteProfile.jsx` lines 6-42.

---

## 4. Registration and Login Workflows

### Public registration options
- Route `/register` renders `EnhancedRegister` (`frontend/src/App.js` line 597).
- Public registration supports roles: `alumni`, `student`, `employer`.
- `admin`, `super_admin`, and `placement_officer` are **not** in public registration dropdowns (`frontend/src/lib/roles.js` lines 17-25, comment at line 23).

### Roles not available in registration
- `admin`, `super_admin`, `placement_officer` — invite-only or script-created.
- Evidence: `ROLE_OPTIONS` excludes explicit invite-only markers but `placement_officer` is commented as invite-only in the source.

### Approval flow
- `profiles` has `approval_status` / `alumni_verification_status` / `is_approved` fields.
- `AuthContext.js` computes `approvalStatus` from these fields (lines 269-286) and `isFullyApproved` (lines 452-464).
- `RequireCompleteProfile.jsx` redirects pending users to `/pending-approval` (lines 24-27) and rejected users to `/rejection` (lines 19-22).
- Admin approval UI: `AdminUsersPage` / `UserApprovalDashboard`.

### Login flow
- `/login` renders `Login` (`frontend/src/App.js` line 595).
- After login, `AppContent` redirects `/login` → `/dashboard` (lines 179-184).
- `AuthContext.js` fetches `profiles` row (lines 257-262) and derives role/permissions.

### Dashboard routing
- `getDashboardComponent` in `AppContent` (lines 198-221) selects:
  - `AdminDashboard` for `admin`/`super_admin`
  - `PlacementDashboard` for `placement_officer`
  - `AlumniDashboard` for all other roles

### Disabled/pending/rejected handling
- Rejected: only `/rejection` route is rendered (lines 246-253).
- Pending: redirected to `/pending-approval` by `RequireCompleteProfile`.
- Read-only/blocked: restricted to dashboard only; `BlockedUserBanner` shown (lines 274-290).

### Invite-only / script-created accounts
- `scripts/setup-placement-officer.js` creates a placement officer.
- `scripts/seed-local-canonical-accounts.js` seeds canonical test accounts.
- `scripts/seed-test-data.js` seeds founder UAT data.

### Canonical test accounts (no passwords)
- `frontend/tests/e2e/_canonical-accounts.ts` defines accounts: alumni, alumniTwo, student, studentTwo, employer, alumniAdmin, superAdmin, alumniPending, alumniRejected, placementOfficer.
- Passwords are supplied via environment `CANONICAL_TEST_PASSWORD` or `.env.e2e.local` (gitignored). No password values are reproduced here.

---

## 5. Complete Module Map

| Module | Purpose | Frontend routes | Components | Backend tables | RPCs/APIs | Roles | Feature flag | Status | Evidence |
|--------|---------|-----------------|------------|----------------|-----------|-------|--------------|--------|----------|
| **Authentication** | Register, login, profile completion, password reset, OAuth | `/login`, `/register`, `/forgot-password`, `/update-password`, `/auth/callback`, `/complete-profile`, `/verify-email` | `Login`, `EnhancedRegister`, `ForgotPassword`, `UpdatePassword`, `AuthCallback`, `ProfileCompletion`, `VerifyEmailPage`, `RejectionPage`, `PendingApprovalPage` | `profiles`, `auth.users` | Supabase Auth | All | - | Complete | `App.js` lines 34-44, 595-598 |
| **User Management** | Profile approval, blocking, soft delete, audit | `/admin/users`, `/profile`, `/profile/security` | `AdminUsersPage`, `UserApprovalDashboard`, `Profile`, `Security`, `EditUserModal`, `UserDetailsModal` | `profiles`, `profile_approval_audit`, `activity_events`, `admin_notifications` | `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_toggle_active`, `admin_soft_delete_user`, `admin_purge_user_data`, `admin_delete_user_rpc` | admin, super_admin, self | - | Complete | `frontend/src/api/admin.js`, `frontend/src/api/adminUsers.js` |
| **Admin Dashboard** | Stats, worklist, insights, analytics | `/admin/analytics`, `/admin/insights`, `/admin/worklist` | `AdminDashboard`, `Analytics`, `AdminNarrativeCard`, `AdminWorklistPage` | `admin_narratives`, `activity_logs` | Direct reads | admin, super_admin | `admin_console_enabled` | Complete | `App.js` lines 517-537 |
| **Super Admin Controls** | Settings, support, feedback, impersonation | `/admin/super-admin`, `/admin/support`, `/admin/support/:ticketId`, `/admin/feedback` | `SuperAdminPanel`, `AdminSupportQueue`, `AdminSupportTicketDetail`, `FeedbackReport` | `admin_impersonation_sessions`, `support_tickets`, `support_ticket_messages` | Admin queue RPCs | super_admin | `admin_console_enabled` | Complete | `App.js` lines 536-540 |
| **Alumni Directory** | Searchable member directory, profile detail | `/directory`, `/directory/:id`, `/profile/:userId` | `DirectoryPage`, `AlumniProfile`, `UserProfilePage` | `profiles`, `connections`, `directory_audit_logs` | Direct reads, connection RPCs | student, alumni, admin, super_admin | `directory_enabled` | Complete | `App.js` lines 375-403 |
| **Student Profile** | Profile, placement profile, placement status | `/profile`, `/placement/profile`, `/placement/status` | `Profile`, `StudentPlacementProfileSection`, `StudentPlacementStatusSection` | `profiles`, `student_placement_profiles` | Direct reads | student, alumni | - | Partial | `App.js` lines 365-369 |
| **Employer/Company** | Company profile, public page, CRM | `/company/edit`, `/companies/:id`, `/admin/companies/*` | `EditCompanyProfile`, `PublicCompanyProfile`, `AdminCompaniesPage`, `AdminCompanyDetailPage`, `AdminCompanyCreatePage`, `AdminCompanyEditPage` | `companies`, `company_team_members` | Direct reads, `ensure_employer_company()` | employer, admin, super_admin, placement_officer | - | Complete | `App.js` lines 309-310, 545-549 |
| **Jobs** | Job listings, post, edit, alerts, applications | `/jobs`, `/jobs/post`, `/jobs/:id`, `/jobs/:id/edit`, `/jobs/alerts`, `/my-applications` | `JobListingsPage`, `JobDetails`, `PostJob`, `EditJob`, `JobAlerts`, `JobApplicationStatus`, `ApplicationTracking`, `ManageJobApplications`, `MyJobPostings` | `jobs`, `job_applications`, `job_alerts`, `job_bookmarks`, `offer_letters` | `get_jobs_public_v5`, `get_job_details`, `apply_to_placement_drive` | alumni, student, employer, admin, super_admin, placement_officer | `jobs_enabled` | Complete | `App.js` lines 325-347 |
| **Job Applications** | Apply, track, manage, status | `/my-applications`, `/jobs/:jobId/manage`, `/jobs/:id/applications` | `JobApplicationStatus`, `ApplicationTracking`, `ManageJobApplications`, `OfferLetterView`, `OfferLetterActions` | `job_applications`, `offer_letters` | `respond_to_placement_offer`, `withdraw_placement_offer` | applicant, employer, placement staff | `jobs_enabled` | Complete | `frontend/src/api/jobs.js` |
| **Placement Module** | Company → drive → job → eligibility → apply → shortlist → interview → feedback → offer → response → reports | `/admin/companies/*`, `/admin/placement-drives/*`, `/admin/placement-referrals`, `/placement/*` | Admin placement pages, `StudentPlacementDrivesSection`, `StudentPlacementProfileSection`, `StudentPlacementStatusSection`, `EligibilityRuleForm`, `ApplicantPipelineTable`, `InterviewScheduleForm`, `InterviewFeedbackForm`, `OfferDetailsForm`, `AdminPlacementReportsPage`, `AdminReferralImpactPage` | `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`, `student_placement_profiles`, `job_applications`, `offer_letters`, `alumni_referrals` | `schedule_interview`, `record_interview_feedback`, `create_placement_offer`, `respond_to_placement_offer`, `withdraw_placement_offer`, `update_application_pipeline_status`, `get_drive_applicants`, `get_eligible_students_for_drive`, `get_placement_drive_summary`, `check_student_eligibility`, `get_batch_placement_report`, etc. | admin, super_admin, placement_officer, student, alumni | `placements_enabled` | Mostly complete | `App.js` lines 545-565; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` |
| **Placement Officer Dashboard** | Scoped placement console | `/admin/companies`, `/admin/placement-drives`, `/admin/placement-referrals` | `PlacementDashboard`, admin placement pages | Placement tables | `fc_is_placement_officer`, `fc_is_placement_admin`, `fc_is_placement_staff` | placement_officer | `placements_enabled` | Complete | `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` |
| **Placement Drives** | Create/edit/view drives, link jobs | `/admin/placement-drives/*` | `AdminPlacementDrivesPage`, `AdminPlacementDriveCreatePage`, `AdminPlacementDriveDetailPage`, `AdminPlacementDriveEditPage`, `AdminPlacementDriveCreateJobPage`, `AdminPlacementDriveLinkJobsPage` | `placement_drives`, `jobs` | Direct table access | admin, super_admin, placement_officer | `placements_enabled` | Complete | `App.js` lines 550-555 |
| **Placement Eligibility** | CGPA/backlog/department rules, manual overrides | `/admin/placement-drives/:id/eligibility` | `AdminDriveEligibilityPage`, `EligibilityRuleForm` | `placement_eligibility_rules`, `placement_eligibility_overrides`, `student_placement_profiles` | `check_student_eligibility`, `get_eligible_students_for_drive`, `manual_eligibility_override` (referenced) | admin, super_admin, placement_officer | `placements_enabled` | Mostly complete | `App.js` line 557; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 458-511 |
| **Student Placement Profile** | Edit CGPA, backlog, certifications | `/placement/profile` | `StudentPlacementProfileSection` | `student_placement_profiles`, `profiles` | Direct table access | student, alumni | `placements_enabled` | Partial (P1 bug in save) | `App.js` line 367; `frontend/src/components/Placement/StudentPlacementProfileSection.jsx` |
| **Placement Applications** | Students apply to drives | `/placement/drives`, `/jobs/:id` | `StudentPlacementDrivesSection`, `JobDetails`, `ApplyDialog` | `job_applications` | `apply_to_placement_drive` | student, alumni | `placements_enabled` | Complete | `frontend/src/api/placementApi.js` lines 108-121 |
| **Interviews** | Schedule, feedback | `/admin/placement-drives/:id/interviews` | `AdminDriveInterviewsPage`, `InterviewScheduleForm`, `InterviewFeedbackForm` | `job_applications` | `schedule_interview`, `record_interview_feedback` | admin, super_admin, placement_officer | `placements_enabled` | Complete | `App.js` line 560; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 16-195 |
| **Interview Feedback** | Record outcome per round | `/admin/placement-drives/:id/interviews` | `InterviewFeedbackForm` | `job_applications.interview_feedback` | `record_interview_feedback` | admin, super_admin, placement_officer | `placements_enabled` | Complete | `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 97-195 |
| **Offer Letters** | Create/withdraw/view offers | `/admin/placement-drives/:id/offers`, `/jobs/:id` | `AdminDriveOffersPage`, `OfferDetailsForm`, `OfferLetterView`, `OfferLetterActions` | `offer_letters` | `create_placement_offer`, `withdraw_placement_offer`, `respond_to_placement_offer` | admin, super_admin, placement_officer, student | `placements_enabled` | Complete | `App.js` line 561; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 196-671 |
| **Offer Acceptance/Rejection** | Student responds | `/jobs/:id` | `OfferLetterActions` | `offer_letters`, `job_applications` | `respond_to_placement_offer` | student, alumni | `placements_enabled` | Complete | `frontend/src/api/placementApi.js` lines 438-446 |
| **Placement Reports** | Batch/department/company/unplaced/referral | `/admin/placement-drives/:id/reports`, `/admin/placement-referrals` | `AdminPlacementReportsPage`, `AdminReferralImpactPage`, `AlumniReferralSummarySection` | `job_applications`, `alumni_referrals` | `get_placement_drive_summary`, `get_batch_placement_report`, `get_department_placement_report`, `get_company_hiring_report`, `get_unplaced_students`, `get_drive_applicants` | admin, super_admin, placement_officer | `placements_enabled` | Partial (some report RPCs lack SECURITY DEFINER and placement_officer) | `App.js` lines 562-565; baseline schema lines 14814-20459 |
| **Referrals** | Alumni referral impact | `/admin/placement-referrals` | `AdminReferralImpactPage`, `AlumniReferralSummarySection` | `alumni_referrals` | `get_my_referral_impact` (referenced in API) | alumni, placement staff | `placements_enabled` | Partial | `frontend/src/api/placementApi.js` lines 470-496 |
| **Mentorship** | Mentor/mentee matching, requests, sessions, feedback | `/mentorship`, `/mentorship/info`, `/mentorship/mentor/:id`, `/mentorship/become-mentor`, `/admin/mentor-approvals` | `MentorshipLayout`, `MentorProfile`, `MentorshipInfo`, `AdminMentorApprovals`, `FindMentorsPage`, `MyMentorshipPage`, `MyRequestsPage`, `RequestsToMePage` | `mentorship_requests`, `mentorship_relationships`, `mentorship_sessions`, `mentor_profiles`, `mentee_profiles`, `mentor_availability`, `mentorship_feedback`, `mentorship_audit_log` | `mentorship_request_create`, `mentorship_request_cancel`, `mentorship_request_respond_v2`, `mentorship_relationship_end`, `schedule_mentorship_video_session`, `cancel_mentorship_session`, `update_mentorship_meeting_link`, `mentorship_export_user_data` | student, alumni, admin, super_admin | `mentorship_enabled` | Complete | `App.js` lines 405-445; `supabase/migrations/20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` lines 16-43 |
| **Notifications** | In-app notifications, preferences | `/notifications`, `/settings/notifications` | `NotificationsPage`, `NotificationSettings`, `NotificationCenter`, `Bell` | `notifications`, `notification_preferences`, `notification_events`, `notification_audit` | `mark_notification_read`, `mark_all_notifications_read` | All | `notifications_enabled` | Complete | `App.js` lines 507-513; `frontend/src/api/notifications.js` |
| **Communications** | Direct messaging, group messaging, reports | `/messages` | `Messages`, `MessageBubble` | `dm_threads`, `dm_messages`, `dm_participants`, `conversations`, `conversation_members`, `messages` | `ensure_dm_thread_with`, `send_dm_message`, `report_dm_message`, `dm_export_user_data` | student, alumni, admin, super_admin | `messaging_enabled` | Complete | `App.js` line 501-506; `frontend/src/api/dm.js` |
| **Events** | Event creation, RSVP, feedback, moderation, payments | `/events/*`, `/events/my-registrations`, `/admin/events/moderation`, `/admin/events/:id/feedback` | `EventsPage`, `CreateEvent`, `EditEvent`, `MyRegistrationsList`, `EventFeedbackPage`, `EventModerationPanel`, `EventFeedbackReport` | `events`, `event_rsvps`, `event_attendees`, `event_groups`, `event_payment_settings`, `event_payment_records` | `get_event_payment_info`, `submit_event_payment`, `verify_event_payment`, `confirm_event_payment` | All (create for admin/super_admin) | `events_enabled` | Complete | `App.js` lines 311-320 |
| **News** | News feed, categories, comments, admin moderation | `/news`, `/news/:slug`, `/admin/news` | `NewsPage`, `NewsDetailPage`, `AdminNewsPage` | `news`, `news_categories`, `news_comments`, `news_views`, `news_audit_log` | Direct table access | All | `news_enabled` | Complete | `App.js` lines 570-577; `frontend/src/api/news.js` |
| **Testimonials** | Community testimonials | — | Not found | Not found | Not found | — | — | Missing | Not present in code |
| **Privacy/GDPR/DPDP** | Export, consent, DSR, retention, breach | No dedicated UI | — | `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions`, `sub_processors`, `retention_policies`, `privacy_incidents` | `execute_approved_export`, module-specific exports | super_admin (full), admin/PO limited | 10 privacy flags (all false) | Backend-only | `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` lines 45-205 |
| **Cookie Consent** | Banner + consent logs | Banner shown globally | `CookieConsentBanner` | `cookie_consent_logs`, `consent_versions` | Logging only | All | `cookie_consent_enabled` (false) | Partial | `App.js` line 639; `frontend/src/components/Privacy/CookieConsentBanner.jsx` |
| **Export/Audit Logs** | Activity, admin, export audit | `/admin/activity-logs` | `ActivityLogs` | `activity_logs`, `activity_events`, `admin_analytics_audit_log`, `export_audit_logs` | Direct reads | admin, super_admin | `data_export_enabled`, `audit_siem_export_enabled` | Partial | `App.js` line 520 |
| **Feature Flags** | Runtime feature gating | No admin UI | `FeatureGate`, `FeatureUnavailable`, `useFeatureFlag`, `useFeatureFlagChecker` | `feature_flags`, `tenant_feature_flags` | `require_feature_flag` | Admin reads/updates (planned) | Many | Backend+Frontend reads | `frontend/src/hooks/useFeatureFlag.js` lines 11-82; `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` lines 33-47 |
| **AI / API** | AI feature flags, usage logs | No dedicated UI | `FeatureGate` blocks | `ai_usage_logs` | None specific | — | `ai_features_enabled`, `profile_genie_enabled`, `career_fit_enabled`, `smart_digest_enabled` | Planned/Placeholder | `frontend/src/hooks/useFeatureFlag.js` lines 57-61; `supabase/migrations/20241207_000000_baseline_schema.sql` lines 41284 |
| **Payments** | Manual/mock event and giving payments | Event/giving flows | `PaymentVerificationQueue`, `CampaignReviewQueue` | `event_payment_records`, `event_payment_settings`, `alumni_giving_contributions`, `campaign_contributions` | `submit_event_payment`, `verify_event_payment`, `submit_alumni_giving_contribution`, `verify_campaign_contribution`, etc. | admin, super_admin | `mock_payments_enabled`, `payments_mock_mode_enabled` | Manual/mock only | `frontend/src/api/payments.js`; `frontend/src/api/alumniGiving.js` |
| **Email** | Templates, queue, logs | `/admin/email-templates/*` | `EmailTemplateManager`, `EmailTemplateEditor`, `EmailTemplatePreview` | `email_templates`, `email_template_versions`, `email_queue`, `email_logs`, `email_preferences`, `email_rate_limits`, `email_suppression` | `get_email_templates`, `create_email_template`, `update_email_template`, `test_send_email_template` | admin, super_admin | — | Complete | `App.js` lines 528-530; `frontend/src/api/emailTemplates.js` |
| **WhatsApp/SMS** | Provider placeholders | No UI | — | No dedicated tables | — | — | — | Not implemented | Not present in code |
| **Edge Functions** | Serverless functions | — | — | `supabase/functions/` | — | — | — | Not inspected | Directory exists but not opened for this inventory |
| **Support / Help** | Tickets, help center, feedback widget | `/help`, `/admin/messaging`, `/admin/support` | `HelpCenter`, `SupportWidget`, `FeedbackWidget`, `AdminMessagingPage`, `AdminSupportQueue`, `AdminSupportTicketDetail` | `support_tickets`, `support_ticket_messages`, `support_articles`, `support_search_logs` | `create_support_ticket`, `list_my_support_tickets`, `admin_list_support_tickets`, `admin_update_support_ticket_status` | user (own), admin (all), super_admin (admin queue) | `support_assistant_enabled` | Complete | `App.js` lines 103, 535, 538; `frontend/src/api/support.js` |

---

## 6. Placement Module Deep Inventory

### 6.1 Placement workflow

| Step | UI route/component | Backend table/RPC | Role allowed | Test coverage | Status | Evidence |
|------|--------------------|-------------------|--------------|---------------|--------|----------|
| 1. Company CRUD | `/admin/companies/*` (`AdminCompaniesPage`, `AdminCompanyCreatePage`, `AdminCompanyDetailPage`, `AdminCompanyEditPage`) | `companies` table; direct RLS access | admin, super_admin, placement_officer | Placement UI navigation, placement lifecycle | Complete | `App.js` lines 545-549; `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` lines 191-218 |
| 2. Drive CRUD | `/admin/placement-drives/*` (`AdminPlacementDrivesPage`, etc.) | `placement_drives` table; direct RLS access | admin, super_admin, placement_officer | Placement lifecycle | Complete | `App.js` lines 550-553; `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` lines 99-119 |
| 3. Job CRUD / link | `/admin/placement-drives/:id/jobs/new`, `/admin/placement-drives/:id/link-jobs` | `jobs` table; `placement_drive_id`, `placement_visibility`, `placement_status` | admin, super_admin, placement_officer | Placement lifecycle | Complete | `App.js` lines 554-555; `supabase/migrations/20260624220300_p0f3_placement_lifecycle_rls.sql` lines 14-17 |
| 4. Eligibility rules | `/admin/placement-drives/:id/eligibility` (`AdminDriveEligibilityPage`, `EligibilityRuleForm`) | `placement_eligibility_rules`, `placement_eligibility_overrides`, `student_placement_profiles`; `check_student_eligibility`, `get_eligible_students_for_drive`, `check_student_eligibility_for_profile` | admin, super_admin, placement_officer | Placement API black-box | Mostly complete | `App.js` line 557; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 458-599 |
| 5. Student placement profile | `/placement/profile` (`StudentPlacementProfileSection`) | `student_placement_profiles`, `profiles.placement_profile_complete` | student, alumni | Student placement portal | Partial (P1 save bug) | `App.js` line 367; `frontend/src/components/Placement/StudentPlacementProfileSection.jsx` |
| 6. Student applies | `/placement/drives`, `/jobs/:id` (`StudentPlacementDrivesSection`, `JobDetails`, `ApplyDialog`) | `job_applications`; `apply_to_placement_drive` | student, alumni | Placement lifecycle | Complete | `frontend/src/api/placementApi.js` lines 108-121 |
| 7. Shortlist | `/admin/placement-drives/:id/applicants` (`ApplicantPipelineTable`) | `job_applications`; `update_application_pipeline_status` | admin, super_admin, placement_officer | Placement lifecycle | Complete | `App.js` line 559; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 302-390 |
| 8. Interview schedule | `/admin/placement-drives/:id/interviews` (`AdminDriveInterviewsPage`, `InterviewScheduleForm`) | `job_applications`; `schedule_interview` | admin, super_admin, placement_officer | Placement lifecycle | Complete | `App.js` line 560; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 16-96 |
| 9. Interview feedback | `/admin/placement-drives/:id/interviews` (`InterviewFeedbackForm`) | `job_applications.interview_feedback`; `record_interview_feedback` | admin, super_admin, placement_officer | Placement lifecycle | Complete | `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 97-195 |
| 10. Offer create/withdraw | `/admin/placement-drives/:id/offers` (`AdminDriveOffersPage`, `OfferDetailsForm`) | `offer_letters`; `create_placement_offer`, `withdraw_placement_offer` | admin, super_admin, placement_officer | Placement lifecycle | Complete | `App.js` line 561; `supabase/migrations/20260626_000000_p0f2_placement_function_fixes.sql` lines 196-671 |
| 11. Student response | `/jobs/:id` (`OfferLetterActions`) | `offer_letters`, `job_applications`; `respond_to_placement_offer` | student, alumni | Placement lifecycle | Complete | `frontend/src/api/placementApi.js` lines 438-446 |
| 12. Reports/referrals | `/admin/placement-drives/:id/reports`, `/admin/placement-referrals` (`AdminPlacementReportsPage`, `AdminReferralImpactPage`) | `job_applications`, `alumni_referrals`; `get_placement_drive_summary`, `get_batch_placement_report`, `get_department_placement_report`, `get_company_hiring_report`, `get_unplaced_students` | admin, super_admin, placement_officer (summary only) | Placement reports | Partial (security/role gaps) | `App.js` lines 562-565; baseline schema lines 14814-20459 |

### 6.2 Placement role & permissions

- `placement_officer` role is defined in `supabase/migrations/20260624220000_p0f3_placement_officer_role.sql` lines 21-36 and `frontend/src/lib/roles.js` lines 13, 44-45.
- Role-check functions: `fc_is_placement_officer`, `fc_is_placement_staff`, `fc_is_placement_admin`, `app_is_placement_officer_of` in `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` lines 23-92.
- Frontend permissions for placement_officer: `access:placement`, `manage:company_crm`, `manage:placement_drives`, `view:placement_reports`, `post:jobs`, `view:jobs`, `access:profile_settings` (`frontend/src/contexts/AuthContext.js` lines 129-138).

### 6.3 Negative permission checks

- Placement routes use `ProtectedRoute` with `allowRoles={['admin', 'super_admin', 'placement_officer']}` and `requiredPermission` (`manage:company_crm` or `manage:placement_drives`).
- All placement RPCs in `20260626_000000_p0f2_placement_function_fixes.sql` call `require_feature_flag('placements_enabled')` and `fc_is_placement_admin()` (or similar) before mutating data.
- P1 Fix Batch 1 hardened `mentorship_request_create`, `list_groups_for_current_user`, and `list_active_alumni_giving_items_with_stats` with role guards (`supabase/migrations/20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql`).

### 6.4 Known placement blockers

- `student_placement_portal.spec.ts` E2E found a P1 bug: placement profile save stays in "Saving..." and `/placement` redirect is not honored (`discovery/FULL_E2E_HEALTH_SWEEP_FAILURE_TRIAGE_2026_06_26.csv`).
- Several report RPCs in the baseline schema (`get_batch_placement_report`, `get_department_placement_report`, `get_company_hiring_report`, `get_unplaced_students`) lack `SECURITY DEFINER` and exclude `placement_officer` (baseline schema lines 14814-20459).
- `manual_eligibility_override` and `get_my_referral_impact` are referenced in `frontend/src/api/placementApi.js` but not found in the inspected migrations.

---

## 7. Employer Module Deep Inventory

| Area | Status | Evidence | Notes |
|------|--------|----------|-------|
| Employer registration | Present | `EnhancedRegister` (`App.js` line 595); `frontend/src/lib/roles.js` line 10 | Public signup allowed |
| Employer approval | Present | `RequireCompleteProfile.jsx` lines 6-42; `AuthContext.js` lines 141-201 | Same approval flow as alumni/student |
| Company profile | Present | `/company/edit` (`EditCompanyProfile`) `App.js` line 310; `frontend/src/api/jobs.js` | Employer can manage own company |
| Public company page | Present | `/companies/:id` (`PublicCompanyProfile`) `App.js` line 309 | Read-only public view |
| Job posting | Present | `/jobs/post`, `/jobs/post/select`, `/jobs/post/link` (`PostJob`, `PostJobSelection`, `PostJobWithLink`) `App.js` lines 329-331 | Employer, alumni, admin, placement_officer can post |
| Applicant tracking | Present | `/jobs/applications`, `/jobs/:jobId/manage`, `/jobs/:id/applications` (`ApplicationTracking`, `ManageJobApplications`) `App.js` lines 336-337, 345-346 | Employer-only view |
| Employer dashboard | Present | `AlumniDashboard` used for employer (fallback) `App.js` lines 219-220 | No dedicated employer dashboard component |
| Relationship to placement drives | Indirect | Employer is not a placement staff role; placement officers manage companies/drives | Employers cannot access `/admin/placement-drives` |
| Employer drive participation UI | Missing | Not present in `App.js` or components | No employer-facing drive/jobs linking UI |

---

## 8. Student Module Deep Inventory

| Area | Status | Evidence | Notes |
|------|--------|----------|-------|
| Student registration | Present | `EnhancedRegister` (`App.js` line 595); `frontend/src/lib/roles.js` line 9 | Public signup |
| Student login | Present | `Login` + `AuthContext.js` | Same as alumni |
| Student dashboard | Present | `AlumniDashboard` fallback `App.js` lines 219-220 | No dedicated student dashboard component |
| Profile | Present | `/profile` (`Profile`) `App.js` line 303 | Same as alumni |
| Placement profile | Present | `/placement/profile` (`StudentPlacementProfileSection`) `App.js` line 367 | Has P1 save bug |
| Placement status | Present | `/placement/status` (`StudentPlacementStatusSection`) `App.js` line 368 | Shows status |
| Eligible jobs/drives | Present | `/placement/drives` (`StudentPlacementDrivesSection`) `App.js` line 366 | Eligibility via `check_student_eligibility` |
| Applications | Present | `/my-applications` (`JobApplicationStatus`) `App.js` line 347 | Also applies via placement |
| Interview/offer visibility | Present | Student can view own offers via `OfferLetterActions` | Offer response via `respond_to_placement_offer` |
| Limitations | Missing fixtures | `dashboard-role-state.spec.ts` and messaging tests fail because `studentTwo` fixture is not seeded | `discovery/FULL_E2E_HEALTH_SWEEP_FAILURE_TRIAGE_2026_06_26.csv` |

---

## 9. Alumni Module Deep Inventory

| Area | Status | Evidence | Notes |
|------|--------|----------|-------|
| Alumni registration | Present | `EnhancedRegister` (`App.js` line 595); `frontend/src/lib/roles.js` line 8 | Public signup |
| Alumni approval | Present | Same as student | `AuthContext.js` approval logic |
| Profile | Present | `/profile` (`Profile`); `/profile/:userId` (`UserProfilePage`) | `App.js` lines 303, 375 |
| Directory | Present | `/directory`, `/directory/:id` (`DirectoryPage`, `AlumniProfile`) | `App.js` lines 376-398 |
| Networking/connections | Present | `connections` table; `dm_threads` for messaging | `supabase/migrations/20241207_000000_baseline_schema.sql` lines 30868, 33406 |
| Referrals | Partial | `alumni_referrals` table; UI `AdminReferralImpactPage` / `AlumniReferralSummarySection` | `get_my_referral_impact` RPC not found in migrations |
| Mentorship | Present | `/mentorship` (`MentorshipLayout`); `frontend/src/api/mentorshipApi.js` | `App.js` lines 405-445 |
| Job/application relationship | Present | Alumni can post/apply to jobs | `App.js` lines 329, 347 |
| Limitations | Missing fixtures | `alumniTwo` fixture missing; directory and messaging tests fail | `discovery/FULL_E2E_HEALTH_SWEEP_FAILURE_TRIAGE_2026_06_26.csv` |

---

## 10. Admin and Governance Inventory

| Area | Status | Evidence | Notes |
|------|--------|----------|-------|
| Admin dashboard | Present | `/dashboard` → `AdminDashboard` for admin roles `App.js` lines 209-212 | Stats, narrative cards |
| Super admin dashboard | Present | `/admin/super-admin` (`SuperAdminPanel`) `App.js` line 540 | Settings, impersonation, danger zone |
| User approval | Present | `/admin/users` (`AdminUsersPage`) `App.js` line 519; `frontend/src/api/admin.js` | Approve/reject pending users |
| Role control | Present | `RoleManagement.js`, `RoleManagement.fix.js` | Admin can change roles |
| Placement officer setup/invite | Script-only | `scripts/setup-placement-officer.js` | No UI for creating placement officers |
| Feature flags | Backend+frontend reads | `frontend/src/hooks/useFeatureFlag.js` lines 11-82; `feature_flags` table | No admin flag management UI |
| Export controls | Partial | `execute_approved_export` and module exports; super_admin only | UI not found |
| Audit logs | Present | `activity_logs`, `activity_events`, `admin_analytics_audit_log` | `/admin/activity-logs` (`ActivityLogs`) `App.js` line 520 |
| Privacy controls | Backend-only | GDPR/DPDP tables in `20260623_gdpr_dpdp_privacy_foundation.sql` | No admin privacy UI |
| Settings | Present | `/admin/settings` (`AdminSettings`) `App.js` line 521 | Admin settings |
| Reports | Present | `/admin/analytics` (`Analytics`), `/admin/insights` (`AdminNarrativeCard`) | Analytics/insights |
| Limitations | No placement_officer admin access | Placement officer cannot access general admin console | `App.js` lines 514-542 use `admin_console_enabled` and `admin`/`super_admin` roles only |

---

## 11. Communications Inventory

| Channel | Status | Tables / Functions | Frontend | Notes |
|---------|--------|--------------------|----------|-------|
| In-app notifications | Present | `notifications`, `notification_preferences`, `notification_events`, `notification_audit` | `NotificationsPage`, `NotificationCenter`, `Bell` | `frontend/src/api/notifications.js` lines 105-152 |
| Email | Backend+templates | `email_templates`, `email_queue`, `email_logs`, `email_preferences`, `email_rate_limits`, `email_suppression` | `EmailTemplateManager`, `EmailTemplateEditor` | No live provider SDK; SendGrid/SMTP requires env config per `README.md` |
| WhatsApp | Not implemented | No tables | No UI | Not present in code |
| SMS | Not implemented | No tables | No UI | Not present in code |
| Push notifications | Tier-gated flag | `news_push_notifications_enabled` | No UI | Flag only in `frontend/src/hooks/useFeatureFlag.js` line 78 |
| Announcements | Present (news) | `news`, `news_categories` | `NewsPage`, `AdminNewsPage` | News acts as announcement feed |
| Reminders | Partial | `notifications` / cron | No verified cron | Event reminders require cron verification per `README.md` |
| Provider placeholders | Listed | — | — | `README.md` lists SendGrid, SMTP, Google Calendar, Google Meet, Groq as configuration-required |
| Disabled providers | N/A | — | — | No actual provider integrations proven |
| Notification edge functions | Not inspected | `supabase/functions/` | — | Directory exists but not opened |

---

## 12. Privacy, Security, and Compliance Inventory

| Control | Status | Evidence | Notes |
|---------|--------|----------|-------|
| RLS policies | Present | `supabase/migrations/20241207_000000_baseline_schema.sql` and placement migrations | Policies on profiles, jobs, job_applications, companies, placement_drives, etc. |
| Route guards | Present | `frontend/src/components/Auth/ProtectedRoute.js` lines 8-57 | Auth, role, permission, and email-verification checks |
| Profile completion gate | Present | `frontend/src/components/Auth/RequireCompleteProfile.jsx` lines 6-42 | Pending/rejected/incomplete profile redirects |
| Protected data export | Backend-only | `execute_approved_export` in privacy-related migrations; `export_requests` table | No UI |
| Audit logs | Present | `activity_logs`, `activity_events`, `admin_analytics_audit_log`, `job_portal_audit_log`, `mentorship_audit_log`, `dm_*` audit tables | Append-only logs |
| GDPR/DPDP-style features | Backend foundation | `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` lines 45-205 | Tables: export_requests, data_subject_requests, privacy_consents, retention_policies, sub_processors, privacy_incidents |
| Cookie consent | Partial | `CookieConsentBanner` rendered globally `App.js` line 639; `cookie_consent_logs` table | Flag `cookie_consent_enabled` is false by default |
| Data subject requests | Backend-only | `data_subject_requests` table | No UI |
| Consent logs | Backend-only | `cookie_consent_logs`, `privacy_consents` | No UI |
| Retention policies | Backend-only | `retention_policies` table | No UI |
| Known gaps | Several | Baseline report RPCs lack `SECURITY DEFINER`; some report RPCs exclude `placement_officer`; no dedicated privacy UI | See placement and security sections |

---

## 13. AI / API Integration Inventory

| AI/API Item | Status | Evidence | Notes |
|-------------|--------|----------|-------|
| `ai_features_enabled` | Flag only | `frontend/src/hooks/useFeatureFlag.js` line 58 | Enterprise tier; no proven UI |
| `profile_genie_enabled` | Flag only | `frontend/src/hooks/useFeatureFlag.js` line 59 | Plus+ tier |
| `career_fit_enabled` | Flag only | `frontend/src/hooks/useFeatureFlag.js` line 60 | Enterprise tier |
| `smart_digest_enabled` | Flag only | `frontend/src/hooks/useFeatureFlag.js` line 61 | Plus+ tier |
| `mentor_match_ai_enabled` | Flag only | `frontend/src/hooks/useFeatureFlag.js` line 28 | Enterprise tier |
| `ai_usage_logs` table | Backend foundation | `supabase/migrations/20241207_000000_baseline_schema.sql` line 41284 | Append-only audit |
| API credit model | Not implemented | No tables | Not present |
| Tenant credit model | Not implemented | No tables | Not present |
| Fallback logic | FeatureUnavailable | `frontend/src/components/shared/FeatureUnavailable.jsx` | Tier-gated features render fallback page |
| Edge functions | Not inspected | `supabase/functions/` | Directory exists but not opened |
| Tests | Present | `frontend/tests/e2e/ai-edge-smoke.spec.ts` | AI edge smoke test exists |
| Verdict | **Placeholder/Planned** | No working AI provider integration is proven | Flags and tables exist; UI is blocked or absent |

---

## 14. Database Inventory

### 14.1 Major tables (grouped by module)

| Module | Table | Purpose | Related roles | RLS status | Frontend/API usage |
|--------|-------|---------|---------------|------------|---------------------|
| Auth | `profiles` | User profile, role, approval status | All | Yes | `AuthContext.js`, `Profile` |
| Auth | `mentee_profiles` | Mentee-specific profile | student/alumni | Yes | Mentorship |
| Auth | `mentor_profiles` | Mentor-specific profile | alumni | Yes | Mentorship |
| Admin | `profile_approval_audit` | Approval history | admin/super_admin | Yes | Admin users |
| Admin | `admin_notifications` | Admin notification queue | admin/super_admin | Yes | Admin dashboard |
| Audit | `activity_events` | All user actions | All (append-only) | Yes | Activity logs |
| Audit | `activity_logs` | Audit trail | admin/super_admin | Yes | `/admin/activity-logs` |
| Jobs | `jobs` | Job postings | employer/alumni/admin/PO | Yes | Jobs module |
| Jobs | `job_applications` | Applications + placement pipeline | applicant/employer/PO | Yes | Placement + jobs |
| Jobs | `job_alerts` | User job alerts | All | Yes | JobAlerts |
| Jobs | `job_bookmarks` | Saved jobs | All | Yes | Jobs |
| Jobs | `offer_letters` | Offers | employer/placement staff/student | Yes | Placement offers |
| Directory | `connections` | Connection requests | All | Yes | Directory, messaging |
| Directory | `directory_audit_logs` | Directory access audit | All | Yes | Directory |
| Groups | `groups` | Groups | student/alumni/admin | Yes | Groups module |
| Groups | `group_members` / `group_memberships` | Membership | group members | Yes | Groups |
| Groups | `group_posts` | Posts | group members | Yes | Groups |
| Groups | `group_comments` | Comments | group members | Yes | Groups |
| Groups | `group_polls` / `group_poll_options` / `group_poll_votes` | Polls | group members | Yes | Groups |
| Groups | `group_resources` | Documents | group members | Yes | Groups |
| Mentorship | `mentorship_requests` | Mentorship requests | student/alumni | Yes | Mentorship |
| Mentorship | `mentorship_relationships` | Active mentorships | participants | Yes | Mentorship |
| Mentorship | `mentorship_sessions` | Sessions | participants | Yes | Mentorship |
| Mentorship | `mentor_availability` | Mentor availability | mentor | Yes | Mentorship |
| Mentorship | `mentorship_feedback` | Feedback | participants | Yes | Mentorship |
| Mentorship | `mentorship_audit_log` | Audit | admin/super_admin | Yes | Mentorship |
| Events | `events` | Events | All | Yes | Events |
| Events | `event_rsvps` / `event_attendees` | RSVP/attendance | All | Yes | Events |
| Events | `event_payment_records` | Event payments | admin | Yes | Payments |
| News | `news` | Articles | All | Yes | News |
| News | `news_categories` | Categories | admin | Yes | News |
| News | `news_comments` | Comments | All | Yes | News |
| News | `news_audit_log` | Audit | admin | Yes | News |
| Giving | `alumni_giving_items` | Giving campaigns | alumni/admin | Yes | Alumni giving |
| Giving | `alumni_giving_contributions` | Contributions | alumni/admin | Yes | Alumni giving |
| Giving | `group_campaigns` | Group campaigns | group admin | Yes | Campaigns |
| Messaging | `dm_threads` / `dm_messages` / `dm_participants` | Direct messages | participants | Yes | Messaging |
| Support | `support_tickets` / `support_ticket_messages` | Support tickets | user/admin | Yes | Support |
| Notifications | `notifications` / `notification_preferences` | Notifications | All | Yes | Notifications |
| Placement | `companies` | Companies | admin/PO | Yes | Placement CRM |
| Placement | `placement_drives` | Placement drives | admin/PO | Yes | Placement |
| Placement | `placement_eligibility_rules` | Eligibility rules | admin/PO | Yes | Placement |
| Placement | `placement_eligibility_overrides` | Manual overrides | admin/PO | Yes | Placement |
| Placement | `student_placement_profiles` | Student placement data | student/alumni/PO | Yes | Placement |
| Placement | `alumni_referrals` | Referrals | alumni/PO | Yes | Reports |
| Privacy | `export_requests` / `export_audit_logs` | Data export | super_admin | Yes | Privacy foundation |
| Privacy | `data_subject_requests` | DSR | super_admin | Yes | Privacy foundation |
| Privacy | `cookie_consent_logs` / `consent_versions` | Cookie consent | All | Yes | Privacy foundation |
| Privacy | `retention_policies` | Retention | super_admin | Yes | Privacy foundation |
| Email | `email_templates` / `email_queue` / `email_logs` | Email | admin | Yes | Email templates |
| Feature flags | `feature_flags` / `tenant_feature_flags` | Feature gating | All read / admin write | Yes | All modules |
| AI | `ai_usage_logs` | AI usage | admin | Yes | Planned |

### 14.2 Key RPCs/functions

| Function | Purpose | SECURITY DEFINER | Allowed roles | Frontend usage | Evidence |
|----------|---------|------------------|---------------|----------------|----------|
| `require_feature_flag(p_key text)` | Gate placement RPCs | Yes | N/A | Called by RPCs | `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` lines 33-47 |
| `fc_is_placement_admin()` | Placement admin check | Yes | admin/super_admin/PO | RPC guards | `20260624220100_p0f3_placement_officer_rls_rpc.sql` lines 23-92 |
| `fc_is_super_admin()` | Super admin check | Yes | super_admin | RPC guards | `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` lines 6-14 |
| `mentorship_request_create(...)` | Create mentorship request | Yes | student/alumni (rejects employers) | Mentorship API | `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` lines 16-43 |
| `list_groups_for_current_user()` | Role-aware group list | Yes | alumni/student/admin | Groups API | `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` lines 116-153 |
| `list_active_alumni_giving_items_with_stats()` | Giving items list | Yes | alumni/admin/super_admin | Alumni giving API | `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` lines 154-185 |
| `schedule_interview(...)` | Schedule interview | Yes | placement admin | Placement API | `20260626_000000_p0f2_placement_function_fixes.sql` lines 16-96 |
| `record_interview_feedback(...)` | Interview feedback | Yes | placement admin | Placement API | `20260626_000000_p0f2_placement_function_fixes.sql` lines 97-195 |
| `create_placement_offer(...)` | Create offer | Yes | placement admin | Placement API | `20260626_000000_p0f2_placement_function_fixes.sql` lines 614-671 |
| `respond_to_placement_offer(...)` | Student response | Yes | placement admin + student | Placement API | `20260626_000000_p0f2_placement_function_fixes.sql` lines 239-304 |
| `get_drive_applicants(...)` | Applicants list | Yes | placement admin | Placement API | `20260626_000000_p0f2_placement_function_fixes.sql` lines 391-457 |
| `get_eligible_students_for_drive(...)` | Eligible students | Yes | placement admin | Placement API | `20260626_000000_p0f2_placement_function_fixes.sql` lines 458-511 |
| `execute_approved_export()` | Data export | Yes | super_admin | Privacy exports | `20260622090026` migration |
| `admin_delete_user_rpc()` | Delete auth user | Yes | admin/super_admin | Admin users | `frontend/src/api/adminUsers.js` |

---

## 15. Route Inventory

| Route | Component | Module | Allowed Roles | Feature Flag | Status | Evidence |
|-------|-----------|--------|---------------|--------------|--------|----------|
| `/` | Navigate to `/dashboard` | Core | All | — | Public redirect | `App.js` line 292 |
| `/home` | `LandingPage` | Core | All | — | Public | `App.js` line 594 |
| `/login` | `Login` | Auth | All | — | Public | `App.js` line 595 |
| `/register` | `EnhancedRegister` | Auth | All | — | Public | `App.js` line 597 |
| `/forgot-password` | `ForgotPassword` | Auth | All | — | Public | `App.js` line 596 |
| `/update-password` | `UpdatePassword` | Auth | All | — | Public | `App.js` line 604 |
| `/verify-email` | `VerifyEmailPage` | Auth | All | — | Public | `App.js` line 598 |
| `/auth/callback` | `AuthCallback` | Auth | All | — | Public | `App.js` line 605 |
| `/about` | `AboutPage` | Marketing | All | — | Public | `App.js` line 613 |
| `/pricing` | `PricingPage` | Marketing | All | — | Public | `App.js` line 580 |
| `/plan-upgrade` | `PlanUpgradePage` | Marketing | All | — | Public | `App.js` line 581 |
| `/terms-of-service` | `TermsOfService` | Legal | All | — | Public | `App.js` line 599 |
| `/privacy-policy` | `PrivacyPolicy` | Legal | All | — | Public | `App.js` line 600 |
| `/help` | `HelpCenter` | Support | All | — | Public | `App.js` line 601 |
| `/contact` | `ContactUs` | Support | All | — | Public | `App.js` line 602 |
| `/dashboard` | Role-specific dashboard | Core | All | — | Auth | `App.js` lines 298-302 |
| `/profile` | `Profile` | Profile | All | `access:profile_settings` | Auth | `App.js` line 303 |
| `/profile/security` | `Security` | Profile | All | `access:profile_settings` | Auth | `App.js` line 305 |
| `/settings/notifications` | `NotificationSettings` | Profile | All | `access:profile_settings` | Auth | `App.js` line 306 |
| `/complete-profile` | `ProfileCompletion` | Profile | All | — | Auth | `App.js` line 297 |
| `/rejection` | `RejectionPage` | Auth | Rejected | — | Auth | `App.js` line 582 |
| `/pending-approval` | `PendingApprovalPage` | Auth | Pending | — | Auth | `App.js` line 583 |
| `/access-denied` | `AccessDenied` | Core | Auth | — | Auth | `App.js` line 585 |
| `/events/*` | `EventsPage` | Events | All | `access:events` | Auth | `App.js` lines 311-313 |
| `/events/my-registrations` | `MyRegistrationsList` | Events | All | `access:events` | Auth | `App.js` line 314 |
| `/events/edit/:id` | `EditEvent` | Events | admin, super_admin | `events:create` | Auth | `App.js` line 315 |
| `/events/create` | `CreateEvent` | Events | admin, super_admin | `events:create` | Auth | `App.js` line 316 |
| `/events/new` | `CreateEvent` | Events | admin, super_admin | `events:create` | Auth | `App.js` line 317 |
| `/events/:id/feedback` | `EventFeedbackPage` | Events | All | `access:events` | Auth | `App.js` line 318 |
| `/admin/events/moderation` | `EventModerationPanel` | Events | admin, super_admin | `access:all` | Auth | `App.js` line 319 |
| `/admin/events/:id/feedback` | `EventFeedbackReport` | Events | admin, super_admin | `access:all` | Auth | `App.js` line 524 |
| `/jobs` | `JobListingsPage` | Jobs | All | `view:jobs` | Auth | `App.js` line 327 |
| `/jobs/alerts` | `JobAlerts` | Jobs | All | `view:jobs` | Auth | `App.js` line 328 |
| `/jobs/post` | `PostJob` | Jobs | employer, alumni, admin, super_admin, PO | `post:jobs` | Auth | `App.js` line 329 |
| `/jobs/post/select` | `PostJobSelection` | Jobs | employer, alumni, admin, super_admin, PO | `post:jobs` | Auth | `App.js` line 330 |
| `/jobs/post/link` | `PostJobWithLink` | Jobs | employer, alumni, admin, super_admin, PO | `post:jobs` | Auth | `App.js` line 331 |
| `/jobs/manage` | `MyJobPostings` | Jobs | employer, alumni, admin, super_admin | `post:jobs` | Auth | `App.js` line 335 |
| `/jobs/applications` | `ApplicationTracking` | Jobs | employer | `view:job_applications` | Auth | `App.js` line 336 |
| `/jobs/:id` | `JobDetails` | Jobs | All | `view:jobs` | Auth | `App.js` line 340 |
| `/jobs/:id/edit` | `EditJob` | Jobs | employer, alumni, admin, super_admin | `post:jobs` | Auth | `App.js` line 342 |
| `/jobs/edit/:id` | `EditJob` | Jobs | employer, alumni, admin, super_admin | `post:jobs` | Auth | `App.js` line 344 |
| `/jobs/:jobId/manage` | `ManageJobApplications` | Jobs | employer | `view:job_applications` | Auth | `App.js` line 345 |
| `/jobs/:id/applications` | `ManageJobApplications` | Jobs | employer | `view:job_applications` | Auth | `App.js` line 346 |
| `/jobs/:jobId/applicants/:id` | `AlumniProfile` | Jobs | employer, admin, super_admin | `view:job_applications` | Auth | `App.js` lines 349-354 |
| `/my-applications` | `JobApplicationStatus` | Jobs | All | `apply:jobs` | Auth | `App.js` line 347 |
| `/placement` | Navigate to `/placement/drives` | Placement | student, alumni | — | Auth | `App.js` line 365 |
| `/placement/drives` | `StudentPlacementDrivesSection` | Placement | student, alumni | `access:profile_settings` | Auth | `App.js` line 366 |
| `/placement/profile` | `StudentPlacementProfileSection` | Placement | student, alumni | `access:profile_settings` | Auth | `App.js` line 367 |
| `/placement/status` | `StudentPlacementStatusSection` | Placement | student, alumni | `access:profile_settings` | Auth | `App.js` line 368 |
| `/profile/:userId` | `UserProfilePage` | Directory | All | `view:alumni_directory` | Auth | `App.js` line 375 |
| `/directory` | `DirectoryPage` | Directory | student, alumni, admin, super_admin | `view:alumni_directory` | Auth | `App.js` lines 378-386 |
| `/directory/:id` | `AlumniProfile` | Directory | All | `view:alumni_directory` | Auth | `App.js` lines 389-397 |
| `/mentorship` | `MentorshipLayout` | Mentorship | student, alumni, admin, super_admin | `request:mentorship` | Auth | `App.js` lines 409-419 |
| `/mentorship/info` | `MentorshipInfo` | Mentorship | student, alumni, admin, super_admin | `request:mentorship` | Auth | `App.js` lines 421-431 |
| `/mentorship/mentor/:id` | `MentorProfile` | Mentorship | student, alumni, admin, super_admin | `view:alumni_directory` | Auth | `App.js` line 443 |
| `/groups/*` | `GroupsPage` | Groups | student, alumni, admin, super_admin | `access:groups` | Auth | `App.js` lines 452-463 |
| `/groups/:id/manage` | `GroupManage` | Groups | alumni, admin, super_admin | `access:groups` | Auth | `App.js` lines 464-477 |
| `/alumni-giving` | `AlumniGivingPage` | Giving | alumni, admin, super_admin | `access:profile_settings` | Auth | `App.js` line 488 |
| `/alumni-giving/:itemId` | `AlumniGivingItemDetailPage` | Giving | alumni, admin, super_admin | `access:profile_settings` | Auth | `App.js` line 489 |
| `/alumni-giving/my-contributions` | `MyContributionsPage` | Giving | alumni, admin, super_admin | `access:profile_settings` | Auth | `App.js` line 490 |
| `/alumni-giving/recurring` | `RecurringSchedulesPage` | Giving | alumni, admin, super_admin | `access:profile_settings` | Auth | `App.js` line 491 |
| `/alumni-giving/leaderboard` | `GivingLeaderboardPage` | Giving | alumni, admin, super_admin | `access:profile_settings` | Auth | `App.js` line 492 |
| `/messages` | `Messages` | Messaging | student, alumni, admin, super_admin | `message:users` | Auth | `App.js` line 502 |
| `/notifications` | `NotificationsPage` | Notifications | All | `access:profile_settings` | Auth | `App.js` line 509 |
| `/admin/worklist` | `AdminWorklistPage` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 517 |
| `/admin/analytics` | `Analytics` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 518 |
| `/admin/users` | `AdminUsersPage` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 519 |
| `/admin/activity-logs` | `ActivityLogs` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 520 |
| `/admin/settings` | `AdminSettings` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 521 |
| `/admin/csv` | `CSVImportExport` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 522 |
| `/admin/data-tools` | `DataTools` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 523 |
| `/admin/mentor-approvals` | `AdminMentorApprovals` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 525 |
| `/admin/verify` | `DataVerificationDashboard` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 526 |
| `/admin/groups` | `AdminGroupsPage` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 527 |
| `/admin/email-templates/*` | `EmailTemplateManager`/`Editor` | Admin | admin, super_admin | `access:all` | Auth | `App.js` lines 528-530 |
| `/admin/payments` | `PaymentVerificationQueue` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 531 |
| `/admin/campaigns` | `CampaignReviewQueue` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 532 |
| `/admin/alumni-giving` | `AdminAlumniGivingPage` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 533 |
| `/admin/messaging` | `AdminMessagingPage` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 535 |
| `/admin/insights` | `AdminNarrativeCard` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 537 |
| `/admin/feedback` | `FeedbackReport` | Admin | super_admin | `view:feedback_reports` | Auth | `App.js` line 536 |
| `/admin/support` | `AdminSupportQueue` | Admin | super_admin | `access:all` | Auth | `App.js` line 538 |
| `/admin/support/:ticketId` | `AdminSupportTicketDetail` | Admin | super_admin | `access:all` | Auth | `App.js` line 539 |
| `/admin/super-admin` | `SuperAdminPanel` | Admin | super_admin | `manage_settings` | Auth | `App.js` line 540 |
| `/admin/news` | `AdminNewsPage` | Admin | admin, super_admin | `access:all` | Auth | `App.js` line 541 |
| `/admin/companies/*` | Admin placement pages | Placement | admin, super_admin, PO | `manage:company_crm` | Auth | `App.js` lines 546-549 |
| `/admin/placement-drives/*` | Admin placement pages | Placement | admin, super_admin, PO | `manage:placement_drives` | Auth | `App.js` lines 550-565 |
| `/news` | `NewsPage` | News | All | `access:news` | Auth | `App.js` line 572 |
| `/news/:slug` | `NewsDetailPage` | News | All | `access:news` | Auth | `App.js` line 573 |
| `/companies/:id` | `PublicCompanyProfile` | Company | Public | — | Public | `App.js` line 309 |
| `/company/edit` | `EditCompanyProfile` | Company | All | `manage:company_profile` | Auth | `App.js` line 310 |

**Route count:** 143 `<Route path=` declarations in `App.js` (`grep` count), of which the table above lists the ~100 unique/declarative paths. Conditional redirects and feature-flag fallbacks are not all duplicated.

---

## 16. Feature Flag Inventory

All tier-aware flags are defined in `frontend/src/hooks/useFeatureFlag.js` lines 11-82. Route-level module flags are hardcoded in `App.js` and call the same checker.

| Flag | Purpose | Default / Tier | Frontend usage | Backend usage |
|------|---------|----------------|----------------|---------------|
| `alumni_giving_enabled` | Alumni giving module | plus/enterprise/employer_pro | Routes, nav | — |
| `alumni_giving_mock_mode_enabled` | Mock payment mode | enterprise | — | — |
| `alumni_giving_analytics_export_enabled` | Analytics export | enterprise | — | — |
| `alumni_giving_audit_siem_export_enabled` | SIEM export | enterprise | — | — |
| `alumni_giving_recurring_enabled` | Recurring gifts | enterprise | `/alumni-giving/recurring` | — |
| `alumni_giving_white_label_enabled` | White label | enterprise | — | — |
| `alumni_giving_leaderboard_enabled` | Leaderboard | all (when giving enabled) | `/alumni-giving/leaderboard` | — |
| `directory_advanced_filters_enabled` | Advanced filters | plus/enterprise/employer_pro | Directory | — |
| `directory_profile_analytics_enabled` | Profile analytics | plus/enterprise/employer_pro | Directory | — |
| `mentorship_enabled` | Mentorship module | plus/enterprise/employer_pro | Routes, nav | RPC guards |
| `mentorship_scheduling` | Session scheduling | plus/enterprise/employer_pro | Mentorship | — |
| `mentor_match_ai_enabled` | AI mentor matching | enterprise | — | — |
| `group_messaging_enabled` | Group messaging | plus/enterprise/employer_pro | Messages | — |
| `dm_attachments_enabled` | Attachments | plus/enterprise/employer_pro | Messages | — |
| `message_search_enabled` | Search | enterprise | — | — |
| `read_receipts_enabled` | Read receipts | plus/enterprise/employer_pro | Messages | — |
| `event_payments_enabled` | Paid events | plus/enterprise/employer_pro | Events | — |
| `event_rsvps_enabled` | RSVPs | plus/enterprise/employer_pro | Events | — |
| `events_early_access_enabled` | Early access | plus/enterprise/employer_pro | Events | — |
| `event_waitlist_enabled` | Waitlist | plus/enterprise/employer_pro | Events | — |
| `event_feedback_enabled` | Feedback | plus/enterprise/employer_pro | Events | — |
| `mock_payments_enabled` | Mock payments | admin-only | Payments | — |
| `payments_mock_mode_enabled` | Mock mode | admin-only | Payments | — |
| `group_management_enabled` | Group management | plus/enterprise/employer_pro | Groups | — |
| `group_posts_enabled` | Posts | plus/enterprise/employer_pro | Groups | — |
| `group_campaigns_enabled` | Campaigns | enterprise | Groups | — |
| `alumni_only_groups_enabled` | Alumni-only groups | plus/enterprise/employer_pro | Groups | — |
| `job_alerts_enabled` | Job alerts | plus/enterprise/employer_pro | Jobs | — |
| `priority_job_alerts_enabled` | Priority alerts | plus/enterprise/employer_pro | Jobs | — |
| `offer_letters_enabled` | Offer letters | plus/enterprise/employer_pro | Jobs | — |
| `employer_jobs_enabled` | Employer jobs | enterprise/employer_pro | Jobs | — |
| `ai_features_enabled` | AI features | enterprise | — | — |
| `profile_genie_enabled` | Profile helper | plus/enterprise/employer_pro | — | — |
| `career_fit_enabled` | Career fit | enterprise | — | — |
| `smart_digest_enabled` | Smart digest | plus/enterprise/employer_pro | — | — |
| `admin_console_enabled` | Admin console | enterprise | Admin routes | — |
| `analytics_enabled` | Analytics | enterprise | `/admin/analytics` | — |
| `sso_provider_enabled` | SSO | enterprise | — | — |
| `custom_branding_enabled` | Branding | enterprise | — | — |
| `api_access_enabled` | API access | enterprise | — | — |
| `bulk_operations_enabled` | Bulk ops | enterprise | — | — |
| `data_export_enabled` | Data export | enterprise | — | — |
| `audit_siem_export_enabled` | SIEM export | enterprise | — | — |
| `white_label_enabled` | White label | enterprise | — | — |
| `saml_sso_enabled` | SAML | enterprise | — | — |
| `scim_provisioning_enabled` | SCIM | enterprise | — | — |
| `advanced_analytics_enabled` | Advanced analytics | enterprise | — | — |
| `news_push_notifications_enabled` | News push | plus/enterprise/employer_pro | News | — |
| `viewProfileAsPreview` | Preview mode | plus/enterprise/employer_pro | Profile | — |
| `events_enabled` | Events module | — | Routes, nav | — |
| `jobs_enabled` | Jobs module | — | Routes, nav | — |
| `placements_enabled` | Placement module | — | Routes, nav | RPC guards |
| `directory_enabled` | Directory module | — | Routes, nav | — |
| `groups_enabled` | Groups module | — | Routes, nav | — |
| `messaging_enabled` | Messaging module | — | Routes, nav | — |
| `notifications_enabled` | Notifications module | — | Routes, nav | — |
| `news_enabled` | News module | — | Routes, nav | — |
| `support_assistant_enabled` | Support widget | — | `SupportWidgetGate` | — |

Privacy flags (all false in default state): `privacy_center_enabled`, `export_control_enabled`, `breach_workflow_enabled`, `daily_security_health_report_enabled`, `cookie_consent_enabled`, `gdpr_rights_enabled`, `consent_management_enabled`, `subprocessor_registry_enabled`, `retention_policy_enabled`, `export_rate_limit_enabled`, `export_daily_limit_super_admin`.

---

## 17. Test Coverage Inventory

### Unit / integration tests
- `frontend/src/api/__tests__/` — admin, moderation, DM, mentorship (security, audit, cancel, gaps, reasons), support, attachments.
- `frontend/src/components/**/__tests__/` — AdminGate, AppSettings, HealthDashboard, SecurityCheck, Directory, Jobs, Mentorship, Messages, Notifications, Profile, common Avatar.

### E2E tests
- 91 Playwright spec files in `frontend/tests/e2e/` (root + `help-feedback/`, `mentorship/`, `messaging/` folders).
- Full sweep result (2026-06-26): 469 passed / 51 failed / 238 skipped / 0 timed out (`discovery/FULL_E2E_HEALTH_SWEEP_EXECUTION_REPORT_2026_06_26.md`).
- Placement targeted tests: 4/4 passed (`discovery/PLACEMENT_LIFECYCLE_E2E_CLOSURE_REPORT_2026_06_24.md`).
- Groups handoff: 14/14 passing (`.devin/fados-groups/FADOS_FINAL_HANDOFF_REPORT.md`).

### Validation / report inventory
- P1 Fix Batch 1 reports (baseline, ClaimSafety, DB source of truth, GitHub sync, pre-push scan, root cause/fix plan).
- Full E2E health sweep reports (baseline, inventory, execution, failure triage, artifact safety, readiness impact, ClaimSafety).
- Placement reports (lifecycle closure, API black-box, UI flow matrix, local validation, migration/RLS/RPC verification).
- Whole-app audit reports (API black-box, UI route crawl, gap classification, role matrix, module completeness).

### What is covered
- Core auth, role-state, routing, profile completion.
- Jobs lifecycle, role guards, accessibility, keyboard, SQL injection pen test.
- Mentorship request/respond/cancel/session/audit/RLS/accessibility.
- Messaging send/receive, connection gate, attachments, moderation, accessibility.
- Groups full lifecycle (FADOS closure).
- Events creation, RSVP, attendance, feedback, role matrix.
- Alumni giving lifecycle, role guards, smoke.
- Placement API black-box, UI navigation, lifecycle, officer role, negative permissions.
- Admin dashboard, settings, narrative cards, support.

### What is not covered
- Privacy/GDPR/DPDP UI flows (no UI).
- AI feature flows (no working provider).
- Real email/SMS/WhatsApp provider integrations.
- Edge functions.
- Production deployment smoke tests.
- Full multi-tenant credit/billing flows.

---

## 18. Production / Deployment Status

| Item | Status | Evidence | Notes |
|------|--------|----------|-------|
| Local validation | Passed | `discovery/PLACEMENT_LOCAL_VALIDATION_REPORT_2026_06_25.md` | Build, lint, targeted tests passed |
| GitHub PR status | PR #4 updated | `discovery/P1_FIX_BATCH_1_GITHUB_SYNC_REPORT_2026_06_25.md` | Branch `local-source-of-truth-2026-06-25`, commit `8d9b89d` |
| Supabase migration status | Local migrations applied | `discovery/P1_FIX_BATCH_1_DB_SOURCE_OF_TRUTH_CAPTURE_2026_06_25.md` | `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` captured |
| Vercel deployment status | Config present | `vercel.json` | Frontend build command configured; no live deployment evidence inspected |
| Production frontend status | Not proven | — | No live URL or production smoke evidence |
| Production Supabase status | Not proven | — | No remote migration/seed evidence inspected |
| CI/CD | Config present | `.github/workflows/ci.yml`, `release.yml` | GitHub Actions configured |
| Smoke test status | Partial | Placement 4/4 passed; full E2E 51 failures | Not ready for production smoke |
| Blocked items | P1 real bugs + seed gaps | `discovery/FULL_E2E_HEALTH_SWEEP_FAILURE_TRIAGE_2026_06_26.csv` | Student placement portal bug + missing alumniTwo/studentTwo fixtures |

---

## 19. Known Gaps and Missing Features

### P0 — must fix before demo
- None identified in this inventory. The full E2E sweep found 0 new P0 failures.

### P1 — should fix before paid pilot
1. **Student placement portal save bug** — `/placement/profile` save stays in "Saving..."; `/placement` redirect fails (`discovery/FULL_E2E_HEALTH_SWEEP_FAILURE_TRIAGE_2026_06_26.csv`).
2. **Missing canonical test fixtures** — `alumniTwo` and `studentTwo` accounts are not seeded, blocking dashboard-role-state, directory, and messaging tests.
3. **Placement report RPC security gaps** — `get_batch_placement_report`, `get_department_placement_report`, `get_company_hiring_report`, `get_unplaced_students` lack `SECURITY DEFINER` and exclude `placement_officer` (baseline schema lines 14814-20459).
4. **Missing RPCs referenced in API** — `manual_eligibility_override` and `get_my_referral_impact` are called in `frontend/src/api/placementApi.js` but not found in inspected migrations.
5. **RLS recursive policy** — `company_team_members` recursive RLS is noted as unfixed in prior reports (P1.4 workaround used `ensure_employer_company()` RPC).

### P2 — nice to have
- Bulk shortlist/interview/offer operations.
- Offer templates and expiry enforcement.
- Admin feature-flag management UI.
- Privacy center UI.
- Employer drive participation UI.
- Dedicated employer dashboard component.
- Hardcoded password cleanup in legacy E2E specs.

### P3 — future
- AI provider integration.
- Real payment provider (Stripe/Razorpay) integration.
- WhatsApp/SMS channels.
- SAML/SCIM/SSO.
- Advanced analytics.
- White-label/custom branding.

---

## 20. Demo Readiness Map

| Role | Demo today? | What can be demoed | What cannot be demoed | Blockers | Safe demo script |
|------|-------------|--------------------|------------------------|----------|------------------|
| `super_admin` | Yes, with caution | Admin console, super-admin panel, user approval, placement CRUD, reports (limited), support queue, feedback | Production-ready claims, full AI, real payments, privacy compliance | Some report RPCs lack `SECURITY DEFINER`; full E2E not clean | Use local seeded canonical accounts; avoid report/referral deep dives |
| `admin` | Yes, with caution | User approval, admin dashboard, events, groups, mentorship approvals, email templates, analytics | Super-admin-only routes, feedback reports, support queue | Admin dashboard `dashboard_preferences` 406 noted in prior reports | Avoid `/admin/support` and `/admin/feedback` |
| `placement_officer` | Yes, with caution | Companies, drives, eligibility, applicants, interviews, offers | Placement reports that exclude PO role, general admin console | Report RPC role gaps | Stay within `/admin/companies` and `/admin/placement-drives/*` |
| `student` | Yes, with caution | Dashboard, directory, jobs, events, mentorship, groups, messages, placement profile/drives | Placement profile save (P1 bug), placement status redirect | P1 student placement portal bug; missing studentTwo fixture | Avoid `/placement/profile` save; use read-only flows |
| `alumni` | Yes, with caution | Dashboard, directory, jobs, events, mentorship, groups, messages, alumni giving, news, referrals (read) | Multi-user directory/messaging flows needing alumniTwo | Missing alumniTwo fixture | Use single alumni flows; avoid connection/multi-user tests |
| `employer` | Yes, with caution | Job posting, applicant tracking, company profile | Directory, groups, mentorship, alumni giving | Role blocks by design | Use `/jobs/post` and `/jobs/applications` only |

**Recommendation:** Defer Ashwin manual acceptance until P1 Batch 2 (student placement portal + missing fixtures) is closed.

---

## 21. ClaimSafety

### Safe claims (proven by repo/tests/reports)
- The repo contains a React + Supabase alumni platform with modules for auth, jobs, placement, mentorship, events, groups, news, messaging, notifications, and admin governance.
- 6 roles are defined: `alumni`, `student`, `employer`, `admin`, `super_admin`, `placement_officer`.
- 143 route declarations exist in `frontend/src/App.js`.
- 198 public tables and 850+ RPCs/functions exist in Supabase migrations.
- P1 Fix Batch 1 is stable in its targeted scope; the placement module targeted tests pass (4/4).
- Full E2E sweep: 469 passed, 51 failed, 238 skipped, 0 new P0.
- The placement module has role-aware RPCs with `SECURITY DEFINER` for the P0F2/P1 fixed set.
- Feature-flag gating is implemented in both frontend and backend for the placement module.

### Risky claims (partly true, needs careful wording)
- "Core platform features are production-ready" — README claim; not proven by the 51 E2E failures and 12 P1 issues.
- "AI features" — only flags and a logging table exist; no working AI integration.
- "Email notifications" — templates and queue exist, but no provider integration is proven.
- "Payments" — manual/mock mode only; no real payment provider.
- "Privacy/GDPR/DPDP compliance" — backend tables exist, but no dedicated UI and flags are off.
- "Enterprise-ready" — many enterprise flags (SSO, SCIM, SAML, SIEM, white-label) are tier-gated but not implemented.

### Forbidden claims (must not be made without further proof)
- RC_APPROVED
- Production-ready
- Enterprise-ready
- GDPR/DPDP compliant
- AI-ready
- Payments-ready
- WhatsApp/SMS-ready
- SSO/SAML/SCIM-ready
- Fully tested
- Fully secure
- Ready to deploy
- Ready to merge to `main`

---

## 22. Final Product Map

**What this app is:**  
ForgeCircle Alumni Standalone is a role-based alumni networking and career platform. It connects students, alumni, employers, and institutional admins around jobs, placement drives, mentorship, events, groups, news, and giving.

**What modules exist:**  
Auth, profiles, admin console, super admin controls, directory, jobs, placement, mentorship, events, groups, alumni giving, news, messaging, notifications, support, email templates, feature flags, payments (manual/mock), and privacy backend foundation.

**What roles exist:**  
`alumni`, `student`, `employer`, `admin`, `super_admin`, `placement_officer` (invite-only), plus derived states `pending`, `rejected`, `blocked`.

**What is strongest:**  
- Feature-flagged routing and module gating.
- Placement officer lifecycle with company → drive → job → eligibility → application → interview → offer → report.
- Mentorship and messaging module depth with audit/security tests.
- Groups module closure (14/14 E2E passing per FADOS handoff).
- Large test inventory and discovery report corpus.

**What is weakest:**  
- Student placement portal has a P1 save/redirect bug.
- Missing canonical secondary test fixtures (`alumniTwo`, `studentTwo`).
- Privacy/GDPR/DPDP is backend-only.
- AI, real payments, email/WhatsApp/SMS providers are unproven placeholders.
- Several report RPCs lack `SECURITY DEFINER` and placement_officer access.
- 51 E2E failures and 12 P1 issues remain.

**What is ready for UI review:**  
- Auth, registration, login, dashboard routing.
- Jobs listing, job details, post/manage for employer/alumni.
- Events, groups, mentorship, news, messaging, notifications.
- Admin placement companies/drives/applicants/interviews/offers.

**What is blocked:**  
- Manual acceptance until P1 Batch 2 is closed.
- Production deploy until full E2E is clean and security gaps are fixed.
- Merge to `main` until P1 issues are resolved.

**What should be built next:**  
1. P1 Batch 2: fix student placement portal save/redirect and add missing test fixtures.
2. Harden placement report RPCs (`SECURITY DEFINER`, placement_officer access).
3. Add or remove the missing `manual_eligibility_override` and `get_my_referral_impact` RPCs.
4. Privacy center UI (if required for pilot).
5. Clean up legacy E2E hardcoded passwords.

---

**End of report.**



