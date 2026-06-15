# JOB PORTAL MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Job Portal module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Schema verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | UI-only — zero backend enforcement. |
| **Feature Flags** | 7 flags: `jobs_enabled`, `job_applications_enabled`, `job_alerts_enabled`, `alumni_job_leads_enabled`, `employer_jobs_enabled`, `ai_features_enabled`, `career_fit_enabled`. |
| **Site Roles** | All 5 roles can view. Alumni, employer, admin, super_admin can post. Students cannot post. |
| **Sub-modules** | 5 major sub-modules with 30+ distinct features. |
| **Legacy Code** | `PostJobWithLink.js` and `JobApplyForm.js` perform unsafe direct DB writes (P0 security risk). |
| **Cron Jobs** | Job alerts cron is BROKEN — references missing edge function. Weekly digest cron is BROKEN. |

---

## 1. TIERS & PRICING (UI-ONLY)

Same finding as all modules. No backend tier enforcement exists.

---

## 2. FEATURE FLAGS

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `jobs_enabled` | `true` | Entire `/jobs/*` route + nav | `App.js:306`, `Navigation.js:52` |
| `job_applications_enabled` | `true` | Apply flow + My Applications | Migration |
| `job_alerts_enabled` | `true` | Job alerts creation/viewing | Migration |
| `alumni_job_leads_enabled` | `true` | Alumni job posting | Migration |
| `employer_jobs_enabled` | `true` | Employer job posting | Migration |
| `ai_features_enabled` | `true` | AI job post assistant | `PostJob.js`, Edge Function |
| `career_fit_enabled` | `false` | AI career fit score | Migration (future) |

---

## 3. ROLES & PERMISSIONS

### 3.1 Site Role Access

| Role | View Jobs? | Apply? | Post Jobs? | Manage Apps? | Admin Approval? |
|------|-----------|--------|-----------|-------------|----------------|
| `student` | Yes | Yes | **No** | No | No |
| `alumni` | Yes | Yes | Yes | No (unless also employer) | No |
| `employer` | Yes | **No** | Yes | Yes (own jobs) | No |
| `admin` | Yes | Yes | Yes | Yes | Yes |
| `super_admin` | Yes | Yes | Yes | Yes | Yes |

### 3.2 Route Guards

| Route | Path | allowRoles | requiredPermission |
|-------|------|-----------|-------------------|
| Job Listings | `/jobs` | All approved | `view:jobs` |
| Post Job | `/jobs/post` | employer, alumni, admin, super_admin | `post:jobs` |
| Edit Job | `/jobs/:id/edit` | employer, alumni, admin, super_admin | `post:jobs` |
| Manage Apps | `/jobs/:id/applications` | employer | `view:job_applications` |
| My Applications | `/my-applications` | All approved | `apply:jobs` |
| Job Alerts | `/jobs/alerts` | All approved | `view:jobs` |

### 3.3 Employer Restriction

Employers can view jobs and post jobs, but **cannot apply** to jobs (no `apply:jobs` permission in BASE_PERMISSIONS for employer).

**Source:** `frontend/src/contexts/AuthContext.js` lines 95-106

---

## 4. MODULE -> SUB-MODULE -> FEATURE TREE

```
MODULE: Job Portal
|
|- SUB-MODULE 1: Job Discovery
|  |- FEATURE 1.1: Job Listings
|  |  |- SUB: Grid/list toggle view
|  |  |- SUB: Search by keyword, location, company
|  |  |- SUB: Filter by job type, experience, salary, education
|  |  |- SUB: Bookmark/unbookmark jobs
|  |  |- SUB: Real-time updates
|  |- FEATURE 1.2: Job Details
|  |  |- SUB: Full job description
|  |  |- SUB: Company info
|  |  |- SUB: In-app apply form
|  |  |- SUB: QuickLink apply (external URL)
|  |  |- SUB: AI Career Fit Score (if enabled)
|  |- FEATURE 1.3: Job Alerts
|     |- SUB: Create alert (keywords, location, frequency)
|     |- SUB: Edit/delete alerts
|     |- SUB: Email notifications (BROKEN — cron references missing function)
|
|- SUB-MODULE 2: Job Application
|  |- FEATURE 2.1: Apply In-App
|  |  |- SUB: Cover letter
|  |  |- SUB: Resume upload/selection
|  |  |- SUB: Submit application (RPC: job_apply)
|  |- FEATURE 2.2: Track Applications
|  |  |- SUB: My Applications list
|  |  |- SUB: Status tracking (pending/reviewed/interviewed/offer/rejected)
|  |  |- SUB: Offer letter view/accept/decline
|  |- FEATURE 2.3: Withdraw Application
|     |- SUB: Withdraw (RPC: withdraw_application)
|
|- SUB-MODULE 3: Employer Management
|  |- FEATURE 3.1: Post Job
|  |  |- SUB: 3-step wizard (Core Info -> Content -> Details & Contact)
|  |  |- SUB: AI Job Post Assistant (Groq API)
|  |  |- SUB: QuickLink option (external apply URL — LEGACY, UNSAFE)
|  |- FEATURE 3.2: Edit Job
|  |  |- SUB: Modify existing posting
|  |  |- SUB: Toggle active/closed status
|  |- FEATURE 3.3: Manage Applications
|  |  |- SUB: View applicants for a job
|  |  |- SUB: Application status workflow
|  |  |- SUB: Send offer letter (RPC: send_offer_letter)
|  |  |- SUB: View applicant profile
|  |- FEATURE 3.4: Company Profile
|     |- SUB: Edit company info
|     |- SUB: Logo upload
|
|- SUB-MODULE 4: Admin Oversight
|  |- FEATURE 4.1: Job Approval Queue
|  |  |- SUB: Pending jobs list
|  |  |- SUB: Approve job (RPC: admin_set_job_approval)
|  |  |- SUB: Reject job (with reason)
|  |- FEATURE 4.2: Job Moderation
|  |  |- SUB: Disable job (RPC: disable_job_secure)
|  |  |- SUB: Toggle verification status
|  |- FEATURE 4.3: Analytics
|     |- SUB: Job posting stats
|     |- SUB: Application funnel
|
|- SUB-MODULE 5: AI Features
   |- FEATURE 5.1: AI Job Post Assistant
   |  |- SUB: Parse JD -> structured fields
   |  |- SUB: Generate description suggestions
   |- FEATURE 5.2: Career Fit Score
   |  |- SUB: AI match scoring (future)
   |- FEATURE 5.3: Weekly Digest
      |- SUB: Email digest of matching jobs (BROKEN)
```

---

## 5. DATABASE TABLES

| Table | Purpose | RLS |
|-------|---------|-----|
| `jobs` | Job postings | FORCE (11 policies) |
| `job_applications` | Applications | FORCE |
| `job_alerts` | User alert preferences | YES |
| `job_bookmarks` | Saved jobs | YES |
| `offer_letters` | Offer letters sent | YES |
| `companies` | Company profiles | YES |
| `companies` | Company profiles | YES |

---

## 6. KNOWN BUGS & SECURITY GAPS

### 6.1 P0 — Unsafe Direct DB Writes (Legacy Components)

| Component | File | Risk |
|-----------|------|------|
| `JobDetail.js` | `frontend/src/components/Jobs/JobDetail.js` | Direct `delete()` on `jobs` table (P0) |
| `PostJobWithLink.js` | `frontend/src/components/Jobs/PostJobWithLink.js` | Direct `insert()` on `jobs` table (P0) |
| `JobApplyForm.js` | `frontend/src/components/Jobs/JobApplyForm.js` | Direct `insert()` on `job_applications` (P1, unused) |

**Evidence:** `FADOS_SURFACE_MAP.md` Section 2.3

### 6.2 P1 — Broken Cron Jobs

| Cron Job | Schedule | Target | Status |
|----------|----------|--------|--------|
| `process-job-alerts-hourly` | `0 * * * *` | `/functions/v1/process-job-alerts-ai` | **MISSING** — function does not exist |
| `send-weekly-digest-sunday` | `30 3 * * 0` | `/functions/v1/send-weekly-digest` | **BROKEN** — placeholder secrets |

**Evidence:** `FADOS_DISCOVERY_REPORT.md` Section 2.2

### 6.3 P1 — Over-Permissive Legacy Policy (Fixed in Live DB)

`jobs_select_only_non_rejected` policy was over-permissive in schema but has been DROPPED by migration `20260613`. Risk if migration not applied.

---

## 7. CLAIMSAFETY CHECKPOINT

```
Status:         proven (5 site roles, permission-based access)
                proven (3 P0/P1 security gaps in legacy components)
                proven (2 broken cron jobs)
                proven (employer cannot apply, student cannot post)
                unknown (whether all RPCs are SECURITY DEFINER)

Allowed claim:  The Job Portal has role-based permissions with employer
                posting focus, student application focus, and admin oversight.
                Legacy components perform unsafe direct writes.

Forbidden claim: The module is production-ready without P0 fixes.
                Cron jobs are functional.

Next action:    1. Remove/replace legacy unsafe components
                2. Fix or disable broken cron jobs
                3. Verify all RPCs use SECURITY DEFINER
```

---

## 8. KEY SOURCE FILES

- `frontend/src/App.js:306-339` — Route definitions
- `frontend/src/components/Jobs/JobListingsPage.js` — Main listing
- `frontend/src/components/Jobs/JobDetails.js` — Detail + apply
- `frontend/src/components/Jobs/PostJob.js` — 3-step wizard
- `frontend/src/components/Jobs/ManageJobApplications.js` — Employer view
- `frontend/src/components/Jobs/JobApplicationStatus.js` — Applicant view
- `frontend/src/components/Jobs/ApplyDialog.jsx` — In-app apply
- `schema.sql:5956` — `jobs` table
- `schema.sql:13424` — `job_applications` table
- `schema.sql:5220` — `job_alerts` table
- `FADOS_DISCOVERY_REPORT.md` — Full Job Portal discovery
- `FADOS_SURFACE_MAP.md` — Complete surface inventory
