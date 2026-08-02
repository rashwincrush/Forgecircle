# ForgeCircle Packaging Strategy — Part 1: Verdict, Discovery Evidence, and Package Catalog

**Status:** Discovery + suggestion mode only. No implementation authorized.
**Mode:** Plan document for founder review and sign-off.
**Date:** 2026-07-29
**Project:** `PROJ-FORGECIRCLE`
**Author:** Devin (forge-router routed, deep discovery + web research completed)

---

## Companion Documents

- **Part 1 (this file):** Verdict, discovery evidence, package catalog design
- **Part 2:** `PACKAGING_STRATEGY_PART2_ROLES_AND_ENTITLEMENTS.md` — Role auto-provisioning, entitlement gating, RLS implications
- **Part 3:** `PACKAGING_STRATEGY_PART3_ROADMAP_AND_ACCREDITATION.md` — Phased roadmap, accreditation module design, rollback notes, risks

---

## 1. The Verdict (read this first)

**You do not need to rebuild the architecture. You need to populate the packaging layer and wire auto-provisioning.**

The 3-4 month struggle is not an architecture problem. The canonical packaging architecture that the web research recommends as industry best practice is **already built** in your Supabase schema:

```
feature_catalog  →  packages  →  package_features  →  tenant_entitlements
       ↑                                                        ↓
       └─── can_access_feature()  ←──  get_app_context()  ←──  tenant_memberships
                                          ↑
                                    role_catalog + role_permissions
```

What is missing is the **packaging data** and the **auto-provisioning wiring** sitting on top of that architecture. Specifically:

1. Packages are currency/region tiers (`starter/growth/enterprise/plus/employer_pro`), NOT module bundles. A college cannot buy "just alumni + messaging."
2. No `package_default_roles` table — buying a package does not auto-create the `placement_officer` or `alumni_admin` role slots.
3. Tier gates were removed in the frontend (2026-07-08) — all features are currently available to all users regardless of package.
4. Accreditation module is a stub (only a generic `reports` table) — this is the highest-margin upsell for Indian ed-tech per the research.
5. Discipline templates (engineering, medical, law, management, marine) exist as research/draft but are not active in production.

The foundation is correct. The house is built. You are missing the interior design and the sales catalog.

---

## 2. Discovery Evidence (what we actually have)

### 2.1 Architecture already in place

| Component | Location | Status |
|---|---|---|
| `feature_catalog` | `supabase/main_schema.sql:45964` | ✅ Active |
| `feature_dependencies` | `supabase/main_schema.sql:45985` | ✅ Active |
| `packages` | `supabase/main_schema.sql:47551` | ✅ Active (but only currency tiers seeded) |
| `package_features` | `supabase/main_schema.sql:47534` | ✅ Active |
| `tenant_entitlements` | `supabase/main_schema.sql:48715` | ✅ Active |
| `tenant_feature_flags` | `migrations/20260728000000_canonical_public_baseline_pre.sql:10616` | ✅ Active |
| `role_catalog` | `supabase/seed.sql:75` | ✅ Active |
| `permission_catalog` | `supabase/seed.sql:28` | ✅ Active |
| `role_permissions` | `supabase/seed.sql:97` | ✅ Active |
| `feature_permission_requirements` | `migrations/20260728000003_feature_entitlement_surface.sql:54` | ✅ Active |
| `get_app_context()` | `migrations/20260728000006_fix_get_app_context.sql` | ✅ Active, SECURITY DEFINER |
| `can_access_feature()` | `migrations/20260728000003_feature_entitlement_surface.sql:9` | ✅ Active, SECURITY DEFINER |

### 2.2 Roles already canonical

**Platform roles** (`platform_role_enum`):
- `platform_owner` (priority 100)
- `platform_admin` (priority 90)
- `implementation_officer` (priority 80)

**Tenant roles** (`tenant_role_enum`, priority-ordered):
- `institute_owner` (70) — full tenant ownership
- `tenant_admin` (60) — tenant administration
- `admin` (50) — standard admin
- `moderator` (40) — content moderation
- `staff` (35) — limited admin
- `placement_officer` (30) — placement drives and reports
- `faculty` (25) — faculty member
- `employer` (20) — company rep who posts jobs
- `recruiter` (15) — external recruiter
- `mentor` (10) — alumni mentor
- `alumni` (5) — alumni member
- `student` (5) — current student
- `viewer` (1) — read-only

Source: `prompts/PROJECT/ssot/phase0/05_SEMANTIC_ROLE_MAPPING_MATRIX.md` and `migrations/20260728000000_canonical_public_baseline_pre.sql:347,396`.

This matches your vision exactly: institute owner → placement officer → admins below him. The role hierarchy you described is already the enum.

### 2.3 Modules — 16 features, manifest-driven, 90% built

Every feature has a `manifest.json` with routes, permissions, dependencies, and backend bindings at `apps/web/src/features/`:

| Feature | Status | Notes |
|---|---|---|
| `directory` (Alumni) | ✅ Full | Search, bookmarks, connections |
| `jobs` (Job portal) | ✅ Full | Postings, applications, alerts, offers |
| `placement` | ✅ Full | Drives, eligibility, offers, referral impact, audit trail |
| `companies` | ✅ Full | Employer profiles, company CRM |
| `mentorship` | ✅ Full | Programs, requests, sessions, plans, feedback, goals |
| `events` | ✅ Full | RSVP, payments, feedback, moderation |
| `groups` | ✅ Full | Posts, polls, campaigns, documents |
| `messaging` | ✅ Full | DM + group chat, realtime |
| `alumni_giving` | ✅ Full | Donations, campaigns, recurring, leaderboards |
| `news` | ✅ Full | Articles, scheduling, analytics |
| `notifications` | ✅ Full | In-app + push |
| `privacy_center` | ✅ Full | GDPR/DPDP, DSR, breach workflow |
| `support` | ✅ Full | Tickets, KB, admin queue |
| `profile` + `admin_console` | ✅ Full | Onboarding wizard, user mgmt |
| `outcome_evidence` | ✅ Full | Placement outcomes analytics |
| **accreditation** | ❌ **STUB** | Only generic `reports` table. No NAAC/NBA module. |

### 2.4 i18n — tenant-scoped language add-on model already works

5 languages (en, hi, ar, ta, bn) with a per-tenant `second_locale` add-on model at `apps/web/src/i18n/index.js:1-41`. This already supports the "sell language add-on per region" idea. Adding a language = create locale file + register in `feature_catalog` as `lang_<code>` + create package in `packages`.

### 2.5 Discipline templates — research/draft only

- 4 discipline profile forms (engineering, medical, law, management) in `prompts/PROJECT/research/template-samples/formscn-registry/`
- 6 discipline theme presets (generic, engineering, medical, law, management, marine) in `apps/web/src/services/templateService.js`
- Institution signup already has a discipline picker at `apps/web/src/pages/InstitutionSignupPage.jsx`
- Draft discipline package seeds in `supabase/applied_migrations_log.sql:2359-2412` (status: `draft`, not active)

### 2.6 Current packages — currency tiers only

From `supabase/migrations_legacy_archived/20260723_040000_gtm_circle_267_aed_sgd_myr_packages.sql`:

| Package key | Currencies | Region |
|---|---|---|
| `starter` | AED, SGD, MYR | UAE, Singapore, Malaysia |
| `growth` | AED, SGD, MYR | UAE, Singapore, Malaysia |
| `enterprise` | AED, SGD, MYR | UAE, Singapore, Malaysia |
| `plus` | AED, SGD, MYR | Individual |
| `employer_pro` | AED, SGD, MYR | Individual |

These are billing/size tiers. They are NOT module bundles. A college cannot buy "just alumni + messaging" — every tier gets every feature.

### 2.7 Frontend gating — currently disabled

`apps/web/src/hooks/useFeatureFlag.js` tier gates were set to empty object on 2026-07-08. All features are currently available to all users regardless of package. The `can_access_feature()` RPC exists and is correct, but the frontend does not enforce package-based gating.

---

## 3. Web Research Synthesis (how others do it)

### 3.1 Packaging patterns observed across 15+ ed-tech platforms

| Pattern | Examples | Fit for ForgeCircle |
|---|---|---|
| Tiered bundles (Core/Pro/Enterprise) | Campus 365, Watermark, Academia ERP | Partial — you have this as the billing axis |
| Pure modular (pay per module) | Elarion, Cadria | ✅ Strong fit — matches your "college has X but needs Y" vision |
| Freemium core + paid modules | OnCampusERP, Edulab | ✅ Strong fit — alumni freemium is proven |
| Suite integration | Watermark, Kuali | Less fit — you are modular by design |
| Custom quotes | Ellucian, Creatrix | Enterprise tier only |

### 3.2 Key India-specific findings

- **Per-student pricing dominates**: ₹8-25/student/mo (Drishti, Inforida, RevolutionNext)
- **Volume discounts**: 5% (1K-5K students), 8% (5K-10K), 12% (10K-20K), 15%+ (20K+) — Cadria
- **Module-count discounts**: 2% (1-2 modules), 4% (3-5), 8% (6+) — Cadria
- **Annual upfront with 2 months free** (16.7% effective discount) — Inforida
- **Setup fee** ₹15,000-50,000, often waived Year 1 — Drishti
- **GST 18%** added separately
- **Alumni freemium**: university pays per current student, alumni free forever → 80% adoption vs 5% when alumni pay — Edulab
- **NAAC/NBA compliance** is the highest-margin upsell — OnCampusERP, Ki-NAAC, edumerge all sell it as paid module

### 3.3 Entitlement architecture best practices

- **Entitlements ≠ feature flags** (research is emphatic): feature flags are temporary/engineering-owned; entitlements are permanent/product-owned and tied to what was paid. You have conflated them.
- **Single authoritative entitlement system** consulted by all surfaces (web, API, mobile) — you have this (`can_access_feature()`).
- **Real-time enforcement**: customer who upgrades must gain immediate access — your RPC supports this.
- **Entitlement drift detection**: automated detection of divergence between billing records and entitlement store — you do not have this yet.
- **Decouple pricing from code**: code checks entitlements, not plan names — your architecture already does this.

### 3.4 Role auto-provisioning patterns

- **Microsoft Entra access packages**: one-time setup of resources + policies that auto-administers access for life of package
- **Qlik Cloud**: automatic role assignment upon login based on entitlement toggles
- **SBAC (Subscription-Based Access Control)**: when user subscribes/upgrades/cancels, permissions adjust automatically
- **Critical security pattern**: downgrade MUST remove access to premium features. Unhandled downgrade webhooks leave former paid users with permanent premium access (OWASP A01, CWE-284).

---

## 4. The Gap Analysis (what is missing)

| Gap | Impact | Severity |
|---|---|---|
| Packages are currency tiers, not module bundles | College cannot buy "just alumni + messaging" | **P0 — blocks your entire vision** |
| No `package_default_roles` table | Buying a package does not auto-provision roles | **P0 — blocks auto-lifecycle** |
| Tier gates removed in frontend | All features available to all users regardless of package | **P1 — no enforcement** |
| Accreditation module is a stub | No NAAC/NBA/AICTE — highest-margin Indian upsell missing | **P1 — monetization gap** |
| Discipline templates are draft-only | Engineering/medical/law forms + themes not active in production | **P2 — GTM gap** |
| No entitlement drift detection | Billing and entitlements can diverge silently | **P3 — operational risk** |
| `profiles.role` legacy column still exists | Deprecated for authz but not removed | **P3 — tech debt** |
| `feature_role_permissions` is non-authoritative (P3) | Projection only, not consulted for authz | **P3 — already documented** |

---

## 5. Recommended Package Catalog

### 5.1 Design principle: two-axis pricing

Axis 1 — **Capability** (what modules you get): module bundles and industry bundles
Axis 2 — **Size/Billing** (how big you are): existing currency tiers (starter/growth/enterprise/plus/employer_pro)

A college picks a bundle × a tier. This is what Cadria and Creatrix do. It lets you sell "alumni_connect bundle at growth tier" or "engineering_bundle at enterprise tier."

### 5.2 Single-module packs (the "college has X but needs Y" wedge)

These are the entry-point packages for colleges that already have some systems but need one specific capability.

| Package key | Display name | Modules included (feature_keys) | Auto-provisioned roles | Target buyer |
|---|---|---|---|---|
| `alumni_connect` | Alumni Connect | `directory_enabled`, `messaging_enabled`, `news_enabled`, `notifications_enabled` | `institute_owner`, `tenant_admin`, `admin`, `alumni` | College that needs alumni engagement only |
| `job_portal` | Job Portal | `jobs_enabled`, `employer_jobs_enabled`, `job_applications_enabled`, `companies_enabled`, `notifications_enabled` | `institute_owner`, `tenant_admin`, `employer`, `recruiter` | College that needs a job board only |
| `placements` | Campus Placements | `placements_enabled`, `companies_enabled`, `outcome_evidence_center_enabled`, `jobs_enabled`, `notifications_enabled` | `institute_owner`, `tenant_admin`, `placement_officer`, `staff` | College that needs placement tracking only |
| `mentorship` | Mentorship Network | `mentorship_enabled`, `messaging_enabled`, `notifications_enabled` | `institute_owner`, `tenant_admin`, `mentor`, `alumni` | College that needs mentorship only |
| `events_communities` | Events & Communities | `events_enabled`, `groups_enabled`, `notifications_enabled` | `institute_owner`, `tenant_admin`, `admin` | College that needs events/communities only |

### 5.3 Industry bundles (the "feels built for my college type" pitch)

These combine multiple single-module packs + discipline-specific configuration. They are the upsell from single-module packs.

| Package key | Display name | Bundles | Extra auto-provisioned roles | Discipline |
|---|---|---|---|---|
| `engineering_bundle` | Engineering College Pack | alumni_connect + placements + job_portal + mentorship | `placement_officer`, `iqac_coordinator` (new) | Engineering |
| `medical_bundle` | Medical College Pack | alumni_connect + mentorship + events_communities | `clinical_coordinator` (new), `iqac_coordinator` (new) | Medical/Nursing |
| `management_bundle` | B-School Pack | alumni_connect + job_portal + mentorship + events_communities | `placement_officer`, `iqac_coordinator` (new) | Management |
| `law_bundle` | Law School Pack | alumni_connect + events_communities + mentorship | `iqac_coordinator` (new) | Law |
| `catering_arts_bundle` | Catering & Arts Pack | alumni_connect + events_communities + mentorship | (minimal) | Catering/Arts |
| `marine_bundle` | Maritime Academy Pack | alumni_connect + placements + mentorship | `placement_officer` | Marine |

### 5.4 Platform tiers (existing — keep as billing dimension)

These stay as the billing/size dimension. They are NOT module bundles.

| Tier | Size | Pricing model |
|---|---|---|
| `starter` | <100 users | Freemium / ₹0 |
| `growth` | <1,000 users | Per-student, mid-tier |
| `enterprise` | Unlimited | Custom quote |
| `plus` | Individual | Per-seat (alumni/employer individual) |
| `employer_pro` | Individual | Per-seat (employer) |

### 5.5 Add-ons (paid extras on top of any bundle)

| Add-on key | Module | Notes |
|---|---|---|
| `accreditation` | NAAC/NBA/AICTE compliance | **New module — see Part 3** |
| `alumni_giving` | Donations, campaigns, recurring | Already built, sell as add-on |
| `lang_hi` / `lang_ta` / `lang_bn` / `lang_ar` | Language add-ons | Already modeled |
| `ai_features` | AI career fit, mentor match | Already modeled |
| `privacy_center_pro` | GDPR/DPDP breach workflow | Already built, sell as add-on for enterprise |

### 5.6 The freemium wedge (research-proven)

`alumni_connect` at `starter` tier = **free forever**. University pays per current student only when they upgrade to `growth`+. Alumni are always free. This is the Edulab model that drives 80% adoption vs 5% when alumni pay.

---

## 6. What this means for your GTM

### 6.1 The sales motion this enables

- **"You have placements but need alumni?"** → Sell `alumni_connect` bundle
- **"You have alumni but need placements?"** → Sell `placements` bundle
- **"You need everything for an engineering college?"** → Sell `engineering_bundle`
- **"You're a nursing college?"** → Sell `medical_bundle`
- **"You need NAAC accreditation reports?"** → Sell `accreditation` add-on
- **"You need Tamil language for your TN college?"** → Sell `lang_ta` add-on

Every conversation has a specific package. No more "here's everything, pick what you want."

### 6.2 Pricing flexibility

- Per-student for SMB colleges (₹8-25/student/mo based on bundle)
- Custom quote for enterprise/deemed universities
- Volume discounts (5-20% by student count)
- Module-count discounts (2-8% by modules purchased)
- Annual upfront with 2 months free
- Setup fee ₹15,000-50,000 (waive Year 1)

### 6.3 Industry-specific value props

- **Engineering**: "GitHub integration, placement tracking, tech skills, NAAC compliance"
- **Medical**: "License verification, hospital networking, clinical mentorship, NBA compliance"
- **Law**: "Bar council integration, practice area networking, court admissions, NAAC compliance"
- **Management**: "Placement tracking, corporate mentorship, industry networking, NAAC compliance"
- **Catering/Arts**: "Events, community building, mentorship, alumni engagement"

---

## 7. Next steps (what Parts 2 and 3 cover)

- **Part 2** (`PACKAGING_STRATEGY_PART2_ROLES_AND_ENTITLEMENTS.md`): The `package_default_roles` table design, the `provision_tenant_package()` / `deprovision_tenant_package()` function design, how re-enabling entitlement gating works in the frontend, and RLS policy implications.
- **Part 3** (`PACKAGING_STRATEGY_PART3_ROADMAP_AND_ACCREDITATION.md`): The 4-phase roadmap with rollback notes, the accreditation module design (NAAC/NBA/AICTE), risks, and open decisions for founder sign-off.

---

## 8. Open decisions for founder sign-off

Before any implementation begins, these decisions need your approval:

1. **Package catalog**: Approve the 5 single-module packs + 6 industry bundles + add-ons listed above?
2. **Two-axis pricing**: Approve capability (bundle) × size (tier) as the pricing model?
3. **Alumni freemium**: Approve `alumni_connect` at `starter` tier = free forever?
4. **New roles**: Approve adding `iqac_coordinator` and `clinical_coordinator` to the tenant_role enum?
5. **Accreditation module**: Approve building NAAC/NBA/AICTE as a new feature (Part 3)?
6. **Entitlement vs feature flag separation**: Approve separating the entitlement gate (permanent, paid) from the feature flag gate (temporary, engineering)?
7. **Migration approach**: Approve small reversible migrations per the locked workflow in `AGENTS.md`?

---

*End of Part 1. See Part 2 for role auto-provisioning and entitlement gating design.*
