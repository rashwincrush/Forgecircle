# Stage FC-SALES-PROOF-1 — Controlled Pilot Sales Proof Pack

**Date:** 2026-07-01  
**Mode:** Documentation + sales-readiness only. No code changes. No DB changes. No Vercel deploy. No public marketing.  
**Branch:** `local-source-of-truth-2026-06-25`  
**Milestone commit:** `97e247a`  
**Tag:** `fc-outcome-evidence-2026-07-01`  
**Personas invoked:** FounderCEO, SalesGTM, ProductManager, PricingArchitect, EnterpriseProdReadiness, ClaimSafety, HandoverOS, DocumentationOS  
**Readiness score:** 8/10 — technical milestone is committed, validated locally, and tagged; sales materials are ready for controlled founder-led demos; live hosted demo and real-institution data remain pending.

---

## 1. Executive verdict

FC-SALES-PROOF-1 is **READY**. The technical milestone behind the Outcome Evidence Center is proven locally: frozen P0 leadership metrics, frozen P1 placement metrics, role-based access, CSV export, and 13/13 E2E tests passing. This pack turns that proof into a claim-safe, founder-led pilot sales asset for colleges. **No code, DB, or deployment changes were made.**

The materials below are designed for a **controlled pilot** only: one-to-one founder demos, direct outreach, and a scoped 3-month pilot agreement. They explicitly avoid accreditation, production-ready, and outcome-guarantee claims.

---

## 2. Product positioning

> **ForgeCircle helps colleges organize alumni and placement activity, then convert that data into leadership-ready outcome evidence.** The current validated milestone includes an **Outcome Evidence Center** with a **Placement Outcome Summary**: placement funnel metrics, placement percentage, department/batch/company breakdowns, unplaced eligible students, role-based access, and CSV export.

**Frame for the buyer:**
- Most colleges collect placement data in spreadsheets, drive-by-drive PDFs, or disconnected ERP modules.
- ForgeCircle connects the existing pipeline—drives, jobs, applications, offers, hires—and turns it into a single, filterable outcome view.
- The result is a fast, internally consistent evidence pack that leadership can use for reviews, planning, and documentation, without making manual spreadsheets every season.

**Key qualifier:** This is **Evidence Preparation Support**, not an official accreditation submission. It produces export-ready, frozen-definition reports from the college's own data.

---

## 3. Buyer pain points

| Pain point | How the milestone addresses it |
|------------|-------------------------------|
| Placement data is scattered across Excel, PDFs, and WhatsApp | Centralizes the funnel into one tab with filters and drill-downs |
| Department and batch heads ask for breakdowns at different times | Provides department-wise and batch-wise tables on demand |
| Leadership wants a single placement percentage number | Computes a frozen, documented denominator (`placement_profile_complete`) and shows the formula |
| Unplaced eligible students are hard to track | Surfaces the unplaced list by department/batch for targeted intervention |
| TPO and admin roles overlap, causing access confusion | Gives placement officers direct access while blocking non-admin users |
| Accreditation/audit evidence must be reconstructed manually | Exports CSV with metadata rows and a disclaimer for internal review packets |

---

## 4. Outcome-based value proposition

**For the institution:**
- Reduce the time to produce a placement outcome snapshot from days to minutes.
- Give the Principal, Dean, and TPO a shared, filterable view of the placement funnel.
- Identify unplaced eligible students early so the placement cell can intervene.
- Produce a standardized, exportable evidence file for leadership and review meetings.

**For the placement officer:**
- One screen for the full funnel: eligible → applied → shortlisted → interviewed → offered → placed.
- No need to chase spreadsheets for department/batch/company breakdowns.
- One-click CSV export for reports.

**For leadership:**
- A consistent, defensible placement percentage based on frozen definitions.
- Drill-downs by department, batch, and company to spot gaps and allocate resources.

---

## 5. What is proven today

| Capability | Evidence |
|-----------|----------|
| Outcome Evidence Center page with tabs | `frontend/src/components/Admin/OutcomeEvidenceCenterPage.jsx` + screenshots |
| Leadership Summary (8 P0 metrics) | `reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md` + `reports/FC_OUTCOME_2_P0_EVIDENCE/` |
| Placement Outcome Summary (11 P1 metrics) | `reports/FC_OUTCOME_3A_PLACEMENT_OUTCOME_DEFINITION_FREEZE.md` + `reports/FC_OUTCOME_3C_EVIDENCE/` |
| Placement funnel + percentage cards | `03_placement_percentage_card.png`, `02_placement_outcomes_tab_admin.png` |
| Department/batch/company/unplaced drill-downs | `04-07` screenshots |
| Role-based access for admin/super_admin/placement_officer | E2E access matrix (13/13 passed) |
| CSV export with disclaimer metadata | `08_placement_outcomes_export.csv` |
| Migration applied to Alumni-Standalone Supabase | `supabase/migrations/20260701_001000...` + smoke verification |
| Local validation | Lint 0 errors, build passed, unit tests 7/7, E2E 13/13 |
| Commit/tag pushed to GitHub | `97e247a`, `fc-outcome-evidence-2026-07-01` |

---

## 6. What is not proven yet

| Item | Why it is not proven | How to prove it |
|------|----------------------|-----------------|
| Hosted live demo | Vercel preview deployment is deferred | Run `vercel --target=preview` against `amet/ametalumni` after founder approval |
| Real institutional data | Only fixture data exists in the DB | Run a 3-month pilot with one college using their own placement data |
| Accreditation compliance | The tool is explicitly not accredited | Cannot be proven without an external audit; not claimed |
| CTC/salary reporting | No source fields | Out of scope |
| Higher studies / entrepreneurship tracking | No source table | Out of scope; requires new table in P2 |
| Enterprise readiness at scale | Only local validation | Requires staging + real pilot + support runbook |
| Production deploy to all customers | Not approved | Requires founder approval and staging validation |

---

## 7. Claim-safe sales wording

Use these exact phrases in demos, emails, and one-pagers:

> "ForgeCircle's Outcome Evidence Center is an **Evidence Preparation Support** tool that gives your college a single, filterable view of the placement funnel using **frozen reporting definitions**."

> "The Placement Outcome Summary is **validated locally with E2E tests** and includes placement percentage, department/batch/company breakdowns, and unplaced eligible students."

> "We are offering a **controlled pilot** to a limited number of institutions so we can co-validate the reports with your real placement data before any broader release."

> "The CSV export includes the formula and disclaimer metadata so your leadership can review the evidence internally before using it in any external submission."

> "Role-based access means your TPO and placement officers can see the placement view without needing full admin rights."

---

## 8. Forbidden claims list

The following claims must **never** be made in sales materials, demos, or outreach without separate evidence and founder approval:

- NAAC-ready, NIRF-ready, NBA-ready, AISHE-ready
- Accreditation-compliant or officially approved by any accrediting body
- Enterprise-ready or production-ready for all customers
- Guaranteed placement improvement or 100% placement guarantee
- Higher-studies tracking or entrepreneurship outcome tracking
- CTC/salary reporting or compensation analytics
- Dream/super-dream company classification
- Fully secure, fully compliant, zero-defect
- Any claim that the feature is already live in production or staging for all users (deploy is deferred)

---

## 9. Founder 15-minute demo script

**Audience:** Principal, Dean, TPO, or decision-maker at a college.

**Goal:** Show the validated Outcome Evidence Center and position the controlled pilot.

**0:00 — 1:00 — Hook**
> "Most colleges run placement season on spreadsheets and drive-wise PDFs. We've built an Outcome Evidence Center that turns your existing placement pipeline into a single, filterable view—and exports an evidence-ready CSV."

**1:00 — 4:00 — Leadership Summary**
- Log in as admin.
- Open `/admin/outcomes`.
- Show the Leadership Summary tab with 8 frozen metrics (alumni, mentorships, jobs, events, donations, mentor sessions).
- Say: "This is the existing P0 view; the new addition is the Placement Outcomes tab."

**4:00 — 10:00 — Placement Outcomes**
- Switch to the Placement Outcomes tab.
- Show funnel cards: Eligible, Applied, Shortlisted, Interviewed, Offers, Placed, Placement Percentage.
- Show department-wise, batch-wise, company-wise, and unplaced eligible students tables.
- Say: "These are frozen definitions. The denominator is approved students with a complete placement profile. The formula is documented in the export."

**10:00 — 13:00 — CSV Export and access control**
- Click Export CSV.
- Open the CSV and point to the disclaimer row and the frozen metric rows.
- Log in as placement officer and show the default tab.
- Log in as student/alumni and show blocked access.

**13:00 — 15:00 — Pilot close**
> "This is validated locally with E2E tests. The next step is a controlled pilot with your real placement data for 3 months, so we can co-validate the numbers before any broader rollout. It is not an accreditation submission tool, but it prepares the evidence your leadership needs."

---

## 10. Placement officer demo script

**Audience:** TPO or placement coordinator.

**Goal:** Show day-to-day utility and reduce spreadsheet dependency.

**0:00 — 1:00 — Hook**
> "You can stop chasing Excel sheets for placement numbers. This tab shows the entire funnel in one place and exports it in one click."

**1:00 — 5:00 — Funnel and filters**
- Log in as placement officer → lands on Placement Outcomes tab.
- Show academic year, department, and batch filters.
- Run the report and show the funnel cards.

**5:00 — 10:00 — Drill-downs**
- Show department-wise table: "Which departments have low conversion?"
- Show batch-wise table: "Which batches need more attention?"
- Show company-wise table: "Which companies have offered vs. hired?"
- Show unplaced eligible students: "Here is the intervention list."

**10:00 — 12:00 — Export**
- Click Export CSV and explain the metadata row.
- Say: "The CSV carries the disclaimer and denominator so your report is internally consistent."

**12:00 — 15:00 — Close**
> "This is built for your workflow. During the pilot, we will co-validate the numbers with your real data. The access is built for your role—no admin rights needed."

---

## 11. Principal / Dean / Registrar talking points

**For leadership-level conversations, use these points:**

1. **Internal evidence readiness**
   - "Your placement cell already collects the data. ForgeCircle turns it into a leadership-ready view and export, reducing manual report assembly."

2. **Frozen definitions reduce disputes**
   - "The placement percentage is calculated from a documented, frozen definition. Everyone sees the same number."

3. **Department and batch accountability**
   - "You can see conversion rates by department and batch, which helps identify where to focus resources."

4. **Role-based access**
   - "TPOs and placement officers get direct access. Students and alumni are blocked."

5. **Pilot, not rollout**
   - "We are offering a controlled pilot with a small number of institutions so we can validate the reports with your actual data before any broader release."

6. **Not accreditation submission**
   - "This is Evidence Preparation Support. It produces consistent internal evidence. Any external accreditation submission is your institution's decision and responsibility."

---

## 12. Controlled pilot offer

**Pilot name:** Outcome Evidence Center Pilot  
**Duration:** 3 months  
**Scope:** One institution, one academic year of placement data  
**What the college gets:**
- Access to the Outcome Evidence Center (hosted preview after Vercel deploy is approved).
- Placement funnel, percentage, drill-downs, and CSV export for their own data.
- Weekly 30-minute check-in with the founder.
- One data-definition review at the start to align the denominator.

**What ForgeCircle gets:**
- Real placement data to co-validate the frozen definitions.
- Feedback on the UI, export format, and access controls.
- A pilot testimonial and case study subject (with explicit permission).

**Success criteria:**
- The college can generate the placement summary from their own data.
- The CSV export matches the college's manual records within an agreed tolerance.
- Placement officers and admins can access the view without admin-confusion issues.

**Exit option:**
- The college can stop after the pilot. No lock-in. Data remains theirs.

---

## 13. Pilot scope boundaries

**In scope:**
- Outcome Evidence Center (Leadership Summary + Placement Outcomes tabs).
- Placement funnel metrics, placement percentage, department/batch/company/unplaced drill-downs.
- CSV export with disclaimer and metadata.
- Admin, super_admin, and placement_officer access.

**Out of scope:**
- Higher-studies or entrepreneurship tracking.
- CTC / salary reporting.
- Dream/super-dream company classification.
- Official accreditation submission or compliance certification.
- Multi-campus rollouts or white-labeling.
- Custom metrics outside the frozen definitions.
- Sandbox/subdomain packaging.

**Data boundary:**
- ForgeCircle does not take ownership of college data. Data remains in the college's Supabase project or the shared Alumni-Standalone instance under agreed RLS.
- No PII is exported in screenshots or shared externally without explicit permission.

---

## 14. Support boundaries for solo founder

**Founder capacity assumption:** Single technical founder + ad-hoc engineering support.

**Support included in the pilot:**
- One 30-minute onboarding call to align the denominator definition.
- Weekly 30-minute check-in for the first 4 weeks, then bi-weekly for the remaining 8 weeks.
- Email/Slack support for bugs and access issues during business hours (IST).
- One CSV export review at the end of the pilot.

**Support not included:**
- Custom development beyond the frozen definitions.
- 24/7 support or SLA guarantees.
- Data entry or manual cleanup of college spreadsheets.
- Integration with the college's ERP/SIS unless explicitly scoped and priced.
- Training for large faculty groups (can be added at extra cost).

**Escalation:**
- If a bug is found, the founder will triage within 2 business days and provide a fix or workaround timeline.
- If the pilot expands beyond the defined scope, it becomes a separate paid engagement.

---

## 15. Pricing recommendation range

**Recommendation:** Offer the 3-month controlled pilot as a **low-risk, fixed-fee engagement** to remove procurement friction.

| Option | Price (INR) | Price (USD) | Notes |
|--------|-------------|-------------|-------|
| **Pilot-only** | ₹30,000 – ₹50,000 | ~$350 – $600 | One institution, 3 months, founder-led support, no commitment |
| **Pilot + data setup** | ₹50,000 – ₹80,000 | ~$600 – $950 | Includes one-time data mapping and denominator alignment if the college has messy spreadsheets |
| **Annual pilot-graduate license** | ₹1,50,000 – ₹3,00,000/year | ~$1,750 – $3,500 | After pilot success; includes hosting, support, and feature updates |

**Pricing caveats:**
- These are recommendations. Final pricing is the founder's decision and should consider the college's size, region, and willingness to pay.
- The pilot price should be framed as "co-validation access," not a full product license.
- Do not discount below the cost of founder time. The pilot's goal is evidence and a paid conversion, not free usage.
- If the college demands accreditation guarantees, the deal is off-scope.

---

## 16. Buyer objection handling

| Objection | Response |
|-----------|----------|
| **"Is this NAAC/NIRF/NBA/AISHE compliant?"** | "No. It is Evidence Preparation Support. It produces internally consistent, exportable evidence from your data. Any external accreditation submission is your institution's responsibility and review." |
| **"Will this improve our placement percentage?"** | "No. We do not guarantee placement improvement. We help you track the existing pipeline so you can identify gaps and intervene faster." |
| **"Can we see it with our real data?"** | "Yes, that is exactly what the 3-month pilot is for. We will co-validate the numbers with your actual placement data." |
| **"What if the numbers don't match our manual records?"** | "We start with a definition alignment call. The frozen definitions are documented, so any mismatch can be traced to source data or definition differences." |
| **"Is our data secure?"** | "Data stays in your project under role-based access. We do not export PII in screenshots or share it externally. The pilot is scoped to one institution." |
| **"Why not just use Excel?"** | "Excel works for one drive. This gives you cross-drive, institution-wide funnel views and one-click exports for leadership." |
| **"What happens after the pilot?"** | "If the numbers match and the workflow fits, you can move to an annual license. If not, the pilot ends with no lock-in." |
| **"Can you track higher studies / entrepreneurship?"** | "Not in this milestone. Those require a separate data model and are outside the pilot scope." |
| **"Can you track CTC or salary?"** | "No. We do not collect or report compensation data in this version." |
| **"Is it live and production-ready?"** | "The feature is built and validated locally. The hosted preview will be deployed after the pilot agreement is signed. It is not yet a production rollout for all customers." |

---

## 17. Screenshots/evidence inventory

All evidence files are in the repository and can be used in the sales pack (all redacted for PII):

### P0 Leadership Summary evidence
- `reports/FC_OUTCOME_2_P0_EVIDENCE/outcome-admin-page-loaded.png`
- `reports/FC_OUTCOME_2_P0_EVIDENCE/outcome-kpi-cards.png`
- `reports/FC_OUTCOME_2_P0_EVIDENCE/outcome-exported-report.csv`
- `reports/FC_OUTCOME_2_P0_EVIDENCE/outcome-student-blocked.png`

### P1 Placement Outcome evidence
- `reports/FC_OUTCOME_3C_EVIDENCE/01_leadership_summary_tab.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/02_placement_outcomes_tab_admin.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/03_placement_percentage_card.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/04_department_wise_section.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/05_batch_wise_section.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/06_company_wise_section.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/07_unplaced_eligible_students_section.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/08_placement_outcomes_export.csv`
- `reports/FC_OUTCOME_3C_EVIDENCE/09_placement_officer_default_tab.png`
- `reports/FC_OUTCOME_3C_EVIDENCE/10_non_admin_blocked.png`

### Validation reports
- `reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md`
- `reports/FC_OUTCOME_3A_PLACEMENT_OUTCOME_DEFINITION_FREEZE.md`
- `reports/FC_OUTCOME_3C_FULL_CI_AND_EVIDENCE_HANDOFF.md`
- `reports/FC_OUTCOME_3D_STAGING_DEPLOY_AND_REAL_DATA_VALIDATION.md`
- `reports/FC_OUTCOME_3E_STAGING_PREVIEW_DEPLOY_VALIDATION.md`

---

## 18. One-page sales brief draft

**Title:** ForgeCircle Outcome Evidence Center — Controlled Pilot

**Subtitle:** Turn your placement pipeline into a leadership-ready evidence view.

**The problem:**
Colleges collect placement data in spreadsheets, drive-wise PDFs, and disconnected systems. Assembling a single, consistent placement outcome view for leadership takes days and often produces conflicting numbers.

**The solution:**
ForgeCircle's Outcome Evidence Center gives you a single tab with:
- Placement funnel (eligible → applied → shortlisted → interviewed → offered → placed)
- Placement percentage with a frozen, documented formula
- Department-wise, batch-wise, and company-wise breakdowns
- Unplaced eligible students list for targeted intervention
- One-click CSV export with disclaimer metadata

**Who it is for:**
- TPOs and placement officers who need a fast, single view
- Principals, Deans, and Registrars who need consistent leadership reports
- Institutions preparing internal outcome evidence

**What is validated:**
- Built and validated locally with 13/13 E2E tests passing
- Frozen reporting definitions for P0 leadership and P1 placement metrics
- Role-based access for admin, super_admin, and placement_officer
- Migration applied to the Alumni-Standalone Supabase project

**What the pilot includes:**
- 3 months of hosted access after preview deploy
- One definition-alignment call
- Weekly founder check-ins for 4 weeks, then bi-weekly
- CSV export review at the end

**What it is not:**
- Not an accreditation submission tool
- Not a guarantee of placement improvement
- Not a CTC/salary or higher-studies tracker

**Pilot investment:** ₹30,000 – ₹50,000 (~$350 – $600) for one institution, 3 months.

**Next step:** Book a 15-minute founder demo.

---

## 19. Outreach message draft

**Subject:** 15-min demo: a single placement evidence view for [College Name]

**Body:**

Hi [Name],

I’m Ashwin, founder of ForgeCircle. We work with colleges to turn their alumni and placement activity into a single, leadership-ready evidence view.

We’ve just completed a validated milestone: an Outcome Evidence Center with a Placement Outcome Summary that shows the full placement funnel, placement percentage, department/batch/company breakdowns, and unplaced eligible students—plus one-click CSV export.

It is **Evidence Preparation Support**, not an accreditation submission tool. We are running a controlled pilot with a small number of institutions to co-validate the reports with real placement data.

Would you be open to a 15-minute demo next week? I can show you the live UI and the CSV export, and we can discuss whether a 3-month pilot makes sense for [College Name].

Best,  
Ashwin

---

**LinkedIn/short version:**

Hi [Name], I’m building ForgeCircle to help colleges turn their placement pipeline into a single, filterable evidence view. We have a controlled pilot opening for a few institutions. Would you be open to a 15-minute founder demo?

---

## 20. Next step before live demo

The only blocker for a live hosted demo is the Vercel preview deployment, which is intentionally deferred per founder instruction.

**Next action:**
1. Founder approves the final Vercel preview deploy to `amet/ametalumni`.
2. Deploy commit `d40c709` (or `97e247a`) via `vercel --target=preview` from the repo root.
3. Capture the preview URL and run E2E against it.
4. Capture hosted screenshots and update `reports/FC_OUTCOME_3E_STAGING_PREVIEW_DEPLOY_VALIDATION.md`.
5. Use the preview URL in the first founder-led sales demo.

Until the deploy is done, use the local screenshots and this sales pack for offline/screen-share demos.

---

## ClaimSafety checkpoint

- **Status:** FC-SALES-PROOF-1 is **READY**. Sales materials are claim-safe and scoped to a controlled pilot.
- **Allowed claim:** "ForgeCircle has a validated Outcome Evidence Center milestone with frozen P0/P1 metric definitions, role-based access, and 13/13 E2E tests passing. We are ready for a controlled founder-led pilot with colleges."
- **Forbidden claim:** "NAAC/NIRF/NBA/AISHE compliant, production-ready for all customers, enterprise-ready, guaranteed placement improvement, or higher-studies/CTC tracking."
- **Next action:** Founder approves Vercel preview deploy to enable the first live hosted demo.
- **Gate tag:** `FC-SALES-PROOF-1-READY | CONTROLLED-PILOT | NO-DEPLOY | NO-ACCR-CLAIM`
