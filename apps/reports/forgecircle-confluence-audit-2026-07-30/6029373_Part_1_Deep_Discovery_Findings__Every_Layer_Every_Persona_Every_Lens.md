---
id: 6029373
title: Part 1: Deep Discovery Findings — Every Layer, Every Persona, Every Lens
parent_id: 6094923
---

# Part 1: Deep Discovery Findings — Every Layer, Every Persona, Every Lens

**Date:** 29 July 2026  
**Scope:** Deep check across every layer of the ForgeCircle repo + Founder OS DB V1 Library  
**Council:** HumanLensUIUXAuditCouncil (39 personas)  
**Lenses applied:** All 19 persona lenses + 41 sub-lenses

## 1. Founder OS DB V1 — Complete Inventory

### 1.1 Persona Lenses (19)

| # | Lens Key | Name |
| --- | --- | --- |
| 1 | founder | Founder |
| 2 | product | Product |
| 3 | technical | Technical |
| 4 | architecture | Architecture |
| 5 | frontend | Frontend |
| 6 | backend | Backend |
| 7 | database | Database |
| 8 | security | Security |
| 9 | qa | QA |
| 10 | revenue | Revenue |
| 11 | sales | Sales |
| 12 | gtm | GTM |
| 13 | research | Research |
| 14 | automation | Automation |
| 15 | operations | Operations |
| 16 | customer | Customer |
| 17 | support | Support |
| 18 | legal | Legal |
| 19 | finance | Finance |

### 1.2 Persona Sub-Lenses (41)

| Sub-Lens Key | Name | Parent Lens |
| --- | --- | --- |
| founder_decision_review | Founder Decision Review | Founder |
| ux_review | UX Review | Product |
| product_validation_review | Product Validation Review | Product |
| code_quality_review | Code Quality Review | Technical |
| architecture_review | Architecture Review | Architecture |
| ui_review | UI Review | Frontend |
| conversion_review | Conversion Review | Frontend |
| files_media_and_storage | Files, Media, and Storage | Backend |
| authentication_and_authorization | Authentication and Authorization | Backend |
| multi_tenancy_and_isolation | Multi-Tenancy and Isolation | Backend |
| events_queues_and_workers | Events, Queues, and Workers | Backend |
| caching_and_performance | Caching and Performance | Backend |
| data_access_and_transactions | Data Access and Transactions | Backend |
| domain_and_business_logic | Domain and Business Logic | Backend |
| backend_review | Backend Review | Backend |
| database_review | Database Review | Database |
| rls_review | RLS Review | Database |
| auth_review | Auth Review | Security |
| security_review | Security Review | Security |
| bug_review | Bug Review | QA |
| root_cause_review | Root Cause Review | QA |
| launch_review | Launch Review | QA |
| evidence_review | Evidence Review | QA |
| claim_safety_review | Claim Safety Review | QA |
| qa_review | QA Review | QA |
| trust_verdict_review | Trust Verdict Review | QA |
| pricing_review | Pricing Review | Revenue |
| sales_review | Sales Review | Sales |
| gtm_review | GTM Review | GTM |
| market_review | Market Review | Research |
| workflow_review | Workflow Review | Operations |
| operations_review | Operations Review | Operations |
| customer_feedback_review | Customer Feedback Review | Customer |
| customer_onboarding_review | Customer Onboarding Review | Support |
| technical_support_review | Technical Support Review | Support |
| support_knowledge_base_review | Support Knowledge Base Review | Support |
| support_quality_review | Support Quality Review | Support |
| customer_education_review | Customer Education Review | Support |
| compliance_review | Compliance Review | Legal |
| finance_review | Finance Review | Finance |
| erp_review | ERP Review | Finance |

### 1.3 HumanLensUIUXAuditCouncil — 39 Member Personas

#### Tight Audit Council (12 — single-screen audits)

| Persona Key | Use Case |
| --- | --- |
| FirstGlanceClarityAuditor | Landing page, dashboard, first screen |
| VisualHierarchyAuditor | Dashboards, cards, reports |
| CTAActionClarityAuditor | Forms, cards, workflow screens |
| NavigationMemoryAuditor | Sidebars, tabs, multi-page apps |
| FormFrictionAuditor | Signup, profile, admin forms |
| ErrorStateAuditor | Payments, imports, automation, login |
| EmptyStateAuditor | New accounts, dashboards, lists |
| LoadingStateAuditor | API-heavy apps, dashboards |
| MobileTouchAuditor | All mobile/PWA screens |
| AccessibilityBaselineAuditor | Every user-facing screen |
| CopyClarityAuditor | Onboarding, settings, dashboard |
| TrustMarkerAuditor | Data screens, payments, exports |

#### Product Experience Council (25 — full-product audits)

| Persona Key | Use Case |
| --- | --- |
| ProductUnderstanding | Homepage, dashboard, first-run |
| FirstTimeUserJourney | Signup, setup, onboarding flows |
| DailyOperator | Dashboards, workflows, daily tools |
| OccasionalUser | B2B tools, weekly reporting |
| AdminExperience | Role-based apps, B2B SaaS |
| StakeholderJourneyMapper | B2B/B2C, multi-stakeholder |
| MobilePWAReality | PWA, mobile, responsive |
| DashboardIntelligence | Dashboards, analytics, reporting |
| AIAutomationUX | AI products, automation tools |
| TrustSafetyUX | Sensitive data, admin panels |
| SupportReductionUX | Launch readiness, support teams |
| BuyerDecisionMakerUX | Pricing pages, reports, dashboards |
| AccessibilityInclusion | All products, regulated industries |
| VisualBrandConsistency | Full app, multi-page, brand-conscious |
| InformationArchitecture | Sidebar apps, multi-section, B2B |
| InteractionDesign | Interactive products, complex interactions |
| ContentUX | Onboarding, settings, text-heavy |
| DataTableListUX | Directories, CRM, admin panels |
| FormInputUX | Signup, profile, admin forms |
| EmotionalComfort | All UX, sensitive products |
| ConversionUXProduct | Marketing, pricing, trial, checkout |
| PerformancePerception | API-heavy, data-heavy, mobile/low-network |
| DesignSystemConsistency | Multi-page, team-built, design system |
| RealLifeContext | Field apps, mobile-first, non-technical |
| LifecycleUser | Post-launch, PMF, retention |

#### Adversarial (2 — red-team)

| Persona Key | Use Case |
| --- | --- |
| UXFrictionHunter | Quick scan for friction |
| ComplaintBoxOS | Adversarial UX red-team |

## 2. Repo Layer-by-Layer Deep Check

### Layer 1: Routes

`AdminRoutes.jsx` — All `/admin/*` routes + `/founder-cockpit`

* `/founder-cockpit` is registered but NOT in the sidebar
* `/admin/platform-users` is registered but NOT in the sidebar
* `/admin/package-builder` is registered but NOT in the sidebar
* AdminCatchAll redirects unmatched `/admin/*` to `/dashboard`

### Layer 2: Navigation

Hub 7: Platform Owner (the only super-admin-only hub) has only 4 items: Access Control, Feature Coverage, Packages, Support Tickets.

**Missing from sidebar:** Tenant Management, Platform Users, Package Builder, Founder Cockpit.

**NavigationMemoryAuditor verdict:** A platform admin cannot discover the most important tool (tenant creation) from the sidebar. They must know a hidden URL. This is a P0 navigation failure.

### Layer 3: Dashboards

`SuperAdminDashboard-V3.jsx` — the landing page for platform_owner and platform_admin:

* Shows 3 stat cards: Total Users, Security Alerts, Access Control
* Shows 1 section: Platform Health
* **No CTA to create a tenant**
* **No CTA to assign a package**
* **No tenant list or tenant health metrics**
* **No package distribution view**
* **No MRR/ARR display**

**DashboardIntelligence verdict:** This dashboard is a security monitor, not a platform operations dashboard. It tells the admin nothing about the business they're running.

### Layer 4: Founder Cockpit

`FounderCockpit.jsx` — the only place with tenant management:

* Labeled as "Founder QA Cockpit" — a testing tool, not an operations tool
* Embeds `TenantManagementPanel` as one tab

`TenantManagementPanel.jsx` — the tenant CRUD tool:

* Create modal: slug, name, plan (starter/growth/enterprise), color, domain, logo
* **No package selection during tenant creation**
* **No add-on selection**
* **No first-user assignment**
* **No onboarding checklist**
* **No success state with next steps**

### Layer 5: Admin Components

`PackageManagementConsole.jsx` — package + entitlement management:

* 3 tabs: Packages, Tenant Entitlements, Effective Features
* **Assign Entitlement modal requires typing a tenant UUID** — no dropdown of tenant names
* **Entitlement table shows truncated UUIDs**, not tenant names
* **Feature list is hardcoded** — only 5 features, not the 16-feature matrix

`PackageBuilder.jsx` — drag-and-drop package creation:

* Polished, dependency-aware
* **Not linked from Package Management Console**
* **Not in sidebar**

`PlatformUserManagement.jsx` — platform staff management:

* **Only 3 platform roles listed** (missing customer_success_manager and account_manager)
* **Tenant roles list is stale** (shows admin, coordinator, viewer, member)
* **Not in sidebar**

### Layer 6: Auth & Identity

`roleLabels.js`:

* `TENANT_ROLES` array still includes 6 eliminated roles: viewer, recruiter, mentor, faculty, staff, moderator
* `PLATFORM_ROLES` only has 3: platform_owner, platform_admin, implementation_officer (missing 2 of 5)
* `ROLE_LABELS` still has `super_admin: 'Super Admin'`

### Layer 7: API Layer

`tenants.js`: createTenant, updateTenant, addTenantMember, removeTenantMember, getTenantEntitlements, assignPlatformRole

### Layer 8: Database / RPCs

`create_tenant` RPC:

* Accepts: slug, display_name, plan (starter/growth/enterprise), primary_color, domain, logo_url
* **Does NOT accept package_key or add-ons**
* **Does NOT create tenant_entitlements**
* **Does NOT create a first admin user**

`create_institution` RPC:

* Always sets plan = 'starter'
* Makes caller 'admin' (not 'institute_owner')
* **Does NOT create tenant_entitlements**

### Layer 9: Onboarding

`OnboardingWizard.jsx`: Role-based step counts for alumni, student, employer, mentor, placement_officer. **No platform role onboarding** — platform admins get no wizard.

### Layer 10: Self-Serve Institution Signup

`InstitutionSignupPage.jsx`: 3-step wizard (name/slug → discipline/color → domain). Clean UI but **no package selection**. Creates tenant with `create_institution` RPC.

## 3. Cross-Layer Findings Summary

### 3.1 What exists (and works)

| Capability | Where | Status |
| --- | --- | --- |
| Tenant CRUD | TenantManagementPanel | Works, but legacy plan field |
| Package CRUD | PackageBuilder | Works, polished drag-and-drop |
| Package listing + feature mapping | PackageManagementConsole | Works, but hardcoded 5 features |
| Entitlement assignment | PackageManagementConsole | Works, but raw UUID input |
| Platform user role assignment | PlatformUserManagement | Works, but stale role lists |
| Super admin two-person approval | SuperAdminPanel | Works, MFA-gated |
| Feature flag coverage | FeatureCoverageConsole | Works |
| Self-serve institution signup | InstitutionSignupPage | Works, but no package choice |
| Role-based dashboard routing | roleRouting.js | Works, maps to legacy roles |

### 3.2 What's broken or missing

| Gap | Layer | Severity |
| --- | --- | --- |
| No unified tenant + package wizard | Routes + Components | <custom data-type="status" data-id="id-0">P0</custom> |
| Tenant creation not in sidebar | Navigation | <custom data-type="status" data-id="id-1">P0</custom> |
| Platform Users not in sidebar | Navigation | <custom data-type="status" data-id="id-2">P0</custom> |
| Package Builder not in sidebar | Navigation | <custom data-type="status" data-id="id-3">P1</custom> |
| Legacy plan field instead of package_key | Database + Components | <custom data-type="status" data-id="id-4">P0</custom> |
| create_tenant rejects v5 package keys | Database | <custom data-type="status" data-id="id-5">P0</custom> |
| create_institution never creates entitlements | Database | <custom data-type="status" data-id="id-6">P0</custom> |
| First user is admin, not institute_owner | Database | <custom data-type="status" data-id="id-7">P0</custom> |
| Entitlement assign requires raw UUID | Components | <custom data-type="status" data-id="id-8">P1</custom> |
| Role selectors show eliminated roles | Components | <custom data-type="status" data-id="id-9">P1</custom> |
| Platform roles missing 2 of 5 | Components | <custom data-type="status" data-id="id-10">P1</custom> |
| No tenant health/lifecycle dashboard | Components | <custom data-type="status" data-id="id-11">P1</custom> |
| No package upgrade/downgrade flow | Components | <custom data-type="status" data-id="id-12">P1</custom> |
| No add-on management UI | Components | <custom data-type="status" data-id="id-13">P1</custom> |
| No cross-tenant metrics (MRR, churn) | Components | <custom data-type="status" data-id="id-14">P2</custom> |
| No bulk tenant operations | Components | <custom data-type="status" data-id="id-15">P2</custom> |
| No platform admin onboarding wizard | Onboarding | <custom data-type="status" data-id="id-16">P2</custom> |
| super_admin label instead of platform_owner | Components + Navigation | <custom data-type="status" data-id="id-17">P2</custom> |
| No audit trail visible in UI | Components | <custom data-type="status" data-id="id-18">P2</custom> |

## 4. Data Model Mismatch

| Concept | Legacy (current UI) | Pakka v5 (confirmed) | Impact |
| --- | --- | --- | --- |
| Package/plan | tenants.plan = starter\|growth\|enterprise | tenant_entitlements.package_id → packages.package_key (free_core, alumni_connect, placements, complete_campus) | Tenant can have plan but no entitlement, or vice versa |
| First user role | admin | institute_owner | Self-serve creates wrong role |
| Tenant roles | viewer, coordinator, member, admin, super_admin | institute_owner, tenant_admin, admin, placement_officer, alumni, student, employer | Dropdowns show eliminated roles |
| Platform roles | platform_owner, platform_admin, implementation_officer (3) | + customer_success_manager, account_manager (5 total) | 2 roles missing from UI |
| Add-ons | checkbox is_addon | dedicated package rows (alumni_giving_addon, accreditation_addon, lang\_\*\_addon) | No clear add-on UX |
| Feature gating | TIER_GATES is empty | Package-based feature enforcement via tenant_entitlements + feature_catalog | Package selection doesn't change product experience |

**Full local report:** `apps/reports/b2f-platform-ux-deep-discovery-part1-2026-07-29.md`
