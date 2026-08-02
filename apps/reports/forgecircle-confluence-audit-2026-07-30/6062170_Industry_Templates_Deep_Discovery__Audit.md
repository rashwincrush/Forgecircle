---
id: "6062170"
title: "Industry Templates — Deep Discovery & Audit"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6062170
---

# Industry Templates — Deep Discovery & Audit

**Status:** APPROVED   **Published:** 7/30/2026

**Approved version.** This page is a child of https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851 and was generated from the canonical report in `apps/reports/forgecircle-industry-templates-approved-part1-discovery.md`.

**Status:** APPROVED
**Date:** 30 July 2026
**Scope:** Role-by-role experience of industry/discipline templates and self-serve onboarding for platform owners and tenant institute owners.

> This is the discovery audit that informed the approved [Industry Template Experience Proposal](forgecircle-industry-templates-approved-part2-proposal.md). It was produced with the Founder OS `forge-router` selecting `HumanLensUIUXAuditCouncil`, `FrontendCouncil`, `PricingIntelligenceCouncil`, `BackendAPICouncil`, `DatabaseDataCouncil`, `SecurityComplianceCouncil`, and `ProductDesignCouncil` for the `Education` → `alumni_platform` product cell.

## 1. One-Number Summary

| Category | Count |
| --- | --- |
| Published `template_packs` | 6 (generic, engineering, law, management, marine, medical) |
| `module_templates` | 44 (engineering 8, others 6 each) |
| `profile_field_templates` | 25 (generic 10, others 3 each) |
| `packages` with industry dimension | 0 |
| `package_default_roles` table | **does not exist** |
| Live `template_pack_items` coverage | **partial** (e.g., law has 0 module items) |
| Hardcoded discipline copies | 3 (`InstitutionSignupPage`, `ProfileTemplatePreview`, `templateService.js`) |

## 2. What the industry / discipline system is today

* **Template packs** are the highest-level container: 6 discipline packs are seeded.
* **Module templates** suggest which modules a discipline should enable.
* **Profile field templates** suggest which profile fields are relevant to a discipline.
* **Pack membership (**`template_pack_items`**)** is only partially seeded, so many packs do not actually contain all their modules or fields.
* **Tenant discipline record** is stored in `tenants.settings.discipline`.
* **Packages** have 23 package keys, but none are industry/discipline bundles.
* **Industry taxonomies are disconnected:** `template_packs.discipline`, `module_templates.discipline`, `profile_field_templates.discipline`, `tenants.settings.discipline`, and free-text `profiles.industry` / `companies.industry` never reconcile.

## 3. Role-by-role experience

### 3.1 Platform roles: creating / managing templates

| Role | What they can see/do today | What is broken / missing |
| --- | --- | --- |
| `platform_owner` | Founder Cockpit, PackageManagementConsole, PackageBuilder, admin routes, full permissions (`platform.packages.manage`, `platform.entitlements.manage`, `platform.tenants.manage`) | No UI to create/edit `template_packs`, `module_templates`, or `profile_field_templates`. New discipline packs require SQL. `PackageBuilder` has no discipline metadata. `create_tenant` references missing `profiles.role` column. |
| `platform_admin` | Same as owner except `platform.roleplay.swap` | Same as above. |
| `implementation_officer` | `platform.tenants.manage`, `platform.support.access` | Can support tenants but cannot define packages or templates. |

### 3.2 Tenant roles: choosing and experiencing templates

| Role | What they see/do today | What is broken / missing |
| --- | --- | --- |
| `institute_owner` / `tenant_admin` | Signup discipline dropdown, setup wizard, institution admin page | `create_institution` / `create_tenant` / `update_institution_branding` fail due to missing `role` columns. Discipline choice does not affect package, profile form, or member onboarding. |
| `admin` (delegated) | Admin console access but no `tenant.settings.manage` | Same backend drift; likely cannot update branding. |
| `student` / `alumni` | `OnboardingWizard` with hardcoded fields | Discipline/profile templates never shown. `DynamicProfileForm` only used in admin preview. |
| `employer` / `recruiter` | Company onboarding with free-text `industry` | No canonical industry list; not linked to institution discipline. |
| `placement_officer`, `faculty`, `mentor`, `staff`, `moderator` | Role-specific daily UI | No discipline or industry selection in their flows. |

## 4. Council / lens findings

| Lens | Sub-lens | Finding |
| --- | --- | --- |
| Product | product_validation_review | Template concept is not wired to MVP scope; industry bundles are not seeded. |
| Product | ux_review | Signup discipline picker has no explanation of impact (price, modules, fields). |
| Frontend | ui_review | Discipline cards, theme colors, and preview UI exist but are not backed by working data. |
| Frontend | conversion_review | Self-serve institution signup is broken, so the funnel stops at the first CTA. |
| Backend | authentication_and_authorization | `create_institution` / `create_tenant` / `update_institution_branding` reference legacy `role` columns. |
| Backend | multi_tenancy_and_isolation | No tenant-level provisioning of discipline-specific packages/roles. |
| Backend | data_access_and_transactions | `getProfileFieldTemplates` orders by `sort_order`, but the live DB column is `display_order`. |
| Database | database_review | `profile_field_templates` live columns do not match `database.types.ts`. |
| Database | rls_review | `tenant_memberships` uses `tenant_role`, but RPCs still query `role`. |
| Security | security_review / auth_review | SECURITY DEFINER functions check a missing column, blocking self-serve. |
| QA | claim_safety_review | UI promises discipline-specific fields/modules that the backend cannot deliver. |
| Revenue | pricing_review | `packages` has no discipline dimension; `package_default_roles` does not exist. |
| Sales / GTM | sales_review / market_review | Institutional buyer asks: “What exactly am I buying per discipline?” |

## 5. P0–P4 risk register

| Priority | Risk | First role hit |
| --- | --- | --- |
| **P0** | Self-serve institution creation broken: RPCs reference non-existent `role` columns. | All self-serve users + platform staff. |
| **P0** | `getProfileFieldTemplates` ignores discipline and orders by non-existent `sort_order`. | `institute_owner`, `tenant_admin`, `platform_owner` preview. |
| **P0** | No industry packages or `package_default_roles`; cannot sell/auto-provision bundles. | `platform_owner` monetization; `institute_owner` expecting features. |
| **P1** | Disconnected industry taxonomies (`tenants.settings.discipline`, free-text `profiles.industry`). | All roles; especially employer/recruiter vs. tenant admin. |
| **P1** | `template_pack_items` partially seeded; packs are incomplete. | `institute_owner` in setup wizard. |
| **P1** | No platform-owner UI for CRUD of packs, modules, or profile fields. | `platform_owner`, `platform_admin`. |
| **P2** | `InstitutionSignupPage` hardcodes the 6 disciplines. | `platform_owner` adding new discipline. |
| **P2** | `DynamicProfileForm` not integrated into actual user onboarding. | `student`, `alumni`, `employer`. |
| **P2** | Employer onboarding uses free-text `industry`. | `employer` / `recruiter`; `tenant_admin` CRM. |
| **P3** | Per-discipline profile fields are thin (3 each). | `institute_owner` expecting deep personalization. |
| **P4** | `PackageBuilder` has no explicit industry metadata UX. | `platform_owner` building advanced packages. |

## 6. Evidence

* `pg_get_functiondef` for `public.create_institution`, `public.create_tenant`, and `public.update_institution_branding` shows legacy `role` column references.
* `information_schema.columns` shows `tenant_memberships.tenant_role` and no `profiles.role`; `profile_field_templates.display_order` and no `sort_order`/`tenant_id`.
* Direct `SELECT` from `public.template_packs`, `public.module_templates`, `public.profile_field_templates`, `public.template_pack_items`, `public.packages`, and `information_schema.tables`.
* `public.role_permissions` + `public.permission_catalog` mapping for `platform_owner`, `platform_admin`, `implementation_officer`, `institute_owner`, `tenant_admin`, `admin`.
* Frontend reads of `InstitutionSignupPage.jsx`, `InstitutionSetupPage.jsx`, `InstitutionAdminPage.jsx`, `templateService.js`, `DynamicProfileForm.jsx`, `ProfileTemplatePreview.jsx`, `PackageBuilder.jsx`, `PackageManagementConsole.jsx`, and `AdminRoutes.jsx`.
