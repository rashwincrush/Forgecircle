# Stage FC-PILOT-OPS-1 — Solo Founder Pilot Operations Runbook

**Date:** 2026-07-02  
**Mode:** Documentation only. No code. No DB changes. No deploy.  
**Branch:** `local-source-of-truth-2026-06-25`  
**Milestone commit:** `97e247a`  
**Tag:** `fc-outcome-evidence-2026-07-01`  
**Personas invoked:** FounderCEO, FounderCTO, SupportOps, ProductManager, EnterpriseProdReadiness, ClaimSafety, HandoverOS  
**Readiness score:** 7.5/10 — operational runbook is complete; founder capacity limits are documented; live hosting and real-data validation remain pending.

---

## 1. Executive verdict

FC-PILOT-OPS-1 is **READY**. This runbook gives a solo founder a practical, repeatable 3-month pilot process for one college using the Outcome Evidence Center. It covers setup, data intake, onboarding, weekly reviews, issue triage, data validation, and exit.

**One solo founder can support this pilot** if the boundaries in this runbook are respected. The biggest risk is scope creep: any request outside the frozen definitions or the included support must become a separate paid engagement.

---

## 2. Pilot lifecycle timeline

| Week | Phase | Key activities |
|------|-------|----------------|
| 0 | Agreement | Sign pilot agreement, schedule alignment call, confirm data contact |
| 1 | Setup + intake | Deploy preview if needed, align denominator, intake placement data |
| 2–4 | Validation | Reconcile reports, fix definition gaps, train placement officer |
| 5–8 | Steady state | Weekly check-ins, monitor usage, collect feedback |
| 9–11 | Review | Compare CSV export to college records, document gaps |
| 12 | Closeout | Success review, renewal decision, case-study permission |

---

## 3. Week 0 setup checklist

- [ ] Pilot agreement signed and payment received.
- [ ] College provides a single data contact (TPO or admin).
- [ ] College provides a single technical contact (if self-hosting) or confirms shared-instance access.
- [ ] Founder schedules the definition-alignment call.
- [ ] Founder confirms the Supabase project target and RLS policy.
- [ ] Founder prepares the intake template (CSV/Excel with required columns).
- [ ] Founder sets up the weekly check-in calendar invite.
- [ ] Founder documents the college's chosen denominator preference (default: `placement_profile_complete = true`).

---

## 4. Data intake checklist

The college must provide one or more of the following, ideally in CSV:

| Data | Source | Required columns | Notes |
|------|--------|------------------|-------|
| Students | `profiles` export or student master | `email`, `full_name`, `department`, `batch`, `role='student'`, `approval_status='approved'`, `placement_profile_complete` | Sensitive PII should be minimized. |
| Placement drives | Drive master | `academic_year`, `season`, `company_name`, `status` | Links to jobs and applications. |
| Jobs | Job postings | `placement_drive_id`, `company_name`, `status`, `approval_status` | Must be active and approved. |
| Applications | Application pipeline | `applicant_id`, `job_id`, `placement_status` | `placement_status` is the canonical pipeline column. |
| Companies | Company registry | `name`, `is_deleted=false` | Optional; can be derived from jobs. |

Founder must:
- [ ] Verify the data maps to the frozen definitions.
- [ ] Import or coach the college to import the data via Supabase SQL Editor or admin UI.
- [ ] Run a smoke test of `get_placement_outcome_summary(NULL, NULL, NULL)`.
- [ ] Compare the CSV export to the college's manual records.

---

## 5. Roles needed from college

| Role | Responsibility | Time commitment |
|------|----------------|-----------------|
| Decision maker (Principal/Dean/TPO) | Approve pilot scope, attend kickoff and closeout | 2 hours total |
| Data contact (TPO or admin) | Provide and validate data, attend weekly check-ins | 1 hour/week |
| Placement officer | Use the UI weekly, report issues, validate numbers | 1–2 hours/week |
| Technical contact (if any) | Assist with data import or access issues | As needed |

---

## 6. Founder responsibilities

| Area | Responsibility |
|------|----------------|
| Product | Keep the Outcome Evidence Center within frozen definitions. |
| Support | Triage bugs and access issues within the support policy. |
| Data | Validate imported data against frozen definitions. |
| Communication | Run weekly check-ins and document decisions. |
| Security | Ensure role-based access is correctly configured. |
| Reporting | Generate CSV export samples and reconcile with college records. |
| Closeout | Lead the pilot review and renewal conversation. |

---

## 7. What college must provide

- Signed pilot agreement and payment.
- A single data contact and a single placement officer contact.
- Clean student, drive, job, and application data in the agreed format.
- A manual placement report or spreadsheet for reconciliation.
- Feedback on UI, export format, and workflow during weekly calls.
- Explicit permission before any case study or testimonial.

---

## 8. Support policy

**Included:**
- Email/Slack support during business hours (IST).
- One 30-minute onboarding call.
- Weekly 30-minute check-ins for the first 4 weeks, then bi-weekly for the remaining 8 weeks.
- Bug triage within 2 business days.
- One end-of-pilot CSV export review.

**Not included:**
- Custom development outside the frozen definitions.
- 24/7 support or SLA guarantees.
- Manual data entry or cleanup.
- Integration with the college's ERP/SIS unless scoped separately.
- Large-group training sessions.
- Accreditation or compliance consulting.

---

## 9. Ticket severity rules

| Severity | Definition | Response target | Example |
|----------|------------|-----------------|---------|
| P0 — Critical | Feature completely unusable or data access broken | Same day | Login fails, page crashes for all roles |
| P1 — High | Key metric wrong or export broken | 2 business days | Placement percentage differs by >10% from agreed baseline |
| P2 — Medium | UI friction or non-blocking bug | 1 week | Filter input unclear, table scroll issue |
| P3 — Low | Enhancement or cosmetic request | Backlog | New color scheme, extra chart |

Only P0 and P1 bugs are guaranteed a fix timeline. P2/P3 may be deferred to the product backlog.

---

## 10. Weekly check-in agenda

**Minutes 0–5:** Confirm attendees and any urgent blockers.  
**Minutes 5–15:** Review the latest placement outcome numbers and CSV export.  
**Minutes 15–25:** Discuss data discrepancies or definition questions.  
**Minutes 25–35:** Collect UI/UX feedback and usage observations.  
**Minutes 35–45:** Agree on action items for the next week.  
**Minutes 45–50:** Document decisions in the pilot log.

---

## 11. Data validation process

1. **Import sample:** Founder imports the first 50–100 rows and runs the report.
2. **Compare:** College compares the CSV export to their manual report.
3. **Flag discrepancies:** Any mismatch >5% is flagged for investigation.
4. **Root cause:** Check definition alignment, data quality, or status values.
5. **Fix:** Either correct the data or document the definition difference.
6. **Lock:** Once agreed, the denominator and status filters are locked for the pilot.

---

## 12. Placement metric reconciliation process

| Step | Action | Owner |
|------|--------|-------|
| 1 | College shares their manually computed placement percentage and student count. | College |
| 2 | Founder runs the Outcome Evidence Center CSV export for the same scope. | Founder |
| 3 | Compare the two numbers. | Both |
| 4 | If mismatch, trace to: (a) definition difference, (b) data quality issue, (c) status filter issue. | Founder |
| 5 | Document the agreed baseline and any caveats. | Founder |
| 6 | Lock the report definition for the pilot. | Both |

---

## 13. Pilot success criteria

- The college can generate the placement summary from their own data within 2 minutes.
- The CSV export matches the college's manual records within an agreed tolerance (default ±5%).
- Placement officers and admins can access the view without role confusion.
- At least one actionable insight is identified (e.g., a department with low conversion or a batch with many unplaced students).
- No P0 or unresolved P1 issues remain at the end of the pilot.

---

## 14. Pilot exit criteria

**Renewal path:**
- Success criteria met.
- College wants to continue.
- Founder proposes annual license terms.

**Graceful exit:**
- Success criteria not met, or college decides not to continue.
- Founder provides the college with their data export.
- Founder documents learnings and updates the runbook.
- No lock-in or data retention beyond the pilot agreement.

---

## 15. Risks and mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| College data is messy | High | High | Start with data alignment call; use the intake checklist; set ±5% tolerance |
| College expects accreditation | Medium | High | Repeat "Evidence Preparation Support" framing; include it in the agreement |
| Founder overloaded by support | Medium | High | Strict severity rules; defer out-of-scope requests; limit to one pilot at a time |
| Scope creep (new metrics, reports) | High | Medium | Document frozen definitions; any new metric requires a separate paid statement of work |
| Vercel preview deploy issues | Low | Medium | Test deploy before kickoff; have rollback plan |
| College shares screenshots publicly | Low | Medium | Ask for approval before case studies; include screenshot rules in agreement |

---

## 16. Founder capacity limits

**Maximum load for one solo founder:**
- **1 active pilot at a time** for the first 3 months. Do not sign multiple colleges simultaneously.
- **2–3 sales conversations per week** while a pilot is running.
- **No custom development during the pilot.** Any new feature must be scoped after the pilot closes.
- **No 24/7 support.** Business hours only (IST).
- **No accreditation or compliance consulting.** Refer those questions back to the "Evidence Preparation Support" framing.

---

## 17. ClaimSafety notes

- The pilot is **Evidence Preparation Support**, not an accreditation service.
- The founder must not promise outcome improvements, CTC reporting, or higher-studies tracking.
- All screenshots shared with the college must be redacted for PII.
- Any public case study or testimonial requires explicit written permission.
- The pilot agreement must include the forbidden-claims list and the scope boundaries.

---

## ClaimSafety checkpoint

- **Status:** FC-PILOT-OPS-1 is **READY**. A solo founder can support one 3-month controlled pilot with the boundaries documented here.
- **Allowed claim:** "We have a practical, repeatable 3-month pilot runbook with defined support boundaries, data validation, and exit criteria for a solo founder."
- **Forbidden claim:** "We can support unlimited pilots, 24/7 support, accreditation consulting, or guaranteed outcomes."
- **Next action:** Founder signs the first pilot college and follows the runbook.
- **Gate tag:** `FC-PILOT-OPS-1-READY | SOLO-FOUNDER-RUNBOOK | SCOPE-BOUNDED | NO-ACCR-CLAIM`
