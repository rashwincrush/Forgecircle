# Stage FC-OUTCOME-2 — Outcome Evidence Center MVP Implementation Plan

**Mode:** Discovery-to-plan only. No implementation, no migrations, no DB mutation, no deployment.
**Date:** 2026-07-01
**Branch context:** `local-source-of-truth-2026-06-25`
**Personas invoked:** FounderCEO, FounderCTO, ProductManager, SalesGTM, PricingArchitect, EnterpriseProdReadiness, DatabaseRLS, SecurityAudit, QAEngineer, ClaimSafety, HandoverOS, DocumentationOS

---

## 1. Executive verdict

**MVP feasibility verdict: FEASIBLE WITH EVIDENCE-GATED SCOPE.**

The repository already contains the raw data primitives needed to produce leadership-ready outcome reports: per-drive placement reports, alumni-giving analytics export, mentorship session tracking, event RSVP/payment records, and an admin dashboard metrics RPC. The Outcome Evidence Center MVP is therefore primarily an **aggregation, presentation, and export layer** over existing data — not a from-scratch data build.

However, three hard constraints shape the MVP:

1. **The referenced "Stage FC-OUTCOME-1 discovery report" does not exist in this repository.** No file matching `FC_OUTCOME_1`, `FC-OUTCOME-1`, or `OUTCOME_1` was found under `reports/`, `discovery/`, or `prompts/`. The gap list in the task brief is therefore treated as **unverified input claims**, and this plan re-derives every gap from direct repo inspection. Any FC-OUTCOME-1 artifact, if it exists outside this repo, must be reconciled before Fix Mode.
2. **Two MVP metrics (`higher studies`, `entrepreneurship/self-employment`) have no source field anywhere in the schema.** They cannot be derived from existing data and must be excluded from the MVP unless a new `placement_outcomes` table is added (P1, not P0).
3. **No accreditation format mapping exists, and none can be claimed.** The Accreditation Evidence Preparation Pack is scoped to **evidence preparation support only** — explicitly NOT "NAAC-ready", "NIRF-ready", or "NBA-ready".

**Biggest implementation risk:** Metric-definition ambiguity. Several MVP metrics (placement percentage, active alumni, alumni engagement rate, event attendance rate) have no agreed numerator/denominator in the codebase. Building RPCs before definitions are frozen by the founder will produce reports that look credible but cannot be defended to an accreditation body or auditor. **Definition freeze is the P0 prerequisite, not code.**

**Smallest safe next build stage:** A single read-only `get_outcome_leadership_summary()` RPC returning only metrics that are already available or trivially derivable, plus one admin-only frontend page that renders it. No new tables, no new fields, no migrations. See Section 21.

---

## 2. Outcome Evidence Center MVP objective

Turn existing alumni, placement, events, mentorship, and giving data into **leadership-ready outcome reports** that are:

- **Evidence-backed**: every metric traces to a source table/view/RPC and, where financial, to a proof link (`proof_reference`, `proof_upload_url`, `verified_by`, `verified_at`).
- **Aggregated across drives/batches/departments**: not just per-drive, but institution-wide rollups.
- **Exportable**: CSV (already supported) and branded PDF (new utility, reusing existing `jspdf` dependency).
- **Role-gated**: admin/super_admin only for institution-wide reports; alumni see only their own referral impact (existing pattern).
- **Accreditation-evidence-preparation supportive**: structured so evidence can be assembled for NAAC/NBA/NIRF/AISHE preparation — without claiming official readiness.

**Out of scope for MVP:** scheduled reports, email delivery, public/shareable report links, multi-institution tenancy, live payment activation, official accreditation format submission.

---

## 3. Existing reusable assets

### 3.1 Placement report RPCs (per-drive, admin-only)
| RPC | File | Returns |
|-----|------|---------|
| `get_placement_drive_summary(uuid)` | `20260619000003_phase0c_placement_schema_foundation.sql:674` | total_jobs, total_applications, total_shortlisted, total_offers, total_hired |
| `get_department_placement_report(uuid)` | `20260622000006_phase5a2_placement_report_rpcs.sql:21` | department, total_applications, total_shortlisted, total_offered, total_hired |
| `get_batch_placement_report(uuid)` | `20260622000006_phase5a2_placement_report_rpcs.sql:67` | batch, total_applications, total_shortlisted, total_offered, total_hired |
| `get_company_hiring_report(uuid)` | `20260622000006_phase5a2_placement_report_rpcs.sql:113` | company_name, total_jobs, total_applications, total_offered, total_hired |
| `get_unplaced_students(uuid)` | `20260622000006_phase5a2_placement_report_rpcs.sql:157` | profile_id, full_name, email, department, batch, cgpa |
| `get_my_referral_impact()` | `20260619000003_phase0c_placement_schema_foundation.sql` | total_referrals, converted_to_application, converted_to_offer, hired (caller-scoped) |
| `fetchOfferStatusReport` (client query) | `frontend/src/api/placementApi.js:538` | job_applications with placement_status, offer_response_status |

**UI:** `frontend/src/components/Admin/placement/AdminPlacementReportsPage.jsx` — tabbed reports (overview, department, batch, company, offers, unplaced, referrals).

**Hardening:** `20260622000008_phase5a_report_rpc_admin_checks.sql` revokes anon/PUBLIC EXECUTE and verifies admin body checks.

### 3.2 Admin dashboard analytics
| RPC | File | Returns |
|-----|------|---------|
| `get_admin_dashboard_metrics()` | `20260615000019_fix_admin_dashboard_metrics_rpc.sql` | total_alumni, pending_user_approvals, active_mentorships, jobs_posted_this_month, pending_job_approvals, new_alumni_this_week, active_users, jobs_posted, applications_30d, events_published, groups_public |
| `get_admin_registration_chart(p_days)` | referenced in `AdminDashboard.js:205` | registration chart data |

**UI:** `frontend/src/components/Dashboard/AdminDashboard.js`.

### 3.3 Real analytics metrics RPCs
File: `20260617000000_analytics_real_metrics.sql`
| RPC | Returns |
|-----|---------|
| `get_job_success_rate(p_days)` | total_applications, hired_count, success_rate |
| `get_avg_time_to_fill(p_days)` | avg days to first hire |
| `get_event_satisfaction()` | avg event_feedback rating |
| `get_rsvp_rate()` | RSVP / capacity % |
| `get_mentorship_requests_this_month()` | count |
| `get_mentorship_success_rate(p_days)` | completed / total % |
| `get_avg_session_rating()` | avg mentorship_session_feedback rating |
| `get_total_attendees()` | count of `event_attendees` with status going/attended |

> **Runtime validation flag:** These RPCs reference `event_attendees` and `event_feedback`, while newer code paths use `event_rsvps` (`20251215000009_volunteer_opt_in_support.sql`) and `mentorship_session_feedback`. Table-name drift must be verified against the live DB before reuse. See Section 14.

### 3.4 Alumni-giving analytics export
| RPC | File | Returns |
|-----|------|---------|
| `export_alumni_giving_analytics(p_start_date, p_end_date, p_item_id, p_limit)` | `20260615000000_alumni_giving_analytics_export.sql` | per-campaign + aggregate row: item_id, item_title, purpose_type, status, goal_amount, currency, total_raised, contributor_count, avg_contribution, confirmed_count, verified_count, pending_count, failed_count, refunded_count, conversion_rate, started_at, ended_at, days_active, is_aggregate |

**UI:** `frontend/src/pages/AdminAlumniGivingPage.js` — Enterprise Analytics Export + Enterprise Audit Export (JSON download).

### 3.5 Mentorship data structures
- `mentorship_relationships` (mentor_id, mentee_id, status, goals, progress_percentage, end_reason, completion_date)
- `mentorship_sessions` (relationship_id, scheduled_at, started_at, ended_at, status: scheduled/in_progress/completed/cancelled/no_show, mentor_notes, goals)
- `mentorship_session_feedback` (session_id, from_user_id, to_user_id, rating, feedback_text, categories)
- RPCs: `get_mentorship_session_history(uuid)`, `create_mentorship_session`, `submit_session_feedback`

### 3.6 Export utilities
- `frontend/src/utils/csv.js` — `downloadCSV(filename, rows)` (generic CSV from array of objects).
- `frontend/src/utils/generateContributionReceipt.js` — `generateContributionReceiptPdf()` / `downloadContributionReceipt()` using `jspdf` (already a dependency). Branded PDF receipt pattern reusable for report headers/footers.
- `frontend/src/components/Admin/CSVImportExport.js` — existing CSV import/export component.

### 3.7 Role/permission model
- `app_role_enum`: `student, alumni, employer, admin, super_admin, mentor` (`20260611000003_fix_profiles_and_auth_trigger.sql`).
- Admin body-check pattern: `p.role = ANY(ARRAY['admin','super_admin']::app_role_enum[]) AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false`.
- `app_is_admin_of(auth.uid())` helper used by alumni-giving RPCs.
- `is_active_approved_user(auth.uid())` and `is_platform_admin(auth.uid())` helpers.

### 3.8 Feature flags
File: `frontend/src/hooks/useFeatureFlag.js` — `TIER_GATES` map. Existing relevant flags: `analytics_enabled`, `advanced_analytics_enabled`, `data_export_enabled`, `audit_siem_export_enabled` (all enterprise tier). Admin/super_admin bypass tier checks.

### 3.9 Audit / proof-link patterns
- **Proof-link columns** (reusable for evidence packs): `proof_reference`, `proof_upload_url`, `verified_by`, `verified_at`, `verification_notes` — present on both `alumni_giving_contributions` and `event_payment_records`.
- **Append-only audit:** `alumni_giving_audit_events` (actor_id, action_code, old_values, new_values, metadata, source).
- **Admin activity log:** `admin_actions` (action_type, target_type, description, created_at) — used by AdminDashboard recent activity.

### 3.10 Demo seed / UAT scripts
- `scripts/seed-test-data.js` (founder UAT, service-role seeding)
- `scripts/seed-local-canonical-accounts.js`
- `scripts/seed-mentorship-e2e.js`
- `scripts/seed-dashboard-stage2-fixtures.js`
- `docs/uat/FOUNDER_FULL_APP_MANUAL_UAT_SCRIPT_2026_06_27.md`

---

## 4. Confirmed missing gaps

Re-derived from direct repo inspection (FC-OUTCOME-1 report was NOT found in repo):

| # | Gap | Evidence |
|---|-----|----------|
| G1 | **Placement percentage KPI** | `get_placement_drive_summary` returns counts only, no percentage; no cross-drive rollup RPC exists. |
| G2 | **Institution-wide / cross-drive placement rollup** | All placement report RPCs take `p_drive_id UUID` — none aggregate across drives or academic_year. |
| G3 | **Alumni-specific active engagement rate** | `get_admin_dashboard_metrics` returns `active_users` (online/last-30min) and `total_alumni` — no "active alumni" definition or engagement-rate metric. |
| G4 | **Event revenue report** | No `get_event_revenue` / event analytics aggregate RPC. `event_payment_records` and `alumni_giving_contributions` (event-linked) exist but no report RPC. |
| G5 | **Main donation KPI on a leadership dashboard** | `export_alumni_giving_analytics` exists but is a JSON export, not a dashboard KPI tile. |
| G6 | **PDF / branded report exports** | Only `generateContributionReceiptPdf` (single receipt) and `downloadCSV` exist. No multi-section branded report PDF. |
| G7 | **Scheduled reports** | No scheduler, no report snapshot table, no email delivery. **Excluded from MVP.** |
| G8 | **Leadership outcomes dashboard** | No single page aggregating placement + alumni + events + mentorship + giving outcomes. |
| G9 | **NAAC/NBA/NIRF/AISHE accreditation report mapping** | No mapping table, no format templates. **MVP = evidence preparation support only.** |
| G10 | **Higher studies outcome** | No `higher_studies` field/column anywhere in schema. **Needs new field/table — exclude from P0 MVP.** |
| G11 | **Entrepreneurship / self-employment outcome** | No field anywhere. **Needs new field/table — exclude from P0 MVP.** |
| G12 | **Total eligible students aggregate** | `check_student_eligibility(uuid, uuid)` exists per-student but no aggregate count RPC. |
| G13 | **Mentor sessions completed (admin aggregate)** | `mentorship_sessions.status='completed'` is derivable but no admin aggregate RPC. |
| G14 | **Alumni mentors active aggregate** | Derivable from `mentorship_relationships` but no admin aggregate RPC. |
| G15 | **Event attendance rate** | No RPC; `event_attendees` vs `event_rsvps` table-name drift needs runtime validation. |

---

## 5. MVP report modules

### 5.1 Leadership Summary Dashboard
Single admin page aggregating the headline KPIs from all five outcome domains. Read-only. The "front door" of the Outcome Evidence Center.

### 5.2 Placement Outcome Report
Cross-drive placement rollup (by academic_year, department, batch, company) + per-drive drill-down (reuses existing per-drive RPCs). Adds placement percentage KPI. Excludes higher-studies/entrepreneurship (no source data).

### 5.3 Alumni Engagement Report
Total alumni, verified alumni, active alumni (definition-frozen), alumni engagement rate, alumni job/referral contributors, alumni mentors active.

### 5.4 Events Outcome Report
Event RSVP count, event attendance rate, event revenue/proof total (from `event_payment_records` + event-linked `alumni_giving_contributions`).

### 5.5 Mentorship Outcome Report
Mentor sessions completed, active mentorships, mentorship success rate (reuse `get_mentorship_success_rate`), avg session rating (reuse `get_avg_session_rating`), alumni mentors active.

### 5.6 Giving Outcome Report
Verified donation total, donor count, campaign conversion rate (reuse `export_alumni_giving_analytics` aggregate), per-purpose breakdown.

### 5.7 Accreditation Evidence Preparation Pack
A structured export that maps each MVP metric to its source table/RPC, proof-link columns, and verification status. **Explicitly labeled "Evidence Preparation Support" — NOT an official NAAC/NBA/NIRF/AISHE submission.** No format mapping claims.

---

## 6. Metric definitions and formulas

> **P0 PREREQUISITE:** Definitions marked ⚠ must be frozen by the founder before any RPC is written. Building RPCs against unfrozen definitions is the biggest risk (Section 1).

| Metric | Formula | Definition status |
|--------|---------|-------------------|
| placement percentage | `(final placed students) / (total eligible students) × 100` ⚠ | **Definition freeze required** — denominator (eligible vs applied) must be chosen. |
| total eligible students | count of students eligible for at least one drive in scope | ⚠ Eligibility criteria must be confirmed (drive eligibility rules vs all approved students). |
| applied students | `COUNT(DISTINCT applicant_id) FROM job_applications WHERE placement_drive_id IN (scope)` | Frozen (derivable). |
| shortlisted students | `COUNT(DISTINCT applicant_id) ... WHERE placement_status='shortlisted'` | Frozen. |
| interviewed students | `COUNT(DISTINCT applicant_id) ... WHERE placement_status IN ('interview','interview_scheduled')` | ⚠ Verify status enum values at runtime. |
| offers received | `COUNT(DISTINCT applicant_id) ... WHERE placement_status='offered'` | Frozen. |
| final placed students | `COUNT(DISTINCT applicant_id) ... WHERE placement_status='hired'` | Frozen (dedup across multiple jobs required). |
| higher studies | n/a | **No source field — exclude from MVP.** |
| entrepreneurship/self-employment | n/a | **No source field — exclude from MVP.** |
| department-wise placement | group final placed by `profiles.department` | Frozen (reuse `get_department_placement_report` pattern, cross-drive). |
| batch-wise placement | group final placed by `profiles.batch` | Frozen. |
| company-wise offers | group offers by `jobs.company_name` | Frozen (reuse `get_company_hiring_report` pattern, cross-drive). |
| total alumni | `COUNT(*) FROM profiles WHERE role='alumni' AND approval_status='approved' AND is_deleted=false` | Frozen (already in dashboard RPC). |
| verified alumni | same as total alumni (approved = verified) ⚠ | ⚠ Confirm "verified" = `approval_status='approved'` vs a separate identity-verification flag. |
| active alumni | ⚠ definition required | **Definition freeze required** — options: logged in last 30/90 days, OR posted/referred/RSVPed/mentored in window. |
| alumni engagement rate | `(active alumni) / (total alumni) × 100` ⚠ | Depends on active alumni definition. |
| alumni job/referral contributors | `COUNT(DISTINCT shared_by_profile_id) FROM alumni_referrals WHERE sharer role='alumni'` | Frozen (derivable). |
| alumni mentors active | `COUNT(DISTINCT mentor_id) FROM mentorship_relationships WHERE status='active' AND mentor role='alumni'` | Frozen (derivable). |
| event RSVP count | `COUNT(*) FROM event_rsvps WHERE event_id IN (scope)` ⚠ | ⚠ Confirm `event_rsvps` is the canonical table (vs legacy `event_attendees`). |
| event attendance rate | `COUNT(RSVPs with attendance_status='attended') / COUNT(all RSVPs) × 100` ⚠ | Frozen pending table confirmation. |
| event revenue/proof total | `SUM(amount) FROM event_payment_records WHERE status IN ('confirmed','admin_verified')` + event-linked `alumni_giving_contributions` | Frozen. |
| verified donation total | `SUM(amount) FROM alumni_giving_contributions WHERE status IN ('admin_verified','confirmed')` | Frozen (already in export RPC). |
| donor count | `COUNT(DISTINCT contributor_id) FROM alumni_giving_contributions WHERE status IN ('admin_verified','confirmed')` | Frozen (already in export RPC). |
| mentor sessions completed | `COUNT(*) FROM mentorship_sessions WHERE status='completed'` | Frozen (derivable). |

---

## 7. Source tables/views/RPCs for each metric

| Metric | Source table(s) | Existing RPC reusable? |
|--------|-----------------|------------------------|
| placement percentage | `job_applications`, `profiles`, `placement_drives`, `student_placement_profiles` | No — new cross-drive RPC. |
| total eligible students | `student_placement_profiles`, `placement_drive_eligibility` (if exists), `profiles` | `check_student_eligibility` exists per-student; aggregate needs new RPC. |
| applied/shortlisted/interviewed/offers/placed | `job_applications` (placement_status, placement_drive_id) | Per-drive RPCs exist; cross-drive needs new RPC. |
| department/batch/company-wise | `profiles` (department, batch), `jobs` (company_name), `job_applications` | Per-drive RPCs exist; cross-drive needs new RPC. |
| total/verified alumni | `profiles` (role, approval_status, is_deleted) | `get_admin_dashboard_metrics.total_alumni` ✓ |
| active alumni / engagement rate | `profiles` + activity signals (last_seen, alumni_referrals, event_rsvps, mentorship_relationships) | No — new RPC. |
| alumni job/referral contributors | `alumni_referrals` (shared_by_profile_id) | `get_my_referral_impact` is caller-scoped; admin aggregate needs new RPC. |
| alumni mentors active | `mentorship_relationships` (mentor_id, status) | No — new RPC. |
| event RSVP count / attendance rate | `event_rsvps` (attendance_status) ⚠ | `get_total_attendees`/`get_rsvp_rate` exist but use `event_attendees` — runtime validation. |
| event revenue/proof total | `event_payment_records` (amount, status, proof_reference) + `alumni_giving_contributions` (event-linked) | No — new RPC. |
| verified donation total / donor count | `alumni_giving_contributions` (amount, status, contributor_id) | `export_alumni_giving_analytics` ✓ (aggregate row). |
| mentor sessions completed | `mentorship_sessions` (status) | No admin aggregate RPC — new RPC. |

---

## 8. Required DB/RPC additions

> **No migrations are executed in this plan.** All additions are proposed for a future Fix Mode batch, each as a small reversible migration with admin body-check, SECURITY INVOKER/DEFINER as appropriate, and `REVOKE ... FROM anon, PUBLIC`.

| Proposed RPC | Purpose | Security |
|--------------|---------|----------|
| `get_outcome_leadership_summary(p_academic_year, p_start_date, p_end_date)` | Single-call headline KPIs across all domains. | Admin body-check, SECURITY DEFINER, revoke anon/PUBLIC. |
| `get_cross_drive_placement_report(p_academic_year, p_drive_ids uuid[])` | Institution-wide placement rollup by department/batch/company + placement %. | Admin body-check. |
| `get_placement_eligible_count(p_drive_ids uuid[])` | Aggregate eligible students denominator. | Admin body-check. ⚠ depends on eligibility definition freeze. |
| `get_alumni_engagement_report(p_window_days)` | Active alumni, engagement rate, contributors, active mentors. | Admin body-check. ⚠ depends on active-alumni definition freeze. |
| `get_event_outcome_report(p_start_date, p_end_date)` | RSVP count, attendance rate, revenue/proof total. | Admin body-check. ⚠ depends on event_rsvps table confirmation. |
| `get_mentorship_outcome_report(p_window_days)` | Sessions completed, active mentorships, alumni mentors active. | Admin body-check. |
| `get_accreditation_evidence_index()` | Returns metric → source table → proof-link columns mapping (metadata only, no PII). | Admin body-check. |

**No new tables required for P0 MVP** (all metrics derivable from existing tables, except higher-studies/entrepreneurship which are excluded).

**P1 (post-MVP) new table proposal:** `placement_outcomes` (profile_id, academic_year, outcome_type: placed/higher_studies/entrepreneurship/unplaced, outcome_detail, evidence_url, verified_by, verified_at) — to enable higher-studies and entrepreneurship metrics. Out of P0 scope.

---

## 9. Required frontend pages/components

| Component | Route (proposed) | Reuses |
|-----------|------------------|--------|
| `OutcomeEvidenceCenterPage` | `/admin/outcomes` | New — container with tabs. |
| `LeadershipSummaryTab` | (tab) | New — KPI cards + `get_outcome_leadership_summary`. |
| `PlacementOutcomeTab` | (tab) | Reuses `AdminPlacementReportsPage` table patterns; adds cross-drive view. |
| `AlumniEngagementTab` | (tab) | New. |
| `EventsOutcomeTab` | (tab) | New — reuses `downloadCSV` for RSVP export. |
| `MentorshipOutcomeTab` | (tab) | New. |
| `GivingOutcomeTab` | (tab) | Reuses `export_alumni_giving_analytics` results rendering. |
| `AccreditationEvidenceTab` | (tab) | New — renders `get_accreditation_evidence_index` + export. |
| `OutcomeReportExportBar` | (shared) | New — CSV (reuse `downloadCSV`) + branded PDF (new `generateOutcomeReportPdf`). |

**Route guard:** admin/super_admin only, gated by `outcome_evidence_center_enabled` feature flag (Section 12).

---

## 10. Required export utilities

| Utility | Status | Notes |
|---------|--------|-------|
| `downloadCSV(filename, rows)` | **Already exists** (`utils/csv.js`) | Reuse as-is. |
| `generateOutcomeReportPdf(reportType, data, options)` | **New** | Reuse `jspdf` (already a dependency via `generateContributionReceipt.js`). Branded header/footer pattern copied from existing receipt generator. No new dependency. |
| `downloadOutcomeReportPdf(reportType, data)` | **New** | Wrapper, mirrors `downloadContributionReceipt`. |
| `buildAccreditationEvidenceCsv(index)` | **New** | Flattens evidence index to CSV. |

**No new npm dependencies required.** `jspdf` is already installed (proven by `generateContributionReceipt.js` import).

---

## 11. Required role/permission changes

**No changes to `app_role_enum` or existing RLS policies required for MVP.**

- All new RPCs use the existing admin body-check pattern (`role IN ('admin','super_admin') AND approval_status='approved' AND is_deleted=false`).
- All new RPCs `REVOKE EXECUTE FROM anon, PUBLIC` and `GRANT EXECUTE TO authenticated` (with internal admin check).
- Alumni-facing referral impact remains caller-scoped via existing `get_my_referral_impact()` — no change.
- The Outcome Evidence Center page is admin-only; no new role needed.

---

## 12. Feature flag matrix

| Flag | Tier gate | Purpose | Status |
|------|-----------|---------|--------|
| `outcome_evidence_center_enabled` | `['enterprise']` (admin bypass) | Gates the `/admin/outcomes` route + tab visibility. | **New flag — add to `TIER_GATES` + `feature_flags` table.** |
| `analytics_enabled` | `['enterprise']` | Already exists — gates analytics pages. | Existing. |
| `advanced_analytics_enabled` | `['enterprise']` | Already exists — could gate accreditation tab. | Existing. |
| `data_export_enabled` | `['enterprise']` | Already exists — gates CSV/PDF export buttons. | Existing. |
| `alumni_giving_analytics_export_enabled` | `['enterprise']` | Already exists — gates Giving tab export. | Existing. |

**New flag insertion:** one row in `feature_flags` table + one entry in `TIER_GATES` map. Reversible.

---

## 13. Demo data requirements

A new seed script `scripts/seed-outcome-evidence-fixtures.js` (P1, not P0) should produce, against the local dev DB only:

- 1 placement drive with ≥3 jobs, ≥10 students, applications spanning applied→shortlisted→interview→offered→hired.
- 1 closed drive (for cross-drive rollup testing).
- ≥5 alumni with mixed activity: 1 referrer, 1 mentor, 1 donor, 1 inactive, 1 event attendee.
- 1 paid event with RSVPs (going + attended) and 1 confirmed `event_payment_record`.
- 1 alumni-giving campaign with confirmed + admin_verified contributions.
- 1 completed mentorship session + 1 active relationship.

**Constraint:** seed script must use service-role key only in local dev, must not touch production, must not print PII. Reuse patterns from `seed-test-data.js`.

**Until seed exists:** runtime validation must use whatever data the local DB already contains (see Section 14).

---

## 14. Runtime validation plan

> All validation is read-only. No DB mutation, no .env reads.

1. **Table-name reconciliation:** Confirm whether `event_attendees` and `event_feedback` (used by `20260617000000_analytics_real_metrics.sql`) still exist in the live schema, or whether `event_rsvps` and `mentorship_session_feedback` are canonical. Run via Supabase MCP `list_tables` (read-only) — do NOT run ad-hoc SQL against production.
2. **Placement status enum reconciliation:** `get_placement_drive_summary` filters on `placement_stage` ('shortlisted','offer','hired') while `get_department_placement_report` filters on `placement_status` ('shortlisted','offered','hired'). Confirm which column/enum is authoritative at runtime.
3. **Existing RPC smoke test:** Call each existing RPC listed in Section 3 with an admin token against local dev DB and capture the returned shape. This freezes the contract for the new aggregation RPCs.
4. **Empty-state validation:** Every new RPC must return zero-filled rows (not errors) when no data exists, so the dashboard renders gracefully on a fresh install.
5. **Proof-link presence check:** For financial metrics, verify that `proof_reference` / `verified_at` are populated in the demo data so the evidence pack can show verification status.

---

## 15. QA / E2E test plan

| Test | Type | Tool | Gate |
|------|------|------|------|
| Outcome Evidence Center route is admin-only | E2E (negative) | Playwright | Non-admin redirected / 403. |
| Leadership summary renders with empty DB | E2E | Playwright | No crash, zeros shown. |
| Each tab loads without console errors | E2E | Playwright | Reuse `whole-app-ui-flow-and-error-harvest.spec.ts` pattern. |
| CSV export downloads a non-empty file | E2E | Playwright | File has headers + ≥1 row. |
| PDF export downloads a valid PDF blob | E2E | Playwright | Blob type `application/pdf`. |
| Existing placement reports still work (regression) | E2E | Playwright | Reuse existing placement specs. |
| Alumni-giving analytics export still works (regression) | E2E | Playwright | `export-analytics-btn` testid. |
| New RPCs reject non-admin (RLS/body-check) | API black-box | `whole-app-api-black-box-validation.spec.ts` pattern | 42501 / exception. |
| Lint + build clean | CI | `npx eslint src --max-warnings 60` + `npm run build` | Zero errors. |

---

## 16. Security / privacy / RLS risks

| Risk | Mitigation |
|------|------------|
| Institution-wide reports expose PII (student names, emails) to non-admins. | All new RPCs: admin body-check + `REVOKE FROM anon/PUBLIC`. Page: admin-only route guard. |
| `get_unplaced_students` already returns email + cgpa — must not be exposed in any alumni/public view. | Outcome Evidence Center is admin-only; unplaced data stays behind admin gate. |
| Financial proof documents (`proof_upload_url`) could leak if URLs are public-read. | Verify storage bucket RLS before rendering proof links in evidence pack; do not expose URLs to non-admins. |
| Accreditation evidence pack could be misread as an official submission. | UI + PDF must carry "Evidence Preparation Support — Not an official NAAC/NBA/NIRF/AISHE submission" disclaimer on every page. |
| New RPCs accidentally granted to `authenticated` without admin body-check. | Follow existing pattern: `GRANT TO authenticated` is safe ONLY because body-check raises for non-admins. Mirror `get_placement_drive_summary`. |
| Cross-drive RPC could leak data across institutions if multi-tenant ever added. | MVP is single-institution; document this assumption in RPC COMMENT. |
| Metric definitions drift after launch (e.g., "active alumni" redefined). | Record frozen definitions in `prompts/PROJECT/INDEX.md` and in RPC COMMENTs. |

---

## 17. Sales-safe claims after MVP

After the MVP is built, validated, and signed off, the following claims are **allowed** (with evidence):

- "Outcome Evidence Center aggregates placement, alumni engagement, events, mentorship, and giving data into leadership-ready reports."
- "Reports are admin-gated and exportable to CSV and branded PDF."
- "Financial metrics trace to verified contribution records with proof references."
- "The Accreditation Evidence Preparation Pack supports NAAC/NBA/NIRF/AISHE evidence preparation."
- "Cross-drive placement rollups are available by department, batch, and company."

Each claim requires a runtime screenshot/trace stored in `reports/` before public use.

---

## 18. Forbidden claims list

The following must NOT be claimed at any point during or after the MVP:

- "NAAC-ready" / "NIRF-ready" / "NBA-ready" / "AISHE-ready"
- "Accreditation-compliant" / "fully compliant"
- "Production-ready" / "enterprise-ready" (without separate enterprise readiness audit)
- "Fully secure" / "fully tested"
- "Higher studies placement tracking" (no source data — excluded from MVP)
- "Entrepreneurship outcome tracking" (no source data — excluded from MVP)
- "Scheduled reports" / "automated report delivery" (excluded from MVP)
- "Official accreditation format mapping" (only evidence preparation support)
- "Real-time outcomes" (RPCs are STABLE/read snapshots)
- Any claim that the FC-OUTCOME-1 discovery report was found in this repo (it was not)

---

## 19. P0 implementation sequence

> P0 = smallest set that delivers a usable Leadership Summary Dashboard with only already-available or trivially-derivable metrics. No new tables, no new fields.

1. **Definition freeze (no code):** Founder confirms placement-percentage denominator, "active alumni" definition, "verified alumni" meaning, and event RSVP canonical table. Record in `prompts/PROJECT/INDEX.md`.
2. **Runtime validation (read-only):** Use Supabase MCP `list_tables` to reconcile `event_attendees` vs `event_rsvps` and `placement_stage` vs `placement_status`. Capture existing RPC output shapes.
3. **Add `outcome_evidence_center_enabled` feature flag** (one row + one `TIER_GATES` entry).
4. **Add `get_outcome_leadership_summary()` RPC** returning only: total_alumni, verified_alumni, active_mentorships, jobs_posted, events_published, verified_donation_total, donor_count, mentor_sessions_completed. All derivable from existing tables/RPCs. Admin body-check, revoke anon/PUBLIC.
5. **Add `OutcomeEvidenceCenterPage` + `LeadershipSummaryTab`** rendering the RPC result as KPI cards. Admin route guard.
6. **Add `OutcomeReportExportBar`** with CSV export (reuse `downloadCSV`) for the leadership summary.
7. **Lint + build + E2E (admin-only, empty-state, CSV export).**
8. **ClaimSafety checkpoint + handoff packet.**

**P0 explicitly excludes:** placement percentage (needs denominator freeze + eligible-count RPC), cross-drive rollups, accreditation pack, PDF export, all tabs except Leadership Summary.

---

## 20. P1 implementation sequence

> P1 = completes the remaining MVP modules after P0 is validated.

1. `get_cross_drive_placement_report` + `get_placement_eligible_count` (post-definition-freeze) → `PlacementOutcomeTab` with placement %.
2. `get_alumni_engagement_report` → `AlumniEngagementTab`.
3. `get_event_outcome_report` (post-table reconciliation) → `EventsOutcomeTab`.
4. `get_mentorship_outcome_report` → `MentorshipOutcomeTab`.
5. Reuse `export_alumni_giving_analytics` → `GivingOutcomeTab`.
6. `get_accreditation_evidence_index` → `AccreditationEvidenceTab` with mandatory disclaimer.
7. `generateOutcomeReportPdf` (reuse `jspdf`) → PDF export on all tabs.
8. `scripts/seed-outcome-evidence-fixtures.js` for demo/UAT.
9. Full E2E suite (Section 15) + regression on existing placement/giving specs.
10. **P1 explicitly excludes:** `placement_outcomes` table (higher-studies/entrepreneurship), scheduled reports, email delivery, public shareable links.

---

## 21. Smallest safe next build prompt

> Copy-paste this as the next stage prompt. It is intentionally minimal and reversible.

```text
Stage FC-OUTCOME-2-P0 — Leadership Summary Dashboard (read-only, no new tables)

Mode: Fix Mode (Discovery already complete in FC-OUTCOME-2 plan).
Personas: FounderCTO + DatabaseRLS + QAEngineer + ClaimSafety

Prerequisites (must be done FIRST, no code):
1. Founder confirms: placement-percentage denominator is OUT OF P0 (deferred to P1).
2. Founder confirms: "active alumni" definition is OUT OF P0 (deferred to P1).
3. Founder confirms: P0 leadership summary uses only these already-derivable metrics:
   total_alumni, verified_alumni (=approved), active_mentorships,
   jobs_posted (active+approved), events_published, verified_donation_total,
   donor_count, mentor_sessions_completed.

Build (small, reversible):
1. Add feature flag `outcome_evidence_center_enabled` (enterprise tier) — 1 row + 1 TIER_GATES entry.
2. Add RPC `get_outcome_leadership_summary()`:
   - SECURITY DEFINER, admin body-check, REVOKE anon/PUBLIC, GRANT authenticated.
   - Returns JSON with the 8 P0 metrics above.
   - Reuses existing table queries; NO new tables, NO new columns.
3. Add frontend route `/admin/outcomes` (admin-only, feature-flag-gated) with one tab:
   LeadershipSummaryTab rendering 8 KPI cards.
4. Add CSV export button reusing existing `downloadCSV`.
5. Lint: `cd frontend && npx eslint src --ext .js,.jsx --max-warnings 60`
6. Build: `cd frontend && npm run build`
7. E2E: admin can load page; non-admin is blocked; empty DB shows zeros; CSV downloads.

Forbidden in P0:
- No placement percentage. No cross-drive rollup. No accreditation tab.
- No PDF export. No new tables. No migrations beyond the flag + RPC.
- No claims of "production-ready", "enterprise-ready", or accreditation readiness.

End with: ClaimSafety checkpoint + handoff packet to reports/.
```

---

## Appendix A — Files inspected

| File | Purpose |
|------|---------|
| `supabase/migrations_legacy/20260622000006_phase5a2_placement_report_rpcs.sql` | Placement report RPCs (department, batch, company, unplaced) |
| `supabase/migrations_legacy/20260622000008_phase5a_report_rpc_admin_checks.sql` | Report RPC admin-check hardening |
| `supabase/migrations_legacy/20260619000003_phase0c_placement_schema_foundation.sql` | placement_drives, alumni_referrals, get_placement_drive_summary, get_my_referral_impact |
| `supabase/migrations_legacy/20260603000017_get_admin_dashboard_metrics.sql` | Original admin dashboard RPC |
| `supabase/migrations_legacy/20260615000019_fix_admin_dashboard_metrics_rpc.sql` | Fixed admin dashboard RPC (key alignment) |
| `supabase/migrations_legacy/20260617000000_analytics_real_metrics.sql` | Real analytics RPCs (job success, RSVP rate, mentorship success, etc.) |
| `supabase/migrations_legacy/20260615000000_alumni_giving_analytics_export.sql` | export_alumni_giving_analytics RPC |
| `supabase/migrations_legacy/20260612000002_alumni_giving_hub_tables.sql` | alumni_giving_items, alumni_giving_contributions, alumni_giving_audit_events |
| `supabase/migrations_legacy/20260617000003_mentorship_session_tracking.sql` | mentorship_sessions, mentorship_session_feedback, session RPCs |
| `supabase/migrations_legacy/20260609000001_02_payment_tables.sql` | event_payment_records, group_campaigns |
| `supabase/migrations_legacy/20251215000009_volunteer_opt_in_support.sql` | event_rsvps unique index, attendance_status |
| `frontend/src/components/Admin/placement/AdminPlacementReportsPage.jsx` | Placement reports UI (tabs) |
| `frontend/src/components/Dashboard/AdminDashboard.js` | Admin dashboard UI |
| `frontend/src/components/Events/EventDetail.js` | Event detail, RSVP, volunteer CSV export |
| `frontend/src/pages/AdminAlumniGivingPage.js` | Alumni giving analytics/audit export UI |
| `frontend/src/api/placementApi.js` | Placement API client (report fetchers) |
| `frontend/src/hooks/useFeatureFlag.js` | Feature flag tier gates |
| `frontend/src/utils/csv.js` | downloadCSV utility |
| `frontend/src/utils/generateContributionReceipt.js` | jsPDF receipt generator (reusable pattern) |
| `scripts/seed-test-data.js` | Demo seed script pattern |

## Appendix B — Commands run

- `find_file_by_name` reports/**, **/FC_OUTCOME*
- `grep` FC-OUTCOME-1 | FC_OUTCOME_1 | OUTCOME_1 (no matches — FC-OUTCOME-1 report NOT in repo)
- `grep` placement.*report | placement_report | drive.*report
- `grep` alumni.*giving | giving.*analytics | donation.*export
- `grep` event.*analytics | event_analytics
- `grep` admin.*dashboard | admin_dashboard | dashboard.*metric
- `grep` get_placement_drive_summary | fetchPlacementDriveSummary
- `grep` get_event_analytics | event_analytics | event_attendance | event_revenue (no matches — no event analytics RPC)
- `grep` mentorship_sessions | mentorship_relationships
- `grep` export.*csv | downloadCSV | jsPDF | pdf-lib
- `grep` CREATE TABLE event_rsvps | event_payment_records | alumni_referrals | alumni_giving_*
- `grep` placement_status | placement_stage | higher_studies | entrepreneurship (no higher_studies/entrepreneurship fields found)
- `grep` app_role_enum
- `read` of all files in Appendix A

## Appendix C — Files created

- `reports/FC_OUTCOME_2_EVIDENCE_CENTER_MVP_IMPLEMENTATION_PLAN.md` (this file)

---

## ClaimSafety checkpoint

- **Status:** Discovery-to-plan complete. No code, no migrations, no DB mutation, no deployment.
- **Allowed claim:** "A complete MVP implementation plan for the Outcome Evidence Center has been produced from direct repo inspection, with metric classification, P0/P1 sequencing, and a smallest-safe-next-build prompt."
- **Forbidden claim:** "The Outcome Evidence Center is built, ready, accredited, secure, or production-ready." It is a plan only.
- **Next action:** Founder freezes the ⚠ definitions in Section 6, then authorizes the P0 build prompt in Section 21.
- **Gate tag:** `FC-OUTCOME-2-PLAN-ONLY | EVIDENCE-GATED | NO-ACCR-CLAIM`
