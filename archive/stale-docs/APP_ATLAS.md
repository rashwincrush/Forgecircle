# APP ATLAS — ForgeCircle Alumni Standalone Platform

**Scope:** Every atom, layer, stage, and surface of the application built so far.  
**Repository:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`  
**Branch:** `local-source-of-truth-2026-06-25`  
**Generated:** 2026-07-01  
**Mode:** Discovery / Documentation (no code edits)  
**Personas used:** DocumentationOS + ReverseEngineeringOS + FounderCTO

---

## 1. Executive Summary

ForgeCircle Alumni Standalone is a React + Supabase alumni networking, job matching, mentorship, and community platform. It connects students, alumni, employers, mentors, and placement officers within educational institutions.

- **Overall repo completion:** 72% per README (production-ready core ~90%, advanced features ~38%).
- **Frontend:** React 18 SPA built with Create React App, deployed on Vercel.
- **Backend:** Supabase PostgreSQL + 23 Deno Edge Functions.
- **Auth:** Supabase Auth (email/password + Google OAuth).
- **Storage:** Supabase Storage (private buckets with signed URLs).
- **Real-time:** Supabase Realtime subscriptions for messaging and notifications.
- **AI:** Groq API (llama3-70b-8192) used for job matching, profile generation, tone rewrite, admin narrative, and mentor matching.
- **Email:** Resend / SendGrid / custom SMTP via a queue-based email worker.
- **Governance:** FADOS V4 persona-driven AI operating system governs all AI work.

This document is a synthesis of source code, migrations, config files, CI/CD workflows, and FADOS artifacts. It does **not** claim the system is production-ready, fully secure, or complete without the verification steps listed in the relevant P1–P5 reports.

---

## 2. Repository Topography

```
Alumni-Standalone-CLEAN-RESCUE/
├── frontend/               # React 18 SPA (main product)
├── landing-page/           # Next.js 16 marketing landing page
├── supabase/               # Migrations, Edge Functions, types
│   ├── migrations/         # Active migration chain
│   ├── migrations_legacy/  # Archived production migrations
│   ├── functions/          # 23 Deno Edge Functions
│   └── types/              # Generated TypeScript DB types
├── scripts/                # Root-level automation & UAT scripts
├── tests/                  # E2E Playwright tests (inside frontend/)
├── k6/                     # Load & performance test scripts
├── automation/             # Claude-Devin control tower
├── .github/workflows/      # 6 CI/CD workflows
├── .devin/                 # FADOS groups, reviews, rules, config
├── .fados/                 # FADOS runtime artifacts & archived migrations
├── prompts/                # FADOS V4 prompt library + PROJECT docs
├── docs/                   # Governance & UAT docs
├── discovery/              # FADOS discovery artifacts
├── reports/                # Generated reports
├── P1_* .. P5_*            # Priority closure/audit reports (root level)
├── README.md, AGENTS.md, vercel.json
└── Demo_Sale_Production_ready_document.md
```

---

## 3. Tech Stack

| Layer | Technology | File/Location |
|-------|------------|---------------|
| Frontend framework | React 18.3.1 | `frontend/package.json` |
| Build tool | Create React App / react-scripts 5.0.1 | `frontend/package.json` |
| Router | react-router-dom 7.5.1 | `frontend/src/App.js` |
| State/server cache | React Query (TanStack) 5.80.7 | `frontend/src/App.js` |
| Context state | React Context API | `frontend/src/contexts/AuthContext.js` |
| Styling | Tailwind CSS 3.4.17 + custom design tokens | `frontend/tailwind.config.js` |
| UI libraries | MUI 5, Headless UI, Radix UI, Heroicons, Lucide | `frontend/package.json` |
| Rich text | TipTap | `frontend/package.json` |
| Tables | TanStack Table | `frontend/package.json` |
| Charts | Recharts | `frontend/package.json` |
| Calendar | react-big-calendar | `frontend/package.json` |
| Backend DB | Supabase PostgreSQL 17.6 | `supabase/migrations/` |
| Backend logic | Supabase Deno Edge Functions | `supabase/functions/` |
| Auth | Supabase Auth | `frontend/src/contexts/AuthContext.js` |
| Storage | Supabase Storage | `supabase/functions/`, DB schema columns |
| Real-time | Supabase Realtime | `frontend/src/utils/supabase.js` |
| E2E tests | Playwright 1.60.0 | `frontend/tests/e2e/` |
| Unit tests | Jest + React Testing Library | `frontend/src/**/__tests__/` |
| Lint | ESLint 8.57.0 | `frontend/.eslintrc.json` |
| Perf tests | k6 | `k6/` |
| Error tracking | Sentry React | `frontend/package.json` |
| Analytics | Vercel Analytics + Speed Insights | `frontend/package.json` |
| Deployment | Vercel (frontend), Supabase (backend) | `vercel.json`, `supabase/config.toml` |

---

## 4. Frontend Architecture

### 4.1 Entry Point & Routing

- **Entry:** `frontend/src/index.js`
- **App shell:** `frontend/src/App.js` — defines the entire route tree.
- **Router:** `BrowserRouter` from react-router-dom.
- **Providers:** `AuthProvider`, `QueryClientProvider`, `RealtimeProvider`, `NotificationProvider`, `Toaster`.
- **Route guards:** `ProtectedRoute`, `RequireCompleteProfile`, `RequireGroupAdmin`, `EmployerGuard`, `AdminGate`.

### 4.2 Route Surface

#### Public routes (no auth required)

| Route | Component | Purpose |
|-------|-----------|---------|
| `/` | `LandingPage` | Marketing landing inside app |
| `/home` | `LandingPage` | Alias |
| `/login` | `Login` | Sign in |
| `/register` | `EnhancedRegister` | Sign up |
| `/forgot-password` | `ForgotPassword` | Password reset request |
| `/verify-email` | `VerifyEmailPage` | Email verification |
| `/auth/callback` | `AuthCallback` | OAuth callback |
| `/terms-of-service` | `TermsOfService` | Legal |
| `/privacy-policy` | `PrivacyPolicy` | Legal |
| `/help` | `HelpCenter` | Support docs |
| `/contact` | `ContactUs` | Contact form |
| `/about` | `AboutPage` | About |
| `/pricing` | `PricingPage` | Plans |
| `/plan-upgrade` | `PlanUpgradePage` | Plan upgrade |
| `/companies/:id` | `PublicCompanyProfile` | Public company page |
| `/rejection` | `RejectionPage` | Rejected account |
| `/pending-approval` | `PendingApprovalPage` | Pending approval |

#### Authenticated routes

| Area | Route(s) | Component | Role/Permission gate |
|------|----------|-----------|--------------------|
| Dashboard | `/dashboard` | `AlumniDashboard` / `AdminDashboard` / `PlacementDashboard` | `access:dashboard` |
| Profile | `/profile` | `Profile` | `access:profile_settings` |
| Security | `/profile/security` | `Security` | `access:profile_settings` |
| Notifications | `/settings/notifications` | `NotificationSettings` | `access:profile_settings` |
| Complete profile | `/complete-profile` | `ProfileCompletion` | All authenticated |
| Jobs | `/jobs`, `/jobs/:id`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/manage`, `/jobs/applications`, `/jobs/:jobId/manage`, `/my-applications`, `/jobs/:jobId/apply` | `JobListingsPage`, `JobDetails`, `PostJob`, `PostJobSelection`, `PostJobWithLink`, `MyJobPostings`, `ApplicationTracking`, `ManageJobApplications`, `JobApplicationStatus`, `JobApplyRedirect` | `view:jobs`, `post:jobs`, `apply:jobs`, `view:job_applications` (role-scoped) |
| Company | `/company/edit` | `EditCompanyProfile` | `manage:company_profile` |
| Events | `/events/*`, `/events/create`, `/events/new`, `/events/edit/:id`, `/events/my-registrations`, `/events/:id/feedback` | `EventsPage`, `CreateEvent`, `EditEvent`, `MyRegistrationsList`, `EventFeedbackPage` | `access:events` (admin for create/edit) |
| Directory | `/directory`, `/directory/:id`, `/profile/:userId` | `DirectoryPage`, `AlumniProfile`, `UserProfilePage` | `view:alumni_directory` |
| Mentorship | `/mentorship`, `/mentorship/info`, `/mentorship/mentor/:id` + legacy redirects | `MentorshipLayout`, `MentorshipInfo`, `MentorProfile` | `request:mentorship` etc. |
| Groups | `/groups/*`, `/groups/:id/manage` | `GroupsPage`, `GroupManage` | `access:groups` |
| Messaging | `/messages` | `Messages` | `message:users` |
| Notifications | `/notifications` | `NotificationsPage` | All authenticated |
| Alumni Giving | `/alumni-giving`, `/alumni-giving/:itemId`, `/alumni-giving/my-contributions`, `/alumni-giving/recurring`, `/alumni-giving/leaderboard` | `AlumniGivingPage`, `AlumniGivingItemDetailPage`, `MyContributionsPage`, `RecurringSchedulesPage`, `GivingLeaderboardPage` | alumni, admin, super_admin |
| Placement | `/placement`, `/placement/drives`, `/placement/profile`, `/placement/status` | `StudentPlacementDrivesSection`, `StudentPlacementProfileSection`, `StudentPlacementStatusSection` | student, alumni |
| News | `/news`, `/news/:slug` | `NewsPage`, `NewsDetailPage` | All authenticated |
| Admin | `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/csv`, `/admin/data-tools`, `/admin/events/:id/feedback`, `/admin/mentor-approvals`, `/admin/verify`, `/admin/groups`, `/admin/email-templates`, `/admin/email-templates/new`, `/admin/email-templates/:id`, `/admin/payments`, `/admin/campaigns`, `/admin/alumni-giving`, `/admin/messaging`, `/admin/feedback`, `/admin/insights`, `/admin/companies/*`, `/admin/placement-drives/*`, `/admin/placement-referrals` | Admin console pages | admin, super_admin, placement_officer (module-scoped) |
| Special | `/update-password`, `/access-denied` | `UpdatePassword`, `AccessDenied` | Mixed |

### 4.3 Directory Structure (`frontend/src/`)

```
src/
├── api/                 # Supabase/RPC clients per module
├── components/          # Feature components by module
│   ├── Admin/           # Admin console
│   ├── AlumniGiving/
│   ├── Auth/
│   ├── Companies/
│   ├── Dashboard/
│   ├── Directory/
│   ├── Events/
│   ├── Groups/
│   ├── Jobs/
│   ├── Landing/
│   ├── Layout/          # Header, Navigation
│   ├── Mentorship/
│   ├── Messages/
│   ├── News/
│   ├── Notifications/
│   ├── Placement/
│   ├── Privacy/
│   ├── Profile/
│   ├── Registration/
│   ├── User/
│   ├── academics/
│   ├── common/          # Shared presentational components
│   ├── forms/
│   ├── guards/
│   ├── shared/          # Design-system primitives
│   ├── support/
│   └── ui/
├── constants/           # Roles, branding, country codes, etc.
├── contexts/            # AuthContext, RealtimeContext
├── hooks/               # 60+ custom hooks (useJobs, useMentorship, useNotifications, etc.)
├── lib/                 # Shared logic and query helpers
├── pages/               # Page-level components (some routes mount these directly)
├── routes/              # Route guards (RequireGroupAdmin)
├── services/            # Business logic services (mentorship, jobService, aiJobService, etc.)
├── shared/              # Cross-cutting utilities
├── types/               # TypeScript types
├── utils/               # 70+ utility modules (validation, sanitization, ACL, CSV, etc.)
├── App.js               # Route tree + providers
├── App.css
└── index.js
```

### 4.4 State Management

- **React Context:** `AuthContext` (user, profile, role, permissions, blocked/read-only status).
- **React Query:** `QueryClient` with 5-min stale time, 10-min cache time.
- **Realtime:** `RealtimeProvider` in `utils/supabase.js` manages Supabase channel registry.
- **No Redux/Zustand** detected.

### 4.5 API / Service Layer

- **Supabase client:** singleton in `frontend/src/utils/supabase.js`.
- **Module API files:** `frontend/src/api/{admin, jobs, mentorshipApi, groups, dm, notifications, payments, news, placementApi, alumniGiving, support, ...}.js`.
- **Service layer:** `frontend/src/services/{jobService, aiJobService, mentorship, mentors, directoryApi, groqService, profile, ...}.js`.
- **Utils:** `frontend/src/utils/{acl.js, permissions.js, sanitize.js, validators.js, csv.js, ...}.js`.

### 4.6 Design System

- **Tailwind config:** custom `ocean` color scale, semantic tokens, fluid typography, spacing/radius/shadow/z-index scales.
- **Shared primitives:** `components/shared/{Buttons, Chips, ListStates, Toast, FormField, ConfirmationDialog, FeatureGate, ErrorBoundary, ...}.jsx`.
- **Common components:** `Avatar`, `BlockedUserBanner`, `FeedbackWidget`, `ImageWithFallback`, `NotificationCenter`, `ToneAssistant`, `WhatsAppContact`, etc.

### 4.7 Feature Flags (Frontend)

Flags are checked via `useFeatureFlag` / `isEnabled` in `App.js`. Routes render `FeatureUnavailable` when disabled.

- `events_enabled`, `jobs_enabled`, `placements_enabled`, `directory_enabled`, `mentorship_enabled`, `groups_enabled`, `messaging_enabled`, `notifications_enabled`, `alumni_giving_enabled`, `news_enabled`, `admin_console_enabled`, `support_assistant_enabled`.

---

## 5. Backend & Database Architecture

### 5.1 Supabase Project

- **Project ref:** `sjksibkuxvduuuvakwqx` (ap-south-1) — from `supabase/config.toml`.
- **Auth:** email/password + Google OAuth.
- **DB:** PostgreSQL 17.6 with `pg_trgm`, `http`, `pg_net`, `pg_cron`, `moddatetime`, `pg_stat_statements`, `pgjwt`, `uuid-ossp` extensions.
- **Realtime:** enabled for notifications, messages, connections.
- **Edge Functions:** 23 functions (Deno runtime).

### 5.2 Active Migration Chain

| File | Date | Purpose |
|------|------|---------|
| `20241207_000000_baseline_schema.sql` | 2024-12-07 | Complete baseline dump (100+ tables, 100+ functions, RLS policies, triggers, indexes) |
| `20241208_admin_delete_event.sql` | 2024-12-08 | Admin event deletion RPC |
| `20241209_fix_helper_functions_security_definer.sql` | 2024-12-09 | Helper function security fixes |
| `20260622090026_p0b2_export_hardening.sql` | 2026-06-22 | Export function hardening |
| `20260623_gdpr_dpdp_privacy_foundation.sql` | 2026-06-23 | GDPR/DPDP foundation tables |
| `20260624164158_p0f3_placement_officer_job_approval_trigger.sql` | 2026-06-24 | Placement officer job approval trigger |
| `20260624220000_p0f3_placement_officer_role.sql` | 2026-06-24 | Placement officer role + RLS |
| `20260624220100_p0f3_placement_officer_rls_rpc.sql` | 2026-06-24 | Placement officer RPC/RLS |
| `20260624220200_p0f3_feature_flags_read_policy.sql` | 2026-06-24 | Feature flag read policy |
| `20260624220300_p0f3_placement_lifecycle_rls.sql` | 2026-06-24 | Placement lifecycle RLS |
| `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | 2026-06-24 | Feature flag enforcement expansion |
| `20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql` | 2026-06-25 | Offer letter read policy |
| `20260626_000000_p0f2_placement_function_fixes.sql` | 2026-06-26 | Placement function fixes |
| `20260626_000000_p1_placement_student_drive_visibility.sql` | 2026-06-26 | Student drive visibility |
| `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` | 2026-06-26 | Role guards + super_admin fix |
| `20260627_000000_fix_placement_job_portal_boundary.sql` | 2026-06-27 | Job portal boundary isolation |
| `20260627_020000_cleanup_search_jobs_with_education_overloads.sql` | 2026-06-27 | Clean up legacy job search overloads |
| `supabase/migrations/rollback/*` | — | Rollback migrations for selected changes |

**Archived migrations:** `.fados/migrations_archive/` and `supabase/migrations_legacy/` hold applied/legacy migrations.

**Migration status note:** `supabase db push` is currently blocked due to history mismatch; recent production fixes are applied via MCP `execute_sql` (per `.devin/reviews/baseline_schema_recovery/`).

### 5.3 Core Database Tables (100+)

#### User & Identity
- `profiles` — central user profile (FK to `auth.users.id`, 70+ columns: identity, professional, mentorship, verification, privacy, integrations, computed completeness).
- `profile_approval_audit` — admin approval/rejection/block audit.
- `account_deletion_requests` — GDPR/DPDP deletion requests.
- `achievements` — user achievements.
- `education_history`, `degrees`, `departments`, `degree_programs` — academic data.
- `connections` — user connections graph.

#### Jobs & Placement
- `jobs`, `job_applications`, `job_alerts`, `job_alert_matches`, `job_offer_responses`.
- `placements`, `placement_officer_actions`, `placement_drive_registrations`, `placement_drives` (implied by migration names), `companies`, `company_team_members`.

#### Mentorship
- `mentors`, `mentorship_relationships`, `mentorship_requests`, `mentorship_appointments`, `mentorship_goals`, `mentorship_progress`, `mentor_availability`, `mentor_calendar_auth`.

#### Events
- `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_records`, `event_payment_settings`.

#### Groups & Social
- `groups`, `group_members`, `group_posts`, `group_comments`, `group_invitations`, `group_documents`, `group_polls`, `group_campaigns`.

#### Messaging
- `conversations`, `dm_messages`, `dm_threads`, `dm_participants`, `conversation_members`, `conversation_participants`.

#### Notifications
- `notifications`, `notification_preferences`, `notification_delivery_log`, `notification_provider_configs`.

#### Email System
- `email_queue`, `email_templates`, `email_template_versions`, `email_logs`, `email_preferences`, `email_rate_limits`, `email_suppression`, `email_action_tokens`, `email_consent_audit`, `email_webhook_events`, `smtp_settings`.

#### Alumni Giving
- `alumni_giving_items`, `alumni_giving_contributions`, `campaign_contributions`, `alumni_giving_audit_events`, `alumni_giving_item_links`, `alumni_referrals`.

#### Admin & Audit
- `admin_actions`, `admin_notifications`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `admin_invalid_degree_programs_audit`.

#### AI, Activity & Support
- `ai_usage_logs`, `alert_transition_suggestions`, `activity_events`, `activity_logs`, `activity_log`, `support_tickets`, `support_ticket_messages`, `support_search_logs`.

#### Feature Flags & Config
- `feature_flags`, `auth_config`, `api_versions`, `environment_marker`, `dashboard_preferences`, `dashboard_rate_limits`.

### 5.4 Key PostgreSQL ENUMs

| Enum | Values |
|------|--------|
| `app_role_enum` | `alumni`, `student`, `employer`, `admin`, `super_admin`, `placement_officer` |
| `profile_approval_status` | `pending`, `approved`, `rejected` |
| `job_status_enum` | `draft`, `pending_approval`, `published`, `closed`, `rejected` (inferred) |
| `mentorship_request_status` | `pending`, `accepted`, `rejected`, `cancelled` (inferred) |
| `notification_severity` | `P0_critical`, `P1_high`, `P2_medium`, `P3_low`, `P4_bulk` |
| `notification_module` | jobs, events, mentorship, groups, messages, etc. |
| `group_visibility_enum` | `public`, `private` |

### 5.5 Row-Level Security (RLS)

- Extensive RLS across all user-facing tables.
- Helper functions for role checks: `is_site_admin()`, `is_platform_admin()`, `app_role_of()`, `is_employer()`, `is_group_admin()`, `can_read_group()`, `can_post_group()`, `can_comment_group()`, `fc_is_fully_approved()`, `app_profile_is_rejected()`, `app_profile_is_deleted_or_inactive()`.
- Recent RLS work: placement officer role, feature flag enforcement, job portal boundary isolation, student drive visibility, offer letter read policy.

### 5.6 Database Functions / RPCs (100+)

#### Admin RPCs
- `admin_set_user_role`, `admin_approve_user_with_notification`, `admin_block_user`, `admin_soft_delete_user`, `admin_purge_user_data`, `admin_restore_user`, `admin_toggle_active`.
- `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_get_profile_approval_audit`.
- `admin_delete_event`, `admin_approve_event`, `admin_reject_event`, `admin_delete_job`, `admin_set_job_approval`, `admin_moderate_group`, `admin_delete_group_post`, `admin_resolve_message_report`, `admin_bulk_resolve_message_reports`.
- `admin_pending_counts`, `admin_pending_feed`, `admin_message_report_stats`, `admin_export_message_reports`, `admin_get_event_feedback_csv`, `admin_get_event_volunteers`.
- `admin_run_validation`, `admin_get_validation_runs`.

#### Group RPCs
- `create_group`, `join_group`, `leave_group`, `invite_to_group`, `accept_group_invitation`, `accept_group_invite`.

#### Job RPCs
- `apply_for_job`, `create_job_alert`, `update_job_alert`, `accept_job_offer`, `accept_transition_suggestion`.

#### Mentorship RPCs
- `create_mentorship_request`, `accept_mentorship_request`, `reject_mentorship_request`, `admin_force_mentor_unavailable`.

#### Notification/Email RPCs
- `accumulate_notification_digest`, `send_event_reminders`, `log_notification_delivery`, `send_templated_email`, `render_template`.

#### Support RPCs
- `add_support_ticket_message`, `admin_assign_support_ticket`, `admin_list_support_tickets`.

### 5.7 Triggers & Automation

- `moddatetime` triggers for `updated_at` columns.
- Job approval trigger for placement officer workflow.
- Notification triggers for in-app / email / Telegram routing.
- Audit triggers for `activity_events` and `admin_actions`.
- Profile completeness computed columns.

---

## 6. Supabase Edge Functions (23)

| Function | Purpose | Key Dependencies |
|----------|---------|------------------|
| `admin-invite-user` | Invite users by email (admin only) | Supabase Auth Admin API |
| `admin-narrative` | AI-generated admin dashboard briefing | Groq llama-3.1-8b-instant |
| `ai-job-post-assistant` | Parse job descriptions into structured data | Groq llama3-70b-8192 |
| `check-job-fit` | Compare candidate profile to job | Groq llama3-70b-8192 |
| `configure-smtp` | Configure SMTP settings | DB `smtp_settings` table |
| `email-unsubscribe` | Handle email unsubscribe links | `email_preferences` |
| `email-webhook` | Receive email provider webhooks | `email_webhook_events` |
| `email-worker` | Background queue processor for all emails | Resend/SendGrid/SMTP, `email_queue` |
| `find-mentor-match` | AI mentor-mentee matching | Groq llama3-70b-8192 |
| `generate-alert-suggestions` | Generate job alert suggestions | Groq |
| `generate-profile` | Generate onboarding profile copy | Groq llama3-70b-8192 |
| `google-calendar-integration` | Create Google Calendar + Meet events | Google OAuth tokens |
| `graduation-transition-agent` | Transition student job alerts on graduation (ON HOLD) | Groq |
| `process-email-action` | Process secure email action tokens | `email_action_tokens` |
| `send-event-reminders` | Trigger event reminder emails | RPC `send_event_reminders()` |
| `send-external-notification` | Multi-channel dispatcher (email, telegram, push, whatsapp, sms, in_app) | `notification_provider_configs`, rate limits |
| `send-job-notification` | Job-specific transactional emails | Resend |
| `send-mentorship-notification` | Mentorship transactional emails | Resend |
| `send-resend-email` | Direct Resend email helper | Resend API |
| `send-telegram-notification` | Send Telegram notifications | Telegram Bot API |
| `send-templated-email` | Queue templated email | `email_queue` |
| `send-weekly-digest` | Weekly AI job digest | Groq + Resend |
| `set-role` | Self-service role selection (alumni/student/employer) | `admin_set_user_role` RPC |
| `telegram-bot-webhook` | Link Telegram account via bot token | `telegram_verification_tokens` |
| `tone-rewrite` | AI tone rewrite helper | Groq llama3-70b-8192 |

### Shared utilities
- `supabase/functions/_shared/cors.ts` — CORS headers.
- `supabase/functions/_shared/groqProxy.ts` — Groq proxy / rate limit / PII redaction.

---

## 7. Feature Modules (The Atoms)

### 7.1 Authentication & User Management
- Email/password signup/login, Google OAuth.
- Profile creation with approval workflow.
- Role selection: alumni, student, employer (self-service via `set-role`), admin/super_admin/placement_officer set by admin.
- Account states: pending, approved, rejected, blocked, read-only, deleted.
- Password reset, email verification, security settings.

### 7.2 Jobs Portal
- Job posting (direct or external link) with approval workflow.
- Job search, filters, alerts.
- Applications with resume upload.
- Employer application management (view, filter, sort, status changes, bulk updates).
- Offer letter upload and response tracking.
- AI job-fit scoring and job-post assistant.

### 7.3 Mentorship
- Mentor profile creation and availability.
- Mentorship request / accept / reject workflow.
- 12-week plan / goals / progress tracking.
- Session scheduling UI; Google Calendar + Meet integration (requires OAuth config).
- AI mentor matching.

### 7.4 Events
- Event creation (admin/super_admin) with details, location, capacity.
- RSVP with capacity limits and waitlist.
- Event cancellation with notifications.
- Event feedback and volunteer management.
- Event reminders (cron-driven via `send-event-reminders`).

### 7.5 Groups
- Public/private group creation.
- Join requests / approvals for private groups.
- Group posts, comments, polls.
- Group documents (upload, pin, manage).
- Admin group moderation.

### 7.6 Messaging
- Direct messaging between connections.
- Group messaging within groups.
- Message attachments with private storage.
- Real-time updates via Supabase Realtime.
- Message report moderation.

### 7.7 Directory
- Alumni/student directory with search and filters.
- Profile detail pages.
- Contact permissions and privacy settings.
- Connection requests.

### 7.8 Notifications
- In-app notifications (real-time).
- Per-user notification preferences.
- Multi-channel delivery (email, Telegram, push, WhatsApp, SMS, in-app).
- Notification templates and severity levels (P0–P4).
- Digest accumulation and weekly digest emails.

### 7.9 Admin Console
- User management (approve, block, delete, impersonation tracking).
- Job/event approval workflows.
- Content moderation (groups, messages, posts).
- Analytics dashboard (partially mock data per README).
- Email template manager.
- Payment verification, campaign review, alumni giving verification.
- Support ticket queue.
- Data validation tools, CSV import/export, activity logs.
- Placement admin: companies, drives, eligibility, applicants, interviews, offers, reports, referrals.

### 7.10 Alumni Giving Hub
- Giving campaigns/items.
- Contributions and payment-submitted / admin-verified flow.
- Recurring schedules.
- Leaderboard.
- Admin verification queue.

### 7.11 Placement Module
- Student placement profile, drives list, status.
- Placement officer/admin: company CRUD, drive CRUD, eligibility rules, applicant tracking, interview scheduling, offer management, reports, referral impact.
- Feature-flagged and RLS-gated.

### 7.12 News Module
- News articles and announcements.
- News detail pages.
- Admin news management.
- Comments, view counts, analytics export.

### 7.13 Support / Help
- Support ticket creation and messaging.
- Admin support queue.
- Help center articles.
- Feedback widget.

### 7.14 Privacy & Compliance
- Cookie consent banner.
- GDPR/DPDP data export request (backend RPC exists).
- Account deletion request flow.
- Data sanitization utilities in frontend.
- Audit trails for admin actions and profile approvals.

---

## 8. Auth, Roles & Permissions

### 8.1 Roles

| Role | How assigned | Typical access |
|------|--------------|----------------|
| `alumni` | Self-registration | Jobs, events, directory, mentorship, groups, messaging, giving, news |
| `student` | Self-registration | Same as alumni minus some employer-only features |
| `employer` | Self-registration | Post jobs, manage company, view applications |
| `admin` | Admin invite | Full admin console |
| `super_admin` | Admin invite | Full admin + sensitive operations |
| `placement_officer` | Invite only | Placement admin scoped to companies/drives/applicants |

### 8.2 Permission System (Frontend)

Base permissions per role are defined in `AuthContext`. Routes use `ProtectedRoute` with `requiredPermission` or `allowRoles`.

Examples: `access:dashboard`, `view:jobs`, `post:jobs`, `apply:jobs`, `view:job_applications`, `manage:company_profile`, `access:events`, `view:alumni_directory`, `request:mentorship`, `become:mentor`, `access:groups`, `access:news`, `message:users`, `access:profile_settings`, `access:all`.

### 8.3 Permission System (Backend)

- RLS policies enforce `auth.uid()` checks and role helper functions.
- Service-role key is used only in admin/cron Edge Functions.
- Admin functions verify admin role before invoking Supabase Auth Admin API.

---

## 9. Notifications & Messaging Architecture

```
Trigger (DB insert / Edge Function / Cron)
    ↓
send-external-notification (dispatcher)
    ↓
Feature flag check → User preference check → Rate limit check → Deduplication
    ↓
Channels:
├── in_app → notifications table (real-time to frontend)
├── email → email_queue → email-worker (cron) → Resend/SendGrid/SMTP
├── telegram → send-telegram-notification → Telegram Bot API
├── push → push_mock_outbox (dev) / FCM (planned)
├── whatsapp → whatsapp_mock_outbox (dev)
└── sms → mock/dev
```

- Digest accumulation via `accumulate_notification_digest()`.
- Weekly digest sent by `send-weekly-digest` cron with AI-generated intro.
- Email worker runs every minute, batch size 50, with rate limiting, quiet hours, suppression list, idempotency, and exponential backoff retries.

---

## 10. Storage & File Handling

- **Supabase Storage private buckets:** avatars, resumes, offer letters, group documents, event images, payment proofs, campaign proofs.
- **Signed URLs:** used for private file access.
- **Avatar sources:** `supabase` storage, `oauth`, or `custom_url`.
- **File validation utilities:** `frontend/src/utils/fileValidation.js`.
- **XSS-safe rendering:** DOMPurify for HTML, `escapeHtml` utility.

---

## 11. Testing & QA

### 11.1 Unit Tests
- Jest + React Testing Library.
- Scattered across `src/**/__tests__/`.
- `npm test` (react-scripts test).

### 11.2 E2E Tests
- Playwright 1.60.0.
- Configs: `playwright.config.ts`, `playwright.ci.config.ts`, `playwright.placement-smoke.config.ts`.
- Suites: alumni lifecycle, alumni giving, auth, events, dashboard, directory, groups, jobs, mentorship, messaging, placement, feature flags, help/feedback.
- Seed scripts: `tests/seed/{bootstrapE2EAuthUsers, e2eSeed, e2eCleanup, e2eReset, ...}.ts`.

### 11.3 Accessibility
- `@axe-core/react` and `@axe-core/playwright`.
- Semantic HTML, skip links, ARIA labels, focus management (`useFocusTrap`).
- A11y regression test via `test:a11y`.

### 11.4 Performance
- k6 scripts: smoke, load, stress, soak, spike, RPC performance, job application flow.
- Performance thresholds: p(95) < 500ms for smoke/load.

---

## 12. CI/CD, Deployment & DevOps

### 12.1 GitHub Actions Workflows

| Workflow | Triggers | Purpose |
|----------|----------|---------|
| `ci.yml` | Push to main/develop/feat/fix, PR to main/develop | Lint, build, unit tests, E2E smoke, security scan |
| `release.yml` | Push to main, tags `v*` | Pre-deploy validation gate |
| `e2e-tests.yml` | PR, push to main, manual | Full E2E suite |
| `e2e-daily-tests.yml` | Cron 02:00 daily, manual | Daily comprehensive E2E with DB seeding |
| `e2e-smoke-scheduled.yml` | Cron 03:00 daily, manual | Pre-demo smoke tests |
| `performance.yml` | Push/PR, cron, manual | k6 performance tests |

### 12.2 Deployment

- **Frontend:** Vercel via GitHub integration; `vercel.json` defines install/build/output, SPA rewrite, security headers, and env secrets.
- **Backend:** Supabase project; Edge Functions deployed via Supabase CLI; migrations applied via MCP `execute_sql` while `supabase db push` is blocked.
- **Landing page:** Separate Next.js app in `/landing-page/`.

### 12.3 Secrets (Names Only)

- `REACT_APP_SUPABASE_URL`, `REACT_APP_SUPABASE_ANON_KEY`, `REACT_APP_SUPABASE_KEY` (CI/Vercel).
- E2E secrets: `E2E_BASE_URL`, `E2E_SUPABASE_URL`, `E2E_SUPABASE_ANON_KEY`, `E2E_SUPABASE_SERVICE_ROLE_KEY`, role-specific test emails/passwords.
- Performance secrets: `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
- Edge Function envs: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `GROQ_API_KEY`, `RESEND_API_KEY`, `TELEGRAM_BOT_TOKEN`, `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `CRON_SECRET`, `BASE_URL`.

---

## 13. Documentation, FADOS & Governance

### 13.1 FADOS V4 Prompt Library

**Location:** `prompts/FADOS_V4/`

Core files: `00_FADOS_CORE_CONTRACT.md`, `FADOS_QUICK_START_5MIN.md`, `15_FADOS_50_OS_COMPLETE.md`, `08_CODE_VALIDATION_MASTER.md`, `16_VALIDATION_GATE_HANDOFF_PROTOCOL.md`, `17_DEEP_SECURITY_DEBUG_PLAYBOOK.md`, `19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md`, `README_FOR_ASHWIN.md`.

Master files 01-13 cover founder leadership, product design, architecture, sales, financial ops, legal, specialist personas, code validation, operational strategy, handover, email, credibility, reference utilities. Advanced files 14-24 cover MCP wiring, 50-OS library, validation gates, security debug, context memory, data privacy, prompt compiler, version governance, context budgeting, MCP examples, persona activation limits.

### 13.2 PROJECT Documentation Index

**Location:** `prompts/PROJECT/INDEX.md` — master index of 583 files covering every module, audit report, FADOS artifact, and run manifest.

### 13.3 Governance Docs

- `docs/governance/DB_CHANGE_APPROVAL_GATE.md` — 9-stage DB change lifecycle.
- `docs/governance/DB_TARGET_REGISTRY.md` — database target registry.
- `docs/governance/DEPLOYMENT_FREEZE_POLICY.md` — deployment freeze policy.
- `docs/uat/FOUNDER_FULL_APP_MANUAL_UAT_SCRIPT_2026_06_27.md` — manual UAT script.
- `docs/POST_LAUNCH_ROADMAP.md`, `docs/RESEND_EMAIL_TESTING.md`, `docs/RUNBOOK_BACKUP_RESTORE.md`, `docs/RUNBOOK_ROLLBACK.md`, `docs/SENTRY_DSN_SETUP.md`, `docs/UPTIME_MONITORING_SETUP.md`.

### 13.4 Priority Reports (P1–P5)

25 root-level reports document closures, audits, triage, and verdicts for E2E failures, XSS/SQLi surfaces, notification delivery, payment integrity, analytics integrity, a11y, lint, digest bugs, Telegram fallback, migration safety, commit gates, regression gates, and sales demo technical closure.

### 13.5 Automation / Control Tower

**Location:** `automation/claude-devin-control/`

Files: `APPROVALS.md`, `LOCK.md`, `QUEUE.md`, `PROMPT_BANK.md`, `MCP_SOURCE_OF_TRUTH.md`, `HISTORY.md`, `STATE.md`, `RUNBOOK.md`, `SAFETY_GATES.md`, `WATCHDOG.md`, `SESSION_REGISTRY.md`, `DEVIN_SESSION_TEMPLATE.md`, `REPORT_TEMPLATE.md`.

Current mode: **LOCAL IDE** with local Devin CLI. Standing rules: no push without approval, no production DB mutation without approval, default model `kimi-k2.7`.

---

## 14. Scripts & Automation

### 14.1 Root Scripts (`scripts/`)

| Script | Purpose |
|--------|---------|
| `devin-crash-fix.sh` | Archive oversized Devin chat files |
| `lib/e2e-guards.js` | E2E safety guards (dry-run default, blocks prod URLs) |
| `production_wipe_keep_admin_v5.sql` | Production data wipe preserving admins |
| `seed-dashboard-stage2-fixtures.js` | Seed dashboard fixtures |
| `seed-local-canonical-accounts.js` | Seed canonical E2E accounts |
| `seed-mentorship-e2e.js` | Seed mentorship E2E data |
| `seed-test-data.js` | Seed founder UAT data |
| `setup-placement-officer.js` | Initialize placement officer role |

### 14.2 UAT Scripts (`scripts/uat/`)

SQL seed/reset scripts and mock assets (avatars, logos, event/group covers, resumes, offer letters, payment/campaign proofs).

### 14.3 Frontend Scripts (`frontend/scripts/`)

- `create-production-event.ts` — Playwright-based event creator.
- `upload-sentry-sourcemaps.js` — Sentry source map upload.

---

## 15. Security, Privacy & Compliance

### 15.1 Defensive Measures in Code

- RLS on all user-facing tables.
- Role-based route guards in frontend.
- PII redaction before AI calls (`_shared/groqProxy.ts`, redaction utilities).
- Input sanitization with DOMPurify and `escapeHtml`.
- File validation before upload.
- Idempotency keys in email queue and notification delivery log.
- Rate limiting on AI functions, emails, Telegram, and notifications.
- Quiet hours for email delivery.
- Suppression list for emails.
- Security headers in Vercel config.

### 15.2 Secrets & Env Handling

- Env files are `.gitignore`d.
- `.devin/config.json` and `.claude/settings.json` forbid reading `.env*`, writing env files, and running production deployment commands without approval.
- No hardcoded secrets should be committed; CI runs a grep check for common patterns.

### 15.3 Compliance Features

- GDPR/DPDP: `account_deletion_requests`, data export RPC, privacy settings, consent audit tables.
- Cookie consent banner (`CookieConsentBanner`).
- Audit trails: `activity_events`, `admin_actions`, `profile_approval_audit`, `admin_deletion_audit_log`, `admin_impersonation_sessions`.

---

## 16. Current Status, Gaps & Next Actions

### 16.1 Production-Ready Core (per README)

- Auth, user management, approval/block workflows.
- Jobs, mentorship, events, groups, messaging, directory, admin, notifications, data export/import.

### 16.2 Configuration-Required Features

- Email delivery (SendGrid/SMTP/Resend config in Supabase).
- Job alert emails.
- Event reminder emails.
- Google Calendar / Google Meet OAuth.
- AI job suggestions (Groq API key).

### 16.3 In Development / Partial

- Offer letters: backend complete, candidate accept/decline UI missing.
- Email templates: backend complete, admin UI in development.
- Analytics dashboard: dashboard exists, some metrics mock.
- GDPR/DPDP: export backend complete, user-facing UI in development; deletion workflow missing.
- Mentorship advanced: session history calendar, progress/notes/goals tracking.

### 16.4 Known Operational Constraints

- `supabase db push` is blocked by migration history mismatch; use MCP `execute_sql` or resolve via staging branch.
- Some advanced features require external provider configuration before runtime proof.
- `.fados_artifacts/` directory may need to be created for future reports.

### 16.5 Recommended Next Actions

1. Resolve Supabase migration history (staging branch + baseline pull + test reset).
2. Complete candidate offer-letter UI and connect to existing backend.
3. Replace analytics mock data with real RPC-driven metrics.
4. Configure and verify email provider + cron worker.
5. Complete GDPR user-facing export/deletion UI and retention policies.
6. Add staging deployment workflow to CI/CD.
7. Standardize and run the full E2E suite against a seeded environment to validate the atlas above.

---

## 17. Handoff & Rollback Notes

- **Handoff packet:** this APP_ATLAS.md plus the existing `P1_FINAL_CLAIMSAFETY_VERDICT.md`, `P5_FINAL_REGRESSION_GATE_REPORT.md`, `P5_MIGRATION_SAFETY_AUDIT.md`, and `docs/governance/DB_CHANGE_APPROVAL_GATE.md`.
- **Rollback strategy:** migrations include rollback files under `supabase/migrations/rollback/`; runbooks exist at `docs/RUNBOOK_ROLLBACK.md` and `docs/RUNBOOK_BACKUP_RESTORE.md`.
- **No code was edited** in producing this document.

---

## 18. ClaimSafety Checkpoint

| Category | Assessment |
|----------|------------|
| **Proven** | Repo structure, package dependencies, route tree, role definitions, table names, Edge Function names, migration file names, CI workflow file names and jobs, FADOS file inventory. |
| **Assumed** | Exact runtime behavior of all 100+ RPCs and 100+ RLS policies; full list of columns for every table; whether every feature flag is wired end-to-end in production. |
| **Unknown** | Live Supabase project state, actual applied migration status, current env/secret values, runtime performance baselines, exact E2E pass/fail counts today. |
| **Contradicted** | README claims 72% completion and “production-ready core”; `Demo_Sale_Production_ready_document.md` says 72/100 readiness score and **NOT** 100% production-ready. These are context-dependent (core vs. market readiness). |
| **Not tested** | No lint, build, or E2E was executed during this documentation pass. |
| **Blocked** | No blockers for this documentation task; no live DB or deployment access was attempted. |

**Allowed claim:** This document maps the files, layers, and components that exist in the repository as of the current branch, based on direct file inspection and subagent discovery.

**Forbidden claim:** The app is fully functional, secure, production-ready, or enterprise-ready without executing the verification steps in the P1–P5 reports and CI/CD pipeline.

**Next action:** Review this APP_ATLAS.md for accuracy, then run `cd frontend && npm run build` and selected Playwright E2E tests to verify the mapped surface behaves as documented.

**Gate tag:** `STAGE-SAFE` for documentation; `STAGE-HOLD` for production-readiness claims pending verification.
