# Role Workflow Logic Gap Discovery Report

**Date:** 2026-06-25  
**Repo:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`  
**Branch:** `fados-role-workflow-closure-2026-06-17`  
**Latest commit:** `31ee93887b9338bf48cd683ad93f59ec17dbabdf`  
**Commit message:** `docs(triage): dirty working tree classification and cleanup plan`  
**Mode:** FADOS V4 Discovery Mode — read-only audit, no fixes applied  
**Persona council:** @RoleWorkflowClosure + @ProductManager + @DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer + @UXFrictionHunter + @ClaimSafety

---

## 1. Executive Verdict

**Verdict: `NOT_INTERNALLY_COMPLETE` — the current branch is broken and cannot build or run its own E2E suite.**

The repository is not internally complete or leak-free. The most urgent finding is that the checked-in `frontend/src/App.js` imports components that do not exist on this branch, causing the production build to fail immediately. The missing components are the Placement admin UI and the `MyJobPostings` job-portal component. A parallel set of branches (`fix-placement-role-workflow-closure-2026-06-24`, `fix-placement-lifecycle-e2e-closure-2026-06-24`, `rc-placement-ui-dependency-closure-2026-06-24`) contains most of the missing files, but that work has not been merged into the current branch.

In addition, the current branch does not implement the `placement_officer` role that the user requirement explicitly calls for. The `app_role_enum` in the active baseline schema only defines `alumni`, `employer`, `admin`, `super_admin`, `student`, `mentor`. The frontend `utils/roles.js` and `lib/roles.js` only allow `alumni`, `student`, `employer`, `admin`, `super_admin`. Public self-registration only offers `alumni`, `student`, `employer`, so admin/super_admin creation is controlled — that part is correct. However, the Placement Officer / TPO role is absent, so the requirement "Placement Officer should be scoped staff, not full admin and not super admin" is not met on this branch.

The active migration chain README explicitly classifies the `20260624` migrations (including the P0F2 placement feature-flag enforcement expansion) as **proposed / pending staging review**, even though a previous local-verification run claimed they applied cleanly. The current branch therefore has:

- Frontend placement routes gated by `placements_enabled`.
- Baseline RPCs with **no** backend `placements_enabled` enforcement (the enforcement lives only in the proposed migration).
- E2E backend-enforcement tests that are skipped by default because `MIGRATION_APPLIED=false`.

Multiple E2E tests are broken or skipped due to missing seed scripts, missing test helpers (`_lifecycle-helpers.ts`), missing canonical pending/rejected accounts, and missing placement test fixtures. The `package.json` still references `frontend/tests/seed/` scripts that do not exist.

**Bottom line:** Before any landing page, sales page, or production launch work, the branch must first be made buildable, then the placement-officer role and placement UI must be reconciled with the parallel branches, and then the backend enforcement migration must be promoted from "proposed" to "validated active chain" and proven by non-skipped tests.

---

## 2. Repo Evidence Baseline

| Item | Evidence | Status |
|------|----------|--------|
| Current branch | `fados-role-workflow-closure-2026-06-17` | Confirmed |
| Latest commit | `31ee938` | Confirmed |
| Working tree | 0 uncommitted changes | Clean |
| Package manager | npm (package-lock.json + yarn.lock present) | Mixed lockfiles |
| Frontend | React 18 + React Router 7 + TanStack Query + Tailwind + Supabase JS | Confirmed |
| Backend | Supabase Postgres + Edge Functions (Deno) | Confirmed |
| Active migration chain | 3 validated + 5 proposed pending | Confirmed via `supabase/migrations/README_ACTIVE_CHAIN.md` |
| Baseline schema | 189 tables, 798 functions, 500+ RLS policies | Confirmed via `20241207_000000_baseline_schema.sql` |
| Edge functions | 27 functions in `supabase/functions/` | Confirmed |
| Build command | `cd frontend && npm run build` | **FAILS** |
| Lint command | `cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | Not run (build blocked) |
| E2E command | `cd frontend && npx playwright test` | Cannot run (build imports broken) |
| Supabase config | `supabase/config.toml` | Present |

**Build failure (verified):**

```text
Failed to compile.
Module not found: Error: Can't resolve './components/Jobs/MyJobPostings' in '/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src'
```

Once `MyJobPostings` is resolved, the next expected failures are the 17 missing `components/Admin/placement/*.jsx` files imported by `App.js`.

---

## 3. Product Module Inventory

| Module | Status | Routes | Components / API | Tables / RPCs | Roles | Tests | Gaps |
|--------|--------|--------|------------------|---------------|-------|-------|------|
| **Auth / Registration** | Core, partial | `/login`, `/register`, `/forgot-password`, `/update-password`, `/verify-email`, `/complete-profile`, `/pending-approval`, `/rejection` | `Login.js`, `EnhancedRegister.js`, `ProfileCompletion.jsx`, `AuthContext.js`, `ProtectedRoute.js`, `RequireCompleteProfile.jsx` | `profiles`, `auth.users` | alumni, student, employer self-register; admin/super_admin created by admin | `register-*`, `check-login`, `alumni-lifecycle` | Pending/rejected seed missing; `_lifecycle-helpers.ts` missing; employer registration approval not tested |
| **Dashboard** | Core | `/dashboard` | `AdminDashboard.js`, `AlumniDashboard.js` | `get_admin_dashboard_metrics`, `profiles` | admin -> AdminDashboard; others -> AlumniDashboard | `dashboard-role-state`, `admin-dashboard-screenshots` | Employer dashboard skipped; no placement-specific dashboard |
| **Profile** | Core | `/profile`, `/profile/:userId`, `/profile/security`, `/settings/notifications` | `Profile.js`, `Security.jsx`, `NotificationSettings.jsx` | `profiles`, `notification_preferences` | all authenticated | `profile-settings-workflows` | Deletion/export not end-to-end tested |
| **Alumni directory** | Core | `/directory`, `/directory/:id` | `DirectoryPage.js`, `AlumniProfile.js` | `profiles` | student, alumni, admin, super_admin | `directory-role-guards`, `directory-full-interaction` | Strong coverage |
| **Student** | Core (uses AlumniDashboard) | `/dashboard`, `/jobs`, `/mentorship`, `/events`, `/groups`, `/directory` | `AlumniDashboard.js` (shared) | `profiles`, `jobs`, `job_applications` | student | `register-student-forgeash`, `mentorship/01-*` | No dedicated student dashboard |
| **Placement** | **Broken / missing UI** | `/admin/companies`, `/admin/placement-drives/*`, etc. | **17 components missing**, no `placementApi.js` | `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`, `offer_letters`, `job_applications` | intended: admin/super_admin/placement_officer | `placement-feature-flag` (broken import), `feature-flag-backend-enforcement` (skipped) | P0: components missing; P1: placement_officer role missing; P1: backend enforcement in proposed migration only |
| **Employer / recruiter** | Core, partial | `/jobs/post`, `/jobs/manage`, `/jobs/applications`, `/company/edit`, `/jobs/:jobId/manage` | `PostJob.js`, `ApplicationTracking.js`, `ManageJobApplications.js`, `EditCompanyProfile.js` | `jobs`, `job_applications`, `companies` | employer, alumni, admin can post | `jobs-employer-actions`, `jobs-role-guards`, `jobs-offer-acceptance` | **No employer registration/approval E2E**; `MyJobPostings` missing |
| **Jobs / career** | Core | `/jobs`, `/jobs/:id`, `/my-applications`, `/jobs/alerts` | `JobListingsPage.js`, `JobDetails.js`, `JobApplicationStatus.js`, `JobAlerts.js`, `OfferLetterActions.jsx` | `jobs`, `job_applications`, `job_alerts`, `offer_letters` | all approved roles | `jobs-lifecycle`, `jobs-role-guards`, `jobs-sql-injection-pen-test` | 19 skipped tests in `jobs-lifecycle`; missing seed data |
| **Mentorship** | Core, partial | `/mentorship`, `/mentorship/info` | `MentorshipLayout.js`, `MentorProfile.js`, `MenteeRegistrationForm.js`, `AdminMentorApprovals.js` | `mentors`, `mentorship_requests`, `mentorship_relationships`, `mentorship_sessions` | student, alumni, admin, super_admin | 12 mentorship E2E specs | Multiple skipped tests due to missing mentor seed accounts; backend feature-flag enforcement not in active chain |
| **Events** | Core | `/events`, `/events/create`, `/events/edit/:id`, `/events/my-registrations`, `/events/:id/feedback` | `EventsPage.js`, `CreateEvent.js`, `EditEvent.js`, `MyRegistrationsList.js`, `EventFeedbackPage.js` | `events`, `event_rsvps`, `event_feedback` | all approved roles; admin/super_admin create | `events-*` | Event payments E2E skipped |
| **Groups / community** | Core | `/groups`, `/groups/:id`, `/admin/groups` | `GroupsPage.js`, `GroupManage.js`, `AdminGroupsPage.js` | `groups`, `group_members`, `group_posts`, `group_comments` | all approved roles | `groups-*` | Some server-reachability skips |
| **Messaging** | Core | `/messages` | `Messages.js` | `messages`, `conversations`, `dm_messages`, `dm_threads` | all approved roles | 12 messaging E2E specs | Some a11y/keyboard tests skipped |
| **Notifications / email** | Core, partial | In-app bell, `/settings/notifications` | `NotificationsPage.js`, `NotificationCenter.jsx`, edge functions: `email-worker`, `send-templated-email`, etc. | `notifications` (no RLS), `email_queue`, `email_logs`, `notification_preferences` | all roles | `notification-overhaul` | `notifications` table has **no RLS** in baseline; email delivery not E2E verified |
| **Admin** | Core | `/admin/*` | `AdminDashboard.js`, `AdminUsersPage.jsx`, `Analytics.js`, `CSVImportExport.js`, `AdminSettings.js`, `DataVerificationDashboard.jsx`, `ActivityLogs.js`, `EmailTemplateManager.jsx`, `EventModerationPanel.js` | `admin_actions`, `activity_events`, `activity_logs`, `csv_import_history` | admin, super_admin | `admin-settings-workflows`, `admin-dashboard-screenshots`, `admin-narrative-card` | `admin_console_enabled` tier-gated to enterprise; may hide console from starter-plan admins |
| **Reports / analytics** | Partial | `/admin/placement-drives/:id/reports`, `/admin/alumni-giving`, dashboard narrative | `AdminPlacementReportsPage.jsx` (missing), `AdminNarrativeCard.jsx`, `Analytics.js` | `export_requests`, `export_audit_logs`, `activity_events`, `admin_analytics_audit_log` | admin, super_admin | `admin-narrative-card`, `P1_ADMIN_ANALYTICS_INTEGRITY_REPORT.md` | Placement reports missing with components |
| **Privacy / export / audit** | Partial | Cookie banner, privacy policy, export requests | `CookieConsentBanner.jsx`, `PrivacyPolicy.js`, `NotificationSettings.jsx`, `CSVImportExport.js` | `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests` | admin/placement_officer request export; user submits DSR | `alumni-giving-role-guards` (partial) | No E2E for actual export, deletion, consent withdrawal |
| **Feature flags** | Core | All routes gated by `useFeatureFlagChecker` | `useFeatureFlag.js`, `useFeatureFlagChecker` in `App.js` | `feature_flags`, `tenant_feature_flags` | all | `feature-flag-tier-gating`, `placement-feature-flag` (broken) | Backend enforcement inconsistent: alumni-giving/job/event RPCs enforce in baseline; placement RPCs enforce only in proposed migration |
| **AI assistants** | Edge, not integrated | — | Edge functions: `ai-job-post-assistant`, `check-job-fit`, `generate-profile`, `find-mentor-match`, `tone-rewrite`, `generate-alert-suggestions` | `ai_usage_logs` | enterprise tier (gated) | `ai-edge-smoke` (skipped) | Frontend `groqService.js` still returns hardcoded fallback text instead of calling edge functions |
| **Payments** | Mock only | `/plan-upgrade`, event payment admin queue | `PlanUpgradePage.jsx`, `PaymentVerificationQueue.jsx` | `event_payment_records`, `payment_settings` | admin verifies; alumni/employer pays | `P1_PAYMENT_INTEGRITY_REPORT.md` (audit) | No real payment provider; mock-only |

### Module classification notes

- **Core:** Auth, Dashboard, Profile, Directory, Jobs, Mentorship, Events, Groups, Messaging, Admin user management.
- **Partial:** Placement (broken/missing UI), Notifications (missing RLS), Privacy/export (no E2E proof), Reports (missing components), AI (not wired), Payments (mock only).
- **Dead/Orphaned:** `user_feedback` table (backfilled to support_tickets); legacy archived migrations in `supabase/migrations_legacy/`.
- **Hidden/Out-of-scope:** SSO/SAML/SCIM, WhatsApp/SMS real gateway, native mobile app, full LMS/ERP, AI credit system, real payment provider.

---

## 4. Role Workflow Closure Matrix

### 4.1 Roles defined in the system

| Role | Exists in frontend `utils/roles.js` | Exists in `app_role_enum` | Self-register possible | Must be invited/created by admin | Approver | Dashboard after login | Notes |
|------|-------------------------------------|---------------------------|------------------------|--------------------------------|----------|----------------------|-------|
| `super_admin` | Yes | Yes | **No** | Admin or super_admin via `admin_update_user_role` | N/A — top role | `AdminDashboard` | Only super_admin can hard-delete/purge |
| `admin` | Yes | Yes | **No** | super_admin via `admin_update_user_role` | N/A | `AdminDashboard` | Can approve/reject users, manage most modules |
| `placement_officer` / TPO | **No** | **No** | **No** | Intended: admin/super_admin | N/A | Intended: scoped admin dashboard | **Missing on current branch**; exists in parallel branches |
| `alumni` | Yes | Yes | Yes | No | admin/super_admin | `AlumniDashboard` | Can post jobs, mentor, apply, directory |
| `student` | Yes | Yes | Yes | No | admin/super_admin | `AlumniDashboard` (shared) | Can apply to jobs, request mentorship, directory |
| `employer` | Yes | Yes | Yes | No | admin/super_admin | `AlumniDashboard` (shared) | Can post/manage jobs, company profile; blocked from directory/groups/mentorship |
| `mentor` | No (not a primary app role) | Yes | No | By becoming a mentor | admin/super_admin | `AlumniDashboard` | Stored as mentor status on alumni profile, not primary role |
| `pending` | No (lifecycle state) | No (status value) | N/A | N/A | admin/super_admin | Redirected to `/pending-approval` | `approval_status = 'pending'` on profiles |
| `rejected` | No (lifecycle state) | No (status value) | N/A | N/A | admin/super_admin | Redirected to `/rejection` | `approval_status = 'rejected'` or `alumni_verification_status = 'rejected'` |
| `disabled / blocked` | No (lifecycle state) | No | N/A | admin/super_admin | admin/super_admin | `BlockedUserBanner` + read-only | `is_active = false AND blocked_at IS NOT NULL` |

### 4.2 Role capability matrix

| Role | Nav items visible | Routes allowed | Routes blocked | Tables/RPCs accessible | Key create/update/delete actions | Notifications expected |
|------|-------------------|----------------|----------------|------------------------|----------------------------------|---------------------|
| **super_admin** | All nav items incl. super-admin-only "Bugs & Issues" | All `/admin/*`, all modules, all settings | None | All tables, all admin RPCs | Create/delete users, change roles, purge data, manage feature flags, approve exports | All admin alerts, feedback reports, system alerts |
| **admin** | All admin nav items except `superAdminOnly` | All `/admin/*` except routes explicitly gated to `super_admin` | None (admin gets `access:all`) | All admin tables/RPCs | Approve/reject users, manage events/jobs/groups/mentorship, assign support tickets | Admin alerts, pending approvals, feedback reports |
| **placement_officer** | Intended: Placement sub-section of admin nav, limited admin console | Intended: `/admin/placement-drives/*`, `/admin/companies/*`, export requests | Full admin super-admin routes, user management, billing | Intended: `placement_drives`, `placement_eligibility_*`, `offer_letters`, `export_requests`, `job_applications` | Create/edit drives, set eligibility, schedule interviews, record feedback, create/withdraw offers, request exports | Placement alerts, offer responses, interview notifications |
| **alumni** | Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages, Profile, Alumni Giving | `/dashboard`, `/directory`, `/events`, `/jobs`, `/mentorship`, `/groups`, `/news`, `/messages`, `/alumni-giving`, `/profile` | `/admin/*`, employer-specific applicant views | `profiles` (own), `jobs`, `job_applications` (own/applied), `mentorship_requests`, `group_members`, `messages`, `notifications` | Post jobs, apply to jobs, request mentorship, become mentor, create/join groups, RSVP events, post messages, contribute to giving | Job alerts, event reminders, mentorship updates, messages, group activity |
| **student** | Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages, Profile | Same as alumni minus Alumni Giving | Same as alumni | Same as alumni | Apply to jobs, request mentorship, join groups, RSVP events, messages | Same as alumni |
| **employer** | Dashboard, Jobs, Events, News, Profile, Messages | `/dashboard`, `/jobs`, `/jobs/post`, `/jobs/manage`, `/jobs/applications`, `/company/edit`, `/messages` | `/directory`, `/groups`, `/mentorship`, `/alumni-giving` | `jobs` (own), `job_applications` (for own jobs), `companies` (own team), `messages`, `notifications` | Post jobs, manage applications, send offers via `respond_to_offer`, company profile | Job applications, applicant messages, offer responses |
| **pending** | Only Dashboard + Profile Settings (read-only) | `/dashboard`, `/pending-approval`, `/profile` (read-only) | All action routes via `RequireCompleteProfile` | `profiles` (own read-only) | None | Approval status updates |
| **rejected** | None (redirected to `/rejection`) | `/rejection` only | All other routes | None | None | Rejection notice (already sent) |
| **blocked/disabled** | Dashboard only (read-only banner) | `/dashboard`, `/access-denied` | All protected routes via `isReadOnlyAccount` | `profiles` (own read-only) | None | Block reason, admin contact |

---

## 5. Full Workflow Trace Matrix

For each workflow: frontend -> API/RPC -> DB/RLS -> notification -> UI state -> test evidence.

| # | Workflow | Frontend | API/RPC | DB/RLS | Notification | UI state | Test evidence | Gap |
|---|----------|----------|---------|--------|--------------|----------|-------------|-----|
| 1 | **Registration & approval** | `EnhancedRegister.js` collects role + profile; `AuthContext.js` creates profile via `upsertMyProfileFillOnly`; pending users redirected by `RequireCompleteProfile` | Profile insert via `supabase.from('profiles').upsert`/`insert`; admin approval via `adminUsersUpdateProfileApproval` | `profiles` RLS: own read/update; admin all | Welcome email via `sendWelcomeEmail`; approval status emails via edge `email-worker` | `PendingApprovalPage.js`, `RejectionPage.js`, `ProfileCompletion.jsx` | `register-forgeash-alumni`, `register-student-forgeash`, `alumni-lifecycle` (broken import) | Pending/rejected accounts not seeded; `_lifecycle-helpers.ts` missing |
| 2 | **Login & dashboard routing** | `Login.js` calls `signInWithEmail`; redirects to `/dashboard`; `AppContent` selects `AdminDashboard` vs `AlumniDashboard` | Supabase auth session; `profiles` fetch | `profiles` | Login notification/audit | `AdminDashboard.js`, `AlumniDashboard.js` | `check-login`, `dashboard-role-state` | Employer dashboard test skipped |
| 3 | **Profile completion/update** | `Profile.js`, `ProfileCompletion.jsx`, `OnboardingForm.jsx` save profile | `updateProfile`, `upsertMyProfileFillOnly` | `profiles` RLS own update; admin update all | — | Profile completion progress, pending redirect | `profile-settings-workflows`, `register-*` | AI profile suggestions still hardcoded fallback |
| 4 | **Alumni directory** | `DirectoryPage.js`, `AlumniProfile.js` | `useDirectory`, `get_full_user_profile`, direct `profiles` select | `profiles` RLS: public read approved directory | — | Directory grid, locked contact info | `directory-role-guards`, `directory-full-interaction` | Strong |
| 5 | **Student placement profile** | **No dedicated UI**; student uses generic profile | No dedicated RPC | `profiles` only | — | — | **None** | **Completely missing** |
| 6 | **Placement Officer company/drive/job/eligibility** | **17 `components/Admin/placement/*.jsx` files missing**; routes exist in `App.js` | `placementApi.js` **missing**; baseline RPCs: `create_placement_drive`, `create_company`, `link_job_to_drive`, `get_eligible_students_for_drive`, `check_student_eligibility` | `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides` (some without RLS) | Edge `send-job-notification` | Intended: Placement admin console | `placement-feature-flag` (broken import), `feature-flag-backend-enforcement` (skipped) | **P0: UI missing; P1: role missing; P1: RLS gaps** |
| 7 | **Student application** | `JobDetails.js`, `ApplyDialog.jsx`, `JobApplicationStatus.js` | `create_job_application` RPC | `job_applications` RLS | Application submitted notification | My Applications list | `jobs-lifecycle`, `jobs-manage-dummy-applications` | 19 skipped tests; withdrawal not tested |
| 8 | **Interview scheduling & feedback** | **No UI on current branch**; `schedule_interview`/`record_interview_feedback` RPCs exist in baseline | `schedule_interview`, `record_interview_feedback` | `job_applications` status updates | Interview scheduled notification | Intended: drive interviews page | **None** | **Completely missing UI** |
| 9 | **Offer creation & student response** | `OfferLetterActions.jsx` uses `respond_to_offer` (job offer, not placement offer); placement offer UI missing | `create_placement_offer`, `respond_to_placement_offer`, `withdraw_placement_offer` (baseline) | `placement_offers` (via baseline/proposed migration), `offer_letters` | Offer created/accepted/declined notifications | Job application status badge | `jobs-offer-acceptance` | Placement offer flow not tested; job offer vs placement offer confusion |
| 10 | **Employer registration/approval/job posting/applicant viewing** | `EnhancedRegister.js` allows employer self-register; `PostJob.js`, `ManageJobApplications.js`, `ApplicationTracking.js` | `create_job_validated`, `update_job_validated`, `get_jobs_for_employer`, `get_job_applications_for_employer` | `jobs`, `job_applications`, `companies` | Job approval, application notifications | Employer dashboard, job list, applicant list | `jobs-employer-actions`, `jobs-role-guards` | **No employer registration/approval E2E**; `MyJobPostings` missing |
| 11 | **Alumni job/referral posting** | `PostJob.js`, `PostJobSelection.js`, `PostJobWithLink.js` | `create_job_validated`, `update_job_validated` | `jobs` RLS | Admin approval pending | Job posted confirmation | `jobs-lifecycle`, `register-forgeash-alumni` | Admin approval of alumni jobs not E2E tested |
| 12 | **Mentorship request/session** | `MentorshipLayout.js`, `MenteeRegistrationForm.js`, `MentorProfile.js` | `create_or_update_mentor_profile`, `mentorship_request_create`, `schedule_mentorship_video_session` | `mentors`, `mentorship_requests`, `mentorship_sessions` | Mentorship request/accept notifications | Mentorship tabs, request cards | 12 mentorship E2E specs | Video scheduling feature-flag enforcement not in active chain; mentor seed accounts missing |
| 13 | **Event creation/RSVP/feedback** | `CreateEvent.js`, `EditEvent.js`, `EventsPage.js`, `MyRegistrationsList.js`, `EventFeedbackPage.js` | `create_event`, `update_event`, `rsvp_event`, `submit_event_feedback` | `events`, `event_rsvps`, `event_feedback` | Event reminders, RSVP confirmations | Event list, details, feedback form | `events-*` | Event payments E2E skipped |
| 14 | **Group creation/join/post/comment** | `GroupsPage.js`, `GroupManage.js` | `create_group`, `join_group`, `create_group_post`, `create_group_comment` | `groups`, `group_members`, `group_posts`, `group_comments` | Group invites, post notifications | Group feed, member list | `groups-*` | Some server-reachability skips |
| 15 | **Messaging** | `Messages.js` | `send_message`, `create_conversation`, `get_thread_messages` | `messages`, `conversations`, `dm_messages`, `dm_threads` | New message notifications | Message threads, bubbles | 12 messaging E2E specs | Message editing/deletion not tested |
| 16 | **Notification/email** | `NotificationsPage.js`, `NotificationCenter.jsx`, bell icon | Edge `email-worker`, `send-templated-email`, `send-resend-email`, cron functions | `notifications` (no RLS), `email_queue`, `email_logs`, `notification_preferences` | Email, in-app, Telegram | Bell badge, notifications list | `notification-overhaul` | `notifications` table missing RLS; email delivery not E2E verified |
| 17 | **Admin user management/role assignment** | `AdminUsersPage.jsx`, `EditUserModal.js`, `UserDetailDrawer.jsx` | `changeUserRole`, `adminUsersUpdateProfileApproval`, `adminUsersToggleActive`, `adminUsersSoftDelete`, `adminUsersPurgeData`, `adminUsersDeleteAuthUser` | `profiles` | Admin action audit | User grid, filters, bulk actions | `admin-settings-workflows`, `dashboard-role-state` | Bulk operations not tested |
| 18 | **Reports/export/audit** | `CSVImportExport.js`, `Analytics.js`, `AdminNarrativeCard.jsx` (placement reports missing) | `execute_approved_export`, `request_data_export`, `get_admin_dashboard_metrics` | `export_requests`, `export_audit_logs`, `activity_events`, `admin_analytics_audit_log` | Export ready notification | Dashboard metrics, export queue | `admin-narrative-card`, `P1_ADMIN_ANALYTICS_INTEGRITY_REPORT.md` | Actual export/download not E2E tested |
| 19 | **Feature flag gating** | `useFeatureFlag.js`, `useFeatureFlagChecker`, `FeatureGate.jsx`, `FeatureUnavailable.jsx` | `get_feature_flags`, `require_feature_flag` (proposed) | `feature_flags`, `tenant_feature_flags` | — | Loading spinner -> feature unavailable | `feature-flag-tier-gating`, `placement-feature-flag` (broken) | Backend enforcement inconsistent; placement tests skipped |
| 20 | **Privacy/export/delete/consent** | `CookieConsentBanner.jsx`, `PrivacyPolicy.js`, `NotificationSettings.jsx`, `CSVImportExport.js` | `submit_data_subject_request`, `request_data_export`, `execute_approved_export` | `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `export_requests` | Consent confirmation | Cookie banner, privacy settings | `alumni-giving-role-guards` (partial) | No E2E for consent withdrawal, data export, account deletion |

---

## 6. Permission / RLS / RPC Gap Matrix

### 6.1 Frontend permission model

`AuthContext.js` defines `BASE_PERMISSIONS` and `derivePermissions`:

| Role | Base permissions | Pending reduction | Rejected | Read-only/blocked |
|------|------------------|-------------------|----------|-------------------|
| alumni | dashboard, jobs view/apply/post, events, directory, mentorship, groups, news, messages, profile settings, mentor profile/mentee/slots | dashboard, profile settings, view jobs, events, directory | empty | dashboard only |
| student | dashboard, jobs view/apply, events, directory, mentorship, groups, news, messages, profile settings | dashboard, profile settings, view jobs, events, directory | empty | dashboard only |
| employer | dashboard, jobs view/post/manage, company profile, events, news, profile settings | dashboard, view jobs, events, profile settings | empty | dashboard only |
| admin | `access:all`, events, create events | none | N/A | N/A |
| super_admin | `access:all`, events, create events, view feedback reports | none | N/A | N/A |

**Findings:**

- `manage:placement_drives` and `manage:company_crm` are used in `App.js` route guards but are **not listed in `BASE_PERMISSIONS`**. They only work for admin/super_admin because of `access:all`. If a future `placement_officer` role is added, these permissions must be explicitly granted.
- `ProtectedRoute` checks `allowRoles` and `requiredPermission`. If `allowRoles` fails, it redirects to `/dashboard` instead of `/access-denied`, which can silently hide unauthorized access.
- `Navigation.js` filters menu items by `hasPermission(item.permission)`, feature flag, and role exclusions. Admin-only items use `adminOnly`/`superAdminOnly`. Employer is explicitly blocked from `/directory` and `/groups`.

### 6.2 RLS / RPC gaps

| Area | Finding | Severity | Evidence |
|------|---------|----------|----------|
| `notifications` table | **No RLS policies** in baseline schema | **P1** | `20241207_000000_baseline_schema.sql` table definition; no `CREATE POLICY` for `notifications` found |
| `placement_drives` | **No RLS** in baseline | **P1** | Table definition line ~44623; intended to be admin-only but no policy |
| `placement_eligibility_rules` | **No RLS** | **P1** | Sensitive eligibility data |
| `placement_eligibility_overrides` | **No RLS** | **P1** | Manual override data |
| `degrees`, `departments`, `permissions` | No RLS | Low | Reference tables with no sensitive data |
| `user_feedback` | No RLS | Low | Legacy table, superseded by `support_tickets` |
| Placement RPC backend enforcement | 10 placement RPCs only enforce `placements_enabled` in the **proposed** migration `20260624_213000_p0f2_...`; baseline has no enforcement | **P1** | `feature-flag-backend-enforcement.spec.ts` skipped by default |
| `placement_officer` role | Referenced in GDPR migration (`export_requests` policy) but **not in `app_role_enum`** and not in frontend role constants | **P1** | `20260623_gdpr_dpdp_privacy_foundation.sql` line ~510; `utils/roles.js` only 5 roles |
| `get_feature_flags` | Security definer, returns all flags to authenticated users; no role check needed (low risk) | Low | Used by `useFeatureFlags` |
| `admin_update_user_role` | Super-admin only | OK | — |
| `is_site_admin` / `get_my_role` | Helper functions, security definer | OK | Widely used |

### 6.3 Feature flag enforcement matrix

| Flag | Frontend route gate | Baseline RPC enforcement | Proposed migration enforcement | Status |
|------|---------------------|--------------------------|-------------------------------|--------|
| `placements_enabled` | `FeatureGate` in `App.js` for all `/admin/placement-*` routes | **No** | Yes (10 RPCs) | **Inconsistent — P1** |
| `jobs_enabled` | `App.js` wraps `/jobs/*` | Implied by job RPCs | N/A | OK |
| `mentorship_enabled` | `App.js` wraps `/mentorship` | Partial (preferences only) | Proposed for 3 RPCs | Inconsistent — P1 |
| `events_enabled` | `App.js` wraps `/events/*` | Event RPCs check | N/A | OK |
| `alumni_giving_enabled` | `App.js` + Navigation | Alumni giving RPCs enforce | `20260624_210200_p0e3_...` proposed | Mostly OK, migration pending |
| `directory_enabled` | `App.js` + Navigation | Directory RLS | N/A | OK |
| `groups_enabled` | `App.js` + Navigation | Group RPCs/RLS | N/A | OK |
| `news_enabled` | `App.js` + Navigation | News RLS | N/A | OK |
| `messaging_enabled` | `App.js` + Navigation | Messaging RLS | N/A | OK |
| `admin_console_enabled` | Navigation admin-only items | N/A | N/A | Tier-gated to enterprise — may hide admin console from starter-plan admins |
| `event_payments_enabled` | Payment UI | Event payment RPCs enforce | N/A | OK |
| `export_rate_limit_enabled` | Export UI | `execute_approved_export` enforces | N/A | OK (P0B2) |
| `gdpr_rights_enabled` | Privacy UI | `submit_data_subject_request` enforces | N/A | OK (P0B1) |

---

## 7. Route / Navigation / Dashboard Gap Matrix

### 7.1 Route inventory (current `App.js`)

| Route | Component | Roles | Permission | Feature flag | Status |
|-------|-----------|-------|------------|--------------|--------|
| `/` | Redirect to `/dashboard` | all | — | — | OK |
| `/dashboard` | `AdminDashboard`/`AlumniDashboard` | all | `access:dashboard` | — | OK |
| `/login` | `Login` | public | — | — | OK |
| `/register` | `EnhancedRegister` | public | — | — | OK |
| `/complete-profile` | `ProfileCompletion` | all | — | — | OK |
| `/pending-approval` | `PendingApprovalPage` | pending | — | — | OK |
| `/rejection` | `RejectionPage` | rejected | — | — | OK |
| `/profile` | `Profile` | all | `access:profile_settings` | — | OK |
| `/profile/:userId` | `UserProfilePage` | student/alumni/admin/super_admin | `view:alumni_directory` | — | OK |
| `/directory` | `DirectoryPage` | student/alumni/admin/super_admin | `view:alumni_directory` | `directory_enabled` | OK |
| `/events/*` | `EventsPage`, `CreateEvent`, `EditEvent`, etc. | all / admin create | `access:events` / `events:create` | `events_enabled` | OK |
| `/jobs` | `JobListingsPage` | all approved | `view:jobs` | `jobs_enabled` | OK |
| `/jobs/post` | `PostJob` | employer/alumni/admin/super_admin | `post:jobs` | `jobs_enabled` | OK |
| `/jobs/manage` | **MyJobPostings (MISSING)** | employer/alumni/admin/super_admin | `post:jobs` | `jobs_enabled` | **P0 BROKEN** |
| `/jobs/applications` | `ApplicationTracking` | employer | `view:job_applications` | `jobs_enabled` | OK |
| `/my-applications` | `JobApplicationStatus` | all approved | `apply:jobs` | `jobs_enabled` | OK |
| `/mentorship` | `MentorshipLayout` | student/alumni/admin/super_admin | `request:mentorship` | `mentorship_enabled` | OK (employer blocked) |
| `/groups` | `GroupsPage` | all approved | `access:groups` | `groups_enabled` | OK (employer blocked) |
| `/messages` | `Messages` | all approved | `message:users` | `messaging_enabled` | OK |
| `/news` | `NewsPage` | all approved | `access:news` | `news_enabled` | OK |
| `/alumni-giving` | `AlumniGivingPage` | alumni/admin/super_admin | `access:profile_settings` | `alumni_giving_enabled` | OK |
| `/admin/settings` | `AdminSettings` | admin/super_admin | `access:all` | `admin_console_enabled` | OK |
| `/admin/users` | `AdminUsersPage` | admin/super_admin | `access:all` | `admin_console_enabled` | OK |
| `/admin/worklist` | `AdminWorklistPage` | admin/super_admin | `access:all` | `admin_console_enabled` | OK |
| `/admin/placement-drives` | **AdminPlacementDrivesPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/new` | **AdminPlacementDriveCreatePage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id` | **AdminPlacementDriveDetailPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/edit` | **AdminPlacementDriveEditPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/link-jobs` | **AdminPlacementDriveLinkJobsPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/eligibility` | **AdminDriveEligibilityPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/applicants` | **AdminDriveApplicantsPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/interviews` | **AdminDriveInterviewsPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/offers` | **AdminDriveOffersPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-drives/:id/reports` | **AdminPlacementReportsPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/companies` | **AdminCompaniesPage (MISSING)** | admin/super_admin | `manage:company_crm` | `placements_enabled` | **P0 BROKEN** |
| `/admin/companies/:id` | **AdminCompanyDetailPage (MISSING)** | admin/super_admin | `manage:company_crm` | `placements_enabled` | **P0 BROKEN** |
| `/admin/companies/:id/edit` | **AdminCompanyEditPage (MISSING)** | admin/super_admin | `manage:company_crm` | `placements_enabled` | **P0 BROKEN** |
| `/admin/placement-referrals` | **AdminReferralImpactPage (MISSING)** | admin/super_admin | `manage:placement_drives` | `placements_enabled` | **P0 BROKEN** |
| `/admin/*` catch-all | `FeatureGate` -> redirect to `/dashboard` | admin/super_admin | `access:all` | `admin_console_enabled` | OK |
| `*` | Redirect to `/dashboard` | all | — | — | OK (silent fallback) |

### 7.2 Navigation gaps

| Nav item | Path | Visible to | Issue |
|----------|------|------------|-------|
| Alumni Directory | `/directory` | student, alumni, admin, super_admin | OK |
| Groups/Chapters | `/groups` | all except employer | OK |
| Mentorship | `/mentorship` | all except employer | OK |
| Job Portal | `/jobs` | all approved | OK |
| Alumni Giving | `/alumni-giving` | alumni, admin, super_admin | OK |
| Admin Console items | `/admin/*` | admin/super_admin | Tier-gated to `enterprise` plan; starter-plan admin may not see console even if role is admin |
| Placement admin | `/admin/placement-drives` | admin/super_admin | **Nav item does not exist because route components are missing; no menu entry for placement** |

### 7.3 Dashboard gaps

| Role | Current dashboard | Expected dashboard | Gap |
|------|-------------------|--------------------|-----|
| super_admin | `AdminDashboard` | `AdminDashboard` | OK |
| admin | `AdminDashboard` | `AdminDashboard` | OK |
| placement_officer | `AlumniDashboard` (because role unknown) | Scoped placement dashboard | **P1 — role not implemented** |
| alumni | `AlumniDashboard` | `AlumniDashboard` | OK |
| student | `AlumniDashboard` | Student-specific dashboard | **P2 — shared dashboard causes employer fallback copy issues** |
| employer | `AlumniDashboard` | Employer-specific dashboard | **P2 — shared dashboard, nav shows restricted features** |
| pending | Redirect to `/pending-approval` | Pending state page | OK |
| rejected | Redirect to `/rejection` | Rejection page | OK |

---

## 8. UI/UX Friction Matrix

| Area | Friction | Severity | Evidence |
|------|----------|----------|----------|
| Pending/rejected users | `RequireCompleteProfile` redirects pending to `/pending-approval` and rejected to `/rejection`, but there is no clear path to resubmit or request clarification | P1 | `RequireCompleteProfile.jsx` lines 20-27 |
| Employer dashboard | `AlumniDashboard` uses shared logic and has a hardcoded fallback "Welcome back, Alumni!" -> patched to "there" for employers, but dashboard widgets are still alumni-oriented | P2 | `AlumniDashboard.js` line 88 |
| Student dashboard | Same shared `AlumniDashboard`; no student-specific widgets | P2 | `AlumniDashboard.js` used for all non-admin roles |
| Feature flag loading | `FeatureGate` shows spinner while flags load, but older `FeatureUnavailable` components still exist (`components/common/FeatureUnavailable.jsx` and `components/shared/FeatureUnavailable.jsx`) — duplicate | P2 | Two `FeatureUnavailable` implementations |
| Admin console tier gating | `admin_console_enabled` is gated to `enterprise` plan in `TIER_GATES`; an institution on `starter`/`plus` with admin users will not see the admin console | P1 | `useFeatureFlag.js` line 64; `Navigation.js` line 105 |
| Placement menu | No navigation entry for placement because components are missing; admins cannot discover placement features | P1 | `Navigation.js` has no placement menu item |
| Route permission mismatch | `ProtectedRoute` redirects to `/dashboard` on `allowRoles` failure instead of `/access-denied`, hiding the denial | P2 | `ProtectedRoute.js` lines 45-47 |
| Broken test imports | `alumni-lifecycle.spec.ts` and `placement-feature-flag.spec.ts` import `./_lifecycle-helpers` which does not exist, so the test suite cannot even parse | P0 | `frontend/tests/e2e/_lifecycle-helpers.ts` missing |
| Missing package.json scripts | `test:e2e:smoke` and `test:e2e:visual` reference non-existent `sales-demo-smoke.spec.ts` and `visual-ui.spec.ts`; `e2e:*` seed scripts reference non-existent `frontend/tests/seed/` files | P1 | `frontend/package.json` lines 66-79 |
| Duplicate role constants | `utils/roles.js` and `lib/roles.js` are nearly identical; `constants/roles.js` re-exports from `utils/roles.js`. Risk of divergence. | P2 | `frontend/src/utils/roles.js`, `frontend/src/lib/roles.js`, `frontend/src/constants/roles.js` |

---

## 9. Test Coverage Matrix

### 9.1 E2E coverage by role/workflow

| Role/Workflow | Positive E2E | Negative E2E | API/RPC test | RLS test | UI smoke | Missing |
|---------------|---------------|---------------|--------------|----------|----------|---------|
| super_admin | Full | Full | None | None | Full | Cloud staging verification |
| admin | Full | Full | None | None | Full | Bulk operations, placement admin |
| placement_officer | **None** | **None** | **None** | **None** | **None** | **All placement officer journeys** |
| alumni | Full | Full | None | None | Full | Pending/rejected state seed |
| student | Full | Full | None | None | Full | Placement profile, dedicated dashboard |
| employer | Partial | Partial | None | None | Partial | Registration/approval E2E, `MyJobPostings` |
| pending | **None** (blocked) | **None** | None | None | None | Seed script + lifecycle tests |
| rejected | **None** (blocked) | **None** | None | None | None | Seed script + lifecycle tests |
| blocked/disabled | **None** | **None** | None | None | None | Blocked user banner + permission denial |
| Registration/approval | Partial | None | None | None | Partial | Employer registration/approval, pending/rejected seed |
| Login/dashboard routing | Full | Partial | None | None | Full | Employer dashboard |
| Profile update | Full | Partial | None | None | Full | Export/delete/consent |
| Directory | Full | Full | None | None | Full | — |
| Placement lifecycle | **None** | **None** | Partial (RPC tests skipped) | None | **None** | **All placement UI and backend enforcement** |
| Jobs lifecycle | Partial | Partial | None | None | Partial | 19 skipped tests, offer withdrawal |
| Mentorship lifecycle | Full | Full | Partial | Partial | Full | Video scheduling enforcement, seed accounts |
| Events lifecycle | Full | Full | None | None | Full | Event payments, editing |
| Groups lifecycle | Full | Full | None | None | Full | Privacy settings, member approval |
| Messaging lifecycle | Full | Full | Partial | None | Full | Message edit/delete, RLS tests |
| Notifications/email | Partial | None | None | None | Partial | Actual delivery, RLS tests |
| Admin user mgmt | Full | Full | None | None | Full | Bulk operations |
| Reports/export/audit | Partial | None | None | None | Partial | Actual export verification |
| Feature flag gating | Partial | Partial | Full (skipped) | None | Partial | Non-skipped backend enforcement tests |
| Privacy/export/consent | Partial | None | None | None | Partial | Data export, deletion, consent withdrawal |

### 9.2 Broken / skipped tests summary

| Test file | Status | Reason |
|-----------|--------|--------|
| `alumni-lifecycle.spec.ts` | **Broken** | Imports missing `./_lifecycle-helpers` |
| `placement-feature-flag.spec.ts` | **Broken** | Imports missing `./_lifecycle-helpers`; only positive case, no negative flag=false case |
| `feature-flag-backend-enforcement.spec.ts` | **All skipped** | `MIGRATION_APPLIED=false` by default |
| `jobs-lifecycle.spec.ts` | Partial | 19 `test.skip` due to missing seed/credentials |
| `jobs-employer-actions.spec.ts` | Partial | 4 skips due to missing application seed |
| `mentorship/01-05.spec.ts` | Partial | Skips due to missing mentor seed accounts |
| `ai-edge-smoke.spec.ts` | Skipped | `AI_SMOKE_ENABLED` not set |
| `dashboard-mobile-a11y.spec.ts` | Skipped | a11y tests skipped |
| `jobs-axe-accessibility.spec.ts` | Skipped | a11y tests skipped |
| `messaging/11-axe-accessibility.spec.ts` | Skipped | a11y tests skipped |
| `messaging/12-keyboard-navigation.spec.ts` | Skipped | keyboard tests skipped |
| `mentorship/11-axe-accessibility.spec.ts` | Skipped | a11y tests skipped |
| `check-signup-random.spec.ts` | Skipped | Random signup test |
| `register-alumni-ui.spec.ts` | Skipped | Full registration flow |
| `sales-demo-smoke.spec.ts` | Missing | Referenced by `test:e2e:smoke` but file does not exist |
| `visual-ui.spec.ts` | Missing | Referenced by `test:e2e:visual` but file does not exist |

### 9.3 Unit tests summary

- 60+ unit test files exist across API, components, hooks, services, utils.
- Strong coverage in mentorship, messaging, ACL, job errors, profile validation.
- Gaps: placement API tests missing, RLS policy tests missing except mentorship, notification control tests exist but no delivery verification.

---

## 10. P0 / P1 / P2 / Out-of-Scope Gap List

### P0 — BLOCKER (must fix before any launch/demo)

| ID | Gap | Evidence | Fix complexity |
|----|-----|----------|----------------|
| P0-1 | **Build is broken**: `frontend/src/components/Jobs/MyJobPostings.js` is imported in `App.js` but does not exist | `npm run build` fails with module not found | Medium — restore or remove route |
| P0-2 | **17 placement admin components are missing** but imported in `App.js` | `components/Admin/placement/` directory does not exist; parallel branches have files | High — merge or restore placement UI |
| P0-3 | **`frontend/tests/e2e/_lifecycle-helpers.ts` is missing**, breaking `alumni-lifecycle.spec.ts` and `placement-feature-flag.spec.ts` | Test imports fail | Low — create helper or update imports |
| P0-4 | **`placement-feature-flag.spec.ts` cannot run** due to missing helper, and only tests positive case | Test file imports missing helper | Low — fix helper + add negative case |
| P0-5 | **`feature-flag-backend-enforcement.spec.ts` is skipped by default**; backend placement RPC enforcement is not proven in CI | `MIGRATION_APPLIED=false` unless `LOCAL_MIGRATION_APPLIED=true` env is set | Medium — promote migration to active chain + seed false flags + unskip tests |
| P0-6 | **`placement_officer` role is missing** on current branch; user requirement explicitly requires invite-only scoped TPO role | `utils/roles.js` only 5 roles; `app_role_enum` only 6 roles (no placement_officer) | High — add role to frontend, DB enum, RLS, permissions |

### P1 — CORE GAP (incomplete role coverage / security boundary / missing test)

| ID | Gap | Evidence |
|----|-----|----------|
| P1-1 | `notifications` table has **no RLS policies** in baseline schema | `20241207_000000_baseline_schema.sql` |
| P1-2 | `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides` tables have **no RLS** | Baseline schema table definitions |
| P1-3 | Backend feature-flag enforcement for placement is **only in proposed migration**, not active chain | `README_ACTIVE_CHAIN.md` lists `20260624_213000_p0f2_...` as proposed |
| P1-4 | `admin_console_enabled` is tier-gated to `enterprise`; a starter/plan admin may not see the admin console | `useFeatureFlag.js` `TIER_GATES` line 64; `Navigation.js` line 105 |
| P1-5 | Pending/rejected alumni lifecycle tests are skipped due to missing seed script | `alumni-lifecycle.spec.ts` skips; `scripts/seed-canonical-approval-state-e2e.js` referenced but missing |
| P1-6 | No employer registration/approval E2E workflow | No test file covers employer signup → company profile → admin approval |
| P1-7 | No student placement profile UI or E2E | No dedicated component or test |
| P1-8 | No interview scheduling/feedback UI or E2E | RPCs exist but no frontend component on current branch |
| P1-9 | `manage:placement_drives` and `manage:company_crm` permissions are not listed in `BASE_PERMISSIONS`; only work because admin has `access:all` | `AuthContext.js` BASE_PERMISSIONS |
| P1-10 | `ProtectedRoute` redirects to `/dashboard` on `allowRoles` failure instead of `/access-denied` | `ProtectedRoute.js` lines 45-47 |
| P1-11 | `package.json` references non-existent `frontend/tests/seed/` scripts and non-existent E2E smoke/visual files | `frontend/package.json` lines 66-79 |
| P1-12 | No privacy/export/delete/consent E2E verification | `profile-settings-workflows` only UI smoke |
| P1-13 | AI edge functions are not called by `groqService.js`; hardcoded fallback text remains | `frontend/src/services/groqService.js` |
| P1-14 | Multiple `jobs-lifecycle` tests skipped due to missing seed data | `jobs-lifecycle.spec.ts` 19 skips |
| P1-15 | `frontend/src/components/Admin/placement/` and `frontend/src/api/placementApi.js` exist in parallel branches but not current branch | Git branches `fix-placement-role-workflow-closure-2026-06-24` and `fix-placement-lifecycle-e2e-closure-2026-06-24` |

### P2 — POLISH

| ID | Gap | Evidence |
|----|-----|----------|
| P2-1 | Employer and student share `AlumniDashboard`; no dedicated employer/student dashboard | `App.js` `getDashboardComponent` lines 192-210 |
| P2-2 | Duplicate `FeatureUnavailable` component in `common/` and `shared/` | `components/common/FeatureUnavailable.jsx`, `components/shared/FeatureUnavailable.jsx` |
| P2-3 | Duplicate `roles.js` definitions in `utils/` and `lib/` | `utils/roles.js`, `lib/roles.js` |
| P2-4 | a11y and keyboard navigation tests skipped across jobs, messaging, mentorship, dashboard | Multiple `*.spec.ts` files |
| P2-5 | Loading/error states for feature flags are inconsistent; some routes still use old immediate `FeatureUnavailable` | `App.js` mix of `FeatureGate` and direct `isEnabled` checks |
| P2-6 | Table usability and empty states in admin user grid, placement reports not verified | No E2E |

### Out-of-scope backlog (do not add now)

| Item | Reason |
|------|--------|
| Attendance, fees, timetable, LMS, hostel, HR, transport, admissions ERP, payroll, or broad school ERP modules. | Full ERP scope — explicitly excluded |
| Native mobile app | Not in current product scope |
| Full WhatsApp/SMS gateway (email/Telegram edge functions already present are in scope; new SMS gateway is not). | Real gateway not implemented |
| AI credit system | Not implemented |
| New payment flows or real payment providers (Stripe/Razorpay). Mock/manual event payments are in scope. | Real provider not in scope |
| SSO/SAML/SCIM integration (flags exist but implementation is out of scope). | Not implemented |
| New landing page or new public marketing pages. | Explicitly excluded from this phase |
| New roles other than `placement_officer` (and only because existing parallel branches and App.js imports already prove it is required for the existing placement workflow). | Scope lock |
| New modules not already evidenced by the codebase (e.g., full ERP, advanced analytics packs, white-label mobile app). | Scope lock |

---

## 11. Suggested Fix Order

### Phase 0 — Make the branch buildable (P0)

1. **Restore or reconcile missing files** with the placement closure branches. Options:
   - **Option A (recommended):** Merge the latest placement closure branch (`fix-placement-lifecycle-e2e-closure-2026-06-24` or `rc-placement-ui-dependency-closure-2026-06-24`) into `fados-role-workflow-closure-2026-06-17` after reviewing diff for scope.
   - **Option B:** Remove all placement routes from `App.js` and remove `MyJobPostings` route if the file is not intended, then re-add later. This is a regression from prior RC work.
2. **Restore `frontend/tests/e2e/_lifecycle-helpers.ts`** (or remove the imports from the two broken tests).
3. **Restore `frontend/src/components/Jobs/MyJobPostings.js`** or remove its route.
4. **Run `npm run build`** and confirm zero module-not-found errors.
5. **Run `npm run test:e2e`** with at least one spec to confirm the test suite parses.

### Phase 1 — Close role and placement workflow gaps (P0/P1)

1. **Add `placement_officer` role** to:
   - `frontend/src/utils/roles.js` and `frontend/src/lib/roles.js`
   - `app_role_enum` in active migration chain (or a new migration)
   - `BASE_PERMISSIONS` in `AuthContext.js` with scoped permissions: `manage:placement_drives`, `manage:company_crm`, `view:job_applications`, `request:export`, etc. **Not** `access:all`.
   - RLS policies for `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`
   - Placement RPC role checks to allow `placement_officer` in addition to `admin`/`super_admin` where appropriate.
2. **Promote `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql`** from "proposed" to "validated active chain" after staging verification.
3. **Add RLS policies to `notifications` table** or confirm intentional service-role-only access.
4. **Fix `ProtectedRoute`** to redirect to `/access-denied` on `allowRoles` failure.
5. **Fix `admin_console_enabled` tier gating** so admin console is visible to admin users regardless of plan (feature modules can still be tier-gated individually).
6. **Seed canonical pending/rejected accounts** via `scripts/seed-canonical-approval-state-e2e.js` and unskip `alumni-lifecycle` tests.

### Phase 2 — Close test and workflow coverage gaps (P1/P2)

1. Add employer registration/approval E2E.
2. Add student placement profile E2E.
3. Add placement officer full lifecycle E2E: create company → drive → job → eligibility → student applies → shortlist → interview → feedback → offer → accept/reject → report.
4. Add negative permission tests for placement_officer (cannot access user management, billing, super-admin routes).
5. Unskip `feature-flag-backend-enforcement.spec.ts` by setting up local staging with `LOCAL_MIGRATION_APPLIED=true` and false flags.
6. Add privacy/export/delete/consent E2E.
7. Fix or remove broken `package.json` E2E scripts.
8. Enable and fix a11y/keyboard tests.

### Phase 3 — Polish and hardening (P2)

1. Deduplicate `FeatureUnavailable` and `roles.js`.
2. Create dedicated employer/student dashboard components or role-aware sections within `AlumniDashboard`.
3. Improve empty/loading/error states in placement admin.
4. Add RLS E2E tests for jobs, events, groups, notifications.

---

## 12. Files Likely Needing Changes

### P0 — broken build / missing files

- `frontend/src/App.js` — imports missing components
- `frontend/src/components/Jobs/MyJobPostings.js` or `.jsx` — missing; create or remove route
- `frontend/src/components/Admin/placement/*.jsx` — 17 missing components (restore from parallel branch or remove routes)
- `frontend/src/api/placementApi.js` — missing in current branch; exists in parallel branches
- `frontend/tests/e2e/_lifecycle-helpers.ts` — missing; needed by two specs
- `frontend/tests/e2e/placement-feature-flag.spec.ts` — broken import, weak coverage
- `frontend/src/utils/placementValidation.js` — missing in current branch; exists in parallel branches

### P1 — role / permission / RLS

- `frontend/src/utils/roles.js` — add `placement_officer`
- `frontend/src/lib/roles.js` — add `placement_officer`
- `frontend/src/contexts/AuthContext.js` — add `placement_officer` BASE_PERMISSIONS; fix `allowRoles` redirect
- `frontend/src/components/Auth/ProtectedRoute.js` — redirect to `/access-denied` on role mismatch
- `frontend/src/components/Layout/Navigation.js` — add placement nav item; review `admin_console_enabled` tier gate
- `frontend/src/hooks/useFeatureFlag.js` — review `admin_console_enabled` tier gate
- `supabase/migrations/20241207_000000_baseline_schema.sql` — add RLS for `notifications`, `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides` (or new migration)
- `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` — promote to active chain, expand to all placement RPCs if needed
- `supabase/migrations/20260624220000_p0f3_placement_officer_role.sql` (from parallel branch) — add `placement_officer` to enum and permissions
- `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` (from parallel branch) — scoped RPC/RLS for placement_officer
- `scripts/seed-canonical-approval-state-e2e.js` — create or restore
- `frontend/package.json` — fix/remove broken E2E scripts

### P2 — polish

- `frontend/src/components/Dashboard/AlumniDashboard.js` — role-aware sections for employer/student
- `frontend/src/components/common/FeatureUnavailable.jsx` — deduplicate with `shared/FeatureUnavailable.jsx`
- `frontend/src/services/groqService.js` — wire to edge functions instead of hardcoded fallback
- Multiple a11y/keyboard test files — enable and fix

---

## 13. Tests to Add / Update

### Add

1. `frontend/tests/e2e/placement-officer-role-closure.spec.ts` — positive/negative placement officer journeys (restore from parallel branch if available).
2. `frontend/tests/e2e/student-placement-portal.spec.ts` — student placement profile, eligibility, application.
3. `frontend/tests/e2e/placement-lifecycle-closure.spec.ts` — full company → drive → job → eligibility → student applies → shortlist → interview → feedback → offer → accept/reject → report.
4. `frontend/tests/e2e/placement-permission-negative.spec.ts` — placement_officer cannot access user management, billing, super-admin.
5. `frontend/tests/e2e/employer-registration-approval.spec.ts` — employer signup → company profile → admin approval → job post.
6. `frontend/tests/e2e/pending-rejected-lifecycle.spec.ts` — pending approval flow, rejection flow, blocked user flow.
7. `frontend/tests/e2e/privacy-export-delete.spec.ts` — consent, export request, data subject request, account deletion.
8. RLS E2E tests for `jobs`, `events`, `groups`, `notifications`, `placement_*`.

### Update

1. `frontend/tests/e2e/_lifecycle-helpers.ts` — create or restore; used by alumni-lifecycle and placement-feature-flag specs.
2. `frontend/tests/e2e/alumni-lifecycle.spec.ts` — fix import; unskip pending/rejected tests after seed.
3. `frontend/tests/e2e/placement-feature-flag.spec.ts` — fix import; add negative case (`placements_enabled=false` shows `FeatureUnavailable`).
4. `frontend/tests/e2e/feature-flag-backend-enforcement.spec.ts` — unskip by default when migration is active; remove mentorship tests if out of scope.
5. `frontend/tests/e2e/jobs-lifecycle.spec.ts` — reduce skips by seeding required fixtures.
6. `frontend/tests/e2e/mentorship/01-05.spec.ts` — seed missing mentor accounts and unskip.
7. `frontend/package.json` — remove or fix `test:e2e:smoke`, `test:e2e:visual`, and all `e2e:*` seed scripts referencing `tests/seed/`.

---

## 14. Forbidden Scope List

These items must **not** be added or expanded in this phase:

1. Attendance, fees, timetable, LMS, hostel, HR, transport, admissions ERP, payroll, or broad school ERP modules.
2. Native mobile app.
3. Full WhatsApp/SMS gateway (email/Telegram edge functions already present are in scope; new SMS gateway is not).
4. AI credit system.
5. New payment flows or real payment providers (Stripe/Razorpay). Mock/manual event payments are in scope.
6. SSO/SAML/SCIM integration (flags exist but implementation is out of scope).
7. New landing page or new public marketing pages.
8. New roles other than `placement_officer` (and only because existing parallel branches and App.js imports already prove it is required for the existing placement workflow).
9. New modules not already evidenced by the codebase (e.g., full ERP, advanced analytics packs, white-label mobile app).

---

## 15. ClaimSafety Section

### Proven

- Branch: `fados-role-workflow-closure-2026-06-17`, commit `31ee938`, clean working tree.
- `npm run build` fails immediately with `Module not found: ./components/Jobs/MyJobPostings`.
- `frontend/src/components/Admin/placement/` directory does **not** exist on current branch; `App.js` imports 17 components from it.
- `frontend/tests/e2e/_lifecycle-helpers.ts` does **not** exist; at least two specs import it.
- Self-registration only offers `alumni`, `student`, `employer` in `EnhancedRegister.js`.
- `utils/roles.js` and `lib/roles.js` define only `alumni`, `student`, `employer`, `admin`, `super_admin`.
- `app_role_enum` in baseline schema defines `alumni`, `employer`, `admin`, `super_admin`, `student`, `mentor` (no `placement_officer`).
- The active migration chain README classifies the 5 `20260624` migrations as **proposed/pending staging review**, not validated.
- `feature-flag-backend-enforcement.spec.ts` has `MIGRATION_APPLIED = false` by default and is skipped.
- `notifications` table has no RLS policies in the baseline schema sample.
- `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides` have no RLS in baseline.
- Parallel branches `fix-placement-role-workflow-closure-2026-06-24`, `fix-placement-lifecycle-e2e-closure-2026-06-06-24`, `rc-placement-ui-dependency-closure-2026-06-24` contain the missing placement UI and API files that `App.js` expects.
- `admin_console_enabled` is gated to the `enterprise` tier in `useFeatureFlag.js`.

### Assumed

- The local Supabase/Postgres stack applies the 3 validated baseline/hardening migrations cleanly (previous reports claim this, but it was not re-run in this session).
- The proposed `20260624` migrations were applied cleanly in a previous local verification run, but that run is not reproducible on the current branch without explicit setup.
- All production Supabase projects are configured with the correct `anon`/`service_role` keys and have `auth.users` populated by the same seed scripts used locally.
- Edge functions are deployed and reachable in staging/production (only local file evidence was inspected).
- Email delivery via `email-worker` and Telegram notifications work end-to-end (no runtime test was performed).

### Unknown / Needs Validation

- Whether the `placement_officer` role was intentionally left out of this branch or accidentally dropped during the dirty-tree cleanup.
- Whether the `20260624` migrations can be safely promoted to the active chain without breaking existing `feature_flags` seed data.
- Whether removing the `admin_console_enabled` enterprise tier gate would expose admin console to starter-plan customers in an unintended way.
- Actual runtime behavior of the RLS-less `notifications` table with a real `anon` key.
- Whether `groqService.js` hardcoded fallback is a deliberate safety feature or an unfinished integration.
- Whether the 17 placement components in the parallel branches are complete enough to satisfy the current `App.js` imports.

### Untested

- No E2E was executed in this session because the build is broken.
- No backend migration was applied in this session.
- No RLS policy was verified against a live database.
- No email/notification was sent to a real inbox or Telegram chat.
- No actual data-export, deletion, or consent-withdrawal flow was executed.
- No AI edge function was invoked from the frontend.
- No placement lifecycle was exercised end-to-end.

### Claim-softening notes

- The previous local verification report (`RC_LOCAL_VERIFIED_WITH_UI_SMOKE`) should be treated as **context, not evidence**, for this branch because it was generated on a different branch state and the current branch is missing the files it verified.
- Any statement that "placement feature flags are enforced" is **unproven** on this branch because the enforcing migration is still classified as proposed and the E2E test is skipped.
- Any statement that "all roles are complete" is **false** because `placement_officer` is missing from the role enum and frontend constants.

---

## 16. Fix Mode Prompt / Next Steps

This report is a **Discovery Mode artifact**. No code changes were made. To move into Fix Mode, the human should approve one of the following paths:

### Path A — Restore placement closure (recommended)

1. Merge `fix-placement-lifecycle-e2e-closure-2026-06-24` or `rc-placement-ui-dependency-closure-2026-06-24` into `fados-role-workflow-closure-2026-06-17`.
2. Resolve any merge conflicts in `App.js`, `Navigation.js`, `AuthContext.js`, and `useFeatureFlag.js`.
3. Verify `npm run build` passes.
4. Re-run the full E2E suite and address any new failures.
5. Promote the `20260624` migrations to the active chain after staging review.
6. Add the `placement_officer` role to the enum and frontend constants, then write the placement-officer permission/RLS/RPC migrations if not included in the merged branch.

### Path B — Revert placement routes to unbreak build, then re-add later

1. Remove all `/admin/placement-*` routes and the `/jobs/manage` route from `App.js`.
2. Remove placement-related nav items from `Navigation.js`.
3. Verify `npm run build` passes.
4. Treat placement as a feature branch to be reintroduced after the role/RLS/RPC work is complete.

### Path C — Minimal P0 fix only

1. Create stub components for the 17 missing placement pages and `MyJobPostings` so the build passes.
2. Create `frontend/tests/e2e/_lifecycle-helpers.ts` with minimal exports so the test suite parses.
3. Do not implement actual placement logic; keep it as a fast unblock for other work.

**Before proceeding, confirm:**

- Which path the human wants to take.
- Whether `placement_officer` is required for this branch or can be deferred.
- Whether the `admin_console_enabled` enterprise tier gate is intentional product behavior or a bug.
- Whether any pending/rejected seed data exists in another branch that should be restored.

---

## Appendix A. Branch / Commit Evidence

```text
Branch: fados-role-workflow-closure-2026-06-17
Commit: 31ee93887b9338bf48cd683ad93f59ec17dbabdf
Tree: clean (0 uncommitted changes)
Build: FAILS (MyJobPostings missing)
E2E: cannot run (build imports broken)
```

## Appendix B. Relevant Parallel Branches

- `fix-placement-role-workflow-closure-2026-06-24`
- `fix-placement-lifecycle-e2e-closure-2026-06-24`
- `rc-placement-ui-dependency-closure-2026-06-24`
- `fados-role-workflow-closure-2026-06-17` (current)

These branches should be diffed and reconciled before any production readiness claim.

## Appendix C. Discovery Subagent Reports

- `discovery/SUBAGENT_BACKEND_SCHEMA_RLS_DISCOVERY.md` — backend schema/RLS gaps.
- `discovery/SUBAGENT_TEST_WORKFLOW_COVERAGE_DISCOVERY_REPORT.md` — test/workflow coverage gaps.
- `discovery/DIRTY_WORKTREE_TRIAGE_2026_06_24.md` — dirty-tree classification and cleanup plan.
- `discovery/RC_LOCAL_VERIFIED_WITH_UI_SMOKE.md` — prior local verification report (use as context, not evidence for current branch).

---

*End of report.*
