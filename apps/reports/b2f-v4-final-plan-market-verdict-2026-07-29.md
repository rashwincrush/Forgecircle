# ForgeCircle Packaging & Role Model — Final Plan v4 Market Verdict

**Date:** 2026-07-29  
**Scope:** Deep competitive, pricing, and buyer-psychology comparison of `b2f-packaging-and-roles-final-plan-v4-2026-07-29.md` against the global alumni/placement SaaS market, with a go/no-go verdict and recommended amendments.  
**Councils consulted:** `MarketResearchCouncil`, `PricingIntelligenceCouncil`, `ProductDecisionCouncil`, `SalesRevenueCouncil`, `FeatureTrustCouncil`, `DefaultFounderCouncil`.  
**Personas consulted:** `MarketResearch`, `CompetitorIntelligenceOfficer`, `PricingIntelligenceScout`, `PricingPsychologist`, `IndiaInstitutionalBuyerPsychologist`, `BuyerRejectionPersona`, `ProductManager`.

---

## 1. Executive Verdict

**Conditional Approve / Go with amendments.**

The v4 plan is structurally sound: the **three-package split (Alumni Connect / Placements / Complete Campus)**, the **simplified 7-role tenant model**, **per-active-seat billing for alumni and students**, and **free governance/employer roles** are all well-aligned with the market. However, the plan has **five material gaps** that must be closed before it is sales-ready:

1. **No Free Core / free acquisition tier.** The previous V4 approval included a `Free Core` package; the final plan drops it and has no free-trial/fremium substitute. This creates a high-friction land motion.
2. **No published price anchors.** "Per-seat pricing" is directionally correct, but Indian procurement committees need concrete numbers to approve budget.
3. **Add-on bundling in Complete Campus is internally inconsistent.** Complete Campus "includes all add-ons at no extra charge" while the bundle discount is only 15-25% — this either under-prices add-ons or misstates the bundle value.
4. **Operational load is acknowledged but deferred.** The complaint-box analysis showed 3–10 staff cannot serve 10,000 users without self-service automation. The plan defers these operational fixes to a "separate phase," which is a churn risk.
5. **No downgrade / modular cancellation path.** Only upgrade paths are defined; Indian institutions often want to remove modules at renewal.

**Recommendation:** Approve the plan as the *structural* blueprint, but release a **v4.1 amendment** that adds (a) a `Free Core` or trial package, (b) published price anchors, (c) a clarified bundle-add-on pricing rule, (d) P0 operational mitigations co-shipped with the package launch, and (e) a downgrade/cancellation policy.

---

## 2. Market comparison matrix

| Dimension | ForgeCircle v4 Plan | Market Reality | Verdict |
|-----------|---------------------|----------------|---------|
| **Package split** | 3 packages: Alumni Connect, Placements, Complete Campus (+ 3 add-ons) | Almabase/Graduway/PeopleGrove: alumni + engagement modules; Superset/Hiree365/GoPlacement: placement-only; ERPs bundle both in higher tiers | Aligned — standard "good / better / best" architecture |
| **Free tier / trial** | None in the plan | Hiree365: 7-day trial + 10 free student licenses; GoPlacement: 3 months free; Alumnipad: free up to 500 contacts; Edulab: alumni free, pay per student | **Gap — high-friction land motion** |
| **Pricing model** | Per active seat for `alumni` and `student`; governance + employers free | Hiree365: $10/student/year; OnCampusERP: ₹500–1,000/student/year; Drishti: ₹99–279/student/year; Cadria: ₹180–324/student/year; Graduway: $1k–15k/mo quote-based; Edulab: alumni free, pay per current student | **Aligned — per-seat is the market norm, but price anchors are missing** |
| **Employer pricing** | Free, unlimited | Hiree365: employer free tier + paid tiers ($60–$240/mo); Symplicity: per post / per school; Handshake: free for schools, employer paid for premium | **Aligned and defensible — employers are the network side** |
| **Bundle discount** | 15–25% for Complete Campus vs standalone | SaaS bundle sweet spot is 15–25% (Pulse/Monetizely); >25% undermines standalone pricing | **Aligned in percentage, but value-inclusion of add-ons needs recalculation** |
| **Role model** | 7 tenant roles, 6 dropped | Hiree365: 3 roles; open-source systems: 3–4 roles; Graduway: admin/alumni/employer/faculty/staff; Superset: TPO/admin/student/employer | **Best-in-class — 7 is the right simplification** |
| **Group moderation** | Group-level roles, no tenant moderator | BuddyBoss: 1 mod per 1,000 active members; Discord/Circle: group creator = admin | **Aligned and necessary** |
| **Mentor as capability** | `is_mentor` flag, not role | 360Alumni, PeopleGrove: mentor opt-in; Northwestern/10KC: capacity-limited matching | **Aligned** |
| **Alumni Giving add-on** | Optional on Alumni Connect/Complete Campus | 360Alumni: 3% + service charge; Givebutter: 0% with tips; Zeffy: 0% fees; GiveCampus: % of funds raised | **Plausible, but transaction-fee model is unspecified — a revenue-model risk** |
| **Accreditation add-on** | Optional on Placements/Complete Campus | Edhitch: ₹40k–3L/yr for NAAC; CampusAlly: NIRF/NAAC export as core; MasterSoft/ERP: often bundled | **Strong differentiator — but many buyers may expect it in Placements tier, not add-on** |
| **Languages add-on** | Optional on any package | Widgit: one-time $30–$220; WPML/LearnPress: $29 one-time; Linguise: $15/mo/200k words | **Reasonable as add-on** |
| **Upgrade path** | Only to Complete Campus | Lattice: sequential module add-on; Adobe: bundle upgrade | **Aligned, but no downgrade is a churn/renewal risk** |
| **Sales motion** | Standalone within Principal limit; Complete Campus needs committee | India institutional: committee for >Principal limit; land-and-expand is standard | **Aligned** |

---

## 3. What the plan gets right

### 3.1 The 7-role simplification is a competitive advantage

Most competitors in this space either oversimplify (Hiree365: 3 roles) or overcomplicate (Graduway: admin, moderator, alumni, student, employer, faculty, staff, recruiter, mentor, viewer). The v4 plan lands in the **operational sweet spot**: 7 tenant roles that map cleanly to an Indian institution's org chart, with `module_scope` replacing job-title explosion.

**Evidence:** Your own DB shows the 6 eliminated roles (`moderator`, `staff`, `faculty`, `recruiter`, `mentor`, `viewer`) have **zero permissions** in `public.role_permissions`. Removing them is not just market-aligned; it is technically correct.

### 3.2 Per-active-seat billing is buyer-friendly

Billing only `approved` `alumni` and `student` users, and making all governance + employer roles free, matches the most successful Indian placement SaaS (Hiree365 $10/student/year, Cadria ₹15–27/student/month, Drishti ₹8.25/student/month) and avoids the "per-record" trap that makes 360Alumni/Graduway expensive.

### 3.3 Employer-side is free and unlimited

This is a **network-effect play** that matches Hiree365, TPO Bridge, and Handshake. Employers are the demand side; charging them upfront would strangle placement volume.

### 3.4 Accreditation add-on is a high-value wedge

In the Indian market, NAAC/NBA/NIRF compliance is a budget line item (Edhitch: ₹40k–3L/year). Packaging it as an optional add-on creates a clear upsell while keeping the base Placements package affordable.

### 3.5 Bundle discount is in the SaaS sweet spot

The 15–25% discount for Complete Campus is supported by 2027 SaaS bundle-design research (Pulse/Monetizely): below 15% is uncompelling, above 25% cannibalizes standalone pricing.

### 3.6 Capabilities as profile flags, not roles

Treating `mentor`, `mentee`, and `event_organizer` as capabilities is consistent with 360Alumni, 10KC, and Northwestern's mentorship model. It prevents role sprawl.

---

## 4. Material gaps and risks

### 4.1 Gap 1: No Free Core / free trial

**The issue:** The previous V4 package structure (Message 1 summary) included **Free Core**. The final v4 plan omits it entirely and has no freemium or trial mechanism.

**Market evidence:**
- Hiree365: 7-day free trial + 10 complimentary student licenses.
- GoPlacement: 3 months free for early colleges.
- Alumnipad: free forever up to 500 contacts.
- Edulab: **alumni and ex-students free forever**; university pays per current student — this drives 80% adoption vs the industry norm of 5%.
- PlacementPilot, CampusHire, MyLeadingCampus, CampusAlly: all offer free trial / free demo entry.

**Buyer psychology (IndiaInstitutionalBuyerPsychologist):** Indian colleges and universities are risk-averse. A principal will not sign a cheque for 10,000 alumni seats without seeing the platform in use. A free core or trial lowers the committee hurdle.

**Risk:** Without a free entry point, sales cycles are longer, alumni adoption is lower, and the product is easily compared to quote-based competitors who offer pilots.

**Recommendation:** Add one of the following to v4.1:
- **Option A (Free Core package):** Limited directory, 1 group, public news, pending status for all users, no job portal/ATS, no mentorship matching. Allows the institution to seed alumni data before purchasing.
- **Option B (Free trial on paid packages):** 14–30 day full-feature trial with 100 alumni + 50 student seats, then convert to paid.
- **Option C (Alumni free, students paid):** Copy Edulab — alumni use core networking free; institute pays only for active students. This maximizes network density and justifies placements/mentorship upsells.

### 4.2 Gap 2: No published price anchors

**The issue:** The plan says "per-seat pricing" and "bundle discount 15-25%" but never states a number.

**Market evidence (Indian market):**
| Vendor | Price per student / year |
|--------|--------------------------|
| Hiree365 | $10 ≈ ₹850 |
| OnCampusERP | ₹500–1,000 |
| Drishti | ₹99–279 |
| Cadria | ₹180–324 |
| EduGradUP (flat) | ₹9,000–23,000/year all-in |
| Cyberpassion | ₹25/student/portal |

**Market evidence (alumni-specific):**
| Vendor | Price signal |
|--------|--------------|
| Graduway | $1k–2.5k/mo for 10 admin users; quote-based |
| Vaave | $300/mo starting, $20k/mo for 100 users (ITQlick) |
| 360Alumni | $500/mo–$4k/mo depending on record count |
| Almabase | $3k–$8k/yr starting |
| Hivebrite | $24k–$60k/yr |

**Risk:** Without anchors, sales cannot quote quickly, procurement cannot budget, and the buyer will anchor against a free WhatsApp group or a cheap ERP module.

**Recommendation:** Publish a transparent pricing page with these anchors (example, not final):
- **Alumni Connect:** ₹30–60/alumnus/year (volume-tiered).
- **Placements:** ₹300–600/student/year (volume-tiered) — aligned with Hiree365/Cadria.
- **Complete Campus:** 15–25% discount vs standalone sum; includes add-ons.
- **Alumni Giving:** 0–2% platform fee + payment gateway; or 2.5% transaction fee.
- **Accreditation:** ₹50,000–2,00,000/year depending on institution size.
- **Languages:** ₹10,000–25,000/year.

### 4.3 Gap 3: Complete Campus "includes all add-ons" is inconsistent with 15–25% bundle discount

**The issue:** If Alumni Giving + Accreditation + Languages have independent value, including them in Complete Campus "at no extra charge" while only discounting 15–25% means either:
- The standalone prices are inflated to make the bundle look cheap, or
- Complete Campus is under-priced.

**Market evidence:**
- Lattice Compensation add-on: $6/user/mo on top of $11 base = 54% incremental.
- Edhitch NAAC software: ₹40k–3L/yr standalone.
- Adobe Creative Cloud: bundle saves ~45% vs individual apps.

**Risk:** Sales will face buyer confusion ("why is the bundle only 20% off if it includes three add-ons?"). Finance will see margin compression.

**Recommendation:** Choose **one** of these bundle rules and publish it:
1. **Complete Campus = Alumni Connect + Placements + all add-ons at 25–35% bundle discount** (because add-ons are bundled, the discount can exceed the 15–25% module-only rule). This is the Adobe/Lattice model.
2. **Complete Campus = Alumni Connect + Placements at 15–25% discount; add-ons remain optional** (simpler, protects add-on revenue).
3. **Complete Campus includes one add-on of choice + 20% discount; additional add-ons extra** (compromise).

### 4.4 Gap 4: Operational load deferred

**The issue:** The plan says Phase 1–6 implementation, but operational fixes (approval delegation, mentorship matching, cross-module read, `module_scope` UX) are deferred. The complaint-box analysis proved that the 7-role model collapses under 10,000 users without self-service automation.

**Market evidence:**
- BuddyBoss: at 10,000 members you need 10 volunteer moderators + structured escalation.
- SaaS approval-queue research: human approval queues become black holes without SLA, aging alerts, and bulk actions.
- NITW Superset protest, Gitam 93-student offer-revocation: these are real outcomes of manual, opaque placement processes.

**Risk:** The product becomes a "digital spreadsheet" that admins abandon. Churn within one academic year.

**Recommendation:** Co-ship the structural plan with the **P0 operational mitigations** from the complaint-box report:
- Pending approval automation + bulk actions.
- Group self-moderation (creator admin + report/mute).
- Placement pipeline status + automated notifications.
- Employer verification + eligibility filtering.
- NAAC/owner reporting dashboard.

### 4.5 Gap 5: No downgrade path

**The issue:** Upgrade paths exist; no downgrade. In institutional SaaS, renewals often involve re-evaluation. A college may buy Complete Campus and later decide they only need Alumni Connect.

**Risk:** Forced churn rather than downgrade; bad reference; procurement red flag.

**Recommendation:** Define a downgrade policy: data retention for 90 days, removal of module-specific features, prorated refund for unused add-ons.

### 4.6 Additional risk: Alumni per-seat billing may suppress adoption

**The issue:** Alumni are not employees; they do not have a procurement budget. Charging per alumni seat may reduce sign-ups.

**Market evidence:**
- Edulab: "Free for all alumni and ex-students. Always." This is the value proposition.
- Graduway/Almabase low activation: 55% of users never return (LinkedIn article); paying for dormant alumni is painful.

**Risk:** Institutions see 10,000 alumni but 400 active and question ROI.

**Recommendation:** Consider **per-active-alumni billing** or a **free core for all alumni** with paid premium features. If per-alumni-seat is mandatory, offer a "dormant alumni" status that is not billable.

### 4.7 Additional risk: Alumni Giving transaction-fee model not defined

**The issue:** The add-on exists but the business model is not specified.

**Market evidence:**
- Givebutter: 0% with donor tips; 3% without.
- Givecloud: 2.0–2.5% platform fee.
- Zeffy: 0% for alumni groups.
- 360Alumni: 3% credit card fee + service charge.

**Risk:** Institutions will compare against free fundraising tools. A high fee kills the add-on.

**Recommendation:** Use a **0% platform fee, payment-gateway-only** model or a 1% platform fee with donor-cover option to compete with Zeffy/Givebutter.

---

## 5. Recommended amendments for v4.1

| # | Amendment | Rationale |
|---|-----------|-----------|
| 1 | **Add `Free Core` package or 14–30 day trial** | Lowers land friction; matches Edulab/Hiree365/GoPlacement. |
| 2 | **Publish per-seat price anchors** | Indian procurement committees need numbers; speeds sales. |
| 3 | **Clarify Complete Campus bundle-add-on math** | Prevents sales confusion and margin leakage. |
| 4 | **Co-ship P0 operational mitigations** | 7-role model fails at scale without them. |
| 5 | **Define downgrade/cancellation policy** | Reduces churn and procurement objections. |
| 6 | **Consider per-active alumni or free-core alumni** | Maximizes adoption vs paid-per-seat model. |
| 7 | **Define Alumni Giving transaction fee** | Compete with free fundraising tools. |
| 8 | **Add multi-campus pricing tier** | Many Indian institutions are multi-campus; not addressed. |

---

## 6. Competitive positioning summary

### 6.1 Where ForgeCircle v4 wins

| Win | Evidence |
|-----|----------|
| **Simpler role model than Graduway/Hivebrite** | 7 roles vs 10+; 6 roles already have zero permissions in your DB. |
| **Per-active-seat billing vs per-record** | Hiree365/OnCampusERP prove this is buyer-friendly. |
| **Integrated alumni + placement in one tenant** | Most ERPs treat placements as a bolt-on; v4 makes it a first-class module. |
| **NAAC/Accreditation as add-on** | Edhitch/CampusAlly show standalone value; v4 can undercut ERP bundles. |
| **Free employers** | Matches network-effect best practice. |

### 6.2 Where competitors are ahead

| Competitor | Advantage | How to close |
|------------|-----------|--------------|
| **Edulab** | Alumni free forever; 80% adoption | Add Free Core / free alumni tier. |
| **Hiree365** | Transparent $10/student/yr; free trial | Publish price anchors; add trial. |
| **GoPlacement** | 3 months free for colleges | Add free pilot / trial. |
| **360Alumni/Graduway** | Mature CRM integrations, giving, events | Add CRM integrations and mature giving model. |
| **CampusAlly** | NIRF/NAAC export as core, not add-on | Consider including basic NAAC reports in Placements tier. |

---

## 7. Buyer-psychology check (India institutional)

### 7.1 What the principal asks

| Question | Does v4 answer? | Gap |
|----------|----------------|-----|
| "What is the cost per year?" | No price anchors | **Gap** |
| "Can we try before we buy?" | No free tier / trial | **Gap** |
| "Will this help NAAC?" | Yes, Accreditation add-on | OK |
| "How many staff do we need?" | 3–10 staff counts | OK, but operational automation not guaranteed |
| "What if we only need one module later?" | No downgrade | **Gap** |
| "Is alumni free for our graduates?" | No, per-seat | **Potential objection** |

### 7.2 What the TPO asks

| Question | Does v4 answer? | Gap |
|----------|----------------|-----|
| "Can I run placement drives without the alumni package?" | Yes, Placements package | OK |
| "Is employer access free?" | Yes | OK |
| "Can students see their pipeline status?" | Depends on implementation | **Operational gap** |

### 7.3 What the alumni relations officer asks

| Question | Does v4 answer? | Gap |
|----------|----------------|-----|
| "Can alumni post jobs for students?" | Only in Complete Campus | OK, but may force upsell |
| "Who moderates 10,000 alumni?" | Group creator + admin | **Operational gap** |
| "Can we take donations?" | Alumni Giving add-on | OK, but fee model unclear |

---

## 8. Council verdicts

| Council / Persona | Verdict | Reasoning |
|-------------------|---------|-----------|
| **DefaultFounderCouncil** | **Conditional Go** | Plan is structurally correct but missing go-to-market pricing and acquisition motion. |
| **ProductDecisionCouncil** | **Approve** | Package/role split is the right scope; add Free Core in v4.1. |
| **PricingIntelligenceCouncil** | **Conditional Approve** | Model is right; price anchors and bundle-add-on math are missing. |
| **SalesRevenueCouncil** | **Conditional Go** | Sales can sell the story, but lack of free trial/tier and published prices will slow deals. |
| **MarketResearchCouncil** | **Approve structure, flag go-to-market** | Three-package + 7-role model matches market. |
| **FeatureTrustCouncil** | **Conditional Trust** | Trust conditional on P0 operational mitigations (approval, moderation, pipeline transparency). |
| **BuyerRejectionPersona** | **Risk: medium-high** | Objections: no trial, no price, no downgrade, alumni paid per seat. |
| **IndiaInstitutionalBuyerPsychologist** | **Needs Free Core / pilot** | Indian procurement requires low-risk entry. |
| **CompetitorIntelligenceOfficer** | **Differentiated on role simplicity** | Main differentiator vs Graduway/Hivebrite; Edulab/Hiree365 ahead on free/trial. |
| **ProductManager** | **Ship structure, iterate go-to-market** | v4 is a good blueprint; v4.1 closes the sales gaps. |

---

## 9. Final go/no-go statement

**Go — with mandatory amendments.**

The `b2f-packaging-and-roles-final-plan-v4-2026-07-29.md` is a **strong structural blueprint** and should be approved as the architecture for ForgeCircle. The 7-role simplification, per-active-seat billing, employer-free model, and three-package split are competitive and defensible.

However, it is **not a sales-ready plan** in its current form. Do not launch to buyers until **v4.1** addresses:

1. Free Core / free trial / freemium entry.
2. Published price anchors.
3. Complete Campus bundle-add-on pricing reconciliation.
4. P0 operational mitigations co-shipped (not deferred).
5. Downgrade / modular cancellation policy.
6. Alumni billing model (per active vs free core).
7. Alumni Giving transaction-fee model.

Without these, the risk is high that ForgeCircle wins the architecture debate but loses the market to simpler, cheaper, or freemium competitors.
