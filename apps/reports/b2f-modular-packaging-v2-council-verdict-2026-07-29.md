# ForgeCircle Modular Packaging v2 — Council Verdict

**Date:** 2026-07-29  
**Mode:** Discovery / validation only. No implementation.  
**Routed by:** `forge-router` (V1-native, Founder OS DB)  
**Councils invoked:** `PricingIntelligenceCouncil`, `ProductDesignCouncil`, `SalesRevenueCouncil`, `TechnicalAuditCouncil`, `FeatureTrustCouncil`, `ClaimSafetyCouncil`, `DefaultFounderCouncil`.

---

## 1. Scope Freeze (validation of v2 plan)

| Field | Value |
|---|---|
| **User request** | "use all required personas and let me know how this plan is?" |
| **Interpreted task** | Validate the v2 modular packaging / pricing / architecture plan using required Founder OS personas/councils and produce a verdict. |
| **Approved objective** | Produce a multi-council go/no-go verdict with claim-safety review and a minimum sellable scope recommendation. |
| **In scope** | v2 plan (4 tiers, modules, add-ons, dependencies, pricing examples), existing `feature_catalog`, `packages`, `tenant_entitlements`, `template_packs`, role/permission model. |
| **Out of scope** | Implementation, migration, code/DB edits, marketing copy, pricing-page deployment. |
| **Allowed actions** | Read-only DB queries, skill invocation, synthesis, reporting. |
| **Forbidden actions** | Migration, schema change, price change, production touch, code edits. |
| **Task classification** | `pricing` + `go_nogo` / `edtech` / `market` / risk level **3** / `has_public_claim=true` / `has_financial_impact=true` / `touches_production=false` |
| **Required confirmation** | No — only discovery/validation. |

---

## 2. Routing evidence

### Selected councils (FounderOS DB, `founder_operating_system_library_v1.councils`)

| Council | Decision type | Why selected |
|---|---|---|
| `PricingIntelligenceCouncil` | Pricing verdict | 4-tier, per-student, caps, add-ons |
| `ProductDesignCouncil` | Product design verdict | Module dependency graph, discipline separation |
| `SalesRevenueCouncil` | Sales/revenue verdict | GTM, India EdTech, enterprise quote |
| `TechnicalAuditCouncil` | Technical verdict | DB/RBAC/entitlement feasibility |
| `FeatureTrustCouncil` | Feature trust verdict | Module trust, launch readiness |
| `ClaimSafetyCouncil` | Claim safety verdict | Public/sellable pricing claims |
| `DefaultFounderCouncil` | Go/no-go | Final founder decision |

### Selected personas (DB `personas` query for validation)

`PricingArchitect`, `PricingPsychologist`, `FounderCFO`, `UnitEconomics`, `ProductManager`, `SaaSArchitect`, `FounderCTO`, `BackendEngineer`, `DatabaseRLS`, `DataGovernanceEngineer`, `ProductMetricsArchitect`, `BillingPlatformEngineer`.

### DB evidence on current product readiness (`public.feature_catalog`)

| Module / feature | `feature_key` | `readiness_status` | Notes |
|---|---|---|---|
| Alumni Directory | `directory_enabled` | `ready` | Core of `alumni_connect` |
| Messaging | `messaging_enabled` | `ready` | Core of `alumni_connect` |
| News | `news_enabled` | `ready` | Core of `alumni_connect` |
| Notifications | `notifications_enabled` | `ready` | Core of `alumni_connect` |
| Mentorship | `mentorship_enabled` | `ready` | Hard dependency on alumni directory |
| Jobs | `jobs_enabled` | `ready` | Standalone or enhanced |
| Placements | `placements_enabled` | `ready` | Standalone, includes companies/offers |
| Companies | `companies_enabled` | `ready` | Used by placements/jobs |
| Events | `events_enabled` | `ready` | Standalone or enhanced |
| Groups | `groups_enabled` | `ready` | Community |
| Alumni Giving | `alumni_giving_enabled` | `ready` | Add-on |
| Outcome Evidence / Accreditation | `outcome_evidence_center_enabled` | `ready` | Add-on |
| Hindi language | `lang_hi` | `ready` | Add-on |
| Arabic language | `lang_ar` | `ready` | Add-on |
| Tamil, Bengali, Telugu | `lang_ta`, `lang_bn`, `lang_te` | `planned` | Do not sell as ready |
| AI / AI credits | — | **not found** | Not in `feature_catalog`; do not sell |
| WhatsApp | — | **not found** | Not in `feature_catalog`; do not sell |
| SSO / SAML / SCIM | — | **not found** | Not in `feature_catalog`; enterprise claim risk |
| Multi-campus | — | **not found** | Not in `feature_catalog`; enterprise claim risk |
| Public API / webhooks | — | **not found** | Not in `feature_catalog`; enterprise claim risk |
| Custom domain / white-label | — | **not found** | Not a `feature_key`; needs verification |

---

## 3. Council verdicts

### 3.1 PricingIntelligenceCouncil — Conditional Approve

**Strengths**
- 4 tiers with dual caps (students + alumni) is the right margin protection. Indian colleges have 3-10x alumni-to-student ratios; unlimited alumni would destroy unit economics.
- Absorbing transactional emails into tier price is the modern, competitive pattern.
- Per-student module pricing (alumni_connect ₹10, placements ₹15, job_portal ₹12, mentorship ₹8) is in the right ballpark for Indian EdTech SaaS.
- Add-ons (language, accreditation, alumni_giving) are clearly scoped and avoid forced bundling.

**Concerns**
1. The 1:1 alumni-to-student cap is too low for most engineering/management colleges. Research shows 3-10x is natural. A 5,000-student college with 25,000 alumni would hit the cap immediately. **Recommendation:** growth = 1.5x, pro = 2x, or explicit alumni overage at 50% of student price.
2. Starter tier pricing is contradictory. Tier table says "₹0 or near-free (up to 500 users)" but Example 1 charges ₹17/student/mo at starter. Decide: is starter a true free trial (1 module, no base), or a paid tier with a low per-student rate? A "free" starter with all modules is unsustainable.
3. No base platform fee is shown. The `packages` table has a flat `price_monthly_cents`, not per-student. To bill per student per module, you need either (a) a base price per module + per-student overage, or (b) a metered/usage billing pipeline.
4. AI credits and WhatsApp are priced but do not exist. Do not publish prices for unbuilt add-ons.

**Verdict:** The pricing *shape* is sound. Do not publish v2 until the starter contradiction, cap ratio, and per-seat billing mechanics are resolved.

---

### 3.2 ProductDesignCouncil — Approve with dependency caveats

**Strengths**
- Module dependency graph is clean and matches user reality:
  - `mentorship` hard-requires `alumni_connect` (alumni are mentors).
  - `placements` standalone (student-focused).
  - `job_portal` and `events_communities` have a student-only base + alumni-enhanced mode.
- Discipline templates as a free, platform-level config at signup is correct. `template_packs`, `module_templates`, and discipline themes already exist and should not be charged as packages.
- The separation of discipline (free config) → modules (what they buy) → tier (how big) → add-ons (extras) is the right mental model.

**Concerns**
1. `alumni_connect` is a package of features (`directory`, `messaging`, `news`, `notifications`) but there is no single `alumni_connect_enabled` feature key. You must define this bundle in `package_features` and `tenant_entitlements`.
2. `job_portal` and `events_communities` enhanced modes must be represented in `feature_catalog`/`package_features` as two distinct package options or feature flags, otherwise checkout cannot enforce the dependency.
3. `news` and `notifications` in `alumni_connect` are also used by placements/jobs. Ensure toggling off `alumni_connect` does not break core notification plumbing for other modules.

**Verdict:** The product architecture is coherent. The dependency model is defensible. Fix the bundle-to-feature mapping before launch.

---

### 3.3 SalesRevenueCouncil — Approve for India EdTech, with enterprise quoting discipline

**Strengths**
- 4 tiers align with Indian institutional buyer psychology: clear free entry, paid by size, enterprise custom quote.
- Module-first packaging lets TPO, alumni office, and IQAC buy what they own.
- Custom branding at growth/pro and white-label only at enterprise matches how Indian colleges negotiate.

**Concerns**
1. Enterprise tier claims (SSO/SAML/SCIM, multi-campus, data warehouse, unlimited emails, phone support) are far ahead of the current product. If you publish these, sales will promise them and engineering will be forced into custom professional-services builds. **Recommendation:** Keep enterprise as "Custom Quote" with a consultative feature list, not a published checklist.
2. The 1:1 alumni cap may create sticker shock for large engineering alumni associations. Expect sales objections. Prepare an "alumni overage" or "unlimited alumni" upsell path.
3. AI add-ons are unbuilt. Do not lead sales demos with them.

**Verdict:** GTM motion is viable. Launch with Starter + Growth + Pro first. Enterprise should be invite-only / custom quote until the enterprise feature set is built.

---

### 3.4 TechnicalAuditCouncil — Conditional Approve with build list

**Strengths**
- The DB and RBAC are ready for modular packaging:
  - `feature_catalog` has 33 feature keys, most `ready`.
  - `packages`, `package_features`, `tenant_entitlements`, `tenant_feature_flags`, `tenant_seat_pools` exist.
  - `role_catalog`, `permission_catalog`, `role_permissions` are granular.
  - `tenant_memberships.module_scope` JSONB can enforce role scoping.
  - `can_access_feature` and `get_app_context` are the canonical enforcement points.
- Existing `package_features` maps packages to features; you can re-seed it for the new 4 tiers and module bundles.

**Concerns / blockers**
1. Per-student billing is not modeled. `packages` has flat `price_monthly_cents`. For per-student pricing, you need `price_per_student_cents` or a billing aggregation layer. `tenant_seat_pools` enforces caps but does not invoice.
2. No `alumni_connect` bundle. Must map to 4 feature keys.
3. No feature flags or code for:
   - SSO/SAML/SCIM
   - Multi-campus
   - Public API / webhooks
   - Custom domain / white-label removal
   - Data warehouse / custom dashboards
   - 5-year audit log retention
   - AI features
   - WhatsApp integration
4. Custom branding / white-label is not a single toggle. It requires domain DNS, email SPF/DKIM, mobile app reskin, and removing "Developed by ForgeCircle" across all touchpoints.

**Verdict:** The packaging *plumbing* is 70% built. The enterprise tier is maybe 30% built. Do not launch enterprise as a self-serve published tier.

---

### 3.5 FeatureTrustCouncil — Conditional Trust

**Strengths**
- Core modules (`directory`, `messaging`, `jobs`, `placements`, `mentorship`, `events`, `groups`, `alumni_giving`, `outcome_evidence`) are `ready` in `feature_catalog` and have RLS-backed tables/RPCs.
- Dependency enforcement can be implemented in `package_features` + `can_access_feature` without major architecture changes.

**Concerns**
1. AI Career Fit, AI Mentor Match, AI profile enrichment, AI report generation are not in the product. Selling them as an add-on violates trust.
2. WhatsApp notifications/broadcast/OTP are not in the product.
3. Tamil, Bengali, Telugu language packs are `planned`, not `ready`. Do not claim support.
4. Enterprise entitlements (SSO, multi-campus, API, webhooks, data warehouse) do not exist.

**Verdict:** The v2 plan is trustworthy for the core + language (Hindi/Arabic) + accreditation + alumni giving scope. It is not trustworthy if AI, WhatsApp, or most enterprise features are included in the published scope.

---

### 3.6 ClaimSafetyCouncil — Claims must be reduced before public launch

**Unsafe claims in the current v2 plan**

| Claim | Status | Required action |
|---|---|---|
| "AI Career Fit / AI Mentor Match" | Unbuilt | Remove from pricing or mark "Roadmap — not available" |
| "WhatsApp messaging / broadcast / OTP" | Unbuilt | Remove from add-ons or mark "Roadmap" |
| "Tamil / Bengali / Telugu language packs" | `planned` | Remove from "available add-ons" list until `ready` |
| "SSO / SAML / SCIM at Pro" | Unbuilt | Either build or remove from published tier table |
| "Multi-campus at Enterprise" | Unbuilt | Remove from self-serve; keep as custom quote item |
| "Unlimited transactional emails" at Enterprise | Unbuilt / un-costed | Define cost model; verify email provider caps |
| "Data warehouse access" at Enterprise | Unbuilt | Remove or make custom services line item |
| "5-year audit log" at Enterprise | Unverified retention | Define retention policy and storage cost |
| Full white-label (no ForgeCircle branding) | Unbuilt | Requires domain, email, mobile, legal review |
| "AI report generation (accreditation)" | Unbuilt | Remove from accreditation add-on or build it |

**Safe claims to publish now**
- Core modules and their dependencies.
- 4 tiers with caps and branding/SLA differences.
- Hindi and Arabic language add-ons.
- Accreditation (outcome evidence) and alumni giving add-ons.
- Per-student module pricing.

**Verdict:** Do not publish the full v2 tier table as-is. Strip unbuilt features from the public page first.

---

## 4. DefaultFounderCouncil — Final go/no-go

**Decision: CONDITIONAL GO — proceed to a narrowed launch scope, not the full v2.**

### Why GO
- The architecture and plumbing are mostly in place.
- The market research validates the model (dual caps, per-student pricing, module dependencies, email absorption).
- The product already has the core modules and the entitlement system.
- The discipline/industry separation is correct and already built.

### Conditions (must be met before public launch)
1. Resolve starter pricing contradiction — define starter as either a free 1-module trial or a paid per-student tier.
2. Adjust alumni cap ratio — at least 1.5x for growth, 2x for pro, or offer explicit overage.
3. Add per-student billing fields to `packages` or billing mediation.
4. Map `alumni_connect`, `job_portal (student)`, `job_portal (student+alumni)`, `events (student)`, `events (student+alumni)` to concrete `package_features` rows.
5. Remove or caveat all unbuilt claims (AI, WhatsApp, languages, SSO, multi-campus, data warehouse, full white-label).
6. Make Enterprise custom-quote / invite-only until enterprise features are built.

### Confidence
- **Pricing model:** 0.75 (shape is right, numbers need cost validation)
- **Product architecture:** 0.85 (dependency graph is sound)
- **Technical feasibility:** 0.70 (core ready, enterprise far behind)
- **Sales/GTM readiness:** 0.65 (launch with 3 tiers, not 4)
- **Claim safety:** 0.50 (too many unbuilt features in public scope)

---

## 5. Recommended minimum sellable scope (MSS) for launch

```
Tiers:
  Starter  — free trial: alumni_connect up to 200 students + 200 alumni
  Growth   — paid: all modules, 1.5x alumni ratio, custom branding
  Pro      — paid: all modules, 2x alumni ratio, SSO ready
  Enterprise — custom quote / invite-only (do not publish checklist)

Modules available at launch:
  alumni_connect (directory + messaging + news + notifications)
  mentorship (requires alumni_connect)
  placements
  job_portal (student-only and student+alumni modes)
  events_communities (student-only and student+alumni modes)
  alumni_giving
  accreditation (outcome_evidence_center)

Add-ons available at launch:
  Hindi, Arabic language packs
  Accreditation (free at Enterprise, paid at Growth/Pro)
  Alumni giving

Do NOT sell at launch:
  AI credits / AI features
  WhatsApp
  Tamil/Bengali/Telugu until ready
  Multi-campus, data warehouse, public API/webhooks as self-serve
  Full white-label until legal + mobile + DNS work is done
```

---

## 6. Next steps

1. Tighten the v2 plan based on council feedback (caps, starter pricing, per-student billing).
2. Create the package-to-feature mapping as a PRD and migration sketch (no migration yet).
3. Run a cost model on email, storage, AI (if built), and per-student margin.
4. Decide the enterprise go-to-market — self-serve published tier vs. invite-only custom quote.
5. Build a public pricing page with claim-safe scope only (or keep it behind sales for now).
6. Schedule a re-validation council once the above are resolved and before any code is merged.

---

**End of verdict. No files were modified. No implementation was performed.**
