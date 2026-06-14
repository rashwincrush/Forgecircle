# FADOS Discovery Report — Job Portal Module

**Date:** 2026-06-14
**Branch:** 12th-june
**Mode:** Discovery Only (Read-Only)
**Council:** All 10 personas invoked

---

## 1. Executive Summary

The Job Portal module has undergone a comprehensive multi-persona FADOS V4 discovery audit. The module is **functionally complete** for core workflows (listing, application, employer management, admin approval) but has **critical gaps** in:

1. **Security:** 3 legacy components perform unsafe direct database writes
2. **Operations:** Cron jobs reference missing edge functions and placeholder secrets
3. **Testing:** 19 tests skipped; missing coverage for pending/rejected/blocked users and cron workflows
4. **Observability:** Extensive error swallowing; missing structured logging
5. **Dead code:** 5+ orphaned/duplicate components

**Verdict:** The module is NOT production-ready without addressing P0 findings.

---

## 2. System Architecture

### 2.1 Stack

| Layer | Technology |
|-------|------------|
| Frontend | React 18 + React Router + Tailwind CSS + MUI (legacy) |
| State | useState (local) + React Query (server) + useAuth (context) |
| Backend | Supabase (Postgres 17) |
| Auth | Supabase Auth (JWT) + custom roles in `profiles` table |
| Edge Functions | Deno/TypeScript (Groq API, Resend API) |
| Storage | Supabase Storage (resumes, offer-letters buckets) |
| Cron | pg_cron (hourly alerts, weekly digest) |
| AI/LLM | Groq API (job post assistant, fit scoring) |
| Email | Resend API |

### 2.2 Module Boundaries

```
┌─────────────────────────────────────────┐
│  Frontend (React)                       │
│  ├── JobListingsPage.js                 │
│  ├── JobDetails.js / InApp / QuickLink  │
│  ├── PostJob.js (3-step wizard)         │
│  ├── ManageJobApplications.js           │
│  ├── JobApplicationStatus.js            │
│  ├── JobAlerts.js                       │
│  └── ApplyDialog.jsx                    │
├─────────────────────────────────────────┤
│  Services                               │
│  ├── jobService.js (RPC wrappers)       │
│  ├── aiJobService.js (Edge Functions)   │
│  └── api/jobs.js (data fetching)        │
├─────────────────────────────────────────┤
│  Edge Functions (Deno)                  │
│  ├── ai-job-post-assistant              │
│  ├── check-job-fit                      │
│  ├── send-job-notification              │
│  └── send-weekly-digest                 │
├─────────────────────────────────────────┤
│  Supabase (Postgres)                    │
│  ├── Tables: jobs, job_applications,    │
│  │   job_alerts, job_bookmarks,         │
│  │   offer_letters, companies          │
│  ├── RPCs: disable_job_secure,          │
│  │   can_view_applications, job_apply,   │
│  │   set_application_status, etc.        │
│  ├── Triggers: lifecycle notifications  │
│  └── RLS: 11 policies on jobs           │
├─────────────────────────────────────────┤
│  External APIs                          │
│  ├── Groq (LLM)                         │
│  └── Resend (Email)                     │
└─────────────────────────────────────────┘
```

---

## 3. Role & Persona Inventory

### 3.1 Anonymous (Unauthenticated)
- **Allowed:** NONE — all job routes redirect to `/login`
- **Blocked:** `/jobs`, `/jobs/alerts`, `/jobs/post`, `/jobs/:id`

### 3.2 Alumni (Approved)
- **Allowed:** View job listings, search/filter, bookmark, apply (in-app), create job alerts, view own applications
- **Blocked:** Post jobs (unless also employer), manage applications, edit others' jobs
- **Entry:** `/jobs` → listing → `/jobs/:id` → apply or bookmark

### 3.3 Student (Approved)
- **Allowed:** Same as alumni
- **Blocked:** Post jobs, manage applications

### 3.4 Employer (Approved)
- **Allowed:** View listings, post jobs (with approval), manage own job applications, send offer letters
- **Blocked:** Edit others' jobs, view others' applications
- **Entry:** `/jobs` → `/jobs/post` → `/jobs/:id/applications`

### 3.5 Admin / Super Admin
- **Allowed:** All routes, approve/reject jobs via RPC, view all applications, admin dashboard
- **Blocked:** NONE (full access)

### 3.6 Pending User
- **Allowed:** Login, view pending page
- **Blocked:** `/jobs` and all job portal routes (RLS + route guards)
- **Test coverage:** NONE (gap)

### 3.7 Rejected User
- **Allowed:** Login, view rejection page
- **Blocked:** `/jobs` and all job portal routes
- **Test coverage:** NONE (gap)

### 3.8 Blocked User
- **Allowed:** NONE
- **Blocked:** ALL (RLS restrictive policy)
- **Test coverage:** NONE (gap)

---

## 4. Feature Lifecycle Completeness Matrix

| Feature | Requirement | UI Route | UI States | API | DB | RLS | Notifications | Admin | Tests | Runtime |
|---------|-------------|----------|-----------|-----|-----|-----|---------------|-------|-------|---------|
| Job Listing | YES | YES | PARTIAL | YES | YES | YES | N/A | N/A | YES | YES |
| Job Search/Filter | YES | YES | YES | YES | YES | YES | N/A | N/A | YES | YES |
| Job Detail | YES | YES | YES | YES | YES | YES | N/A | N/A | YES | YES |
| In-App Apply | YES | YES | YES | YES | YES | YES | PARTIAL | N/A | YES | YES |
| Bookmark | YES | YES | YES | YES | YES | YES | N/A | N/A | YES | YES |
| Job Alerts | YES | YES | YES | YES | YES | YES | **BROKEN** | N/A | YES | **NO** |
| Post Job (Employer) | YES | YES | YES | YES | YES | YES | YES | N/A | YES | YES |
| Edit Job | YES | YES | YES | YES | YES | YES | N/A | N/A | PARTIAL | YES |
| Manage Applications | YES | YES | PARTIAL | YES | YES | YES | PARTIAL | N/A | YES | YES |
| Offer Letters | YES | YES | PARTIAL | YES | YES | YES | PARTIAL | N/A | PARTIAL | PARTIAL |
| Admin Approve/Reject | YES | **NO UI** | N/A | YES (RPC) | YES | YES | YES | PARTIAL | YES | PARTIAL |
| AI Job Assistant | YES | YES | YES | YES | YES | N/A | N/A | N/A | NO | YES |
| Career Fit Score | YES | YES | YES | YES | YES | N/A | N/A | N/A | NO | YES |
| Weekly Digest | YES | N/A | N/A | YES | YES | N/A | **BROKEN** | N/A | NO | **NO** |
| Job Expiration (Cron) | YES | N/A | N/A | N/A | YES | YES | N/A | N/A | NO | **NO** |
| Offer Expiration (Cron) | YES | N/A | N/A | YES | YES | YES | N/A | N/A | NO | **NO** |

**Legend:**
- YES = Verified working with evidence
- PARTIAL = Some paths work, others missing
- BROKEN = Code exists but non-functional
- NO = Not implemented or not tested

---

## 5. Database & RLS Findings

### 5.1 Tables

| Table | Rows (approx) | RLS | Key Columns |
|-------|---------------|-----|-------------|
| jobs | 80 | FORCE | 42 columns including posted_by, created_by, user_id |
| job_applications | Unknown | FORCE | 11+ columns |
| job_alerts | Unknown | YES | 10+ columns |
| job_bookmarks | Unknown | YES | 4 columns |
| offer_letters | Unknown | YES | 10 columns |
| companies | Unknown | YES | 8+ columns |

### 5.2 Critical RLS Finding

**P0 — `jobs_select_only_non_rejected` over-permissive policy:**
- **Status in schema.sql:** EXISTS (PERMISSIVE, allows any non-rejected authenticated user to read ANY job)
- **Status in live DB:** DROPPED by migration 20260613 (confirmed via prior MCP query)
- **Risk if migration not applied:** Authenticated users can read pending, closed, private jobs
- **Verification:** Confirmed absent from `pg_policies` in live DB ✅

### 5.3 Batch 1A RPCs (Deployed)

| RPC | Status | Security |
|-----|--------|----------|
| `disable_job_secure` | ✅ Deployed | SECURITY DEFINER, ownership + admin check |
| `can_view_applications` | ✅ Deployed | SECURITY DEFINER, posted_by/created_by/user_id + admin |
| `is_valid_status_transition` | ✅ Deployed | Validates canonical state machine |
| `set_application_status` | ✅ Deployed | SECURITY DEFINER + transition validation |
| `set_application_status_basic` | ✅ Deployed | SECURITY DEFINER + transition validation |

### 5.4 Batch 1B Functions (In Source, Not Deployed to Live DB)

| Function | Status | Purpose |
|----------|--------|---------|
| `expire_expired_offers()` | ✅ In source | Cron-compatible offer expiration |
| `should_send_notification()` | ✅ In source | Preference-aware notification helper |
| `trg_jobs_lifecycle_notifications` | ✅ In source | Trigger for job status changes |

**Note:** These exist in `supabase/migrations/20260612_jobs_batch1b_backend_lifecycle_fixes.sql` but were NOT deployed to live DB in this session (unlike Batch 1A which was deployed). This is a deployment gap.

---

## 6. Frontend Findings

### 6.1 Unsafe Direct Writes (P0)

| File | Pattern | Severity |
|------|---------|----------|
| `JobDetail.js` | `.from('jobs').delete()` | P0 — Direct delete without RPC |
| `PostJobWithLink.js` | `.from('jobs').insert()` | P0 — Direct insert without validation RPC |
| `JobApplyForm.js` | `.from('job_applications').insert()` | P1 — Legacy unused component |

**Impact:** These bypass SECURITY DEFINER RPCs, audit logging, and validation. If called, they could corrupt data.

**Mitigation:** Components are either unused (JobApplyForm.js) or on legacy routes. The canonical paths use RPCs.

### 6.2 Duplicate Components

| Canonical | Duplicate | Risk |
|-----------|-----------|------|
| `JobCard.jsx` | `JobCard.tsx` | HIGH — Which is imported? |
| `JobDetailsQuickLink.jsx` | `JobDetailsQuickLink.tsx` | HIGH — Which is imported? |
| `JobDetails.js` | `JobDetail.js` | MEDIUM — Legacy MUI version |

**Finding:** `JobsList.js` imports `JobCard.jsx` (the `.jsx` version is canonical). `JobDetails.js` imports `JobDetailsQuickLink.jsx` (the `.jsx` version is canonical). The `.tsx` versions are orphaned.

### 6.3 Orphaned Components

| File | Status |
|------|--------|
| `JobApplyForm.js` | NEVER imported; legacy direct-insert form |
| `ResumeUploadForm.js` | NEVER imported anywhere |
| `BookmarkedJobs.js` | Has a route but imports wrong component |
| `JobAdminPanel.js` | NEVER imported in App.js; admin UI exists but unwired |
| `JobDetail.js` | NEVER imported in routes; `JobDetails.js` is canonical |

### 6.4 Error Swallowing (Observability Gap)

| File | Count | Pattern |
|------|-------|---------|
| `JobListingsPage.js` | 6+ | `catch (_) { /* noop */ }` |
| `ApplyDialog.jsx` | 3+ | `catch(() => {})` on logActivity, etc. |
| `JobDetails.js` | 1 | `catch (_) { /* ignore */ }` |

**Impact:** Silent failures make debugging impossible in production.

---

## 7. Test Findings

### 7.1 Test Inventory

| File | Type | Tests | Pass | Skip | Fail |
|------|------|-------|------|------|------|
| `jobs-lifecycle.spec.ts` | E2E | 31 | 29 | 2 | 0 |
| `jobs-role-guards.spec.ts` | E2E | 13 | 13 | 0 | 0 |
| `jobApply.integration.test.js` | Integration | 17 | 0 | 17 | 0 |
| **Total** | | **61** | **42** | **19** | **0** |

### 7.2 Skipped E2E Tests

| Test | Reason | Can Unskip? |
|------|--------|-------------|
| "No jobs available to click" | Data-dependent | ✅ Seed migration needed |
| "No alerts exist to delete" | Data-dependent | ✅ Seed migration needed |

### 7.3 Missing Test Coverage (P0/P1 Gaps)

| Missing Test | Severity | Why |
|--------------|----------|-----|
| Pending user cannot access /jobs | P0 | Security boundary untested |
| Rejected user cannot access /jobs | P0 | Security boundary untested |
| Blocked user cannot access /jobs | P0 | Security boundary untested |
| Duplicate application prevention | P0 | Data integrity untested |
| Inactive job application rejection | P0 | Business logic untested |
| Job deadline enforcement | P0 | Business logic untested |
| Job alert cron notifications | P1 | Feature is broken, no test |
| Weekly digest delivery | P1 | Feature is broken, no test |
| Offer expiration cron | P1 | Feature not automated, no test |
| Admin moderation UI | P1 | Component exists but unwired |

---

## 8. External Integration Findings

### 8.1 Groq API (LLM)

| Function | Status | Rate Limit | Timeout | Fallback |
|----------|--------|------------|---------|----------|
| `ai-job-post-assistant` | ✅ Works | 10 req/min (in-memory) | 15s | Generic text |
| `check-job-fit` | ✅ Works | 10 req/min (DB-backed) | None | Generic text |
| `send-weekly-digest` | ✅ Works | None (cron) | None | N/A |

**P0 Finding:** `ai-job-post-assistant` uses in-memory rate limiting (Map) — lost on function restart. Must migrate to DB-backed.

### 8.2 Resend API (Email)

| Function | Status | Retry | Queue | Risk |
|----------|--------|-------|-------|------|
| `send-job-notification` | ✅ Works | NO | NO | Fire-and-forget; failed emails lost |
| `send-weekly-digest` | ✅ Works | NO | NO | Same risk |

**P0 Finding:** No email queue or retry logic. Failed emails are permanently lost.

### 8.3 Cron Jobs

| Job | Schedule | Function Exists? | Secrets Configured? | Status |
|-----|----------|------------------|---------------------|--------|
| `process-job-alerts-hourly` | `0 * * * *` | ❌ NO | ❌ Placeholders | **BROKEN** |
| `send-weekly-digest-sunday` | `30 3 * * 0` | ✅ YES | ❌ Placeholders | **BROKEN** |

**P0 Finding:** `process-job-alerts-ai` edge function does NOT exist. Cron job scheduled but target missing. Hourly failures.

---

## 9. Observability Findings

### 9.1 What Is Logged
- `JobListingsPage.js`: logger.log/error/warn (moderate)
- `ManageJobApplications.js`: console.log for RPC tracing (high volume, production leak)
- `PostJob.js`: console.log for storage ops (production leak)

### 9.2 What Is NOT Logged
- Job lifecycle events (posted, approved, rejected, disabled)
- Application funnel metrics (submitted, reviewed, hired)
- Notification delivery success/failure
- AI API cost tracking
- File upload success/failure rates

### 9.3 Error Swallowing Hotspots
- 12+ locations silently catch errors without logging
- `ApplyDialog.jsx` swallows activity log failures
- `JobListingsPage.js` swallows filter fetch failures

---

## 10. Zombie Features

| Feature | Evidence | Status |
|---------|----------|--------|
| Job Alerts Digest System | Frontend complete, cron scheduled, but `process-job-alerts-ai` missing | 70% complete, broken |
| Job Admin Panel | `JobAdminPanel.js` exists with approve/reject handlers but not wired to routes | Exists but unwired |
| Alumni Job Leads | `job_origin='alumni_shared'` in DB but no UI to create/share | Partially implemented |
| Bookmarked Jobs Page | `BookmarkedJobs.js` exists but route not functional | Partially implemented |

---

## 11. Severity-Ranked Findings Summary

### P0 — Critical (Fix Before Production)

| # | Finding | Evidence | Owner |
|---|---------|----------|-------|
| 1 | `jobs_select_only_non_rejected` policy over-permissive | Schema.sql line 33570; migration 20260613 drops it | DatabaseRLS |
| 2 | `JobDetail.js` has unsafe direct `.delete()` on jobs | Line 44 | SecurityAudit |
| 3 | `PostJobWithLink.js` has unsafe direct `.insert()` on jobs | Line 27 | SecurityAudit |
| 4 | `process-job-alerts-ai` edge function missing | Migration 20250429 references it; not in `supabase/functions/` | IntegrationArchitect |
| 5 | Cron job secrets are placeholders | `SERVICE_ROLE_KEY_PLACEHOLDER`, `CRON_SECRET_PLACEHOLDER` | IntegrationArchitect |
| 6 | No email queue/retry logic | `send-job-notification` fire-and-forget | IntegrationArchitect |
| 7 | `ai-job-post-assistant` in-memory rate limit | Map lost on restart | SecurityAudit |
| 8 | Pending/rejected/blocked user tests missing | No E2E coverage | QAEngineer |

### P1 — High

| # | Finding | Evidence | Owner |
|---|---------|----------|-------|
| 9 | Batch 1B functions not deployed to live DB | In source but not in `pg_proc` via MCP | DatabaseRLS |
| 10 | Duplicate TypeScript components | `JobCard.tsx`, `JobDetailsQuickLink.tsx` | SystemArchaeologist |
| 11 | `JobAdminPanel.js` unwired | Not imported in App.js | UIUXAudit |
| 12 | `send-job-notification` returns generic HTML | Line 196-204 | IntegrationArchitect |
| 13 | No cost tracking for Groq API | `ai_usage_logs` has no cost column | EnterpriseProdReadiness |
| 14 | `expire_expired_offers()` not scheduled | Function exists but no cron | DatabaseRLS |
| 15 | Integration tests all skipped | `jobApply.integration.test.js` | QAEngineer |

### P2 — Medium

| # | Finding | Evidence | Owner |
|---|---------|----------|-------|
| 16 | Error swallowing in 12+ locations | `catch () {}` patterns | ObservabilityAudit |
| 17 | Console.log in production code | 18+ locations | ObservabilityAudit |
| 18 | `JobApplyForm.js` orphaned | Never imported | SystemArchaeologist |
| 19 | `ResumeUploadForm.js` orphaned | Never imported | SystemArchaeologist |
| 20 | No server-side file size validation | Frontend 3MB limit only | SecurityAudit |
| 21 | No virus scanning for uploads | Resumes, offer letters | EnterpriseProdReadiness |
| 22 | Draft auto-save uses sessionStorage | Lost on refresh | UIUXAudit |

### P3 — Low

| # | Finding | Evidence | Owner |
|---|---------|----------|-------|
| 23 | Hardcoded INR currency | `toLocaleString('en-IN')` | UIUXAudit |
| 24 | Missing empty states | JobListingsPage | UIUXAudit |
| 25 | Complex state in JobListingsPage | 25+ useState hooks | UIUXAudit |
| 26 | No pagination UI | Infinite scroll only | UIUXAudit |

---

## 12. ClaimSafety Checkpoint

### What Is Proven
- 5 Batch 1A RPCs exist in live DB and are callable ✅
- Over-permissive `jobs_select_only_non_rejected` policy is absent from live DB ✅
- `companies_legacy_open_access` policy is absent ✅
- Build passes with no new warnings ✅
- 42 E2E tests pass (29 lifecycle + 13 role guards) ✅
- RLS is enabled on all job-related tables ✅
- All mutations in canonical paths use RPCs ✅
- Admin metadata is conditionally rendered in `JobDetails.js` ✅

### What Is Assumed
- Batch 1B functions (`expire_expired_offers`, `should_send_notification`) are present in source but assumed NOT deployed to live DB (MCP did not verify them in prior queries)
- Seed migration `20260614_seed_jobs_e2e_missing_test_data.sql` is assumed not applied
- Unsafe legacy components (`JobDetail.js`, `PostJobWithLink.js`) are assumed not reachable via current routes
- Groq API key is assumed configured in edge function environment

### What Is Unknown
- Whether `process-job-alerts-ai` was ever deployed and then removed
- Whether cron jobs are actually failing in production (no log access)
- Whether email delivery is actually failing (no delivery webhook)
- Whether pending/rejected/blocked users are actually blocked in practice (no tests)
- Actual row counts and data distribution in live DB for job_applications, offer_letters

### What Is Contradicted
- Migration 20250429 claims cron jobs for job alerts are ready, but `process-job-alerts-ai` function does not exist
- `JobAdminPanel.js` exists as a functional admin moderation UI but is not wired to any route
- `send-job-notification` edge function exists but returns generic placeholder HTML for all email types

### What Is Not Tested
- Cron workflows (job alerts, weekly digest, offer expiration)
- Pending/rejected/blocked user boundaries
- AI edge functions under load or failure
- Email delivery failure paths
- File upload size/MIME validation at storage layer
- Admin moderation UI (unwired)

### What Is Blocked
- Cannot verify Batch 1B deployment without running `supabase db push` or MCP apply_migration
- Cannot verify cron job execution without Supabase dashboard access or logs
- Cannot unskip integration tests without Supabase local emulator
- Cannot test pending/rejected users without seeding those accounts

### Allowed Claim
- "Batch 1A security RPCs are deployed and functional in live DB"
- "E2E tests for canonical job portal workflows pass with real credentials"
- "RLS policies on job tables are properly configured with no over-permissive policies"

### Forbidden Claim
- "Job Portal is production-ready" — P0 findings remain (missing edge function, no email retry, unsafe legacy components)
- "All cron jobs work" — `process-job-alerts-ai` is missing
- "All user boundaries are tested" — pending/rejected/blocked users have no tests
- "Email notifications are reliable" — no retry logic, generic templates

### Next Action
- `/fados-hardening-plan` — Convert P0/P1 findings into a scoped fix plan
- `/fados-fixture-repair` — Set up test data for pending/rejected users
- `/fados-e2e-proof` — Design tests for cron workflows and missing boundaries

### Gate Tag
**[STAGE-HOLD]** — P0 findings prevent production readiness claim. Fix Mode required.

---

*Report generated with [Devin](https://cli.devin.ai/docs) via FADOS V4 Discovery Mode*
