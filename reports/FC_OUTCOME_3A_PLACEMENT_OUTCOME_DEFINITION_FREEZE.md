# Stage FC-OUTCOME-3A — Placement Outcome Definition Freeze

**Mode:** Documentation-only. No code, no migrations, no DB writes, no deployment.
**Date:** 2026-07-01
**Branch context:** `local-source-of-truth-2026-06-25`
**Personas invoked:** FounderCEO, FounderCTO, ProductManager, DatabaseRLS, QAEngineer, SalesGTM, EnterpriseProdReadiness, ClaimSafety, DocumentationOS
**Sources of truth:**
- `reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md`
- `reports/FC_OUTCOME_2_P0_LEADERSHIP_SUMMARY_DASHBOARD_REPORT.md`
- `reports/FC_OUTCOME_2_P0_VERIFY_REPORT.md`

---

## 1. Executive verdict

**Eleven placement outcome metrics are provisionally frozen for P1 planning.** Each has a confirmed numerator, denominator, source table, status-value filter, deduplication rule, and role-visibility rule derived from direct inspection of the repository's migrations, RPCs, UI, and live production data — not from assumptions.

**The single biggest P1 blocker has been resolved: placement_status vs placement_stage.** Live production evidence proves `placement_status` is the canonical column updated by the pipeline, while `placement_stage` is stale. All P1 metrics therefore use `placement_status`.

**The denominator for placement percentage is frozen as a recommendation with a founder-override clause.** Because the repo does not store a pre-computed "eligible students" table, the recommended default is the non-sensitive `profiles.placement_profile_complete` flag. If the founder chooses to include all approved students regardless of profile completeness, that is a documented, explicit decision — not a hidden assumption.

**Higher studies and entrepreneurship remain excluded from P1** because no source table exists for these outcomes. They require a new `placement_outcomes` table (P1+ or P2).

**No code, no migration, no DB write, no deployment, no accreditation claim.** This document is the single source of truth for placement outcome definitions until a successor freeze replaces it.

**ClaimSafety status:** Definitions frozen only. No build, no readiness, no accreditation claim. Gate tag: `FC-OUTCOME-3A-FREEZE-ONLY | EVIDENCE-GATED | NO-ACCR-CLAIM`.

---

## 2. Current placement data sources

| Source table | Purpose | Key columns | Notes |
|--------------|---------|-------------|-------|
| `public.placement_drives` | Container for a recruitment drive. | `id`, `academic_year`, `season`, `status`, `company_id`, `is_deleted` | `academic_year` is text, not a date range. |
| `public.jobs` | Job postings linked to drives. | `id`, `placement_drive_id`, `company_name`, `company_id`, `status`, `approval_status` | `company_name` is the job-level display name. |
| `public.job_applications` | Applications to jobs/drives. | `id`, `applicant_id`, `job_id`, `placement_drive_id`, `status`, `placement_status`, `placement_stage`, `offer_response_status`, `created_at` | `placement_status` is canonical. `placement_stage` is stale. |
| `public.profiles` | Student identity. | `id`, `role`, `approval_status`, `is_deleted`, `department`, `batch`, `placement_profile_complete` | Non-sensitive flag for placement profile completeness. |
| `public.student_placement_profiles` | Sensitive placement data. | `id`, `profile_id`, `cgpa`, `backlog_status`, `certifications`, `placement_profile_complete` | Strict RLS; used by eligibility checker. |
| `public.placement_eligibility_rules` | Drive/job eligibility rules. | `id`, `placement_drive_id`, `job_id`, `min_cgpa`, `max_backlogs`, `eligible_departments`, `eligible_batches`, `is_active` | Rules are dynamic; no stored eligibility list. |
| `public.placement_eligibility_overrides` | Manual per-application overrides. | `id`, `application_id`, `eligible`, `reason` | Overrides the rule-based result. |
| `public.offer_letters` | Offer letters sent to applicants. | `id`, `application_id`, `applicant_id`, `status`, `sent_at` | Source of truth for offer documents. |
| `public.companies` | Company registry. | `id`, `name`, `is_deleted` | Official company name. |

---

## 3. Existing per-drive reports

The following read-only RPCs already exist. They are **per-drive only** and are preserved for P1 reuse.

| RPC | Source | Columns returned | Status filter | Limitation |
|-----|--------|------------------|---------------|------------|
| `get_placement_drive_summary(p_drive_id)` | `placement_drives` + `jobs` + `job_applications` | `total_jobs`, `total_applications`, `total_shortlisted`, `total_offers`, `total_hired` | Uses `placement_stage` (stale) | ⚠ Must be updated to use `placement_status` for P1. |
| `get_department_placement_report(p_drive_id)` | `profiles` + `job_applications` | `department`, `total_applications`, `total_shortlisted`, `total_offered`, `total_hired` | Uses `placement_status` | Per-drive only. |
| `get_batch_placement_report(p_drive_id)` | `profiles` + `job_applications` | `batch`, `total_applications`, `total_shortlisted`, `total_offered`, `total_hired` | Uses `placement_status` | Per-drive only. |
| `get_company_hiring_report(p_drive_id)` | `jobs` + `job_applications` | `company_name`, `total_jobs`, `total_applications`, `total_offered`, `total_hired` | Uses `placement_status` | Per-drive only; groups by `jobs.company_name`. |
| `get_unplaced_students(p_drive_id)` | `profiles` + `student_placement_profiles` + `job_applications` | `profile_id`, `full_name`, `email`, `department`, `batch`, `cgpa` | `ja.id IS NULL` | Defines "unplaced" as "never applied to this drive" — not "eligible but not hired". |
| `get_eligible_students_for_drive(p_drive_id, p_job_id)` | `profiles` + `student_placement_profiles` | `profile_id`, `email`, `full_name`, `department`, `batch`, `cgpa`, `backlog_status`, `is_eligible` | Rule-based eligibility | Returns ALL students with eligibility flag; does not filter to only eligible. |

---

## 4. Missing cross-drive / institution-wide reports

The following capabilities do **not** exist and are required for P1:

| Missing capability | Why it is needed | New RPC required? |
|----------------------|------------------|-----------------|
| Cross-drive placement percentage | Institution-wide outcome metric | **Yes** — `get_placement_outcome_summary(p_academic_year)` |
| Total eligible students (institution-wide) | Placement percentage denominator | **Yes** — requires agreed definition |
| Distinct applied students (institution-wide) | Funnel top | **Yes** |
| Distinct shortlisted students (institution-wide) | Funnel stage | **Yes** |
| Distinct interviewed students (institution-wide) | Funnel stage | **Yes** |
| Distinct offer recipients (institution-wide) | Funnel stage | **Yes** |
| Distinct final placed students (institution-wide) | Funnel bottom | **Yes** |
| Department-wise placement summary | Grouping by `profiles.department` | **Yes** (cross-drive) |
| Batch-wise placement summary | Grouping by `profiles.batch` | **Yes** (cross-drive) |
| Company-wise offers (cross-drive) | Grouping by `jobs.company_name` | **Yes** |
| Unplaced students (eligible minus placed) | Accreditation evidence support | **Yes** |

---

## 5. Frozen placement metric definitions

All P1 placement metrics use `job_applications.placement_status` as the canonical pipeline column. The complete allowed enum is:

```text
'applied', 'in_review', 'shortlisted', 'interview_scheduled', 'interview_completed', 'offered', 'hired', 'rejected', 'withdrawn'
```

`placement_stage` is **not used** for P1 reporting because live data proves it is stale (185 rows differ from `placement_status`, all showing `placement_stage = 'applied'`).

### 5.1 total_eligible_students

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Approved students whose placement profile is marked complete. |
| **Recommended numerator** | `COUNT(*) FROM public.profiles WHERE role = 'student' AND approval_status = 'approved' AND COALESCE(is_deleted, false) = false AND placement_profile_complete = true` |
| **Denominator** | n/a (absolute count) |
| **Source table** | `public.profiles` |
| **Status values used** | `role = 'student'`, `approval_status = 'approved'`, `is_deleted = false` |
| **Dedup rule** | None — `profiles.id` is PK. |
| **Date range** | Filtered by `academic_year` via `batch` if needed; point-in-time count otherwise. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Founder option** | The default uses `placement_profile_complete = true`. If the founder wants to include all approved students, item 1 in the approval checklist (Section 21) must be signed. |
| **Claim-safety** | Must be labeled "Eligible Placement Students (Profile-Complete)" or "Eligible Placement Students (All Approved)" depending on founder choice. |

### 5.2 applied_students

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Distinct students who have applied to at least one job/drive in the selected scope. |
| **Numerator** | `COUNT(DISTINCT ja.applicant_id) FROM public.job_applications ja WHERE ja.placement_status IS NOT NULL` (plus academic-year/drive scope) |
| **Denominator** | n/a |
| **Source table** | `public.job_applications` |
| **Status values used** | Any non-null `placement_status` (applied through hired, rejected, withdrawn). |
| **Dedup rule** | `DISTINCT applicant_id` — a student with 10 applications counts as 1. |
| **Date range** | Filtered by `placement_drives.academic_year` or `ja.created_at` window. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Safe to display as "Applied Students". |

### 5.3 shortlisted_students

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Distinct students who have been shortlisted in at least one application in the selected scope. |
| **Numerator** | `COUNT(DISTINCT ja.applicant_id) FROM public.job_applications ja WHERE ja.placement_status = 'shortlisted'` |
| **Source table** | `public.job_applications` |
| **Status values used** | `placement_status = 'shortlisted'` |
| **Dedup rule** | `DISTINCT applicant_id` — multiple shortlisted applications count as 1. |
| **Date range** | Filtered by scope. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Safe to display as "Shortlisted Students". |

### 5.4 interviewed_students

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Distinct students who have reached any interview stage in at least one application. |
| **Numerator** | `COUNT(DISTINCT ja.applicant_id) FROM public.job_applications ja WHERE ja.placement_status IN ('interview_scheduled', 'interview_completed')` |
| **Source table** | `public.job_applications` |
| **Status values used** | `placement_status IN ('interview_scheduled', 'interview_completed')` |
| **Dedup rule** | `DISTINCT applicant_id` — multiple interviews count as 1. |
| **Date range** | Filtered by scope. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must be labeled "Interviewed Students (Scheduled + Completed)". |

### 5.5 offers_received

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Distinct students who have received at least one offer in the selected scope. |
| **Numerator** | `COUNT(DISTINCT ja.applicant_id) FROM public.job_applications ja WHERE ja.placement_status = 'offered'` |
| **Source table** | `public.job_applications` |
| **Status values used** | `placement_status = 'offered'` |
| **Dedup rule** | `DISTINCT applicant_id` — a student with 5 offers counts as 1. |
| **Date range** | Filtered by scope. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must be labeled "Students with Offers" (student-level), not "Total Offers" (application-level). |

### 5.6 final_placed_students

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Distinct students who have been hired in at least one application in the selected scope. |
| **Numerator** | `COUNT(DISTINCT ja.applicant_id) FROM public.job_applications ja WHERE ja.placement_status = 'hired'` |
| **Source table** | `public.job_applications` |
| **Status values used** | `placement_status = 'hired'` |
| **Dedup rule** | `DISTINCT applicant_id` — a student with 3 hired applications counts as 1 placed. |
| **Date range** | Filtered by scope. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must be labeled "Final Placed Students" or "Placed Students". Do NOT label as "Total Jobs Accepted" (that would count applications). |

### 5.7 placement_percentage

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Percentage of eligible placement students who are finally placed. |
| **Numerator** | `final_placed_students` (distinct applicant_id where `placement_status = 'hired'`) |
| **Denominator** | `total_eligible_students` (default: approved students with `placement_profile_complete = true`) |
| **Formula** | `(final_placed_students / total_eligible_students) × 100`, rounded to 1 decimal place. |
| **Source tables** | `public.job_applications`, `public.profiles` |
| **Status values** | numerator: `hired`; denominator: `student`, `approved`, `is_deleted=false`, `placement_profile_complete=true` (default) |
| **Dedup rule** | Both numerator and denominator use distinct student IDs. |
| **Date range** | Filtered by `placement_drives.academic_year` (or all drives if no academic year selected). |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must display the denominator definition in a footnote: "Placement % = distinct placed students / distinct eligible placement students (profile-complete)." |

### 5.8 department_wise_placement

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Placement summary grouped by student department. |
| **Numerator** | Per department: `COUNT(DISTINCT ja.applicant_id) FILTER (WHERE ja.placement_status = 'hired')` |
| **Denominator** | Per department: `COUNT(DISTINCT eligible_profile_id) FILTER (WHERE department = X)` |
| **Formula** | `(placed_in_dept / eligible_in_dept) × 100` per department. |
| **Source tables** | `public.job_applications`, `public.profiles`, `public.jobs`, `public.placement_drives` |
| **Dedup rule** | Distinct student IDs per department. |
| **Date range** | Filtered by `academic_year`. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must label "%" as "Department Placement % (Placed / Eligible)". |

### 5.9 batch_wise_placement

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Placement summary grouped by student batch. |
| **Numerator** | Per batch: `COUNT(DISTINCT ja.applicant_id) FILTER (WHERE ja.placement_status = 'hired')` |
| **Denominator** | Per batch: `COUNT(DISTINCT eligible_profile_id) FILTER (WHERE batch = X)` |
| **Formula** | `(placed_in_batch / eligible_in_batch) × 100` per batch. |
| **Source tables** | `public.job_applications`, `public.profiles`, `public.jobs`, `public.placement_drives` |
| **Dedup rule** | Distinct student IDs per batch. |
| **Date range** | Filtered by `academic_year`. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must label "%" as "Batch Placement % (Placed / Eligible)". |

### 5.10 company_wise_offers

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Offers and hires grouped by company. |
| **Numerator** | Per company: `COUNT(DISTINCT ja.applicant_id) FILTER (WHERE ja.placement_status = 'offered')` and `COUNT(DISTINCT ja.applicant_id) FILTER (WHERE ja.placement_status = 'hired')` |
| **Denominator** | n/a (absolute counts per company) |
| **Source tables** | `public.job_applications`, `public.jobs`, `public.placement_drives` |
| **Grouping** | `jobs.company_name` (job-level display name) or `companies.name` (official registry). Default: `jobs.company_name` for consistency with existing `get_company_hiring_report`. |
| **Dedup rule** | `DISTINCT applicant_id` per company. A student with offers from 2 companies counts once per company. |
| **Date range** | Filtered by `academic_year`. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must label "Offers by Company (Student Count)" and "Hires by Company (Student Count)". Do NOT label as "Total Offers" (application-level). |

### 5.11 unplaced_students

| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Eligible placement students who are not finally placed. |
| **Numerator** | `total_eligible_students - final_placed_students` |
| **Denominator** | n/a |
| **Source tables** | Derived from `public.profiles` and `public.job_applications` |
| **Dedup rule** | Distinct student IDs. |
| **Date range** | Filtered by `academic_year`. |
| **Role visibility** | admin, super_admin, placement_officer only. |
| **Claim-safety** | Must be labeled "Unplaced Eligible Students" (eligible minus placed). Do NOT label as "Students Who Never Applied" (that is the existing per-drive definition). |

---

## 6. Denominator decision for placement percentage

**Recommended default (frozen):**
```sql
SELECT COUNT(DISTINCT p.id)
FROM public.profiles p
WHERE p.role = 'student'
  AND p.approval_status = 'approved'
  AND COALESCE(p.is_deleted, false) = false
  AND p.placement_profile_complete = true;
```

**Rationale:**
- The repo does not have a pre-computed `eligible_students` table.
- The rule-based eligibility checker (`check_student_eligibility_for_profile`) is per-drive/job and cannot be run institution-wide without iterating every drive rule.
- `profiles.placement_profile_complete` is a non-sensitive, admin-visible flag explicitly designed for this purpose (Phase 0C migration comment).
- Using a stored flag makes the denominator deterministic and defensible, not a runtime guess.

**Founder override options (must be explicit):**
| Option | Definition | Risk |
|--------|------------|------|
| **A (recommended)** | `placement_profile_complete = true` | Lower — only students who completed placement profile. |
| **B** | All approved students (`placement_profile_complete` ignored) | Higher — includes students who may not be seeking placement. |
| **C** | All approved students with active `student_placement_profiles` row | Requires joining sensitive table. |
| **D** | All approved students in selected `batch`/`department` | Must be combined with A or B. |

**Default for P1 build: Option A.** If the founder selects B, C, or D, the UI must state the denominator basis clearly.

---

## 7. Numerator decision for final placed students

**Frozen:** A student is "final placed" if they have at least one job application with `placement_status = 'hired'` in the selected scope.

```sql
SELECT COUNT(DISTINCT ja.applicant_id)
FROM public.job_applications ja
JOIN public.jobs j ON j.id = ja.job_id
JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
WHERE ja.placement_status = 'hired'
  AND pd.academic_year = 'SELECTED_YEAR'
  AND COALESCE(pd.is_deleted, false) = false;
```

**Rationale:**
- `hired` is the terminal positive status in the `placement_status` enum.
- `offer_response_status = 'accepted'` is **not** used because a student may accept an offer and later be marked `hired` separately.
- The `placement_status` column is actively populated in production (31 hired rows, 1 distinct hired student).
- A student with multiple `hired` applications counts once.

---

## 8. Deduplication rules

| Metric | Dedup rule | Reason |
|--------|------------|--------|
| total_eligible_students | None (PK) | One profile row per student. |
| applied_students | `DISTINCT applicant_id` | 10 applications = 1 student. |
| shortlisted_students | `DISTINCT applicant_id` | Multiple shortlisted applications = 1 student. |
| interviewed_students | `DISTINCT applicant_id` | Multiple interviews = 1 student. |
| offers_received | `DISTINCT applicant_id` | Multiple offers = 1 student. |
| final_placed_students | `DISTINCT applicant_id` | Multiple hired applications = 1 placed. |
| placement_percentage | Distinct placed / distinct eligible | Prevents double-counting from multiple offers. |
| department_wise_placement | `DISTINCT applicant_id` per department | Student belongs to one department. |
| batch_wise_placement | `DISTINCT applicant_id` per batch | Student belongs to one batch. |
| company_wise_offers | `DISTINCT applicant_id` per company | A student can appear once per company. |
| unplaced_students | `eligible_set - placed_set` | Set difference of distinct IDs. |

**Application-level vs student-level distinction:**
- The existing per-drive reports count applications (`COUNT(DISTINCT ja.id)`).
- P1 institution-wide metrics count students (`COUNT(DISTINCT ja.applicant_id)`) for all funnel and outcome metrics.
- `company_wise_offers` counts students per company, not offer documents.

---

## 9. Academic-year and placement-season rules

| Rule | Frozen value |
|------|--------------|
| **Canonical period selector** | `placement_drives.academic_year` (text). |
| **Default scope** | All non-deleted drives matching the selected academic year. |
| **Season filter** | Optional `placement_drives.season` (`spring`, `summer`, `autumn`, `winter`). |
| **Drive status** | Include drives with any status except `is_deleted = true`. Draft/open/closed/cancelled drives are all included if they have applications. |
| **Data quality issue** | Production has inconsistent `academic_year` formats (`"2026-2027"` vs `"2026-27"`). P1 UI must either normalize input or allow free-text selection. |
| **Application `created_at` window** | Not used for P1. Academic year is the period source of truth. |

**Frozen convention:** All P1 placement metrics are filtered by `placement_drives.academic_year`. No windowing by `job_applications.created_at`.

---

## 10. Department/batch/company grouping rules

| Dimension | Source column | Grouping rule | Null handling |
|-----------|---------------|---------------|---------------|
| **Department** | `profiles.department` | `GROUP BY p.department` | `COALESCE(p.department, 'Unknown')` |
| **Batch** | `profiles.batch` | `GROUP BY p.batch` | `COALESCE(p.batch, 'Unknown')` |
| **Company** | `jobs.company_name` (default) or `companies.name` | `GROUP BY jobs.company_name` | `COALESCE(jobs.company_name, 'Unknown')` |

**Company grouping decision:** Default to `jobs.company_name` because:
- Existing per-drive `get_company_hiring_report` uses `j.company_name`.
- `jobs.company_id` is nullable and not always populated.
- Using `companies.name` requires a LEFT JOIN and risks losing jobs with no company link.

**Founder option:** If official company names are required, the build can switch to `companies.name` with a fallback to `jobs.company_name`. This must be documented in the P1 build spec.

---

## 11. Placement status / placement stage reconciliation

**Finding from live production data:**
- `placement_status` is actively populated and updated by the pipeline (`update_application_pipeline_status`, `schedule_interview`, `record_interview_feedback`).
- `placement_stage` is stale. 185 rows have `placement_stage = 'applied'` while `placement_status` shows a later stage.

**Frozen decision:**
- **All P1 placement metrics use `job_applications.placement_status`.**
- **`placement_stage` is deprecated for reporting and must not be used.**
- The existing `get_placement_drive_summary` RPC must be updated to use `placement_status` before P1 reuse (or replaced by a new P1 RPC).

**Canonical `placement_status` enum (from Phase 2 migration):**
```text
'applied', 'in_review', 'shortlisted', 'interview_scheduled', 'interview_completed', 'offered', 'hired', 'rejected', 'withdrawn'
```

**Mapping to report stages:**
| Report stage | placement_status values |
|--------------|-------------------------|
| Applied | `applied`, `in_review` (both are pre-shortlist) |
| Shortlisted | `shortlisted` |
| Interviewed | `interview_scheduled`, `interview_completed` |
| Offered | `offered` |
| Hired | `hired` |
| Rejected/Withdrawn | `rejected`, `withdrawn` (excluded from positive funnel) |

---

## 12. Eligible-student definition options

Because the repo does not store a pre-computed eligibility list, the following options are documented. The recommended default is Option A.

| Option | Name | Definition | Pros | Cons |
|--------|------|------------|------|------|
| **A** | Profile-complete | Approved students with `profiles.placement_profile_complete = true`. | Simple, deterministic, non-sensitive, defensible. | May exclude students who are eligible but have not completed profile. |
| **B** | All approved students | All approved students regardless of profile completeness. | Maximum inclusion. | Includes students who may not be seeking placement. |
| **C** | Rule-based per drive | Distinct students eligible for at least one drive in the academic year per `check_student_eligibility_for_profile`. | Matches actual drive eligibility. | Computationally expensive; requires iterating all drives; rules may be missing. |
| **D** | Applied-only | Distinct students who applied to at least one drive. | Easy to compute. | Conflates "eligible" with "applied"; not a true eligibility count. |

**P1 default:** Option A.
**Founder must sign off** on the denominator choice in Section 21 before FC-OUTCOME-3B build begins.

---

## 13. Metrics approved for P1 build

The following 11 metrics are **provisionally frozen** for P1 build. They may only be built after the founder signs off on items in Section 21.

| # | Metric | Status |
|---|--------|--------|
| 1 | total_eligible_students | Frozen (Option A default) |
| 2 | applied_students | Frozen |
| 3 | shortlisted_students | Frozen |
| 4 | interviewed_students | Frozen |
| 5 | offers_received | Frozen |
| 6 | final_placed_students | Frozen |
| 7 | placement_percentage | Frozen (Option A denominator) |
| 8 | department_wise_placement | Frozen |
| 9 | batch_wise_placement | Frozen |
| 10 | company_wise_offers | Frozen |
| 11 | unplaced_students | Frozen |

---

## 14. Metrics excluded from P1

| Metric | Reason | Stage |
|--------|--------|-------|
| higher_studies | No source table or field captures higher-studies outcome. | P1+ (requires `placement_outcomes` table) |
| entrepreneurship/self_employment | No source table or field captures entrepreneurship outcome. | P1+ (requires `placement_outcomes` table) |
| total_offers (application-level) | P1 intentionally counts student-level offers to avoid confusion. | Defer to application-level report if needed |
| salary/CTC aggregation | No salary fields in offer_letters or job_applications. | P2+ (requires new fields) |
| dream company / super-dream metrics | No classification data. | P2+ |

---

## 15. Higher studies and entrepreneurship blocker

| Outcome | Source | Blocker | Proposed future table |
|---------|--------|---------|----------------------|
| Higher studies | None | No field exists. | `placement_outcomes` table with `outcome_type = 'higher_studies'` |
| Entrepreneurship / self-employment | None | No field exists. | `placement_outcomes` table with `outcome_type = 'entrepreneurship'` |

**`placement_outcomes` proposed schema (P1+ only):**
```sql
id uuid,
profile_id uuid REFERENCES profiles(id),
academic_year text,
outcome_type text CHECK (outcome_type IN ('hired', 'higher_studies', 'entrepreneurship', 'other')),
outcome_detail text,
institution_or_company_name text,
evidence_url text,
verified_by uuid,
verified_at timestamptz,
status text CHECK (status IN ('pending', 'verified', 'rejected'))
```

**No build until the table and verification workflow are frozen in a separate P1+ stage.**

---

## 16. Source table / RPC mapping

| Metric | Source tables | Existing RPC reusable? | New RPC needed? |
|--------|---------------|------------------------|-----------------|
| total_eligible_students | `profiles` | None | Yes — `get_placement_outcome_summary` or dedicated RPC |
| applied_students | `job_applications`, `jobs`, `placement_drives` | None | Yes |
| shortlisted_students | `job_applications`, `jobs`, `placement_drives` | None | Yes |
| interviewed_students | `job_applications`, `jobs`, `placement_drives` | None | Yes |
| offers_received | `job_applications`, `jobs`, `placement_drives` | None | Yes |
| final_placed_students | `job_applications`, `jobs`, `placement_drives` | None | Yes |
| placement_percentage | `profiles`, `job_applications`, `jobs`, `placement_drives` | None | Yes |
| department_wise_placement | `profiles`, `job_applications`, `jobs`, `placement_drives` | `get_department_placement_report` (per-drive only) | Yes — cross-drive version |
| batch_wise_placement | `profiles`, `job_applications`, `jobs`, `placement_drives` | `get_batch_placement_report` (per-drive only) | Yes — cross-drive version |
| company_wise_offers | `job_applications`, `jobs`, `placement_drives` | `get_company_hiring_report` (per-drive only) | Yes — cross-drive version |
| unplaced_students | `profiles`, `job_applications`, `jobs`, `placement_drives` | `get_unplaced_students` (per-drive, wrong definition) | Yes — eligible minus placed |

**Recommended P1 RPC architecture:**
- One primary RPC: `get_placement_outcome_summary(p_academic_year TEXT, p_department TEXT DEFAULT NULL, p_batch TEXT DEFAULT NULL)`
- Returns JSON with the 11 frozen metrics plus drill-down arrays for department, batch, company, and unplaced students.
- Single RPC avoids N+1 calls from the frontend.

---

## 17. Role visibility rules

| Metric | Visible to | Body-check pattern |
|--------|------------|-------------------|
| All P1 placement metrics | admin, super_admin, placement_officer | Same as existing placement RPCs: `role = ANY(ARRAY['admin','super_admin','placement_officer']::app_role_enum[]) AND approval_status = 'approved' AND is_deleted = false` |
| Students / alumni / public | NOT visible | No grant; body-check raises. |
| Employers | NOT visible | No grant. |

**No new roles.** The existing `placement_officer` role is sufficient.

**Grant pattern:** `GRANT EXECUTE TO authenticated` (safe because body-check raises for non-authorized roles) + `REVOKE EXECUTE FROM anon, PUBLIC`.

---

## 18. Export rules

| Export format | P1 | Notes |
|---------------|-----|-------|
| CSV | Yes | Reuse `downloadCSV` from `utils/csv.js`. |
| Branded PDF | No | Deferred to P2. |

**Export content rules:**
- Filename: `placement-outcome-report-{academic_year}-{YYYY-MM-DD}.csv`
- Header row must include: report name, denominator definition, date generated, "Admin-Only — Evidence Preparation Support".
- Funnel CSV rows: metric, label, value, definition, source table.
- Drill-down CSV rows: department/batch/company, eligible, applied, shortlisted, interviewed, offered, hired, unplaced, placement_percentage.
- Unplaced-students CSV (separate export): profile_id, full_name, email, department, batch, eligible_status.
- No raw PII beyond what is necessary for the unplaced-students report (already admin-gated).

---

## 19. Claim-safe wording

The following wording is mandatory for all UI, exports, and documentation related to placement outcomes:

| Allowed wording | Forbidden wording |
|----------------|-------------------|
| "Placement Outcome Summary" | "Placement Rate Guarantee" |
| "Placement Percentage (Placed / Eligible)" | "100% Placement" |
| "Students with Offers" | "Total Offers" (unless application-level is explicitly labeled) |
| "Eligible Placement Students (Profile-Complete)" | "All Eligible Students" (without definition) |
| "Unplaced Eligible Students" | "Unplaced Students" (without eligibility context) |
| "Accreditation Evidence Preparation Support" | "NAAC-ready", "NIRF-ready", "NBA-ready", "AISHE-ready" |
| "Supports evidence assembly for accreditation" | "Accreditation-compliant" |

**Mandatory disclaimer (on every placement outcome page and export):**
> "Placement percentages are calculated from the institution's existing application data using the frozen definitions in FC-OUTCOME-3A. This is an Evidence Preparation Support tool. It is NOT an official NAAC, NBA, NIRF, or AISHE submission, and does not guarantee accreditation readiness or placement outcomes."

---

## 20. Forbidden claims list

The following must NOT be claimed at any point during or after P1:

1. "NAAC-ready" / "NIRF-ready" / "NBA-ready" / "AISHE-ready"
2. "Accreditation-compliant" / "fully compliant"
3. "100% placement" / "guaranteed placement"
4. "Official placement statistics"
5. "Higher studies tracking" (no source data)
6. "Entrepreneurship outcome tracking" (no source data)
7. "Dream company" / "super-dream company" metrics (no classification data)
8. "Salary / CTC aggregation" (no salary fields)
9. "Real-time placement outcomes" (RPCs read snapshot data)
10. "Total Offers" when the metric is actually distinct students with offers
11. "Unplaced Students" without specifying "eligible" and the denominator
12. Any claim that the denominator includes all students without the founder's explicit sign-off

---

## 21. Approval checklist before FC-OUTCOME-3B build

Before the P1 build prompt is authorized, the following must be confirmed:

| # | Check | Status |
|---|-------|--------|
| 1 | All 11 P1 placement metrics have frozen definitions in this document. | ✅ Done |
| 2 | Canonical column is `placement_status`; `placement_stage` is deprecated. | ✅ Done |
| 3 | `placement_status` enum values are confirmed from Phase 2 migration. | ✅ Done |
| 4 | Denominator choice is documented (default: Option A, profile-complete). | ✅ Done |
| 5 | Numerator for final placed students is `placement_status = 'hired'` (distinct applicant_id). | ✅ Done |
| 6 | Deduplication rules are frozen (distinct student IDs for all funnel metrics). | ✅ Done |
| 7 | Academic-year selector is `placement_drives.academic_year` (text). | ✅ Done |
| 8 | Department/batch/company grouping rules are frozen. | ✅ Done |
| 9 | Role visibility is admin/super_admin/placement_officer only. | ✅ Done |
| 10 | Higher studies and entrepreneurship are excluded from P1. | ✅ Done |
| 11 | Forbidden claims list and accreditation wording are frozen. | ✅ Done |
| 12 | Founder signs off on denominator Option A (profile-complete) or selects an alternative with explicit rationale. | ⏳ Pending founder sign-off |
| 13 | Founder signs off on grouping by `jobs.company_name` (not `companies.name`). | ⏳ Pending founder sign-off |
| 14 | Founder signs off that P1 builds a single cross-drive RPC (`get_placement_outcome_summary`) rather than 11 separate RPCs. | ⏳ Pending founder sign-off |
| 15 | Founder signs off that `unplaced_students` = eligible minus placed (not "never applied"). | ⏳ Pending founder sign-off |

**Gate:** Items 12-15 require explicit founder sign-off before FC-OUTCOME-3B build begins. Items 1-11 are complete.

---

## Appendix — Evidence references

| Claim in this document | Evidence file / data |
|------------------------|---------------------|
| `placement_status` enum | `20260621_phase2_applicant_pipeline_eligibility.sql:35-49` |
| `placement_stage` enum | `20260619000003_phase0c_placement_schema_foundation.sql:230-235` |
| `placement_status` is updated by pipeline | `20260621_phase2_applicant_pipeline_eligibility.sql:393-490` (`update_application_pipeline_status`) |
| `placement_stage` is stale | Production query: 185 rows where `placement_stage = 'applied'` but `placement_status` is later stage |
| `placement_status` live values | Production: offered=50, interview_completed=37, hired=31, shortlisted=31, rejected=21, applied=19, interview_scheduled=14, in_review=1 |
| Per-drive report RPCs | `20260622000006_phase5a2_placement_report_rpcs.sql:21-201` |
| `get_placement_drive_summary` uses `placement_stage` | `20260619000003_phase0c_placement_schema_foundation.sql:699-709` |
| `check_student_eligibility_for_profile` | `20260621_phase2_applicant_pipeline_eligibility.sql:143-212` |
| `get_eligible_students_for_drive` returns all students with flag | `20260621_phase2_applicant_pipeline_eligibility.sql:317-386` |
| `profiles.placement_profile_complete` exists and is non-sensitive | `20260619000003_phase0c_placement_schema_foundation.sql:137-140` |
| `academic_year` inconsistent formats | Production query: `"2026-2027"` (1 drive), `"2026-27"` (320 drives) |
| Sparse placement drive linkage | Production query: 204 applications, only 26 linked to drives |

---

## ClaimSafety checkpoint

- **Status:** Placement outcome definitions frozen (documentation-only). No code, no migrations, no DB writes, no deployment.
- **Allowed claim:** "Eleven P1 placement outcome metrics have been defined, sourced, and frozen with evidence-backed formulas, status filters, deduplication rules, and role-visibility rules. The canonical column is `placement_status`; `placement_stage` is deprecated. The denominator default is profile-complete approved students, pending founder sign-off."
- **Forbidden claim:** "Metrics are validated, tested, production-ready, or accreditation-ready." They are defined only; runtime validation and build are separate stages.
- **Next action:** Founder signs off items 12-15 in Section 21, then authorizes the FC-OUTCOME-3B build prompt.
- **Gate tag:** `FC-OUTCOME-3A-FREEZE-ONLY | EVIDENCE-GATED | NO-ACCR-CLAIM`
