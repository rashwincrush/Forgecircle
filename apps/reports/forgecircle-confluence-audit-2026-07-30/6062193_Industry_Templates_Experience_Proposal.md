---
id: "6062193"
title: "Industry Templates — Experience Proposal"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6062193
---

# Industry Templates — Experience Proposal

**Status:** APPROVED   **Published:** 7/30/2026

**Approved version.** This page is a child of https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851 and was generated from the canonical report in `apps/reports/forgecircle-industry-templates-approved-part2-proposal.md`.

**Status:** APPROVED
**Date:** 30 July 2026
**Scope:** Product, UX, architecture, and implementation plan for making industry/discipline templates work end-to-end for platform owners and tenant institute owners.

> This proposal was produced with `forge-router` selecting the Founder OS canonical personas and councils for the `Education` → `alumni_platform` cell, plus `SearchIntelligence`, `DeepSearchIntelligence`, `ProductManager`, `ConversionUX`, `OnboardingFlowDesigner`, `AdminExperience`, `IndiaInstitutionalBuyerPsychologist`, `PricingPsychologist`, and `MarketResearch` lenses.

## 1. North Star

Every institution picks its industry/discipline in one click and gets a fully configured, branded, alumni-ready portal with the right modules, profile fields, roles, sample data, and pricing bundle. Platform owners manage this as a **Template Marketplace**; tenants experience a **three-minute setup wizard**; every member experiences a **role-aware, discipline-aware profile and community**.

## 2. Top 12 recommendations

1. Fix `create_institution`, `create_tenant`, and `update_institution_branding` to use canonical `tenant_role` / `get_app_context()`.
2. Fix `getProfileFieldTemplates` to accept `discipline` and order by `display_order`.
3. Build `apply_template_pack(tenant_id, discipline)` RPC — the engine that makes templates functional.
4. Backfill and enforce `template_pack_items` so packs are complete artifacts.
5. Create `package_default_roles` and seed 6 industry bundles.
6. Unify the industry taxonomy (replace free-text employer/profile `industry` with canonical list).
7. Wire `DynamicProfileForm` into onboarding for all tenant roles.
8. Build a platform-owner **Template Studio** to create/edit/publish packs, modules, fields, and themes.
9. Redesign pricing as **Base Plan + Industry Bundle + Add-ons** with India TCO transparency.
10. Add discipline-aware module gating so the sidebar shows only relevant modules.
11. Add a “Compare / Help me choose” helper and live preview with sample data.
12. Add AI-assisted template recommendations for both platform owners and tenants.

## 3. Proposed data model

| Entity | Purpose |
| --- | --- |
| `industries` | Canonical list of industries (Education, Healthcare, Legal, Maritime, etc.) |
| `disciplines` | Sub-industry tags (engineering, medical, law, management, marine, generic) |
| `discipline_industry_map` | Many-to-many mapping |
| `template_packs` | Pack metadata + version + industry/discipline + default package + preview |
| `template_pack_items` | Authoritative membership of modules and fields in a pack |
| `module_templates` | Module default config, icon, feature key, discipline |
| `profile_field_templates` | Field key, type, label, validation, options, role visibility, discipline |
| `package_default_roles` | **New** — `package_id` → `role_catalog.name` + `is_default` |
| `package_disciplines` | **New** — many-to-many package ↔ discipline |
| `tenant_template_packs` | **New** — which pack is applied to a tenant |
| `tenant_profile_fields` | **New** — tenant-specific copies of profile fields |
| `tenant_module_overrides` | **New** — per-tenant module enable/disable |
| `discipline_themes` | **New** — replaces hardcoded `DISCIPLINE_THEME` in `templateService.js` |

## 4. Packaging / monetization model

```
Base Plan (starter/growth/enterprise)
  └── Core modules + base roles
  + Industry Bundle (engineering-alumni, medical-alumni, law-alumni, etc.)
      └── Discipline-specific modules + profile fields + default roles + sample data
  + Add-ons (white-label mobile app, advanced analytics, SMS, placement, giving/donations)
```

## 5. Five-phase implementation

### Phase 1: Wire the Apply Step — 1-2 sprints

* Create `apply_template_pack(p_tenant_id, p_discipline)` RPC.
* Call it from `create_institution` automatically.
* Call it from `update_institution_branding` when discipline changes (with reconcile logic).
* Create `tenant_template_packs`, `tenant_profile_fields`, and `tenant_module_overrides` tables.

### Phase 2: Wire Onboarding to Discipline — 1 sprint

* Replace the hardcoded `FIELD_MAP` in `OnboardingWizard` with `DynamicProfileForm`.
* Render discipline-specific fields for students, alumni, employers, placement officers, etc.
* Update the profile edit page too.

### Phase 3: Platform-Owner Template Studio — 2-3 sprints

* New admin route `/admin/template-studio` with four tabs:
* **Discipline Packs** (create, publish, archive, version)
* **Profile Field Templates** (CRUD, reorder, preview)
* **Module Templates** (CRUD, link to packs)
* **Discipline Themes** (colors, icons, labels)
* New RPCs: `create_template_pack`, `update_template_pack`, `publish_template_pack`, `create_profile_field_template`, `update_profile_field_template`, `create_module_template`, `upsert_discipline_theme`.
* Permissions checked via `has_platform_permission('manage_templates')`.

### Phase 4: Module Gating & Industry Bundles — 2 sprints

* Add discipline check to feature access cascade:
* `tenant_module_overrides`
* `module_templates.default_enabled` for discipline
* Industry bundle entitlement
* Plan tier
* Global feature flag
* Seed the 6 industry bundles in `packages` + `package_features` + `package_default_roles`.
* Auto-grant matching bundle at signup.
* Filter sidebar navigation by tenant discipline.

### Phase 5: Fix Access, RLS & Unify Taxonomy — 1 sprint

* Fix `create_institution` authorization to allow `platform_owner`, `platform_admin`, `implementation_officer`, and self-serve `institute_owner`.
* Fix template table RLS to use `has_platform_permission('manage_templates')`.
* Create `disciplines` reference table and migrate the 3 hardcoded lists.
* Replace free-text `profiles.industry` / `companies.industry` with canonical FK dropdown.

## 6. Tenant experience (after implementation)

### Signup

* One screen: “What kind of institution are you?”
* 6 visual discipline cards with icons, descriptions, and included module counts.
* “Not sure? Answer 2 quick questions” helper.
* Live preview of the branded portal with sample data.
* Single CTA creates the institution and applies the pack.

### Setup wizard (3 steps)

1. Confirm discipline (can change — re-applies pack).
2. Brand portal (colors pre-filled from discipline theme, can override).
3. Invite team (pre-filled email templates by role).

### User onboarding

* `student` at an engineering college sees: CGPA, Branch, GitHub URL, Project portfolio, Internship status.
* `alumni` sees: Current tech stack, GitHub URL, Patent count, Project portfolio.
* `medical` sees: Registration number, Specialization, License state, Hospital affiliation.
* `law` sees: Bar council ID, Specialization, Firm, Practice area.
* `employer` sees canonical industry dropdown pre-filtered to institution discipline.

## 7. Platform-owner experience

* **Template Studio** with left rail (disciplines), center canvas (pack items), right inspector (config).
* Create new discipline: key, name, icon, description, theme, fields, modules.
* Publish workflow: Draft → Review → Published (versioned, immutable).
* Sandbox preview: “Try this pack as a demo tenant.”
* Template analytics: signup-to-setup conversion by pack, support tickets by pack.

## 8. Pricing & packaging for India institutional buyers

* Show **Base + Industry Bundle** clearly, e.g. “Growth for Engineering College — ₹45,000/year + ₹12,000/year bundle.”
* TCO calculator: students × base price + bundle + SMS volume + migration.
* Per-student or flat institutional license.
* Avoid “suspiciously low” pricing; price to value.
* 14–30 day bounded pilot with conversion criteria.

## 9. Competitive pattern

* **Notion/Asana/Canva/Airtable/Monday/Miro:** template-first onboarding converts better; Notion’s template gallery drives 40% of visits and 30–40% higher paid activation.
* **Kazi additive overlay model:** universal base pack + discipline-specific overlays, reconciled on switch.
* **Polotno:** versioned, immutable template publishing with draft → review → promote.
* **Salesforce Education Cloud / HubSpot industry data models:** pre-built objects and templates by vertical.

## 10. Success metrics

| Metric | Target |
| --- | --- |
| Self-serve signup → branded portal live | < 10 minutes |
| Signups that select template and complete setup | > 50% |
| Time to first member invite | < 5 minutes after setup |
| Profile completion rate (discipline fields) | > 65% |
| Upgrade rate from Starter to Growth + bundle | > 20% |
| NPS by discipline | > 40 |
| Support tickets per pack | < 2% of signups |
