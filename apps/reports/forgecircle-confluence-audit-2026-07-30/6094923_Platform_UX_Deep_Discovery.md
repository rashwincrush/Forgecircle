---
id: "6094923"
title: "Platform UX Deep Discovery — Council Verdict & Ideal Experience Design (29 July 2026)"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094923
---

# Platform UX Deep Discovery — Council Verdict & Ideal Experience Design

**Date:** 29 July 2026  
**Scope:** Deep check across every layer of the ForgeCircle repo + Founder OS DB V1 Library to plan the ideal platform admin experience for creating tenants and assigning packages.  
**Council:** HumanLensUIUXAuditCouncil (39 personas: 12 tight-audit + 25 product-experience + 2 adversarial)  
**Lenses applied:** All 19 persona lenses + 41 sub-lenses from the V1 Library  
**Schema:** founder_operating_system_library_v1 (101 tables, 3,413 canonical artifacts)

## Executive verdict

**CONDITIONAL GO — rebuild required before v5 launch**

The current platform admin experience is a collection of powerful internal tools that were never assembled into a product. The individual components (PackageBuilder, FeatureCoverageConsole, SuperAdminPanel) are well-built, but the end-to-end workflow is broken for anyone who doesn't know every URL.

**Council score: 10/39 personas PASS** — FirstGlance, Navigation, FormFriction, EmptyState, TrustMarker, AdminExperience, IA, DashboardIntelligence, DataTableListUX, LifecycleUser all FAIL.

## The 20-step problem

To create a tenant and assign a package today, a platform admin must complete **20 steps across 3 pages, 2 of which are not in the sidebar**:

1. Know the URL `/founder-cockpit` (not in sidebar)
2. Navigate there
3. Find the Tenant Management tab
4. Click "Create New Tenant"
5. Fill in slug, name, plan (starter/growth/enterprise — NOT a package)
6. Fill in color, domain, logo
7. Click "Create Tenant" — modal closes, no next-step guidance
8. Know the URL `/admin/packages` (in sidebar, Hub 7)
9. Navigate there
10. Click "Tenant Entitlements" tab
11. Click "Assign Entitlement"
12. Copy-paste a tenant UUID from another page
13. Select a package key from dropdown
14. Select billing cycle
15. Click "Assign"
16. Know the URL `/admin/platform-users` (not in sidebar)
17. Search user by email
18. Select platform role (only 3 of 5)
19. Click "Assign"
20. Add user to tenant with a stale role list

## What's broken (P0)

| Gap | Layer | Severity |
| --- | --- | --- |
| No unified tenant + package wizard | Routes + Components | P0 |
| Tenant creation not in sidebar | Navigation | P0 |
| Platform Users not in sidebar | Navigation | P0 |
| Legacy `plan` field instead of package_key | Database + Components | P0 |
| `create_tenant` rejects v5 package keys | Database | P0 |
| `create_institution` never creates entitlements | Database | P0 |
| First user is `admin`, not `institute_owner` | Database | P0 |

## The ideal experience (4 steps, 1 wizard)

The proposed redesign replaces 20 steps across 3 hidden pages with **4 steps in 1 guided wizard**:

1. **Institution Details** — name, slug, discipline, color, domain
2. **Package Selection** — 4 package cards (Free Core / Alumni Connect / Placements / Complete Campus) + add-on checkboxes + billing cycle
3. **First Owner Invite** — email, name, team members
4. **Review & Create** — summary + confirmation + create

## New information architecture

A new top-level **Platform Operations** sidebar hub replaces the buried Hub 7:

```
Sidebar → Platform Operations (NEW top-level hub, superAdminOnly)
  ├── Dashboard          (/platform)
  ├── Tenants            (/platform/tenants)
  ├── Create Tenant      (/platform/tenants/new)        ← 4-step wizard
  ├── Packages           (/platform/packages)
  ├── Platform Users     (/platform/users)
  ├── Feature Coverage   (/platform/feature-coverage)
  └── Access Control     (/platform/access-control)
```

## Implementation phases

| Phase | Priority | Outcome |
| --- | --- | --- |
| Phase 0 — Foundation Fixes | P0 | Fix role labels, sidebar, routes, RPCs |
| Phase 1 — Platform Dashboard | P0 | Business metrics dashboard (MRR, tenant health, churn risk) |
| Phase 2 — Tenant Setup Wizard | P0 | 4-step guided wizard replacing 20-step flow |
| Phase 3 — Tenant List + Detail | P1 | Searchable tenant list + detail with tabs |
| Phase 4 — Package Management Redesign | P1 | Merge console + builder, tenant name search |
| Phase 5 — Platform Users Redesign | P1 | Fix role selectors, add missing roles |
| Phase 6 — Role-Aware Dashboard Views | P2 | 5 role-specific default views |
| Phase 7 — Cleanup + Redirects | P2 | Remove deprecated routes and components |

**Minimum viable v5 launch:** Phases 0-2  
**Recommended v5 launch:** Phases 0-5  
**Full platform operations:** Phases 0-7

## Before/After comparison

| Metric | Before (current) | After (target) |
| --- | --- | --- |
| Steps to create tenant + assign package | 20 steps across 3 pages | 4 steps in 1 wizard |
| Tools in sidebar | 4 of 7 | 8 of 8 |
| Platform roles in UI | 3 of 5 | 5 of 5 |
| Tenant roles in UI | 4 (stale) + 6 (eliminated) | 7 (v5 canonical) |
| Entitlement assign input | Raw UUID | Tenant name search |
| Dashboard metrics | 3 (security only) | 4+ (business + security) |
| Council score | 10/39 | Target: 30+/39 |

## Detailed child pages

* **Part 1: Deep Discovery Findings** — Every layer, every persona, every lens, every sub-lens. Complete inventory + cross-layer findings.
* **Part 2: Council Verdict + Ideal Experience Design** — 39 persona verdicts + ASCII wireframes for 6 screens + role-aware feature matrix.
* **Part 3: Implementation Roadmap** — 8 phases, 22 new files, 12 changed files, 7 new RPCs, 7 test files, verification plan, risk assessment.

## Local report files

* `apps/reports/b2f-platform-ux-deep-discovery-part1-2026-07-29.md`
* `apps/reports/b2f-platform-ux-deep-discovery-part2-2026-07-29.md`
* `apps/reports/b2f-platform-ux-deep-discovery-part3-2026-07-29.md`

**Council final statement:** The current platform admin experience is a collection of powerful internal tools that were never assembled into a product. The proposed redesign — a unified Platform Operations hub with a guided tenant setup wizard, business metrics dashboard, and searchable tenant management — addresses every P0 and P1 finding from all 39 council personas. **Conditional GO: Proceed with Phases 0-2 before v5 launch.**
