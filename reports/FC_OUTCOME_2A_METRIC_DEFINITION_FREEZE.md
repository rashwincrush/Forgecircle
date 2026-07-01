# Stage FC-OUTCOME-2A — Metric Definition Freeze

**Mode:** Documentation-only. No code, no migrations, no DB mutation, no deployment.
**Date:** 2026-07-01
**Branch context:** `local-source-of-truth-2026-06-25`
**Personas invoked:** FounderCEO, FounderCTO, ProductManager, DatabaseRLS, QAEngineer, SalesGTM, ClaimSafety, DocumentationOS
**Predecessor:** `reports/FC_OUTCOME_2_EVIDENCE_CENTER_MVP_IMPLEMENTATION_PLAN.md`

---

## 1. Executive verdict

**Eight P0 metrics are frozen and approved for build.** Each has a confirmed numerator, denominator, source table, status-value filter, deduplication rule, and role-visibility rule derived from direct inspection of the repository's migrations and RPCs — not from assumptions.

**Seven metric families are explicitly deferred to P1** because they depend on either (a) a definition that requires founder judgment beyond a simple count, (b) runtime table-name reconciliation, or (c) source data that does not exist in the schema. Deferring them protects the MVP from the biggest risk identified in FC-OUTCOME-2: building RPCs against unfrozen definitions that produce credible-looking but indefensible numbers.

**Two metrics (`higher_studies`, `entrepreneurship/self_employment`) are excluded from the MVP entirely** because no source field exists anywhere in the schema. They require a new `placement_outcomes` table proposed for P1+ and are not part of any P0 or P1 build claim.

**This document is the single source of truth for metric definitions.** Any RPC, frontend component, export, test, or sales claim that deviates from these definitions is a defect. Definitions may only be changed by a successor freeze document, not by ad-hoc code.

**ClaimSafety status:** Definitions frozen; no build, no readiness, no accreditation claim. Gate tag: `FC-OUTCOME-2A-FREEZE-ONLY | EVIDENCE-GATED | NO-ACCR-CLAIM`.

---

## 2. P0 metrics approved for build

Each metric below is frozen: numerator, denominator, source, status filter, dedup rule, date rule, and role visibility are all confirmed against inspected schema/RPC evidence.

### 2.1 total_alumni
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Count of approved, non-deleted alumni profiles. |
| **Numerator** | `COUNT(*) FROM public.profiles WHERE role = 'alumni' AND approval_status = 'approved' AND COALESCE(is_deleted, false) = false` |
| **Denominator** | n/a (absolute count) |
| **Source table** | `public.profiles` |
| **Status values used** | `role = 'alumni'`, `approval_status = 'approved'`, `is_deleted = false` |
| **Dedup rule** | None — `profiles.id` is primary key; one row per user. |
| **Date range** | None — point-in-time count, no window. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `get_admin_dashboard_metrics()` returns `total_alumni` with identical filter (`20260615000019_fix_admin_dashboard_metrics_rpc.sql:38-42`). |
| **Claim-safety** | Safe to display as "Total Approved Alumni". |

### 2.2 verified_alumni
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | For MVP, verified alumni = approved alumni. No separate identity-verification flag exists in the schema; `approval_status = 'approved'` is the only verification signal. |
| **Numerator** | `COUNT(*) FROM public.profiles WHERE role = 'alumni' AND approval_status = 'approved' AND COALESCE(is_deleted, false) = false` |
| **Denominator** | n/a |
| **Source table** | `public.profiles` |
| **Status values used** | same as total_alumni |
| **Dedup rule** | None. |
| **Date range** | None. |
| **Role visibility** | admin, super_admin only. |
| **MVP equality note** | `verified_alumni == total_alumni` for P0. This is intentional and documented — not a bug. A future identity-verification feature would split these. |
| **Claim-safety** | Must be labeled "Verified Alumni (Approval-Based)" in UI to avoid implying government-ID verification. |

### 2.3 active_mentorships
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Count of mentorship relationships currently in `active` status. |
| **Numerator** | `COUNT(*) FROM public.mentorship_relationships WHERE status = 'active'` |
| **Denominator** | n/a |
| **Source table** | `public.mentorship_relationships` |
| **Status values used** | `status = 'active'` (CHECK constraint `mentorship_relationships_status_allowed` allows: `active, completed, terminated, terminated_by_user, terminated_by_system`) |
| **Dedup rule** | None — counts relationship rows, not unique mentors/mentees. A mentor with 3 active relationships counts as 3. |
| **Date range** | None — point-in-time count. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `get_admin_dashboard_metrics()` returns `active_mentorships` with identical filter (`20260615000019_fix_admin_dashboard_metrics_rpc.sql:51-53`). |
| **Claim-safety** | Safe to display as "Active Mentorships". Do NOT label as "Active Mentors" (that is a distinct P1 metric — `alumni_mentors_active`). |

### 2.4 jobs_posted
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Count of jobs that are both `active` in lifecycle and `approved` by an admin. |
| **Numerator** | `COUNT(*) FROM public.jobs WHERE status = 'active' AND approval_status = 'approved'` |
| **Denominator** | n/a |
| **Source table** | `public.jobs` |
| **Status values used** | `status = 'active'`, `approval_status = 'approved'` |
| **Dedup rule** | None — `jobs.id` is primary key. |
| **Date range** | None — point-in-time count of currently active+approved jobs. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `get_admin_dashboard_metrics()` returns `jobs_posted` with identical filter (`20260615000019_fix_admin_dashboard_metrics_rpc.sql:82-85`). |
| **Claim-safety** | Safe to display as "Active Approved Jobs". |

### 2.5 events_published
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Count of events that are both `published` and `approved`. |
| **Numerator** | `COUNT(*) FROM public.events WHERE status = 'published' AND approval_status = 'approved'` |
| **Denominator** | n/a |
| **Source table** | `public.events` |
| **Status values used** | `status = 'published'`, `approval_status = 'approved'` |
| **Dedup rule** | None — `events.id` is primary key. |
| **Date range** | None — point-in-time count. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `get_admin_dashboard_metrics()` returns `events_published` with identical filter (`20260615000019_fix_admin_dashboard_metrics_rpc.sql:93-96`). |
| **Claim-safety** | Safe to display as "Published Approved Events". |

### 2.6 verified_donation_total
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Sum of contribution amounts where the contribution has been either admin-verified or confirmed. Excludes pending, payment_submitted, failed, cancelled, refunded, and not_required. |
| **Numerator** | `COALESCE(SUM(amount), 0) FROM public.alumni_giving_contributions WHERE status IN ('admin_verified', 'confirmed')` |
| **Denominator** | n/a (absolute sum) |
| **Source table** | `public.alumni_giving_contributions` |
| **Status values used** | `status IN ('admin_verified', 'confirmed')` — from enum `alumni_giving_contribution_status`: `not_required, pending, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded` (`20260612000002_alumni_giving_hub_tables.sql:57-66`) |
| **Dedup rule** | Sum all matching rows. The partial unique index (`idx_alumni_giving_contributions_active_unique`) already prevents duplicate active contributions per user per item, so no additional dedup needed. |
| **Date range** | None for P0 — lifetime total. P1 may add a windowed variant. |
| **Currency** | `currency` column per row; P0 assumes single-currency institution (INR default). Multi-currency aggregation is a P1+ concern. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `export_alumni_giving_analytics()` uses `status IN ('admin_verified', 'confirmed')` for `total_raised` (`20260615000000_alumni_giving_analytics_export.sql:67`). |
| **Claim-safety** | Must be labeled "Verified Donations (Admin-Verified + Confirmed)". Do NOT include pending or payment_submitted amounts. |

### 2.7 donor_count
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Count of distinct contributors who have at least one admin_verified or confirmed contribution. |
| **Numerator** | `COUNT(DISTINCT contributor_id) FROM public.alumni_giving_contributions WHERE status IN ('admin_verified', 'confirmed')` |
| **Denominator** | n/a |
| **Source table** | `public.alumni_giving_contributions` |
| **Status values used** | `status IN ('admin_verified', 'confirmed')` — same as verified_donation_total. |
| **Dedup rule** | `DISTINCT contributor_id` — a donor with 5 verified contributions counts as 1. |
| **Date range** | None for P0 — lifetime count. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `export_alumni_giving_analytics()` uses `COUNT(DISTINCT c.contributor_id) FILTER (WHERE c.status IN ('admin_verified', 'confirmed'))` (`20260615000000_alumni_giving_analytics_export.sql:68`). |
| **Claim-safety** | Safe to display as "Verified Donors". Anonymous contributors are still counted by `contributor_id` (the ID is internal; the name is not displayed). |

### 2.8 mentor_sessions_completed
| Attribute | Frozen value |
|-----------|--------------|
| **Definition** | Count of mentorship sessions with status `completed`. |
| **Numerator** | `COUNT(*) FROM public.mentorship_sessions WHERE status = 'completed'` |
| **Denominator** | n/a |
| **Source table** | `public.mentorship_sessions` |
| **Status values used** | `status = 'completed'` (CHECK constraint allows: `scheduled, in_progress, completed, cancelled, no_show` — `20260617000003_mentorship_session_tracking.sql:18`) |
| **Dedup rule** | None — counts session rows. |
| **Date range** | None for P0 — lifetime count. |
| **Role visibility** | admin, super_admin only. |
| **Evidence** | `mentorship_sessions` table and status enum confirmed in `20260617000003_mentorship_session_tracking.sql:9-29`. No existing admin aggregate RPC — this is a new derivation but the source data is proven. |
| **Claim-safety** | Safe to display as "Completed Mentor Sessions". Do NOT count `no_show` or `cancelled` as completed. |

---

## 3. P0 metrics explicitly excluded

| Metric | Reason for exclusion | Revisit stage |
|--------|----------------------|---------------|
| placement_percentage | Requires (a) a frozen "total eligible students" denominator and (b) a cross-drive aggregate RPC that does not exist. Both need founder judgment on eligibility scope. | P1 (after eligibility definition freeze) |
| active_alumni | Requires a founder-chosen definition of "meaningful activity" (login window vs referral vs RSVP vs mentorship vs donation). No such definition exists in code. | P1 (after active-alumni definition freeze) |
| alumni_engagement_rate | Depends on active_alumni definition. Cannot be computed until active_alumni is frozen. | P1 |
| event_attendance_rate | Requires runtime reconciliation of `event_attendees` vs `event_rsvps` table canonicality. Existing RPC `get_rsvp_rate()` uses `event_attendees`; newer code uses `event_rsvps`. | P1 (after table reconciliation) |
| event_revenue | Requires combining `event_payment_records` (confirmed/admin_verified) + event-linked `alumni_giving_contributions`. Needs a new RPC and a join strategy. | P1 |
| higher_studies | No source field exists anywhere in schema. Requires a new `placement_outcomes` table. | P1+ (post new table) |
| entrepreneurship/self_employment | No source field exists anywhere in schema. Requires a new `placement_outcomes` table. | P1+ (post new table) |
| accreditation score/readiness | No accreditation format mapping exists. Cannot be claimed. MVP provides "evidence preparation support" only. | Never as a "readiness score"; evidence pack is P1 |

---

## 4. P1 metrics approved for later build

These definitions are **provisionally frozen** pending the runtime validation or founder decision noted in each entry. They are approved for P1 build but NOT for P0.

### 4.1 placement_percentage (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Definition** | Percentage of eligible placement students who were finally placed. |
| **Numerator** | `COUNT(DISTINCT applicant_id) FROM job_applications WHERE placement_status = 'hired' AND placement_drive_id IN (scope)` |
| **Denominator** | `COUNT(DISTINCT profile_id) FROM <eligible students set for scope>` ⚠ |
| **Formula** | `(numerator / denominator) × 100`, rounded to 1 decimal. |
| **Source tables** | `job_applications`, `profiles`, `student_placement_profiles`, `placement_drives` |
| **Status values** | numerator: `placement_status = 'hired'`; denominator: ⚠ eligibility criteria to be frozen (drive eligibility rules vs all approved students in batch). |
| **Dedup rule** | `DISTINCT applicant_id` — a student hired via 2 jobs counts as 1 placed. |
| **Date range** | `placement_drives.academic_year` selector. |
| **Blocker** | Denominator definition + `get_placement_eligible_count` RPC must be frozen before build. |
| **Claim-safety** | Must state denominator basis in UI footnote. |

### 4.2 active_alumni (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Definition** | Approved alumni with at least one meaningful activity in the selected window. ⚠ "Meaningful activity" to be frozen by founder. |
| **Candidate numerator** | `COUNT(DISTINCT p.id) FROM profiles p WHERE p.role='alumni' AND p.approval_status='approved' AND p.is_deleted=false AND EXISTS (activity signal in window)` |
| **Activity signals (candidate)** | (a) `last_seen > now() - window`, OR (b) `EXISTS alumni_referrals WHERE shared_by_profile_id = p.id AND created_at > window`, OR (c) `EXISTS event_rsvps WHERE user_id = p.id AND created_at > window`, OR (d) `EXISTS mentorship_relationships WHERE mentor_id = p.id AND status='active'`, OR (e) `EXISTS alumni_giving_contributions WHERE contributor_id = p.id` |
| **Blocker** | Founder must choose which signals count and the window (30/90/180 days). |
| **Claim-safety** | Must state activity definition and window in UI. |

### 4.3 alumni_engagement_rate (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Formula** | `(active_alumni / total_alumni) × 100` |
| **Blocker** | Depends on active_alumni freeze. |

### 4.4 event_attendance_rate (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Definition** | Percentage of RSVPs that resulted in attendance. |
| **Numerator** | `COUNT(*) FROM event_rsvps WHERE attendance_status IN ('attended', 'checked_in') AND event_id IN (scope)` ⚠ |
| **Denominator** | `COUNT(*) FROM event_rsvps WHERE event_id IN (scope)` |
| **Blocker** | Runtime reconciliation: confirm `event_rsvps` is canonical (vs legacy `event_attendees` used by `get_rsvp_rate()`). Confirm valid `attendance_status` values. |
| **Claim-safety** | Must state "attendance rate = attended / total RSVPs". |

### 4.5 event_revenue (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Definition** | Total verified revenue from events. |
| **Numerator** | `SUM(amount) FROM event_payment_records WHERE status IN ('confirmed', 'admin_verified')` + `SUM(amount) FROM alumni_giving_contributions c JOIN alumni_giving_item_links l ON ... WHERE link_type='event' AND c.status IN ('confirmed','admin_verified')` |
| **Blocker** | Join strategy for event-linked giving contributions must be validated. |
| **Claim-safety** | Must be labeled "Verified Event Revenue". Exclude pending. |

### 4.6 alumni_job_referral_contributors (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Numerator** | `COUNT(DISTINCT shared_by_profile_id) FROM alumni_referrals r JOIN profiles p ON p.id = r.shared_by_profile_id WHERE p.role = 'alumni'` |
| **Source** | `alumni_referrals`, `profiles` |
| **Status** | Frozen — derivable. |

### 4.7 alumni_mentors_active (P1)
| Attribute | Provisional value |
|-----------|-------------------|
| **Numerator** | `COUNT(DISTINCT mentor_id) FROM mentorship_relationships mr JOIN profiles p ON p.id = mr.mentor_id WHERE mr.status = 'active' AND p.role = 'alumni'` |
| **Source** | `mentorship_relationships`, `profiles` |
| **Status** | Frozen — derivable. |

---

## 5. P1 metrics requiring runtime validation

| Metric | Validation required | Method (read-only) |
|--------|---------------------|--------------------|
| event_attendance_rate | Confirm `event_rsvps` vs `event_attendees` canonicality; confirm `attendance_status` enum values. | Supabase MCP `list_tables` + inspect `event_rsvps` columns. |
| event_revenue | Confirm `alumni_giving_item_links.link_type='event'` join path exists and is populated. | `list_tables` + read-only column inspection. |
| placement_percentage | Confirm `placement_status` vs `placement_stage` is the authoritative column for `hired`. Existing RPCs use both. | Inspect live `job_applications` column constraints via MCP. |
| interviewed_students | Confirm `placement_status` enum includes `interview` / `interview_scheduled`. | Read constraint from live schema. |
| total_eligible_students | Confirm whether `placement_drive_eligibility` table exists or eligibility is derived from `student_placement_profiles`. | `list_tables`. |

---

## 6. Metrics requiring new fields/tables

| Metric | What is missing | Proposed addition | Stage |
|--------|----------------|-------------------|-------|
| higher_studies | No field captures higher-studies outcome. | New table `placement_outcomes` (profile_id, academic_year, outcome_type, outcome_detail, evidence_url, verified_by, verified_at). | P1+ (post-MVP) |
| entrepreneurship/self_employment | No field captures entrepreneurship outcome. | Same `placement_outcomes` table. | P1+ (post-MVP) |
| accreditation score/readiness | No mapping table. | **Not proposed as a score.** Evidence preparation pack uses existing data only. | Never as a score; evidence pack in P1. |

**No new fields or tables are required for P0.** All 8 P0 metrics are derivable from existing tables.

---

## 7. Metric formula table (frozen)

| Metric | Formula | Stage | Status |
|--------|---------|-------|--------|
| total_alumni | `COUNT(*) FROM profiles WHERE role='alumni' AND approval_status='approved' AND is_deleted=false` | P0 | FROZEN |
| verified_alumni | = total_alumni (MVP: approval = verification) | P0 | FROZEN |
| active_mentorships | `COUNT(*) FROM mentorship_relationships WHERE status='active'` | P0 | FROZEN |
| jobs_posted | `COUNT(*) FROM jobs WHERE status='active' AND approval_status='approved'` | P0 | FROZEN |
| events_published | `COUNT(*) FROM events WHERE status='published' AND approval_status='approved'` | P0 | FROZEN |
| verified_donation_total | `SUM(amount) FROM alumni_giving_contributions WHERE status IN ('admin_verified','confirmed')` | P0 | FROZEN |
| donor_count | `COUNT(DISTINCT contributor_id) FROM alumni_giving_contributions WHERE status IN ('admin_verified','confirmed')` | P0 | FROZEN |
| mentor_sessions_completed | `COUNT(*) FROM mentorship_sessions WHERE status='completed'` | P0 | FROZEN |
| placement_percentage | `DISTINCT hired / DISTINCT eligible × 100` | P1 | PROVISIONAL (denominator blocker) |
| active_alumni | `DISTINCT alumni with activity signal in window` | P1 | PROVISIONAL (definition blocker) |
| alumni_engagement_rate | `active_alumni / total_alumni × 100` | P1 | PROVISIONAL (depends on active_alumni) |
| event_attendance_rate | `attended RSVPs / total RSVPs × 100` | P1 | PROVISIONAL (table reconciliation) |
| event_revenue | `SUM(event_payment_records verified) + SUM(event-linked giving verified)` | P1 | PROVISIONAL (join validation) |
| alumni_job_referral_contributors | `COUNT(DISTINCT shared_by_profile_id) FROM alumni_referrals JOIN profiles WHERE role='alumni'` | P1 | FROZEN (derivable) |
| alumni_mentors_active | `COUNT(DISTINCT mentor_id) FROM mentorship_relationships JOIN profiles WHERE status='active' AND role='alumni'` | P1 | FROZEN (derivable) |
| higher_studies | n/a — no source | Excluded | Needs new table |
| entrepreneurship/self_employment | n/a — no source | Excluded | Needs new table |

---

## 8. Source table/RPC mapping (frozen)

| Metric | Source table(s) | Existing RPC reusable? | New RPC needed? |
|--------|-----------------|------------------------|-----------------|
| total_alumni | `profiles` | `get_admin_dashboard_metrics.total_alumni` ✓ | No (P0 RPC wraps it) |
| verified_alumni | `profiles` | same as total_alumni | No |
| active_mentorships | `mentorship_relationships` | `get_admin_dashboard_metrics.active_mentorships` ✓ | No |
| jobs_posted | `jobs` | `get_admin_dashboard_metrics.jobs_posted` ✓ | No |
| events_published | `events` | `get_admin_dashboard_metrics.events_published` ✓ | No |
| verified_donation_total | `alumni_giving_contributions` | `export_alumni_giving_analytics` aggregate row ✓ | No (P0 RPC wraps it) |
| donor_count | `alumni_giving_contributions` | `export_alumni_giving_analytics` aggregate row ✓ | No |
| mentor_sessions_completed | `mentorship_sessions` | None | Yes — new derivation in `get_outcome_leadership_summary` |
| placement_percentage | `job_applications`, `profiles`, `student_placement_profiles`, `placement_drives` | Per-drive only | Yes — cross-drive RPC (P1) |
| active_alumni | `profiles` + activity tables | None | Yes (P1) |
| event_attendance_rate | `event_rsvps` ⚠ | `get_rsvp_rate` uses `event_attendees` ⚠ | Yes (P1, post-reconciliation) |
| event_revenue | `event_payment_records`, `alumni_giving_contributions`, `alumni_giving_item_links` | None | Yes (P1) |
| alumni_job_referral_contributors | `alumni_referrals`, `profiles` | `get_my_referral_impact` (caller-scoped only) | Yes — admin aggregate (P1) |
| alumni_mentors_active | `mentorship_relationships`, `profiles` | None | Yes (P1) |

---

## 9. Date range and academic-year rules

| Metric | P0 date rule | P1 date rule |
|--------|--------------|--------------|
| total_alumni | None (point-in-time) | Optional windowed variant |
| verified_alumni | None | Same |
| active_mentorships | None | Optional windowed |
| jobs_posted | None (currently active+approved) | Optional: jobs posted in last N days |
| events_published | None | Optional: events published in last N days |
| verified_donation_total | None (lifetime) | Windowed by `alumni_giving_contributions.created_at` |
| donor_count | None (lifetime) | Windowed |
| mentor_sessions_completed | None (lifetime) | Windowed by `mentorship_sessions.scheduled_at` or `ended_at` |
| placement_percentage | n/a (P1) | `placement_drives.academic_year` selector |
| event_revenue | n/a (P1) | Windowed by payment record `created_at` |

**Academic-year rule:** The `placement_drives.academic_year` column (text, e.g. "2025-2026") is the canonical academic-year selector for all placement-family P1 metrics. No academic-year filter applies to P0 metrics.

**Frozen convention:** All P0 metrics are lifetime/point-in-time counts. This is intentional — it avoids any window-definition debate for P0 and produces stable numbers that do not change unless underlying data changes.

---

## 10. Deduplication rules

| Metric | Dedup rule | Rationale |
|--------|------------|-----------|
| total_alumni | None (PK) | One profile row per user. |
| verified_alumni | None | Same. |
| active_mentorships | None (counts relationships) | A mentor with 3 active relationships = 3. Distinct-mentor count is a separate P1 metric. |
| jobs_posted | None (PK) | One job row per job. |
| events_published | None (PK) | One event row per event. |
| verified_donation_total | None (sum all rows) | Partial unique index already prevents duplicate active contributions per user per item. |
| donor_count | `DISTINCT contributor_id` | A donor with multiple verified contributions = 1. |
| mentor_sessions_completed | None (counts sessions) | One session row per session. |
| placement_percentage (P1) | `DISTINCT applicant_id` (numerator), `DISTINCT profile_id` (denominator) | A student hired via 2 jobs = 1 placed. |
| alumni_job_referral_contributors (P1) | `DISTINCT shared_by_profile_id` | A referrer with 10 referrals = 1 contributor. |
| alumni_mentors_active (P1) | `DISTINCT mentor_id` | A mentor with 3 relationships = 1 active mentor. |

---

## 11. Role visibility rules

| Metric | Visible to | RLS/body-check pattern |
|--------|-----------|------------------------|
| All P0 metrics | admin, super_admin only | `p.role = ANY(ARRAY['admin','super_admin']::app_role_enum[]) AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false` |
| All P1 metrics | admin, super_admin only | Same pattern. |
| Alumni's own referral impact | The alumni themselves (caller-scoped) | `get_my_referral_impact()` uses `WHERE shared_by_profile_id = auth.uid()` — unchanged. |
| Student/alumni/employer/public | NOT visible | No grant to anon; body-check raises for non-admins. |

**No new roles.** The existing `app_role_enum` (`student, alumni, employer, admin, super_admin, mentor`) is sufficient. The Outcome Evidence Center is admin-only.

**Grant pattern for new RPCs:** `GRANT EXECUTE TO authenticated` (safe because body-check raises for non-admins) + `REVOKE EXECUTE FROM anon, PUBLIC`.

---

## 12. Export rules

| Export format | P0 | P1 |
|---------------|-----|-----|
| CSV | Yes — reuse `downloadCSV(filename, rows)` from `utils/csv.js`. | Yes. |
| Branded PDF | No (deferred to P1). | Yes — reuse `jspdf` (already a dependency) following `generateContributionReceipt.js` pattern. |
| JSON | No for P0. | Optional for accreditation evidence pack. |

**Export content rules:**
- Exports must include a header row with metric name, frozen definition, date generated, and "Admin-Only — Evidence Preparation Support" label.
- Exports must NOT include raw PII (student names, emails) unless the export is the unplaced-students report (already admin-gated).
- Financial exports must include `status` column so reviewers can see which contributions were verified vs pending.
- Every export file name must include the generation date: `outcome-report-{type}-{YYYY-MM-DD}.csv`.

---

## 13. Accreditation evidence wording rules

The following wording is **mandatory** in all UI, exports, and documentation related to accreditation evidence:

| Allowed wording | Forbidden wording |
|----------------|-------------------|
| "Accreditation Evidence Preparation Support" | "NAAC-ready" |
| "Evidence pack for NAAC/NBA/NIRF/AISHE preparation" | "NIRF-ready" |
| "Supports evidence assembly for accreditation" | "NBA-ready" |
| "Outcome metrics mapped to accreditation evidence sources" | "AISHE-ready" |
| "Accreditation evidence index" | "Accreditation-compliant" |
| | "Official accreditation format mapping" |
| | "Accreditation score" |
| | "Accreditation readiness score" |

**Mandatory disclaimer (on every accreditation-related page and export):**
> "This is an Evidence Preparation Support tool. It aggregates existing institutional data to assist with accreditation evidence assembly. It is NOT an official NAAC, NBA, NIRF, or AISHE submission, and does not guarantee accreditation readiness. Official format compliance must be verified by the institution's accreditation committee."

---

## 14. Forbidden claims list

The following must NOT be claimed at any point during or after the MVP:

1. "NAAC-ready" / "NIRF-ready" / "NBA-ready" / "AISHE-ready"
2. "Accreditation-compliant" / "fully compliant"
3. "Production-ready" / "enterprise-ready" (without a separate enterprise readiness audit)
4. "Fully secure" / "fully tested"
5. "Higher studies placement tracking" (no source data — excluded)
6. "Entrepreneurship outcome tracking" (no source data — excluded)
7. "Scheduled reports" / "automated report delivery" (excluded from MVP)
8. "Official accreditation format mapping" (evidence preparation support only)
9. "Real-time outcomes" (RPCs are STABLE/read snapshots)
10. "Verified alumni" implying government-ID verification (MVP uses approval-based verification only)
11. "Active alumni" as a frozen P0 metric (deferred to P1)
12. Any claim that the FC-OUTCOME-1 discovery report was found in this repo (it was not)

---

## 15. Approval checklist before FC-OUTCOME-2-P0

Before the P0 build prompt (Section 21 of FC-OUTCOME-2 plan) is authorized, the following must be confirmed:

| # | Check | Status |
|---|-------|--------|
| 1 | All 8 P0 metrics have frozen definitions in this document. | ✅ Done |
| 2 | Each P0 metric has a confirmed source table inspected in the repo. | ✅ Done (Section 8) |
| 3 | Each P0 metric has a confirmed status-value filter from schema evidence. | ✅ Done (Section 2) |
| 4 | `verified_alumni == total_alumni` for MVP is documented and intentional. | ✅ Done (Section 2.2) |
| 5 | `mentor_sessions_completed` uses `status='completed'` only (not no_show/cancelled). | ✅ Done (Section 2.8) |
| 6 | `verified_donation_total` excludes pending/payment_submitted/failed/refunded. | ✅ Done (Section 2.6) |
| 7 | All P0 metrics are admin/super_admin only. | ✅ Done (Section 11) |
| 8 | No new tables or fields required for P0. | ✅ Done (Section 6) |
| 9 | All deferred metrics have a documented blocker. | ✅ Done (Section 3) |
| 10 | Accreditation wording rules are frozen. | ✅ Done (Section 13) |
| 11 | Forbidden claims list is frozen. | ✅ Done (Section 14) |
| 12 | Founder signs off that P0 scope = 8 metrics only, no placement percentage. | ⏳ Pending founder sign-off |
| 13 | Founder signs off that `verified_alumni = approved alumni` for MVP. | ⏳ Pending founder sign-off |
| 14 | Founder signs off that P0 metrics are lifetime/point-in-time (no window). | ⏳ Pending founder sign-off |

**Gate:** Items 12-14 require explicit founder sign-off before FC-OUTCOME-2-P0 build begins. Items 1-11 are complete.

---

## Appendix — Evidence references

| Claim in this document | Evidence file + line |
|------------------------|----------------------|
| `total_alumni` filter | `20260615000019_fix_admin_dashboard_metrics_rpc.sql:38-42` |
| `active_mentorships` filter | `20260615000019_fix_admin_dashboard_metrics_rpc.sql:51-53` |
| `jobs_posted` filter | `20260615000019_fix_admin_dashboard_metrics_rpc.sql:82-85` |
| `events_published` filter | `20260615000019_fix_admin_dashboard_metrics_rpc.sql:93-96` |
| `alumni_giving_contribution_status` enum | `20260612000002_alumni_giving_hub_tables.sql:57-66` |
| `verified_donation_total` status filter | `20260615000000_alumni_giving_analytics_export.sql:67` |
| `donor_count` distinct filter | `20260615000000_alumni_giving_analytics_export.sql:68` |
| `mentorship_sessions.status` enum | `20260617000003_mentorship_session_tracking.sql:18` |
| `mentorship_relationships.status` constraint | `20241207_000000_baseline_schema.sql:17775` (`active, completed, terminated, terminated_by_user, terminated_by_system`) |
| `app_role_enum` values | `20260611000003_fix_profiles_and_auth_trigger.sql:8-9` |
| Admin body-check pattern | `20260619000003_phase0c_placement_schema_foundation.sql:689-697` |
| `event_rsvps` unique index | `20251215000009_volunteer_opt_in_support.sql:1-3` |
| `event_payment_records` table | `20260609000001_02_payment_tables.sql:41-57` |
| `get_rsvp_rate` uses `event_attendees` (drift) | `20260617000000_analytics_real_metrics.sql:68` |

---

## ClaimSafety checkpoint

- **Status:** Metric definitions frozen (documentation-only). No code, no migrations, no DB mutation, no deployment.
- **Allowed claim:** "Eight P0 outcome metrics have been defined, sourced, and frozen with evidence-backed formulas, status filters, dedup rules, and role-visibility rules. Seven metric families are deferred to P1 with documented blockers."
- **Forbidden claim:** "Metrics are validated, tested, production-ready, or accreditation-ready." They are defined only; runtime validation and build are separate stages.
- **Next action:** Founder signs off items 12-14 in Section 15, then authorizes the FC-OUTCOME-2-P0 build prompt.
- **Gate tag:** `FC-OUTCOME-2A-FREEZE-ONLY | EVIDENCE-GATED | NO-ACCR-CLAIM`
