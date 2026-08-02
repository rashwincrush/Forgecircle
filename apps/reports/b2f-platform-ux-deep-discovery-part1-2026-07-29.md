# Platform UX Deep Discovery — Part 1: Every Layer, Every Persona, Every Lens

**Date:** 2026-07-29
**Scope:** Deep check across every layer of the ForgeCircle repo + Founder OS DB V1 Library to plan the ideal platform admin experience for creating tenants and assigning packages.
**Council:** `HumanLensUIUXAuditCouncil` (39 personas: 12 tight-audit + 25 product-experience + 2 adversarial)
**Lenses applied:** All 19 persona lenses + 41 sub-lenses from the V1 Library
**Schema:** `founder_operating_system_library_v1` (101 tables, 3,413 canonical artifacts)

---

## 1. Founder OS DB V1 — Complete Inventory

### 1.1 Persona Lenses (19 — the high-level thinking angles)

| # | Lens Key | Name | Display Order |
|---|----------|------|---------------|
| 1 | `founder` | Founder | 1 |
| 2 | `product` | Product | 2 |
| 3 | `technical` | Technical | 3 |
| 4 | `architecture` | Architecture | 4 |
| 5 | `frontend` | Frontend | 5 |
| 6 | `backend` | Backend | 6 |
| 7 | `database` | Database | 7 |
| 8 | `security` | Security | 8 |
| 9 | `qa` | QA | 9 |
| 10 | `revenue` | Revenue | 10 |
| 11 | `sales` | Sales | 11 |
| 12 | `gtm` | GTM | 12 |
| 13 | `research` | Research | 13 |
| 14 | `automation` | Automation | 14 |
| 15 | `operations` | Operations | 15 |
| 16 | `customer` | Customer | 16 |
| 17 | `support` | Support | 17 |
| 18 | `legal` | Legal | 18 |
| 19 | `finance` | Finance | 19 |

### 1.2 Persona Sub-Lenses (41 — granular inspection angles)

| Sub-Lens Key | Name | Parent Lens |
|---------------|------|-------------|
| `founder_decision_review` | Founder Decision Review | Founder |
| `ux_review` | UX Review | Product |
| `product_validation_review` | Product Validation Review | Product |
| `code_quality_review` | Code Quality Review | Technical |
| `architecture_review` | Architecture Review | Architecture |
| `ui_review` | UI Review | Frontend |
| `conversion_review` | Conversion Review | Frontend |
| `files_media_and_storage` | Files, Media, and Storage | Backend |
| `authentication_and_authorization` | Authentication and Authorization | Backend |
| `multi_tenancy_and_isolation` | Multi-Tenancy and Isolation | Backend |
| `events_queues_and_workers` | Events, Queues, and Workers | Backend |
| `caching_and_performance` | Caching and Performance | Backend |
| `data_access_and_transactions` | Data Access and Transactions | Backend |
| `domain_and_business_logic` | Domain and Business Logic | Backend |
| `backend_review` | Backend Review | Backend |
| `database_review` | Database Review | Database |
| `rls_review` | RLS Review | Database |
| `auth_review` | Auth Review | Security |
| `security_review` | Security Review | Security |
| `bug_review` | Bug Review | QA |
| `root_cause_review` | Root Cause Review | QA |
| `launch_review` | Launch Review | QA |
| `evidence_review` | Evidence Review | QA |
| `claim_safety_review` | Claim Safety Review | QA |
| `qa_review` | QA Review | QA |
| `trust_verdict_review` | Trust Verdict Review | QA |
| `pricing_review` | Pricing Review | Revenue |
| `sales_review` | Sales Review | Sales |
| `gtm_review` | GTM Review | GTM |
| `market_review` | Market Review | Research |
| `workflow_review` | Workflow Review | Operations |
| `operations_review` | Operations Review | Operations |
| `customer_feedback_review` | Customer Feedback Review | Customer |
| `customer_onboarding_review` | Customer Onboarding Review | Support |
| `technical_support_review` | Technical Support Review | Support |
| `support_knowledge_base_review` | Support Knowledge Base Review | Support |
| `support_quality_review` | Support Quality Review | Support |
| `customer_education_review` | Customer Education Review | Support |
| `compliance_review` | Compliance Review | Legal |
| `finance_review` | Finance Review | Finance |
| `erp_review` | ERP Review | Finance |

### 1.3 HumanLensUIUXAuditCouncil — 39 Member Personas

#### Tight Audit Council (12 — single-screen audits)

| Persona Key | Use Case | Responsibility |
|-------------|----------|----------------|
| `FirstGlanceClarityAuditor` | Landing page, dashboard, first screen | tight-audit |
| `VisualHierarchyAuditor` | Dashboards, cards, reports | tight-audit |
| `CTAActionClarityAuditor` | Forms, cards, workflow screens | tight-audit |
| `NavigationMemoryAuditor` | Sidebars, tabs, multi-page apps | tight-audit |
| `FormFrictionAuditor` | Signup, profile, admin forms | tight-audit |
| `ErrorStateAuditor` | Payments, imports, automation, login | tight-audit |
| `EmptyStateAuditor` | New accounts, dashboards, lists | tight-audit |
| `LoadingStateAuditor` | API-heavy apps, dashboards | tight-audit |
| `MobileTouchAuditor` | All mobile/PWA screens | tight-audit |
| `AccessibilityBaselineAuditor` | Every user-facing screen | tight-audit |
| `CopyClarityAuditor` | Onboarding, settings, dashboard | tight-audit |
| `TrustMarkerAuditor` | Data screens, payments, exports | tight-audit |

#### Product Experience Council (25 — full-product audits)

| Persona Key | Use Case | Responsibility |
|-------------|----------|----------------|
| `ProductUnderstanding` | Homepage, dashboard, first-run | product-experience |
| `FirstTimeUserJourney` | Signup, setup, onboarding flows | product-experience |
| `DailyOperator` | Dashboards, workflows, daily tools | product-experience |
| `OccasionalUser` | B2B tools, weekly reporting | product-experience |
| `AdminExperience` | Role-based apps, B2B SaaS | product-experience |
| `StakeholderJourneyMapper` | B2B/B2C, multi-stakeholder | product-experience |
| `MobilePWAReality` | PWA, mobile, responsive | product-experience |
| `DashboardIntelligence` | Dashboards, analytics, reporting | product-experience |
| `AIAutomationUX` | AI products, automation tools | product-experience |
| `TrustSafetyUX` | Sensitive data, admin panels | product-experience |
| `SupportReductionUX` | Launch readiness, support teams | product-experience |
| `BuyerDecisionMakerUX` | Pricing pages, reports, dashboards | product-experience |
| `AccessibilityInclusion` | All products, regulated industries | product-experience |
| `VisualBrandConsistency` | Full app, multi-page, brand-conscious | product-experience |
| `InformationArchitecture` | Sidebar apps, multi-section, B2B | product-experience |
| `InteractionDesign` | Interactive products, complex interactions | product-experience |
| `ContentUX` | Onboarding, settings, text-heavy | product-experience |
| `DataTableListUX` | Directories, CRM, admin panels | product-experience |
| `FormInputUX` | Signup, profile, admin forms | product-experience |
| `EmotionalComfort` | All UX, sensitive products | product-experience |
| `ConversionUXProduct` | Marketing, pricing, trial, checkout | product-experience |
| `PerformancePerception` | API-heavy, data-heavy, mobile/low-network | product-experience |
| `DesignSystemConsistency` | Multi-page, team-built, design system | product-experience |
| `RealLifeContext` | Field apps, mobile-first, non-technical | product-experience |
| `LifecycleUser` | Post-launch, PMF, retention | product-experience |

#### Adversarial (2 — red-team)

| Persona Key | Use Case | Responsibility |
|-------------|----------|----------------|
| `UXFrictionHunter` | Quick scan for friction | adversarial |
| `ComplaintBoxOS` | Adversarial UX red-team | adversarial |

### 1.4 Other Relevant Councils in the V1 Library

| Council Key | Decision Type | Relevance |
|-------------|---------------|-----------|
| `HumanLensUIUXAuditCouncil` | UI/UX audit + frontend fixes | **PRIMARY** |
| `ProductDesignCouncil` | Product design verdict | Design system, conversion |
| `FrontendCouncil` | Frontend verdict | Implementation |
| `ProductDecisionCouncil` | Product direction | Feature prioritization |
| `TechnicalAuditCouncil` | Technical verdict | Architecture review |
| `SecurityComplianceCouncil` | Security/compliance verdict | RLS, auth, access control |
| `ParallelAuditCouncil` | P0/P1/P2 opportunities | Gap analysis |

### 1.5 Additional DB Personas Relevant to Platform UX

Beyond the council members, these personas from the V1 Library are relevant:

| Persona Key | Use Case |
|-------------|----------|
| `CustomerOnboardingManager` | Post-sale onboarding, first-value delivery |
| `AdminBurdenPersona` | Admin who inherits operational chaos |
| `BuyerRejectionPersona` | Prospect deciding whether to buy |
| `BehavioralUXResearcher` | Design leadership, behavioral research |
| `BackendPerformanceEngineer` | Backend latency, throughput optimization |
| `APIPlatformEngineer` | API platform architecture |
| `BillingPlatformEngineer` | Billing platform, monetization stack |
| `ContentStrategist` | Content strategy, content marketing system |
| `ContentMarketingEngineer` | Content marketing execution |

---

## 2. Repo Layer-by-Layer Deep Check

### Layer 1: Routes (`apps/web/src/routes/`)

| File | What it does | Platform UX relevance |
|------|-------------|----------------------|
| `AdminRoutes.jsx` | All `/admin/*` routes + `/founder-cockpit` | **Critical** — defines what platform admins can reach |
| `DashboardRoutes.jsx` | Role-based dashboard routing | Routes platform roles to `/super-admin-dashboard` |

**Findings:**
- `/founder-cockpit` is registered here but NOT in the sidebar — only accessible by direct URL
- `/admin/platform-users` is registered but NOT in the sidebar
- `/admin/package-builder` is registered but NOT in the sidebar
- All platform-management routes use `platform.tenants.manage` permission
- The `AdminCatchAll` redirects unmatched `/admin/*` to `/dashboard` — so if a platform admin mistypes a URL, they lose context

### Layer 2: Navigation (`apps/web/src/navigation/sidebarNav.js`)

**Hub 7: Platform Owner** (the only super-admin-only hub):
```
├── Access Control (/admin/super-admin)
├── Feature Coverage (/admin/feature-coverage)
├── Packages (/admin/packages)
└── Support Tickets (/admin/support)
```

**Missing from sidebar:**
- Tenant Management (only in `/founder-cockpit`)
- Platform Users (`/admin/platform-users`)
- Package Builder (`/admin/package-builder`)
- Founder Cockpit (`/founder-cockpit`)

**Verdict from `NavigationMemoryAuditor`:** A platform admin cannot discover the most important tool (tenant creation) from the sidebar. They must know a hidden URL. This is a P0 navigation failure.

### Layer 3: Dashboards (`apps/web/src/components/Dashboard/`)

**`SuperAdminDashboard-V3.jsx`** — the landing page for `platform_owner` and `platform_admin`:
- Shows 3 stat cards: Total Users, Security Alerts, Access Control
- Shows 1 section: Platform Health (security alerts or "all systems operational")
- **No CTA to create a tenant**
- **No CTA to assign a package**
- **No tenant list or tenant health metrics**
- **No package distribution view**
- **No MRR/ARR display**
- **No recent activity feed**

**Verdict from `DashboardIntelligence`:** This dashboard is a security monitor, not a platform operations dashboard. It tells the admin nothing about the business they're running.

### Layer 4: Founder Cockpit (`apps/web/src/components/Founder/`)

**`FounderCockpit.jsx`** — the only place with tenant management:
- Labeled as "Founder QA Cockpit" — a testing tool, not an operations tool
- Has persona switcher (test as different roles)
- Has system panel cards (links to admin consoles)
- Embeds `TenantManagementPanel` as one tab
- Has email outbox and notification status

**`TenantManagementPanel.jsx`** — the tenant CRUD tool:
- Lists tenants as expandable cards
- Create modal: slug, name, plan (starter/growth/enterprise), color, domain, logo
- Edit modal: same + is_active toggle
- Add member: email lookup + role dropdown (legacy roles)
- View entitlements: read-only
- Language add-on panel

**`personas.config.js`** — test persona config:
- `PERSONAS` array is intentionally empty (accounts deleted 2026-07-13)
- `SYSTEM_PANELS` has 8 panels but none for tenant creation
- Still uses `super_admin` role terminology

### Layer 5: Admin Components (`apps/web/src/components/Admin/`)

**`PackageManagementConsole.jsx`** — package + entitlement management:
- 3 tabs: Packages, Tenant Entitlements, Effective Features
- Packages tab: list + expandable feature lists + add/remove features (hardcoded 5 features)
- Entitlements tab: flat table with truncated UUIDs + assign modal (raw UUID input)
- Effective Features tab: shows current tenant's features (not useful for platform admins)

**`PackageBuilder.jsx`** — drag-and-drop package creation:
- Full feature catalog with dependency validation
- Pricing (monthly/annual cents)
- Save creates package + feature mappings
- **Not linked from Package Management Console**
- **Not in sidebar**

**`PlatformUserManagement.jsx`** — platform staff management:
- Search by email → assign platform role
- Only 3 platform roles listed (missing 2 of 5)
- Add user to tenant with stale role list
- **Not in sidebar**

**`SuperAdminPanel.js`** — access control:
- Two-person approval workflow for super_admin role changes
- MFA (AAL2) required
- Still uses `super_admin` terminology

**`FeatureCoverageConsole.jsx`** — feature flag + entitlement coverage:
- Shows which features are enabled per tenant
- Useful but disconnected from tenant creation

### Layer 6: Auth & Identity (`apps/web/src/contexts/AuthContext.js`, `utils/roleIdentity.js`, `utils/roleRouting.js`, `utils/roleLabels.js`)

**`roleRouting.js`:**
- Maps `platform_owner`, `platform_admin`, `institute_owner` → `super_admin` (legacy UI role)
- Maps `implementation_officer`, `tenant_admin` → `admin` (legacy UI role)
- Home paths: platform roles → `/super-admin-dashboard`, implementation_officer → `/admin-dashboard`

**`roleLabels.js`:**
- `TENANT_ROLES` array still includes 6 eliminated roles: `viewer, recruiter, mentor, faculty, staff, moderator`
- `PLATFORM_ROLES` only has 3: `platform_owner, platform_admin, implementation_officer` (missing `customer_success_manager, account_manager`)
- `ROLE_LABELS` still has `super_admin: 'Super Admin'`

**`capabilityAdapter.js`:**
- `canPerformSuperAdminActions()` — the gate for platform management
- `canAccessAdminConsole()` — the gate for admin console
- `isAdminLevelUser()` — admin or super_admin

### Layer 7: API Layer (`apps/web/src/api/`)

**`tenants.js`:**
- `createTenant`, `updateTenant`, `addTenantMember`, `removeTenantMember`
- `getTenantEntitlements`, `assignPlatformRole`
- `getTenants`, `getTenantMembershipsForUserIds`

**`admin.js`:**
- `getAdminUsers`, `getAdminUserByEmail`, `searchAdminUserByEmail`
- `getPendingSuperAdminRequests`, `requestSuperAdminChange`, `approveSuperAdminChange`
- `getMfaAal`

### Layer 8: Database / RPCs (`supabase/migrations/`)

**`create_tenant` RPC:**
- Accepts: slug, display_name, plan (starter/growth/enterprise), primary_color, domain, logo_url
- Does NOT accept package_key or add-ons
- Does NOT create tenant_entitlements
- Does NOT create a first admin user

**`create_institution` RPC:**
- Accepts: name, slug, discipline, primary_color, domain
- Always sets plan = 'starter'
- Makes caller 'admin' (not 'institute_owner')
- Does NOT create tenant_entitlements

### Layer 9: Onboarding (`apps/web/src/components/Onboarding/`)

**`OnboardingWizard.jsx`:**
- Role-based step counts: alumni (5), student (4), employer (4), mentor (4), placement_officer (3)
- **No platform role onboarding** — platform admins get no wizard
- **No tenant setup wizard** — institutions get `/institution/setup` but it doesn't handle packages

### Layer 10: Self-Serve Institution Signup (`apps/web/src/pages/`)

**`InstitutionSignupPage.jsx`:**
- 3-step wizard: name/slug → discipline/color → domain
- Clean UI but no package selection
- Creates tenant with `create_institution` RPC

**`InstitutionSetupPage.jsx`:**
- Post-signup setup: discipline template, branding, invites
- No package selection
- No entitlement provisioning

---

## 3. Cross-Layer Findings Summary

### 3.1 What exists (and works)

| Capability | Where | Status |
|-----------|-------|--------|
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
|-----|-------|----------|
| No unified tenant + package wizard | Routes + Components | P0 |
| Tenant creation not in sidebar | Navigation | P0 |
| Platform Users not in sidebar | Navigation | P0 |
| Package Builder not in sidebar | Navigation | P1 |
| Legacy `plan` field instead of package_key | Database + Components | P0 |
| `create_tenant` rejects v5 package keys | Database | P0 |
| `create_institution` never creates entitlements | Database | P0 |
| First user is `admin`, not `institute_owner` | Database | P0 |
| Entitlement assign requires raw UUID | Components | P1 |
| Role selectors show eliminated roles | Components | P1 |
| Platform roles missing 2 of 5 | Components | P1 |
| No tenant health/lifecycle dashboard | Components | P1 |
| No package upgrade/downgrade flow | Components | P1 |
| No add-on management UI | Components | P1 |
| No cross-tenant metrics (MRR, churn) | Components | P2 |
| No bulk tenant operations | Components | P2 |
| No platform admin onboarding wizard | Onboarding | P2 |
| `super_admin` label instead of `platform_owner` | Components + Navigation | P2 |
| No audit trail visible in UI | Components | P2 |

### 3.3 The 15-step problem (current experience)

To create a tenant and assign a package today:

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

**Then to add the first admin:**
16. Know the URL `/admin/platform-users` (not in sidebar)
17. Search user by email
18. Select platform role (only 3 of 5)
19. Click "Assign"
20. Add user to tenant with a stale role list

**Total: 20 steps across 3 pages, 2 of which are not in the sidebar.**

---

## 4. Lens-by-Lens Findings (Selected High-Impact)

### FirstGlanceClarityAuditor (tight-audit)
**Target:** SuperAdminDashboard-V3.jsx
**Finding:** The first screen a platform admin sees has no indication of what they should do. "Platform-level access control and health" is a description of a security tool, not a business operations tool. There is no "Create Tenant" button, no "Assign Package" button, no tenant list. A first-time platform admin would not know where to start.

### NavigationMemoryAuditor (tight-audit)
**Target:** sidebarNav.js Hub 7
**Finding:** The most important platform task (tenant creation) is not in the sidebar. The admin must know `/founder-cockpit`. Platform Users and Package Builder are also missing. Hub 7 has only 4 items, but the platform needs at least 7.

### FormFrictionAuditor (tight-audit)
**Target:** PackageManagementConsole assign entitlement modal
**Finding:** The form requires typing a raw UUID. This is the highest-friction input in the entire platform admin experience. A dropdown of tenant names with search would reduce friction by 90%.

### EmptyStateAuditor (tight-audit)
**Target:** SuperAdminDashboard-V3 when no tenants exist
**Finding:** The dashboard shows "All systems operational" — which is misleading. There are no tenants, but the dashboard says everything is fine. The empty state should say "No tenants yet. Create your first tenant to get started."

### AdminExperience (product-experience)
**Target:** Entire platform admin surface
**Finding:** The platform admin experience is a collection of internal tools, not a cohesive admin console. There is no single "Platform Operations" hub. Tools are scattered across `/founder-cockpit`, `/admin/packages`, `/admin/platform-users`, `/admin/super-admin`, `/admin/package-builder`, `/admin/feature-coverage`. An admin cannot see the full picture from any single screen.

### InformationArchitecture (product-experience)
**Target:** sidebarNav.js + AdminRoutes.jsx
**Finding:** The IA treats platform management as a sub-category of admin, but it should be a top-level concern. The current hierarchy is: Sidebar → Admin Hubs (6) → Hub 7: Platform Owner (4 items). This buries platform management 3 levels deep and omits the most important tools.

### DashboardIntelligence (product-experience)
**Target:** SuperAdminDashboard-V3.jsx
**Finding:** The dashboard shows 3 stats (users, security alerts, access control) but zero business metrics. A platform admin needs: tenant count, tenant health distribution, MRR/ARR, package distribution, churn risk, recent tenant activity, pending implementations. The current dashboard is a security monitor, not a business dashboard.

### StakeholderJourneyMapper (product-experience)
**Target:** Platform role journey
**Finding:** The 5 platform roles (platform_owner, platform_admin, implementation_officer, customer_success_manager, account_manager) have completely different needs, but the UI treats them all the same. An implementation_officer needs an onboarding checklist and CSV import wizard. A customer_success_manager needs health scores and renewal tracking. An account_manager needs MRR and expansion opportunities. None of these role-specific tools exist.

### TrustMarkerAuditor (tight-audit)
**Target:** Tenant creation + entitlement assignment
**Finding:** There is no confirmation step before creating a tenant. There is no preview of what features a tenant will get before assigning a package. There is no audit trail visible in the UI. An admin could accidentally create a duplicate tenant or assign the wrong package with no warning.

### DataTableListUX (product-experience)
**Target:** PackageManagementConsole entitlements table
**Finding:** The entitlements table shows truncated UUIDs instead of tenant names. There is no search, no filter, no sort, no pagination. For 50+ tenants, this table would be unusable.

---

## 5. Data Model Mismatch (Confirmed)

| Concept | Legacy (current UI) | Pakka v5 (confirmed) | Impact |
|---------|---------------------|----------------------|--------|
| Package/plan | `tenants.plan` = starter\|growth\|enterprise | `tenant_entitlements.package_id` → `packages.package_key` (free_core, alumni_connect, placements, complete_campus) | Tenant can have plan but no entitlement, or vice versa |
| First user role | `admin` | `institute_owner` | Self-serve creates wrong role |
| Tenant roles | viewer, coordinator, member, admin, super_admin | institute_owner, tenant_admin, admin, placement_officer, alumni, student, employer | Dropdowns show eliminated roles |
| Platform roles | platform_owner, platform_admin, implementation_officer (3) | + customer_success_manager, account_manager (5 total) | 2 roles missing from UI |
| Add-ons | checkbox `is_addon` | dedicated package rows (alumni_giving_addon, accreditation_addon, lang_*_addon) | No clear add-on UX |
| Feature gating | `TIER_GATES` is empty | Package-based feature enforcement via `tenant_entitlements` + `feature_catalog` | Package selection doesn't change product experience |

---

*End of Part 1. Part 2 contains the HumanLensUIUXAuditCouncil verdict and the ideal experience design.*
