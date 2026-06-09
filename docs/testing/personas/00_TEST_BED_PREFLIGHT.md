# Test Bed Preflight — Persona UAT Foundation

**Generated:** 2026-06-09  
**Branch:** `test/aggressive-persona-page-audit-20260609`  
**Persona:** DebugDeep + QAEngineer + DatabaseRLS + SecurityAudit  
**Mode:** Discovery Only — no edits, no seeds, no DB writes.

---

## 1. Repo & Branch Confirmation

| Check | Result |
|-------|--------|
| Canonical repo path | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` |
| Current branch | `test/aggressive-persona-page-audit-20260609` |
| Created from | `fix/github-actions-e2e-secrets-guard-20260609` |
| Git status | Clean working tree, nothing to commit |

---

## 2. Environment Safety

| Check | Result |
|-------|--------|
| `.env` files tracked in git | **NO** — safe |
| `.env.example` files tracked | **YES** — `frontend/.env.example`, `landing-page/.env.example` |
| Local `.env` present | `frontend/.env` exists locally (untracked) |
| Secrets in source | None observed in tracked files |
| `node_modules` tracked | No |

**Observation:** Local dev environment appears configured. No secrets committed.

---

## 3. App Structure Overview

### 3.1 Projects

| Project | Framework | Purpose |
|---------|-----------|---------|
| `frontend/` | React (CRA) + React Router | Main SPA — alumni platform |
| `landing-page/` | Next.js 16 + React 19 | Marketing site + public login page |
| `supabase/` | Supabase CLI | Functions, migrations, types |
| `k6/` | k6 | Performance tests |

### 3.2 Frontend Auth Architecture

- **Provider:** Supabase Auth (`@supabase/supabase-js`)
- **Methods:** Email/password, Google OAuth, LinkedIn OAuth, 2FA/TOTP
- **Context:** `AuthContext.js` manages user, profile, session, loading, rejection status, approval flags
- **Guard:** `ProtectedRoute.js` — supports `requiredPermission`, `isSuperAdminOnly`, `requireAdmin`, `allowRoles`, `requireVerifiedEmail`
- **Admin Gate:** `AdminGate.js` — redirects non-admin to `/`
- **Approval States:** `pending`, `approved`, `rejected`
- **Read-only/Banner States:** `isReadOnlyAccount`, `isBlocked`

### 3.3 Roles (Runtime SSOT)

Source: `frontend/src/lib/roles.js` / `constants/roles.js`

- `alumni`
- `student`
- `employer`
- `admin`
- `super_admin`

### 3.4 Permissions (Derived)

Source: `AuthContext.js` — `BASE_PERMISSIONS` + `derivePermissions(role, approvalFlags, isReadOnlyAccount)`

| Role | Base Permissions |
|------|------------------|
| `alumni` | dashboard, jobs view/apply, events, directory, mentorship, groups, news, messaging, profile settings |
| `student` | dashboard, jobs view/apply, events, directory, mentorship request, groups, news, messaging, profile settings |
| `employer` | dashboard, jobs view/post/manage, company profile, events, news, messaging, profile settings |
| `admin` | `access:all`, events:create |
| `super_admin` | `access:all`, events:create, view:feedback_reports |

**Pending logic:** Pending users get read-only access to dashboard, profile settings, jobs (view), events, directory. Rejected users get empty permissions and are redirected to `/rejection`.

---

## 4. Routes Discovered

### 4.1 Public / Unauthenticated Routes

Accessible when `user === null`:

- `/` → HomePage
- `/home` → HomePage
- `/login` → Login
- `/register` → EnhancedRegister
- `/forgot-password` → ForgotPassword
- `/verify-email` → VerifyEmailPage
- `/update-password` → UpdatePassword
- `/auth/callback` → AuthCallback
- `/terms-of-service` → TermsOfService
- `/privacy-policy` → PrivacyPolicy
- `/help` → HelpCenter
- `/contact` → ContactUs
- `/pricing` → PricingPage
- `/plan-upgrade` → PlanUpgradePage

Redirects for unauthenticated:
- `/directory`, `/events`, `/events/*`, `/jobs`, `/mentorship`, `/groups`, `/messages`, `/notifications`, `/news`, `/profile/*` → `/login`

### 4.2 Protected Routes (Authenticated)

| Route | Required Permission / Allowed Roles | Notes |
|-------|-----------------------------------|-------|
| `/dashboard` | `access:dashboard` | Admin/Super Admin → AdminDashboard; others → AlumniDashboard |
| `/profile` | `access:profile_settings` | Profile page |
| `/profile/security` | `access:profile_settings` | Security settings |
| `/settings/notifications` | `access:profile_settings` | Notification settings |
| `/complete-profile` | none (protected by auth presence) | Profile completion wizard |
| `/directory` | `view:alumni_directory` | student, alumni, admin, super_admin only |
| `/directory/:id` | `view:alumni_directory` | Alumni profile detail |
| `/events` | `access:events` | Events list |
| `/events/my-registrations` | `access:events` | My RSVPs |
| `/events/edit/:id` | `events:create` | alumni, admin, super_admin |
| `/events/create` | `events:create` | alumni, admin, super_admin |
| `/events/:id/feedback` | `access:events` | Event feedback |
| `/jobs` | `view:jobs` | Job listings |
| `/jobs/alerts` | `view:jobs` | Job alerts |
| `/jobs/post` | `post:jobs` | employer, alumni |
| `/jobs/post/select` | `post:jobs` | employer, alumni |
| `/jobs/post/link` | `post:jobs` | employer, alumni |
| `/jobs/applications` | `view:job_applications` | employer, admin, super_admin |
| `/jobs/:id` | `view:jobs` | Job detail |
| `/jobs/:id/edit` | `post:jobs` | employer, alumni, admin, super_admin |
| `/jobs/:jobId/manage` | `view:job_applications` | employer, admin, super_admin |
| `/my-applications` | `apply:jobs` | Job seeker application status |
| `/mentorship` | `request:mentorship` | student, alumni, admin, super_admin; employers redirected to `/jobs` |
| `/mentorship/info` | `request:mentorship` | same restrictions |
| `/mentorship/mentor/:id` | `view:alumni_directory` | same restrictions |
| `/groups/*` | `access:groups` | student, alumni, admin, super_admin; employers redirected to `/events` |
| `/groups/:id/manage` | `access:groups` + group admin | alumni, admin, super_admin |
| `/messages` | `message:users` | Messaging system |
| `/notifications` | none (protected by auth presence) | Notifications page |
| `/news` | `access:news` | News feed |
| `/profile/:userId` | `view:alumni_directory` | Public user profile |
| `/companies/:id` | none (public) | Public company profile |
| `/company/edit` | `manage:company_profile` | Edit company profile |

### 4.3 Admin Routes

All require `allowRoles: ['admin', 'super_admin']` + `requiredPermission: "access:all"` unless noted:

| Route | Component | Super Admin Only? |
|-------|-----------|-------------------|
| `/admin/analytics` | Analytics | No |
| `/admin/users` | AdminUsersPage | No |
| `/admin/activity-logs` | ActivityLogs | No |
| `/admin/settings` | AdminSettings | No |
| `/admin/csv` | CSVImportExport | No |
| `/admin/data-tools` | DataTools | No |
| `/admin/events/:id/feedback` | EventFeedbackReport | No |
| `/admin/mentor-approvals` | AdminMentorApprovals | No |
| `/admin/verify` | DataVerificationDashboard | No |
| `/admin/groups` | AdminGroupsPage | No |
| `/admin/email-templates` | EmailTemplateManager | No |
| `/admin/email-templates/new` | EmailTemplateEditor | No |
| `/admin/email-templates/:id` | EmailTemplateEditor | No |
| `/admin/insights` | AdminNarrativeCard | No |
| `/admin/news` | AdminNewsPage | No |
| `/admin/feedback` | FeedbackReport | **YES** (`view:feedback_reports`) |

### 4.4 Special State Routes

| Route | Purpose |
|-------|---------|
| `/rejection` | RejectionPage — rejected users are auto-redirected here |
| `/pending-approval` | PendingApprovalPage — pending users land here post-login |
| `/access-denied` | AccessDenied — permission failure fallback |

---

## 5. Storage Usage

Supabase Storage buckets referenced:

| Bucket | Usage |
|--------|-------|
| `avatars` | User profile photos (`services/avatar.js`) |
| `resumes` | Resume/CV uploads (`ResumeUploadForm.js`, `ProfileResume.js`, `ApplyDialog.jsx`) |
| `job-attachments` | Job posting attachments (`PostJob.js`, `EditJob.js`) |
| `event-images` | Event cover images (`EditEvent.js`, `CreateEvent.js`, `saveEventImage.js`) |
| `group-resources` | Group file uploads (`GroupDetail.js`, `GroupResourcesTab.jsx`, `CreateGroup.js`) |
| `chat-attachments` | DM file uploads (`ChatWindow.js`) |
| `company-logos` | Company branding (`EditCompanyProfile.js`) |
| `feedback-images` | Feedback widget uploads (`FeedbackWidget.js`) |

---

## 6. Notification / Email Usage

| System | Files | Notes |
|--------|-------|-------|
| In-app notifications | `api/notifications.js`, `api/notifications.ts`, `NotificationsPage.js` | RLS-enforced (`recipient_id = auth.uid()`) |
| Toast | `react-hot-toast` | Used throughout for success/error UX |
| Email templates | `api/emailTemplates.js`, `EmailTemplateManager.jsx`, `EmailTemplateEditor.jsx` | Admin-only CRUD |

---

## 7. Supabase Client & RLS Observations

- Client initialized in `frontend/src/utils/supabase.js` with `autoRefreshToken`, `persistSession`, `detectSessionInUrl`
- Singleton pattern with `window.__sb__` to survive HMR/rehydration
- Realtime channels managed via global registry (`window.__sb_channels__`)
- `schema.sql` contains extensive RLS policies using:
  - `auth.uid()` for user-scoped rows
  - `get_my_role()`, `is_site_admin()`, `app_is_admin()` for admin checks
  - `fc_is_fully_approved` concept for approval-gating
  - `service_role` bypass for system/edge functions
- Frontend `AuthContext` mirrors backend approval logic (`derivePermissions`) but does not replace RLS; it is a UX convenience layer.

---

## 8. Safety Observations

| Observation | Risk Level | Note |
|-------------|------------|------|
| No `.env` tracked | **Safe** | `.env.example` only |
| `frontend/.env` exists locally | **Low** | Normal for local dev; do not commit |
| Clean working tree | **Safe** | No accidental commits of dev artifacts |
| `schema.sql` at root | **Low** | Contains policy definitions but no data; safe |
| No seed scripts executed yet | **Safe** | No test data injected |
| No DB writes performed | **Safe** | Discovery mode only |
| `build/` and `.next/` present | **Low** | Build artifacts; should be gitignored already |

---

## 9. Known CI Blockers

| Blocker | Context | Mitigation |
|---------|---------|------------|
| E2E tests require secrets | GitHub Actions workflows (`e2e-tests.yml`, `e2e-daily-tests.yml`, `e2e-smoke-scheduled.yml`) | Recent fix skips optional e2e/performance steps when secrets are missing |
| Playwright tests need running app | `test:e2e*` scripts | Requires dev server + valid Supabase env |
| k6 performance tests need endpoint | `performance.yml` | Requires deployed/staging URL |
| E2E seed scripts need DB connection | `e2e:seed`, `e2e:bootstrap` | Requires `service_role` key; not for local persona UAT |

---

## 10. Test / Staging DB Requirement

To execute persona UAT beyond static route inspection, the following are required:

1. **Supabase project** with matching schema (or local `supabase start`)
2. **Environment variables** in `frontend/.env`:
   - `REACT_APP_SUPABASE_URL`
   - `REACT_APP_SUPABASE_ANON_KEY`
3. **Test users** pre-created for each role + approval state:
   - Unauthenticated (no user)
   - Pending (each role)
   - Rejected (each role)
   - Approved Student
   - Approved Alumni
   - Approved Employer
   - Approved Mentor (alumni with mentor flag)
   - Admin
   - Super Admin

**Important:** Seed scripts exist (`frontend/tests/seed/`) but have **not been executed** as part of this preflight. Execution requires explicit approval.

---

## 11. What Can Be Safely Tested Locally Now

Without running the dev server or DB writes:

- [x] Route enumeration and guard mapping
- [x] Role/permission matrix review
- [x] Static code analysis (lint, if available)
- [x] React unit tests (`npm test`) — non-destructive
- [x] Accessibility regression tests (`npm run test:a11y`) — if configured
- [x] Build verification (`npm run build`) — requires env vars present

---

## 12. What Requires Approval Before Execution

| Action | Why Approval Needed |
|--------|---------------------|
| Running `npm start` / dev server | Consumes local `.env`, connects to live Supabase |
| Executing any seed script (`e2e:seed`, `e2e:bootstrap`, etc.) | Writes test data to DB |
| Running E2E tests (`test:e2e*`) | Requires seeded DB state + running app |
| Any DB migration or `supabase db` command | Modifies schema |
| Any manual SQL execution against project | Writes data or schema changes |
| Any `DELETE`, `UPDATE`, or `INSERT` via Supabase client | Data mutation |

---

## 13. Risks Before Persona Testing Starts

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Frontend `derivePermissions` drifts from DB RLS | Medium | Medium | Cross-role regression test (#11) will validate |
| Pending state UX inconsistent across routes | Medium | Low | Test each persona sequentially to catch divergence |
| Employer redirected hard-coded on `/mentorship` and `/groups` | N/A | Low | Expected behavior; verify no broken loops |
| Read-only / blocked banner not visible on all dashboards | Low | Low | Include in Admin final UAT |
| Email template admin actions not RLS-gated on frontend | Low | Medium | Verify `ProtectedRoute` + `allowRoles` |
| Local `.env` missing or stale | Low | High | Confirm before dev server start |

---

## 14. Sign-Off

**Preflight Status:** `PASS`  
**Ready for Prompt 1 (Unauthenticated Visitor UAT):** `YES — pending markdown generation and commit`

---

*Next: `01_ADMIN_SETUP_CONTROL.md` (setup-control pass, not final UAT)*
