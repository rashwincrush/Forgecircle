# Stage FC-PILOT-PROPOSAL-1 — Controlled Pilot Proposal Pack

**Date:** 2026-07-02  
**Mode:** Documentation only. No code. No DB changes. No deploy.  
**Branch:** `local-source-of-truth-2026-06-25`  
**Milestone commit:** `97e247a`  
**Tag:** `fc-outcome-evidence-2026-07-01`  
**Personas invoked:** FounderCEO, SalesGTM, PricingArchitect, ProposalCFO, ClaimSafety, HandoverOS  
**Readiness score:** 8/10 — proposal pack is ready with claim-safe pricing, scope, and terms. Live hosted demo and legal review remain pending.

---

## 1. Executive verdict

FC-PILOT-PROPOSAL-1 is **READY**. This pack provides a claim-safe 3-month controlled pilot proposal for one college, including pricing options, scope boundaries, support limits, data responsibilities, security/privacy wording, success criteria, renewal path, and ready-to-send drafts.

**Recommended pilot price:** ₹35,000 for a standard 3-month pilot.  
**Minimum acceptable price:** ₹25,000 (use only if the college is a strong reference or the founder explicitly approves).  
**Do not discount below ₹25,000** or below the cost of founder time + support.

---

## 2. Pilot offer summary

**Offer name:** ForgeCircle Outcome Evidence Center — Controlled Pilot  
**Duration:** 3 months  
**Scope:** One college, one academic year of placement data  
**Users:** Up to 3 admin/placement officer accounts  
**What is included:**
- Hosted access to the Outcome Evidence Center (after preview deploy).
- Leadership Summary + Placement Outcomes tabs.
- Placement funnel, percentage, department/batch/company breakdowns, unplaced eligible students.
- CSV export with disclaimer metadata.
- One onboarding + definition alignment call.
- Weekly check-ins for 4 weeks, then bi-weekly for 8 weeks.
- Email/Slack support during business hours (IST).
- End-of-pilot CSV reconciliation review.

**What is not included:** See Section 6.

---

## 3. Buyer problem

Colleges collect placement data across spreadsheets, drive-wise PDFs, and disconnected systems. Assembling a consistent, leadership-ready outcome report takes days and often produces conflicting numbers. Department heads, batch coordinators, and the TPO each maintain their own versions, making it hard to:
- Identify unplaced eligible students quickly.
- Compare department or batch performance.
- Produce a defensible placement percentage for leadership.
- Export evidence for internal review meetings.

---

## 4. Proposed solution

ForgeCircle's Outcome Evidence Center converts the existing placement pipeline into a single, filterable view with:
- A documented placement funnel and percentage.
- Department-wise, batch-wise, and company-wise breakdowns.
- An unplaced eligible students list for intervention.
- One-click CSV export with formula metadata and a disclaimer.
- Role-based access for admins and placement officers.

This is **Evidence Preparation Support**, not an accreditation submission tool. It helps the college prepare consistent, internally defensible outcome evidence.

---

## 5. Scope included

- Access to the Outcome Evidence Center for one college.
- Leadership Summary (8 P0 metrics) and Placement Outcomes (11 P1 metrics) tabs.
- Placement funnel cards and placement percentage.
- Department-wise, batch-wise, company-wise, and unplaced eligible students tables.
- CSV export with metadata and disclaimer rows.
- Role-based access for up to 3 admin/super_admin/placement_officer accounts.
- One definition-alignment call.
- Founder-led support during business hours (IST) as defined in the runbook.

---

## 6. Scope excluded

- Higher-studies or entrepreneurship tracking.
- CTC/salary or compensation reporting.
- Dream/super-dream company classification.
- Official accreditation or compliance certification.
- Integration with the college's ERP/SIS unless scoped separately.
- Custom metrics outside the frozen definitions.
- Large-group training or faculty workshops.
- 24/7 support or SLA guarantees.
- Sandbox/subdomain packaging or white-labeling.
- Production rollout beyond the pilot college.

---

## 7. Timeline

| Week | Milestone |
|------|-----------|
| 0 | Pilot agreement signed, payment received |
| 1 | Definition-alignment call and data intake |
| 2–4 | Data import, reconciliation, and training |
| 5–8 | Steady usage and weekly/bi-weekly check-ins |
| 9–11 | Export review and gap documentation |
| 12 | Pilot closeout and renewal decision |

---

## 8. Pricing options

| Option | Price (INR) | Price (USD) | Includes |
|--------|-------------|-------------|----------|
| **Standard Pilot** | ₹35,000 | ~$410 | 3 months, onboarding, weekly check-ins, support, CSV review |
| **Pilot + Data Setup** | ₹55,000 | ~$640 | Standard pilot + data mapping and cleanup assistance |
| **Annual License (post-pilot)** | ₹1,80,000 – ₹3,00,000/year | ~$2,100 – $3,500 | Ongoing access, updates, support, up to 3 colleges |

**Recommended starting price:** ₹35,000.  
**Minimum acceptable price:** ₹25,000 (requires founder approval).  
**Do not discount below ₹25,000** or below the cost of founder time + support.

---

## 9. Support boundaries

**Included:**
- Business-hours email/Slack support.
- One onboarding call.
- Weekly check-ins for 4 weeks, then bi-weekly for 8 weeks.
- Bug triage within 2 business days for P0/P1 issues.
- One end-of-pilot CSV reconciliation review.

**Not included:**
- Custom development.
- 24/7 support.
- ERP/SIS integration.
- Data entry or cleanup beyond the agreed setup scope.
- Accreditation or compliance consulting.

---

## 10. Data responsibility

**ForgeCircle:**
- Provides the hosted application and export functionality.
- Configures role-based access controls.
- Does not take ownership of college data.
- Does not export or share PII without explicit permission.

**College:**
- Owns its data.
- Provides clean, accurate data in the agreed format.
- Designates a single data contact and a single placement officer contact.
- Verifies the exported reports against its own records.
- Obtains any required internal approvals for data use.

---

## 11. Security/privacy wording

For use in the proposal or agreement:

> "Data is stored in the college's Supabase project or the agreed shared instance under role-based access controls. ForgeCircle does not export, sell, or share college data. PII is not included in screenshots, marketing materials, or case studies without explicit written permission. The pilot is scoped to one institution and up to three authorized users."

---

## 12. Success criteria

- The college can generate the placement summary from its own data within 2 minutes.
- The CSV export matches the college's manual records within an agreed tolerance (default ±5%).
- Placement officers and admins can access the view without role confusion.
- At least one actionable insight is identified during the pilot.
- No unresolved P0/P1 issues remain at closeout.

---

## 13. Renewal path

If success criteria are met and the college wants to continue:
- Founder proposes an annual license.
- Annual license includes ongoing access, product updates, and founder-led support.
- Pricing is based on the number of institutions and support scope.
- Renewal is not automatic; it requires a separate signed agreement.

---

## 14. Cancellation/exit option

- The college may cancel the pilot at any time with 7 days' written notice.
- No refunds for partial months after the first 30 days.
- ForgeCircle will provide the college with its data export upon exit.
- No lock-in or data retention beyond the pilot agreement.
- If the pilot is not renewed, access is disabled at the end of the 3-month term.

---

## 15. Founder notes for negotiation

- **Anchor at ₹35,000.** Do not open with the minimum.
- **If pushed, offer to remove the data setup component** rather than dropping price.
- **If the college is a strong reference** (e.g., a well-known institution), the founder may approve ₹25,000, but never below that.
- **Do not negotiate scope in.** If they want ERP integration or custom metrics, that is a separate paid statement of work.
- **Do not offer outcome guarantees.** If they ask, repeat: "We track and report; we do not guarantee improvement."
- **Do not offer accreditation framing.** If they ask, repeat: "Evidence Preparation Support."
- **Get payment before the definition-alignment call.** This protects founder time and signals commitment.

---

## 16. Email proposal draft

**Subject:** Proposal: 3-month ForgeCircle Outcome Evidence Center pilot

Hi [Name],

Thank you for the conversation. As discussed, I am sharing the proposal for a 3-month controlled pilot of the ForgeCircle Outcome Evidence Center.

**What the pilot gives you:**
- A single, filterable view of your placement funnel.
- Placement percentage, department/batch/company breakdowns, and unplaced eligible students.
- One-click CSV export with formula metadata and disclaimer.
- Role-based access for your TPO and placement officers.
- Weekly founder check-ins and end-of-pilot CSV reconciliation.

**What it is not:**
- It is **Evidence Preparation Support**, not an accreditation submission tool.
- It does not track CTC, higher studies, or entrepreneurship.
- It does not guarantee placement improvement.

**Investment:** ₹35,000 for the 3-month pilot.

**Timeline:** 3 months, starting with a definition-alignment call and data intake.

**Next step:** If this looks good, I can send the pilot agreement and we can schedule the kickoff call.

Best,  
Ashwin

---

## 17. WhatsApp/LinkedIn short pitch

> Hi [Name], following up on our conversation. I am offering a 3-month controlled pilot of ForgeCircle's Outcome Evidence Center for [College Name]. It turns your placement pipeline into a leadership-ready view with department/batch/company breakdowns, unplaced eligible students, and one-click CSV export. Pilot fee: ₹35,000. No accreditation claims, no outcome guarantees. Interested in the proposal?

---

## ClaimSafety checkpoint

- **Status:** FC-PILOT-PROPOSAL-1 is **READY**. Pricing, scope, and terms are claim-safe.
- **Allowed claim:** "We have a 3-month controlled pilot proposal with a recommended price of ₹35,000, a minimum of ₹25,000, and clear scope/support boundaries."
- **Forbidden claim:** "Accreditation-ready, guaranteed placement improvement, enterprise-ready, or production-ready for all customers."
- **Next action:** Founder sends the proposal to the first pilot college.
- **Gate tag:** `FC-PILOT-PROPOSAL-1-READY | PRICING-SET | SCOPE-BOUNDED | NO-ACCR-CLAIM`
