# ForgeCircle Package Catalog — Top Suggestions & Verdict

**Date:** 2026-07-29  
**Mode:** Discovery / recommendation only. No implementation.  
**Scope:** Package catalog only (module bundles, not tier pricing or full GTM).  
**Personas checked:** `MarketResearchCouncil`, `PricingIntelligenceCouncil`, `ProductDesignCouncil`, `ProductDecisionCouncil`, `SalesRevenueCouncil`, `DefaultFounderCouncil` (via Founder OS DB `founder_operating_system_library_v1`); plus `PricingArchitect`, `PricingPsychologist`, `ProductManager`, `SaaSArchitect`, `IndiaInstitutionalBuyerPsychologist`, `EducationSales`, `MarketResearch`, `MarketGapHunter`, `CompetitorIntelligenceOfficer`.

---

## 1. What the internet says about SaaS/EdTech packaging

### General SaaS packaging patterns

- **Modular = Core + Modules** (Umbrex, Stripe, Sarah Zou): A strong base platform is sold with optional, priced modules. High-value + high-usage = tier anchors; high-value + low-usage = add-ons; low-value + high-usage = base table stakes.
- **Tiering is for capacity/limits; packages are for buyer personas** (HubSpot, Slack, Zoho, Monday). Each tier expands *how much* you can do; packages/modules expand *what* you can do.
- **HubSpot's "Hub" model** is the closest reference: Marketing Hub, Sales Hub, Service Hub, CMS Hub, Operations Hub — each a self-contained product for a different buyer, all built on the same CRM.

### Alumni / engagement platforms

- **Graduway / Gravyty**: Custom pricing. Bundles directory, events, mentorship, career resources, giving. Sells to alumni relations + advancement offices.
- **Vaave**: Global leader for Indian institutions; pricing often starts around $500/yr. Bundles directory, events, jobs, mentorship, donations, mobile app, analytics.
- **Almabase**: Quote-based. Bundles engagement, giving, events, email, job board.
- **Edulab (India)**: ₹15/student/month for all 19 modules (directory, events, job board, mentorship, AI career, donations, analytics); ₹10/student/month at volume. **All-in-one alumni bundle**.
- **MyLeadingCampus / Alumnyo / Creatrix / edumerge**: All bundle alumni directory, events, jobs, mentorship, donations into one "alumni management" product.

### Placement / career services platforms

- **Hiree365 (India)**: $10/student/year. Includes employability profiles, placement orchestration, outcome dashboards, accreditation reporting, SIS integration. **Single placement bundle**.
- **Superset (India)**: ₹50K–₹2L/month — enterprise placement + employer network.
- **PlacementPilot**: ₹2,999/month — readiness-focused (assessments, mock interviews, analytics), not recruiter marketplace.
- **Symplicity CSM**: £12,050/license — all-in-one careers service (jobs, internships, appointments, events, fairs, mentoring, surveys, placements, mobile).
- **Handshake**: Free basic for schools; employer-paid; enterprise custom. The school side is a bundled careers platform.

### Indian higher-ed ERP packaging

- **OnCampusERP** ( clearest Indian precedent):
  - **Starter (free)**: CRM, admissions, fees, attendance, parent/student apps, communication, basic reports.
  - **Professional (₹500/student/year)**: adds HRMS, hostel, transport, LMS, library, **Placement & Alumni**, compliance (NAAC/AICTE), analytics.
  - **Enterprise (₹1,000/student/year)**: adds multi-campus, research, white-label, unlimited admins, phone support.
  - **Pattern:** free operational core → paid **outcome modules** (placement/alumni/compliance) → enterprise multi-campus + white-label.
- **uLektz**: ₹40/user/month unlimited, all modules.
- **Edupluscampus / Edunomic / EazyEdu / Bloombyte**: per-student tiers, free/affordable base, advanced modules (LMS, hostel, placement, alumni, NAAC) in higher tiers.

### Key market takeaways

1. **Free core is the Indian norm.** Admissions, fees, attendance, CRM, communication are often free to get the institution in the door.
2. **Outcome modules are paid.** Placement, alumni, NAAC/NBA/NIRF, accreditation, white-label are the things colleges pay for.
3. **Alumni and placement are usually separate buyers** — but combining them is the highest-value bundle.
4. **All-in-one is common in alumni products; placement products are often standalone.**
5. **Language, WhatsApp, AI, white-label, multi-campus** are sold as higher-tier or custom add-ons.

---

## 2. Persona lenses applied

| Persona / Council | Key lens on packages | Verdict on this direction |
|---|---|---|
| **MarketResearchCouncil** | Indian EdTech buyers expect free core + paid outcome modules. | ✅ Free core + paid alumni/placement/accreditation is the strongest market fit. |
| **PricingIntelligenceCouncil** | Bundle discount should be visible; per-student pricing beats per-seat admin pricing. | ✅ 3–4 packages with bundle math (Career & Alumni < Alumni + Placement separate) is the right buying psychology. |
| **ProductDesignCouncil** | Packages should map to buyer personas and JTBDs, not feature lists. | ✅ Alumni office, TPO, Principal are 3 distinct buyers; package names should speak to them. |
| **ProductDecisionCouncil** | Keep SKU count low; avoid decision paralysis. | ⚠️ Don't exceed 4 sellable packages at launch. |
| **SalesRevenueCouncil** | Education sales is stakeholder-specific; TPO and alumni office often have separate budgets. | ✅ Separate Alumni and Placement packages helps land-and-expand; a combined bundle is the upsell. |
| **IndiaInstitutionalBuyerPsychologist** | Indian institutions prefer simple, transparent, predictable per-student pricing. | ✅ Per-student module prices with clear bundle discounts will reduce friction. |
| **DefaultFounderCouncil** | Go/No-go on package catalog. | ✅ Conditional GO — launch with 4 packages, no more. |

---

## 3. Three package catalog options

### Option A: Ultra-minimal (2 paid packages)

1. **Core (free)**
2. **Alumni + Network** — directory, messaging, news, events, groups, jobs (alumni post), mentorship, giving.
3. **Placement Office** — placements, companies, drives, offers, jobs (student view).
4. **Complete Campus** — everything.

**Verdict:** Too narrow. TPO-only buyers are forced to buy Alumni + Network or over-spend. ❌

---

### Option B: Hub model — **RECOMMENDED**

1. **Core (free)** — profiles, admin, privacy, support, notifications.
2. **Alumni Connect** — directory, messaging, news, events, groups.
3. **Placement Office** — placements, companies, drives, offers, job board (student view).
4. **Career & Alumni Network** — Alumni Connect + Placement Office + jobs (alumni post/refer) + mentorship.
5. **Complete Campus** — all modules + giving + accreditation + languages + custom branding.

**Verdict:** Matches buyer personas, supports land-and-expand, bundle discount is clear, maps to existing `feature_catalog`. ✅

---

### Option C: All-in-one first (1 paid package)

1. **Core (free)**
2. **Alumni Power Pack** — all network modules (directory, jobs, events, mentorship, giving).
3. **Complete Campus** — everything.

**Verdict:** Ignores the TPO-only market and forces small colleges to over-buy. ❌

---

## 4. Recommended package catalog (Option B)

### Free Core (base for all)

- `profile`, `admin_console`, `privacy_center`, `support`, `notifications`, `app_core`
- Limits: 500 students, 500 alumni, 2 admins, 2 GB storage.
- **Not sold separately.** Included with every paid package.
- Purpose: reduce signup friction and let a college validate the platform.

### Package 1: Alumni Connect

**What it is:** The alumni engagement bundle.  
**Modules:**
- `directory` — alumni/student directory
- `messaging` — 1:1 and group messaging
- `news` — alumni news and announcements
- `events` — reunions, meetups, webinars
- `groups` — alumni/student communities
- `notifications`

**Buyer:** Alumni Relations Officer, Alumni Association, Principal (small colleges).  
**Use case:** Build and engage the alumni network; keep alumni informed and connected.  
**Dependencies:** none.  
**Auto-roles:** `institute_owner`, `tenant_admin`, `admin`, `alumni`, `student`, `faculty`.  
**Indicative India price:** ₹10–15 / student / month.

---

### Package 2: Placement Office

**What it is:** The placement cell bundle.  
**Modules:**
- `placements` — placement drives, eligibility, scheduling
- `companies` — employer profiles, CRM, invitations
- `jobs` — campus job board (student-only view)
- `outcome_evidence` — offer tracking, placement reports
- `notifications`

**Buyer:** TPO / Placement Officer, Career Center Head.  
**Use case:** Run campus placement drives, invite companies, track offers, publish student job board.  
**Dependencies:** none.  
**Auto-roles:** `institute_owner`, `tenant_admin`, `admin`, `placement_officer`, `student`, `employer`, `recruiter`.  
**Indicative India price:** ₹15–20 / student / month.

---

### Package 3: Career & Alumni Network

**What it is:** The combined bundle. This is the best-value package for a mid-size college that wants both alumni engagement and placement.  
**Modules:**
- Everything in **Alumni Connect**
- Everything in **Placement Office**
- `jobs` (enhanced: alumni can post jobs and refer students)
- `mentorship` (alumni mentor students)
- `events` (enhanced: alumni-student networking, placement drives with alumni)

**Buyer:** Principal / Dean, combined TPO + Alumni office.  
**Use case:** Turn the alumni network into a career engine; alumni post jobs, mentor students, attend placement/reunion events.  
**Dependencies:** `alumni_connect` (included).  
**Auto-roles:** all from Alumni + Placement, plus `mentor`.  
**Indicative India price:** ₹25–35 / student / month (bundle discount vs. buying Alumni + Placement + Mentorship separately).

---

### Package 4: Complete Campus

**What it is:** The enterprise bundle.  
**Modules:**
- Everything in **Career & Alumni Network**
- `alumni_giving` — donations and campaigns
- `outcome_evidence_center` — full NAAC / NBA / NIRF / AICTE accreditation reporting
- All language packs (ready ones)
- Custom branding / white-label (once built)
- Multi-campus (once built)

**Buyer:** Large university, deemed university, multi-campus group.  
**Use case:** Full lifecycle coverage from student to alumni; accreditation automation; advancement.  
**Dependencies:** all included.  
**Auto-roles:** all.  
**Go-to-market:** **Custom quote / invite-only** until enterprise features (white-label, multi-campus, SSO, data warehouse) are built.  
**Indicative India price:** ₹50–80 / student / month or custom annual contract.

---

## 5. Add-ons (not packages, but sellable on any base)

| Add-on | Requires | Notes |
|---|---|---|
| **Mentorship Program** | `Alumni Connect` or `Career & Alumni Network` | Cannot be bought alone. Included in Career & Alumni and Complete. |
| **Alumni Giving** | `Alumni Connect` or above | Included in Complete. Optional on lower packages. |
| **Accreditation / NAAC-NBA-NIRF** | `Placement Office` or `Career & Alumni Network` or `Complete` | Free in Complete. Paid add-on on lower packages. |
| **Language Pack — Hindi** | any paid package | Ready. |
| **Language Pack — Arabic** | any paid package | Ready. |
| **Language Pack — Tamil, Bengali, Telugu** | any paid package | `planned` in `feature_catalog`. Do not sell until ready. |
| **AI Credits / WhatsApp** | any paid package | **Not built.** Do not sell. |

---

## 6. How packages map to the v2 dependency graph

| Package | `alumni_connect` | `placements` | `job_portal` | `events_communities` | `mentorship` | `alumni_giving` | `accreditation` |
|---|---|---|---|---|---|---|---|
| Core | — | — | — | — | — | — | — |
| Alumni Connect | ✅ | — | — | ✅ (alumni) | — | — | — |
| Placement Office | — | ✅ | ✅ (student) | — | — | — | — |
| Career & Alumni Network | ✅ | ✅ | ✅ (student + alumni) | ✅ (student + alumni) | ✅ | — | — |
| Complete Campus | ✅ | ✅ | ✅ (student + alumni) | ✅ (student + alumni) | ✅ | ✅ | ✅ |

---

## 7. Final verdict

### Recommended package catalog

Launch with **4 paid packages + free Core**:

1. **Core** (free)
2. **Alumni Connect**
3. **Placement Office**
4. **Career & Alumni Network**
5. **Complete Campus** (custom quote)

### Why this wins

- **Matches Indian market expectation:** free core, pay for outcome modules.
- **Matches buyer personas:** alumni office, TPO, principal/dean each have a clear package.
- **Supports land-and-expand:** start with Alumni or Placement, upsell to Career & Alumni Network.
- **Avoids decision paralysis:** 4 clear packages, not 8.
- **Maps to existing features:** every module in these packages is `ready` in `feature_catalog` except enterprise-only items.
- **Bundle discount is obvious:** Career & Alumni is cheaper than buying Alumni + Placement + Mentorship separately.

### Conditions before launch

1. Confirm `jobs` and `events` can be sold in two modes (student-only vs alumni-enhanced) via `package_features`.
2. Define the exact feature mapping for each package in `package_features`.
3. Do not advertise `Complete Campus` as self-serve until white-label, multi-campus, SSO, and data warehouse are built.
4. Keep language add-ons to `hi` and `ar` at launch; hold `ta`, `bn`, `te` until `ready`.
5. AI and WhatsApp stay off the pricing page entirely.

### Go/No-go

**GO** with the 4-package hub model. It is the best balance of market fit, sales motion, and technical feasibility.

---

**No implementation performed. Pure discovery and recommendation.**
