# Stage FC-SALES-PROOF-2 — Founder Demo Rehearsal + Claim QA

**Date:** 2026-07-02  
**Mode:** Documentation/rehearsal only. No code. No DB changes. No deploy.  
**Branch:** `local-source-of-truth-2026-06-25`  
**Milestone commit:** `97e247a`  
**Tag:** `fc-outcome-evidence-2026-07-01`  
**Personas invoked:** FounderCEO, SalesGTM, ProductManager, ClaimSafety, HandoverOS  
**Readiness score:** 8.5/10 — founder demo flow, scripts, and claim QA are ready. Live hosted demo and real-data validation remain pending.

---

## 1. Executive verdict

FC-SALES-PROOF-2 is **READY**. This packet gives the founder a rehearsed, claim-safe 15-minute demo flow for a college leadership call, plus an emergency 5-minute version, exact wording, forbidden-claims guardrails, and objection handling. It is designed for **private founder-led outreach** only, not public marketing.

The founder can begin private outreach immediately using the local screenshots and this script. The first live hosted demo requires the Vercel preview deploy, which remains deferred.

---

## 2. 15-minute demo flow

| Time | Step | What to show | Claim-safe line |
|------|------|--------------|-----------------|
| 0:00–1:00 | Hook | Open with the pain question: "How long does it take your team to produce a single placement outcome report for leadership?" | "Most colleges answer: days. We built this to turn it into minutes." |
| 1:00–4:00 | Leadership Summary | Show `01_leadership_summary_tab.png` | "This is the existing leadership view. Today we are adding the Placement Outcomes tab." |
| 4:00–7:00 | Placement funnel | Show `02_placement_outcomes_tab_admin.png` and `03_placement_percentage_card.png` | "Here is the full funnel: eligible, applied, shortlisted, interviewed, offered, placed, and the placement percentage with a frozen formula." |
| 7:00–10:00 | Drill-downs | Show `04_department_wise_section.png`, `05_batch_wise_section.png`, `06_company_wise_section.png`, `07_unplaced_eligible_students_section.png` | "You can drill down by department, batch, company, and see the unplaced eligible students for intervention." |
| 10:00–12:00 | Export + access | Show `08_placement_outcomes_export.csv` and `09_placement_officer_default_tab.png` | "The CSV carries the formula and disclaimer. Placement officers get direct access without full admin rights." |
| 12:00–14:00 | Security | Show `10_non_admin_blocked.png` | "Students and alumni are blocked. The view is role-gated." |
| 14:00–15:00 | Close | Recap and pilot offer | "This is validated locally with E2E tests. The next step is a 3-month controlled pilot with your real data." |

---

## 3. 5-minute emergency demo flow

For a hallway conversation or a short video call:

1. **Hook (30 sec):** "We turn your placement pipeline into a single leadership view and export."
2. **Funnel (2 min):** Show `02_placement_outcomes_tab_admin.png` + `03_placement_percentage_card.png`.
3. **Drill-down (1.5 min):** Show `04_department_wise_section.png` + `07_unplaced_eligible_students_section.png`.
4. **Close (1 min):** "13/13 E2E tests pass. We are running a controlled pilot. Want to see a full 15-minute walkthrough next week?"

---

## 4. Founder opening script

> "Thanks for taking the call. I’m Ashwin, founder of ForgeCircle. We work with colleges to organize alumni and placement activity, then convert that data into leadership-ready outcome evidence. I’m not here to sell an accreditation tool or a guaranteed placement solution. I want to show you a validated milestone called the Outcome Evidence Center, and see if a 3-month controlled pilot makes sense for your institution."

---

## 5. Leadership talking points

- **Internal evidence readiness:** "Your placement cell already collects the data. We turn it into a leadership-ready view and export, reducing manual report assembly."
- **Frozen definitions:** "The placement percentage is calculated from a documented, frozen definition. Everyone sees the same number."
- **Accountability:** "Department and batch heads can see their own numbers, which helps focus resources."
- **Role-based access:** "TPOs and placement officers get direct access. Students and alumni are blocked."
- **Pilot, not rollout:** "We are offering a controlled pilot with a small number of institutions so we can co-validate the reports with your actual data."
- **Not accreditation:** "This is Evidence Preparation Support. It produces consistent internal evidence. Any external submission is your institution's decision."

---

## 6. Placement officer talking points

- **One screen:** "Stop chasing Excel sheets. The full funnel is in one tab."
- **Filters:** "Filter by academic year, department, and batch."
- **Intervention list:** "The unplaced eligible students table tells you exactly who needs follow-up."
- **Export:** "One-click CSV with the disclaimer and denominator for internal reports."
- **No admin rights needed:** "You get access with your placement officer role, not full admin rights."

---

## 7. Screenshots to show in order

1. `reports/FC_OUTCOME_3C_EVIDENCE/01_leadership_summary_tab.png` — leadership context
2. `reports/FC_OUTCOME_3C_EVIDENCE/02_placement_outcomes_tab_admin.png` — placement funnel
3. `reports/FC_OUTCOME_3C_EVIDENCE/03_placement_percentage_card.png` — key metric
4. `reports/FC_OUTCOME_3C_EVIDENCE/04_department_wise_section.png` — department view
5. `reports/FC_OUTCOME_3C_EVIDENCE/05_batch_wise_section.png` — batch view
6. `reports/FC_OUTCOME_3C_EVIDENCE/06_company_wise_section.png` — company view
7. `reports/FC_OUTCOME_3C_EVIDENCE/07_unplaced_eligible_students_section.png` — intervention list
8. `reports/FC_OUTCOME_3C_EVIDENCE/08_placement_outcomes_export.csv` — export evidence
9. `reports/FC_OUTCOME_3C_EVIDENCE/09_placement_officer_default_tab.png` — role access
10. `reports/FC_OUTCOME_3C_EVIDENCE/10_non_admin_blocked.png` — blocked access

---

## 8. Exact claim-safe wording

Use these phrases verbatim:

- "Evidence Preparation Support"
- "Validated locally with E2E tests"
- "Controlled pilot"
- "Frozen reporting definitions"
- "The Placement Outcome Summary uses frozen definitions and exports a CSV with the formula and disclaimer."
- "Role-based access for admin, super_admin, and placement_officer."
- "We are co-validating the reports with real institutional data during the pilot."

---

## 9. Forbidden words/claims

Never say or imply:

- NAAC-ready, NIRF-ready, NBA-ready, AISHE-ready
- Accreditation-compliant
- Enterprise-ready
- Production-ready for all customers
- Guaranteed placement improvement
- 100% placement guarantee
- Higher-studies tracking
- Entrepreneurship tracking
- CTC/salary reporting
- Fully secure, fully compliant, zero-defect
- "Live for everyone now" (deploy is deferred)

---

## 10. Objection handling

| Objection | Response |
|-----------|----------|
| "Is it NAAC compliant?" | "No. It is Evidence Preparation Support. It produces internally consistent evidence. Any external submission is your review." |
| "Will it improve placements?" | "No. We help you track the existing pipeline so you can identify gaps faster." |
| "Can we see it with our data?" | "Yes, that is the purpose of the 3-month controlled pilot." |
| "What if the numbers don't match our records?" | "We start with a definition alignment call. The frozen definitions are documented, so any difference can be traced." |
| "Is our data secure?" | "Role-based access is in place. Data stays in your project. We do not export PII." |
| "Why not just use Excel?" | "Excel works for one drive. This gives cross-drive, institution-wide views and one-click exports." |
| "What happens after the pilot?" | "If the numbers match and workflow fits, you can move to an annual license. No lock-in." |
| "Can it track higher studies or salary?" | "No, those are out of scope for this milestone." |
| "Is it live and production-ready?" | "The feature is built and validated locally. The hosted preview will be deployed after the pilot agreement is signed." |

---

## 11. Demo close script

> "What you saw today is the Outcome Evidence Center with Placement Outcome Summary. It is validated locally with E2E tests and uses frozen definitions. The next step is a 3-month controlled pilot with your real placement data so we can co-validate the numbers together. No accreditation claims, no outcome guarantees, no lock-in. If that sounds useful, I can send you a one-page proposal and we can schedule the definition-alignment call."

---

## 12. Follow-up email template

**Subject:** Follow-up: ForgeCircle Outcome Evidence Center demo

Hi [Name],

Thanks for the time today.

As discussed, ForgeCircle's Outcome Evidence Center is an **Evidence Preparation Support** tool that turns your placement pipeline into a single, filterable view with department/batch/company breakdowns, unplaced eligible students, and one-click CSV export. It is **validated locally with E2E tests** and uses **frozen reporting definitions**.

The next step is a **3-month controlled pilot** so we can co-validate the reports with your real data. I am attaching the one-page proposal and the pilot offer details.

No lock-in. No accreditation claims. Just a focused pilot to see if the workflow fits your team.

Let me know if you would like to move forward with the definition-alignment call.

Best,  
Ashwin

---

## 13. ClaimSafety checklist

Use this before every demo or outreach message:

- [ ] I did not say NAAC/NIRF/NBA/AISHE-ready.
- [ ] I did not say accreditation-compliant.
- [ ] I did not say enterprise-ready or production-ready for all customers.
- [ ] I did not guarantee placement improvement.
- [ ] I said "Evidence Preparation Support" at least once.
- [ ] I said "validated locally with E2E tests" when describing the milestone.
- [ ] I said "controlled pilot" when describing the next step.
- [ ] I said "frozen reporting definitions" when explaining the numbers.
- [ ] I explained that the hosted preview is not yet deployed unless the pilot agreement is signed.
- [ ] I did not share PII or real student data in screenshots.

---

## ClaimSafety checkpoint

- **Status:** FC-SALES-PROOF-2 is **READY**. Founder can begin private outreach immediately.
- **Allowed claim:** "The founder has a rehearsed, claim-safe 15-minute demo script, a 5-minute emergency version, exact wording, and a ClaimSafety checklist for the Outcome Evidence Center pilot."
- **Forbidden claim:** "The feature is live in production for all customers, accreditation-ready, or guaranteed to improve placements."
- **Next action:** Founder begins private outreach using local screenshots; live hosted demo awaits Vercel preview deploy approval.
- **Gate tag:** `FC-SALES-PROOF-2-READY | DEMO-REHEARSED | NO-DEPLOY | NO-ACCR-CLAIM`
