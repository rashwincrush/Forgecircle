# APP_AUDIT_01_SOURCE_OF_TRUTH_BASELINE.md

**Generated:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** b6f2eb4  
**Auditor:** Devin (Automated)  

---

## 1. GIT BASELINE

| Property | Value | Evidence |
|---|---|---|
| Current Branch | `audit/existing-feature-db-gap-fixes-2025-06-07` | `git branch --show-current` |
| Latest Commit | `b6f2eb4` | `git rev-parse HEAD` |
| Commit Message | `fix: P4.9 Public Sales Demo Readiness — all tasks complete` | `git log --oneline -1` |
| Working Tree | Clean | `git status` |
| Base Branch | `main` | `git branch` |
| Recent History | P4 closeout (demo readiness, launch checklist, monitoring, audit logging, public form protection, historical data review, performance tests) | `git log --oneline -10` |

---

## 2. TECH STACK

| Layer | Technology | Evidence |
|---|---|---|
| Frontend Framework | React 18.3.1 (CRA-based) | `frontend/package.json` |
| UI Library | MUI 5.18.0, Radix UI, Tailwind CSS 3.4.17 | `frontend/package.json` |
| Routing | React Router DOM 7.5.1 | `frontend/package.json` |
| State Management | React Query (TanStack) 5.80.7 | `frontend/package.json` |
| Backend/DB | Supabase (PostgreSQL 17.6.1.104) | `AUDIT_00_REPOSITORY_INVENTORY.md` + MCP `list_tables` |
| Auth | Supabase Auth (JWT) | `frontend/src/lib/supabaseClient.js` |
| Storage | Supabase Storage | Multiple `storage.from()` references |
| Edge Functions | Supabase Edge Functions (Deno) | `supabase/functions/` (18 functions) |
| Deployment | Vercel | `frontend/vercel.json`, `vercel.json` |
| Analytics | Vercel Analytics, Speed Insights, Sentry | `frontend/package.json` |
| E2E Tests | Playwright 1.60.0 | `frontend/package.json` |
| Load Tests | k6, Locust | `k6/`, `.tours/locustfile_tour.py` |
| Package Manager | npm | `frontend/package-lock.json` |

---

## 3. SUPABASE DATABASE BASELINE

### 3.1 Project Configuration

| Property | Value | Evidence |
|---|---|---|
| Project URL | `https://sjksibkuxvduuuvakwqx.supabase.co` | MCP `get_project_url` |
| Migrations | 131 files in `supabase/migrations/` | `find supabase/migrations` |
| Applied Migrations | 200+ (includes Supabase-initiated baseline) | MCP `list_migrations` |
| Edge Functions | 18 | `find supabase/functions -maxdepth 1 -type d` |
| RLS Status | All listed tables have RLS enabled | MCP `list_tables` |

### 3.2 Table Inventory (Public Schema)

Total tables with data: 183 rows in `profiles`, 618 rows in `notifications`, 794 rows in `activity_events`, etc. Full list of 100+ tables verified via MCP `list_tables`.

Key tables by feature:

| Feature | Tables | Row Count (approx) |
|---|---|---|
| Auth/Users | `profiles`, `user_roles`, `roles`, `permissions`, `role_permissions` | 183 + 159 + 11 + 16 + 53 |
| Jobs | `jobs`, `job_applications`, `job_bookmarks`, `job_alerts`, `companies`, `offer_letters` | 26 + 40 + 0 + 6 + 7 + 0 |
| Mentorship | `mentors`, `mentorship_requests`, `mentorship_relationships`, `mentorship_sessions` | 5 + 2 + 1 + 0 |
| Events | `events`, `event_rsvps`, `event_attendees`, `event_feedback` | 1 + 0 + 0 + 0 |
| Groups | `groups`, `group_members`, `group_posts`, `group_comments`, `group_memberships` | 6 + 5 + 2 + 2 + 0 |
| Messaging | `dm_threads`, `dm_messages`, `dm_participants`, `conversations`, `messages`, `conversation_participants` | 17 + 2 + 34 + 1 + 0 + 2 |
| Notifications | `notifications`, `notification_preferences`, `notification_events`, `notification_audit` | 618 + 0 + 0 + 128 |
| Admin/Audit | `admin_actions`, `activity_events`, `activity_log`, `user_activity_logs`, `profile_approval_log`, `profile_approval_audit` | 222 + 794 + 182 + 509 + 118 + 12 |
| Content | `content_approvals`, `content_moderation` | 0 + 0 |
| Email | `email_templates` (via RPC), `email_queue` | Not directly visible in list; accessed via RPC |
| GDPR/Exports | `user_data_exports` | 0 |

### 3.3 Storage Buckets

| Bucket | Usage | Evidence |
|---|---|---|
| `avatars` | User profile avatars | `frontend/src/services/avatar.js` |
| `resumes` | Job application resumes | `frontend/src/components/Jobs/JobApplyForm.js` |
| `offer-letters` | Employer offer letters (private) | `frontend/src/components/Jobs/ManageJobApplications.js` |
| `event_images` | Event cover photos | `frontend/src/shared/utils/saveEventImage.js` |
| `group_avatars` | Group profile images | `frontend/src/components/Groups/GroupDetail.js` |
| `message_attachments` | Chat attachments | Migration `20260503_create_message_attachments_bucket.sql` |

### 3.4 Edge Functions (18 total)

| Function | Purpose |
|---|---|
| `admin-invite-user` | Admin user invitation |
| `ai-job-post-assistant` | AI-powered job posting suggestions |
| `check-job-fit` | Job-applicant fit scoring |
| `configure-smtp` | SMTP configuration |
| `email-unsubscribe` | Email unsubscribe handling |
| `email-webhook` | Email webhook receiver |
| `email-worker` | Background email processing |
| `generate-profile` | AI profile generation |
| `google-calendar-integration` | Calendar event creation |
| `graduation-transition-agent` | Graduate-to-alumni transition |
| `send-event-broadcast` | Event broadcast emails |
| `send-event-reminders` | Event reminder emails |
| `send-job-notification` | Job notification emails |
| `send-mentorship-notification` | Mentorship notification emails |
| `send-resend-email` | Resend email provider integration |
| `send-weekly-digest` | Weekly digest emails |
| `set-role` | Role assignment logic |

---

## 4. FRONTEND BASELINE

### 4.1 Code Volume

| Metric | Count |
|---|---|
| Total `.js` / `.jsx` / `.ts` / `.tsx` / `.sql` files | 926 |
| Supabase client references (`supabase.from`, `.rpc`, `.channel`, `storage.from`, `functions.invoke`) | 379 |
| RPC functions called from frontend | 227 unique |

### 4.2 Route Map (from `App.js`)

| Category | Routes |
|---|---|
| Auth | `/login`, `/register`, `/forgot-password`, `/update-password`, `/verify-email`, `/pending-approval`, `/rejection`, `/complete-profile` |
| Profile | `/profile`, `/profile/security`, `/profile/:userId`, `/settings/notifications` |
| Dashboard | `/dashboard` |
| Directory | `/directory`, `/directory/:id`, `/directory-actions` |
| Jobs | `/jobs`, `/jobs/:id`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/create`, `/jobs/alerts`, `/jobs/applications`, `/jobs/:jobId/apply`, `/jobs/:jobId/application-success`, `/jobs/:id/edit`, `/jobs/edit/:id`, `/jobs/:jobId/manage`, `/jobs/:id/applications`, `/my-applications`, `/jobs/:jobId/applicants/:id` |
| Events | `/events/*`, `/events/my-registrations`, `/events/edit/:id`, `/events/create`, `/events/new`, `/events/:id/feedback`, `/admin/events/:id/feedback`, `/admin/events/moderation` |
| Mentorship | `/mentorship`, `/mentorship/info`, `/mentorship/find`, `/mentorship/my-requests`, `/mentorship/requests-to-me`, `/mentorship/requests`, `/mentorship/me`, `/mentorship/my-mentorships`, `/mentorship/schedule`, `/mentorship/schedule/:requestId`, `/mentorship/calendar` |
| Groups | `/groups`, `/groups/:id`, `/groups/create`, `/groups/:id/manage` |
| Messaging | `/messages`, `/messages/:threadId` |
| Admin | `/admin/users`, `/admin/content-approval`, `/admin/settings`, `/admin/email-templates`, `/admin/analytics` |
| Company | `/companies/:id`, `/company/edit` |
| Static | `/terms-of-service`, `/privacy-policy`, `/help`, `/contact` |

### 4.3 Role System

```javascript
// frontend/src/utils/roles.js
const ROLES = ['alumni', 'student', 'employer', 'admin', 'super_admin'];
```

| Role | Label | Can be set by |
|---|---|---|
| `student` | Student | Registration, Admin |
| `alumni` | Alumni | Registration, Admin, Graduation Transition |
| `employer` | Employer | Registration, Admin |
| `admin` | Admin | Admin, Super Admin |
| `super_admin` | Super Admin | Super Admin only |

### 4.4 Environment Variables Referenced

| Variable | Purpose | Status |
|---|---|---|
| `REACT_APP_SUPABASE_URL` | Supabase project URL | Required |
| `REACT_APP_SUPABASE_KEY` | Supabase anon key | Required |
| `REACT_APP_GROQ_API_KEY` | AI provider API key | **CONFIGURATION_PENDING** (frontend service comments say direct calls removed) |
| `REACT_APP_SENTRY_DSN` | Error tracking | Configured |
| `REACT_APP_SENTRY_ENVIRONMENT` | Sentry environment | Configured |
| `REACT_APP_SENTRY_TRACES_SAMPLE_RATE` | Sentry sampling | Configured |
| `REACT_APP_SENTRY_ENABLED_IN_DEV` | Sentry dev mode | Configured |
| `REACT_APP_APP_VERSION` | App version display | Configured |

---

## 5. TEST INFRASTRUCTURE BASELINE

### 5.1 Test Files

| Category | Count | Examples |
|---|---|---|
| E2E Spec Files | 56 | `auth.spec.ts`, `rbac_tests.spec.ts`, `rls_tests.spec.ts`, `sales-demo-smoke.spec.ts`, lifecycle specs |
| Test Fixtures | 9 | `auth.ts`, `golden-users.ts`, `multiRoleAuth.ts`, `routes.ts`, `supabase-test-client.ts` |
| Test Pages (POM) | 9 | `LoginPage.ts`, `JobsPage.ts`, `DirectoryPage.ts`, etc. |
| Seed Scripts | 8 | `e2eSeed.ts`, `e2eCleanup.ts`, `e2eReset.ts`, `bootstrapE2EAuthUsers.ts`, etc. |
| Test Utilities | 8 | `loginHelper.ts`, `accessibility.ts`, `assertions.ts`, `screenshots.ts` |
| Unit/Smoke Tests | 4 | `Avatar.test.jsx`, `Onboarding.smoke.test.js`, `regression.test.jsx` |

### 5.2 CI/CD Configuration

| Workflow | File | Trigger |
|---|---|---|
| E2E Tests (PR + push) | `.github/workflows/e2e-tests.yml` | PR to main/develop, push to main |
| E2E Daily Tests | `.github/workflows/e2e-daily-tests.yml` | Cron at 2 AM UTC + manual |
| E2E Smoke Scheduled | `.github/workflows/e2e-smoke-scheduled.yml` | Scheduled |
| Performance Tests | `.github/workflows/performance.yml` | Manual / scheduled |

### 5.3 E2E Test Roles Configured

All 5 roles + pending + rejected have dedicated test accounts:
- `E2E_STUDENT_EMAIL`
- `E2E_ALUMNI_EMAIL`
- `E2E_EMPLOYER_EMAIL`
- `E2E_ADMIN_EMAIL`
- `E2E_SUPER_ADMIN_EMAIL`
- `E2E_PENDING_EMAIL`
- `E2E_REJECTED_EMAIL`

---

## 6. AI INTEGRATION BASELINE

| Integration | Status | Evidence |
|---|---|---|
| Groq AI (job posting suggestions) | **CONFIGURATION_PENDING** / **DISABLED_BY_CODE** | `frontend/src/services/groqService.js` — all direct calls removed, returns safe fallbacks |
| Groq AI (job alert suggestions) | **CONFIGURATION_PENDING** / **DISABLED_BY_CODE** | Same as above |
| Groq AI (profile completion) | **CONFIGURATION_PENDING** / **DISABLED_BY_CODE** | Same as above |
| Groq AI (mentor matching) | **CONFIGURATION_PENDING** / **DISABLED_BY_CODE** | Same as above |
| Groq AI (analytics narrative) | **CONFIGURATION_PENDING** / **DISABLED_BY_CODE** | Same as above |
| AI Job Post Assistant Edge Function | Exists | `supabase/functions/ai-job-post-assistant` |
| Check Job Fit Edge Function | Exists | `supabase/functions/check-job-fit` |
| Generate Profile Edge Function | Exists | `supabase/functions/generate-profile` |
| AI Usage Logs Table | Exists | `20260525_create_ai_usage_logs.sql` |

**Key Finding:** The frontend `groqService.js` explicitly states that direct Groq API calls have been removed for security. AI features are either edge-function-based or disabled pending API key configuration.

---

## 7. SECURITY / RLS BASELINE

### 7.1 RLS Policy Count

Estimated 300+ RLS policies across 100+ tables (based on migration history naming patterns: `*_rls_*`, `harden_*`, `fix_*_rls_*`). Every table returned by `list_tables` has `rls_enabled: true`.

### 7.2 Security Features Verified

| Feature | Status | Evidence |
|---|---|---|
| RLS enabled on all tables | **YES** | MCP `list_tables` — every table shows `rls_enabled: true` |
| Row-level security policies | Extensive | 100+ migrations referencing RLS hardening |
| Admin approval workflow | **YES** | `profile_approval_log` (118 rows), `profile_approval_audit` (12 rows) |
| User blocking | **YES** | Migration `20260610_restore_user_block_with_auth.sql` |
| Audit logging | **YES** | `activity_events` (794 rows), `admin_actions` (222 rows) |
| Rate limiting | **YES** | `user_rate_limits`, `group_rate_limits` tables |
| Content moderation queue | **YES** | `content_approvals`, `content_moderation` tables |
| Security questions | **YES** | `security_questions`, `security_question_attempts` tables |
| Admin impersonation tracking | **YES** | `admin_impersonation_sessions` table |
| Data validation runs | **YES** | `data_validation_runs` table |
| GDPR data exports | **YES** | `user_data_exports` table |

---

## 8. CONFIDENCE & RISK SUMMARY

| Area | Confidence | Open Risk |
|---|---|---|
| Git baseline | **HIGH** | Clean working tree, verified |
| Tech stack | **HIGH** | Package.json confirms all dependencies |
| Database schema | **HIGH** | MCP `list_tables` verified 100+ tables with RLS |
| Frontend routes | **HIGH** | `App.js` grep extracted all routes |
| Role system | **HIGH** | `roles.js` single source of truth |
| Edge functions | **HIGH** | Filesystem listing confirms 18 functions |
| Test infrastructure | **HIGH** | 89 test files, CI/CD workflows present |
| AI integrations | **MEDIUM** | Groq API key missing; frontend service disabled direct calls |
| Email delivery | **MEDIUM** | SMTP/Resend configuration status unknown without env inspection |
| Vercel deployment health | **UNVERIFIED_BY_TOOL_LIMITATION** | No Vercel MCP; cannot verify live deployment |
| Sentry error tracking | **UNVERIFIED_BY_TOOL_LIMITATION** | No Sentry MCP; cannot verify error rates |
| E2E test pass rate | **UNVERIFIED** | Test files exist but last run results not inspected |

---

## 9. COMMANDS / QUERIES USED

| Evidence | Command/Query | Result |
|---|---|---|
| Branch/commit | `git status; git branch --show-current; git rev-parse HEAD` | `audit/existing-feature-db-gap-fixes-2025-06-07`, `b6f2eb4`, clean |
| File count | `find . -type f \( -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" -o -name "*.sql" \) \| wc -l` | 926 |
| Supabase references | `grep -R "supabase.from\|\.rpc(\|\.channel(\|storage.from\|functions.invoke" frontend/src/ \| wc -l` | 379 |
| RPC count | `grep -R "\.rpc(" frontend/src/ --include="*.js" --include="*.jsx" \| sed 's/.*\.rpc("\([^"]*\)".*/\1/' \| sort -u \| wc -l` | 227 |
| Role constants | `cat frontend/src/utils/roles.js` | 5 roles defined |
| Env vars | `grep -R "REACT_APP_" frontend/src/ \| sed ... \| sort -u` | 9 env vars |
| Tables | MCP `list_tables` schemas=["public"] verbose=false | 100+ tables, all RLS enabled |
| Migrations | MCP `list_migrations` | 200+ applied migrations |
| Project URL | MCP `get_project_url` | `https://sjksibkuxvduuuvakwqx.supabase.co` |
| Route map | `grep -E "<Route\|path=" App.js` | 60+ routes |
| Storage buckets | `grep -R "storage.from" frontend/src/` | 5+ buckets |
| Test files | `find frontend/tests -type f \| grep -E "\.(ts\|tsx\|js\|jsx)$" \| wc -l` | 89 |
