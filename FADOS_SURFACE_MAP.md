# FADOS Surface Map — Job Portal Module

**Date:** 2026-06-14
**Purpose:** Complete inventory of every UI screen, API endpoint, database table, external integration, and file related to the Job Portal.

---

## 1. UI Screens / Routes

### 1.1 Public Routes (Unauthenticated)

| Route | Component | File | Status |
|-------|-----------|------|--------|
| `/jobs` | Redirects to `/login` | Route guard | ✅ Working |
| `/jobs/alerts` | Redirects to `/login` | Route guard | ✅ Working |
| `/jobs/:id` | Redirects to `/login` | Route guard | ✅ Working |

### 1.2 Alumni / Student Routes

| Route | Component | File | Purpose |
|-------|-----------|------|---------|
| `/jobs` | `JobListingsPage.js` | `frontend/src/components/Jobs/JobListingsPage.js` | Main job feed with search, filters, grid/list toggle, realtime updates |
| `/jobs/alerts` | `JobAlerts.js` | `frontend/src/components/Jobs/JobAlerts.js` | Create, edit, delete job alerts |
| `/jobs/:id` | `JobDetails.js` | `frontend/src/components/Jobs/JobDetails.js` | Job detail; routes to QuickLink or InApp sub-component |
| `/my-applications` | `JobApplicationStatus.js` | `frontend/src/components/Jobs/JobApplicationStatus.js` | View own application statuses and offer letters |

### 1.3 Employer Routes

| Route | Component | File | Purpose |
|-------|-----------|------|---------|
| `/jobs` | `JobListingsPage.js` | Same as alumni | View listings + "Post a Job" CTA |
| `/jobs/post` | `PostJob.js` | `frontend/src/components/Jobs/PostJob.js` | 3-step wizard: Core Info → Content → Details & Contact |
| `/jobs/post/select` | `PostJobSelection.js` | `frontend/src/components/Jobs/PostJobSelection.js` | Choose: Quick Link vs Full Form |
| `/jobs/post/link` | `PostJobWithLink.js` | `frontend/src/components/Jobs/PostJobWithLink.js` | Post external apply URL (legacy, unsafe) |
| `/jobs/:id/edit` | `EditJob.js` | `frontend/src/components/Jobs/EditJob.js` | Edit existing job posting |
| `/jobs/:id/applications` | `ManageJobApplications.js` | `frontend/src/components/Jobs/ManageJobApplications.js` | View and manage applications for a job |
| `/jobs/applications` | `ApplicationTracking.js` | `frontend/src/components/Jobs/ApplicationTracking.js` | Legacy employer view |

### 1.4 Admin Routes

| Route | Component | File | Purpose |
|-------|-----------|------|---------|
| `/jobs` | `JobListingsPage.js` | Same as alumni | View all jobs |
| `/jobs/:id` | `JobDetails.js` | Same as alumni | View any job with admin metadata |
| `/admin/dashboard` | Admin dashboard | `frontend/src/components/Admin/` | Shows pending jobs count |
| **N/A** | `JobAdminPanel.js` | `frontend/src/components/Jobs/JobAdminPanel.js` | **UNWIRED** — has approve/reject UI but no route |

### 1.5 Legacy / Redirect Routes

| Route | Target | File | Status |
|-------|--------|------|--------|
| `/jobs/create` | `/jobs/post` | Route redirect | Legacy |
| `/jobs/edit/:id` | `/jobs/:id/edit` | Route redirect | Legacy |
| `/jobs/:jobId/apply` | `/jobs/:jobId` | Route redirect | Legacy |
| `/jobs/:jobId/manage` | `/jobs/:jobId/applications` | Route redirect | Legacy |
| `/jobs/:jobId/application-success` | `/my-applications` | Route redirect | Legacy |

---

## 2. API Endpoints / RPCs

### 2.1 Frontend → Supabase RPCs

| RPC Name | Purpose | Called From | Security |
|----------|---------|-------------|----------|
| `get_jobs_public_v5` | Fetch public job listings | `JobListingsPage.js`, hooks | SECURITY DEFINER |
| `get_job_details` | Fetch single job details | `JobDetails.js` | SECURITY DEFINER |
| `create_job_validated` | Create new job | `PostJob.js`, `jobService.js` | SECURITY DEFINER |
| `update_job_validated` | Update existing job | `EditJob.js`, `jobService.js` | SECURITY DEFINER |
| `disable_job_secure` | Disable/close a job | `jobService.js` | SECURITY DEFINER |
| `toggle_job_visibility` | Toggle job active status | `jobService.js` | SECURITY DEFINER |
| `job_apply` | Submit job application | `ApplyDialog.jsx` | SECURITY DEFINER |
| `withdraw_application` | Withdraw application | `ApplicationWithdraw.jsx` | SECURITY DEFINER |
| `set_application_status` | Change application status | `ManageJobApplications.js` | SECURITY DEFINER |
| `set_application_status_basic` | Simple status update | Legacy | SECURITY DEFINER |
| `can_view_applications` | Check employer access | Internal (RPCs) | SECURITY DEFINER |
| `is_valid_status_transition` | Validate status change | Internal (RPCs) | SECURITY DEFINER |
| `send_offer_letter` | Send offer to applicant | `ManageJobApplications.js` | SECURITY DEFINER |
| `respond_to_offer` | Accept/decline offer | `OfferLetterActions.jsx` | SECURITY DEFINER |
| `get_offer_letter_for_applicant` | View offer letter | `JobApplicationStatus.js` | SECURITY DEFINER |
| `admin_set_job_approval` | Admin approve/reject | `jobs-lifecycle.spec.ts` (E2E) | SECURITY DEFINER |
| `admin_delete_job` | Admin hard delete | `JobAdminPanel.js` | SECURITY DEFINER |
| `admin_toggle_job_verification` | Admin verify job | Admin flows | SECURITY DEFINER |
| `create_job_alert` | Create alert | `JobAlerts.js` | SECURITY DEFINER |
| `delete_job_alert` | Delete alert | `JobAlerts.js` | SECURITY DEFINER |
| `update_job_alert` | Update alert | `JobAlerts.js` | SECURITY DEFINER |

### 2.2 Edge Functions (HTTP Endpoints)

| Function | Path | Purpose | Caller |
|----------|------|---------|--------|
| `ai-job-post-assistant` | `/functions/v1/ai-job-post-assistant` | AI job description parsing | `PostJob.js` |
| `check-job-fit` | `/functions/v1/check-job-fit` | AI career fit scoring | `FitScoreCard.jsx` |
| `send-job-notification` | `/functions/v1/send-job-notification` | Email notifications | Triggers / internal |
| `send-weekly-digest` | `/functions/v1/send-weekly-digest` | Weekly job digest emails | Cron job |
| **`process-job-alerts-ai`** | **`/functions/v1/process-job-alerts-ai`** | **Hourly alert scoring** | **Cron job — MISSING** |

### 2.3 Direct Supabase Table Access (Frontend)

| Table | Operation | File | Risk |
|-------|-----------|------|------|
| `jobs` | `select('*')` (legacy) | `JobDetail.js` | P0 — metadata exposure |
| `jobs` | `delete()` | `JobDetail.js` | P0 — unsafe direct write |
| `jobs` | `insert()` | `PostJobWithLink.js` | P0 — unsafe direct write |
| `job_applications` | `insert()` | `JobApplyForm.js` | P1 — legacy unused |
| `jobs` | `select()` (narrow) | `JobListingsPage.js` | SAFE (after hardening) |
| `jobs` | `select()` (narrow) | `JobDetails.js` | SAFE (after hardening) |

---

## 3. Database Tables

### 3.1 Core Tables

| Table | Columns (approx) | Purpose | RLS |
|-------|-------------------|---------|-----|
| `jobs` | 42 | Job postings | FORCE |
| `job_applications` | 11+ | Applications | FORCE |
| `job_alerts` | 10+ | User alert preferences | YES |
| `job_bookmarks` | 4 | User bookmarks | YES |
| `offer_letters` | 10 | Offer letters | YES |
| `companies` | 8+ | Company profiles | YES |
| `activity_logs` | 7 | Audit trail | YES |
| `notifications` | 10+ | User notifications | YES |

### 3.2 Supporting Tables

| Table | Purpose | Relation to Jobs |
|-------|---------|-----------------|
| `profiles` | User roles, approval status | FK: jobs.posted_by, job_applications.applicant_id |
| `resume_profiles` | User resume data | Referenced in applications |
| `notification_preferences` | User notification settings | Used by `should_send_notification()` |
| `ai_usage_logs` | AI API call tracking | Used by `check-job-fit` rate limiter |
| `email_queue` | Email queue (if exists) | Referenced in migration 20260605 |

---

## 4. Storage Buckets

| Bucket | Files | Policies | Risk |
|--------|-------|----------|------|
| `resumes` | PDF/DOC/DOCX | INSERT: owner only; READ: owner + controlled via RPC | LOW |
| `offer-letters` | PDF | INSERT: employer owner; READ: employer + applicant | LOW |
| `event_images` | Images | Not job-related | N/A |

---

## 5. External Integrations

| Service | Endpoint / Key | Purpose | Status |
|---------|---------------|---------|--------|
| **Groq API** | `GROQ_API_KEY` (Deno env) | LLM for job post assistant, fit scoring, digest intros | ✅ Configured |
| **Resend API** | `RESEND_API_KEY` (Deno env) | Email notifications and weekly digest | ✅ Configured |
| **Supabase Auth** | `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` | JWT validation in edge functions | ✅ Configured |

---

## 6. Cron Jobs

| Name | Schedule | Target | Status |
|------|----------|--------|--------|
| `process-job-alerts-hourly` | `0 * * * *` | `/functions/v1/process-job-alerts-ai` | **BROKEN** — function missing |
| `send-weekly-digest-sunday` | `30 3 * * 0` | `/functions/v1/send-weekly-digest` | **BROKEN** — placeholder secrets |

---

## 7. Component File Inventory

### 7.1 Active Components (Imported and Used)

| Component | File | Used By | Lines |
|-----------|------|---------|-------|
| `JobListingsPage` | `JobListingsPage.js` | Route `/jobs` | ~1660 |
| `JobDetails` | `JobDetails.js` | Route `/jobs/:id` | ~328 |
| `JobDetailsInApp` | `JobDetailsInApp.jsx` | `JobDetails.js` | ~150 |
| `JobDetailsQuickLink` | `JobDetailsQuickLink.jsx` | `JobDetails.js` | ~120 |
| `PostJob` | `PostJob.js` | Route `/jobs/post` | ~700 |
| `PostJobSelection` | `PostJobSelection.js` | Route `/jobs/post/select` | ~80 |
| `EditJob` | `EditJob.js` | Route `/jobs/:id/edit` | ~400 |
| `ManageJobApplications` | `ManageJobApplications.js` | Route `/jobs/:id/applications` | ~900 |
| `JobApplicationStatus` | `JobApplicationStatus.js` | Route `/my-applications` | ~250 |
| `JobAlerts` | `JobAlerts.js` | Route `/jobs/alerts` | ~1276 |
| `ApplyDialog` | `ApplyDialog.jsx` | `JobDetailsInApp.jsx` | ~200 |
| `ApplicationWithdraw` | `ApplicationWithdraw.jsx` | `JobApplicationStatus.js` | ~80 |
| `BookmarkButton` | `BookmarkButton.js` | `JobCard.jsx`, `JobDetails.js` | ~50 |
| `JobCard` | `JobCard.jsx` | `JobsList.js` | ~150 |
| `JobsList` | `JobsList.js` | `JobListingsPage.js` | ~80 |
| `JobsFilterBar` | `JobsFilterBar.jsx` | `JobListingsPage.js` | ~120 |
| `FitScoreCard` | `FitScoreCard.jsx` | `JobDetailsInApp.jsx` | ~134 |
| `OfferLetterView` | `OfferLetterView.jsx` | `JobApplicationStatus.js` | ~80 |
| `OfferLetterActions` | `OfferLetterActions.jsx` | `JobApplicationStatus.js` | ~60 |
| `CoreInfoStep` | `steps/CoreInfoStep.jsx` | `PostJob.js` | ~200 |
| `JobContentStep` | `steps/JobContentStep.jsx` | `PostJob.js` | ~180 |
| `DetailsAndContactStep` | `steps/DetailsAndContactStep.jsx` | `PostJob.js` | ~220 |

### 7.2 Orphaned / Unused Components

| Component | File | Why Unused | Risk |
|-----------|------|------------|------|
| `JobDetail` | `JobDetail.js` | Legacy MUI; `JobDetails.js` is canonical | P0 — unsafe `.delete()` |
| `JobApplyForm` | `JobApplyForm.js` | Legacy; `ApplyDialog.jsx` is canonical | P1 — unsafe `.insert()` |
| `ResumeUploadForm` | `ResumeUploadForm.js` | Never imported | LOW |
| `BookmarkedJobs` | `BookmarkedJobs.js` | Imports wrong component; route broken | LOW |
| `JobAdminPanel` | `JobAdminPanel.js` | Never imported in App.js | P1 — admin feature unwired |
| `JobCard` (.tsx) | `JobCard.tsx` | Orphaned TS version | LOW — maintenance debt |
| `JobDetailsQuickLink` (.tsx) | `JobDetailsQuickLink.tsx` | Orphaned TS version | LOW — maintenance debt |
| `PinButton` | `PinButton.js` | Missing logger import; may be unused | LOW |
| `CompanyTeamManagement` | `CompanyTeamManagement.js` | Route unclear | LOW |
| `ApplicationTracking` | `ApplicationTracking.js` | Legacy; `ManageJobApplications.js` is canonical | LOW |

---

## 8. Service / Utility Files

| File | Purpose | Used By |
|------|---------|---------|
| `frontend/src/services/jobService.js` | Centralized job RPC wrappers | `PostJob.js`, `EditJob.js`, `JobListingsPage.js` |
| `frontend/src/services/aiJobService.js` | AI edge function callers | `PostJob.js`, `JobAlerts.js` |
| `frontend/src/api/jobs.js` | Data fetching helpers | `JobListingsPage.js`, hooks |
| `frontend/src/hooks/useJobsRealtime.js` | Realtime subscription for jobs | `JobListingsPage.js` |
| `frontend/src/hooks/useOpenJobs.js` | Fetch open jobs | `JobsList.js` |
| `frontend/src/hooks/useExpiredJobs.js` | Fetch expired jobs | Admin/employer views |
| `frontend/src/hooks/usePublicJobs.js` | Fetch public jobs | Landing pages |
| `frontend/src/utils/jobs.js` | Job status computation | Various |
| `frontend/src/utils/jobApplications.js` | Application utilities | `ManageJobApplications.js` |
| `frontend/src/utils/jobErrors.js` | Error mapping | `jobService.js` |
| `frontend/src/utils/jobMapping.js` | AI field extraction mapping | `aiJobService.js` |
| `frontend/src/utils/jobPayloadBuilder.js` | Form payload construction | `PostJob.js`, `EditJob.js` |

---

## 9. Test Files

| File | Type | Tests | Status |
|------|------|-------|--------|
| `frontend/tests/e2e/jobs-lifecycle.spec.ts` | E2E | 31 | 29 pass, 2 skip |
| `frontend/tests/e2e/jobs-role-guards.spec.ts` | E2E | 13 | 13 pass |
| `frontend/src/components/Jobs/__tests__/jobApply.integration.test.js` | Integration | 17 | ALL SKIPPED |

---

## 10. Migration Files

| File | Purpose | Status |
|------|---------|--------|
| `20250424_fix_job_application_rejection_reason.sql` | Adds rejection_reason column | Applied |
| `20250429_pg_cron_job_alerts_and_digest.sql` | Schedules cron jobs | **BROKEN** — placeholder secrets |
| `20251214_align_v_jobs_feed_inr_view.sql` | View alignment | Applied |
| `20251214_fix_job_logos_exposure.sql` | Logo exposure fix | Applied |
| `20251214_jobs_portal_comprehensive_fix.sql` | Comprehensive fixes | Applied |
| `20251215_jobs_admin_row_security_override.sql` | Admin RLS | Applied |
| `20251215_jobs_admin_status_filters.sql` | Admin filters | Applied |
| `20251215_jobs_admin_visibility.sql` | Admin visibility | Applied |
| `20251215_jobs_admin_visibility_fix.sql` | Fix | Applied |
| `20251216_fix_request_connection_for_job_status_ambiguous.sql` | Status fix | Applied |
| `20260529_fix_job_application_workflow.sql` | Application workflow | Applied |
| `20260605_fix_job_email_queue_schema_drift.sql` | Email queue | Applied |
| `20260612_jobs_batch1a_security_rpc_rls_fixes.sql` | **Batch 1A security** | **Deployed to live DB** |
| `20260612_jobs_batch1b_backend_lifecycle_fixes.sql` | **Batch 1B lifecycle** | **In source, NOT deployed** |
| `20260613_add_missing_admin_job_rpc_functions.sql` | Admin RPCs | Applied |
| `20260613_jobs_fix_overpermissive_select_rls.sql` | Drop over-permissive policy | Applied |
| `20260613_seed_jobs_e2e_data.sql` | E2E seed data | Applied |
| `20260614_seed_jobs_e2e_missing_test_data.sql` | Additional E2E seed | **NOT applied** |

---

*Map generated with [Devin](https://cli.devin.ai/docs) via FADOS V4 Discovery Mode*
