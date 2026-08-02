---
id: 6029394
title: Part 2: Council Verdict + Ideal Experience Design
parent_id: 6094923
---

# Part 2: Council Verdict + Ideal Experience Design

**Date:** 29 July 2026  
**Council:** HumanLensUIUXAuditCouncil (39 personas)  
**Lenses applied:** All 19 persona lenses + 41 sub-lenses

## 6. HumanLensUIUXAuditCouncil — Consolidated Verdict

### 6.1 Council Decision

**VERDICT: CONDITIONAL GO — rebuild required before v5 launch**

The underlying components (PackageBuilder, FeatureCoverageConsole, Founder Cockpit) are strong individual tools, but the end-to-end platform admin workflow is fragmented across 6 disconnected pages, 3 of which are not in the sidebar. The current experience was built for a technical founder who knows every URL. It will not work for implementation_officer staff, customer_success_manager staff, or self-serve institutional buyers.

**Conditions for GO:**

1. A unified Tenant + Package Setup Wizard must exist at a sidebar-reachable URL
2. The sidebar must have a top-level "Platform Operations" hub with all 7 platform tools
3. Role selectors must use the v5 7-tenant-role and 5-platform-role lists
4. create_tenant and create_institution RPCs must accept v5 package keys and seed entitlements
5. The SuperAdminDashboard must show business metrics, not just security alerts
6. The entitlement assignment must use tenant name search, not raw UUIDs

### 6.2 Per-Persona Verdicts

#### Tight Audit Council (12 personas)

| Persona | Verdict | Key Finding |
| --- | --- | --- |
| FirstGlanceClarityAuditor | <custom data-type="status" data-id="id-0">FAIL</custom> | SuperAdminDashboard has no CTA. A first-time platform admin doesn't know where to start. |
| VisualHierarchyAuditor | <custom data-type="status" data-id="id-1">PASS</custom> | PackageBuilder has good visual hierarchy. Stat cards on dashboard are clean. |
| CTAActionClarityAuditor | <custom data-type="status" data-id="id-2">FAIL</custom> | No "Create Tenant" CTA on the dashboard. No "Assign Package" CTA after tenant creation. |
| NavigationMemoryAuditor | <custom data-type="status" data-id="id-3">FAIL</custom> | Tenant Management is not in the sidebar. Platform Users not in sidebar. Package Builder not in sidebar. |
| FormFrictionAuditor | <custom data-type="status" data-id="id-4">FAIL</custom> | Entitlement assign requires raw UUID. Tenant create uses legacy plan dropdown. |
| ErrorStateAuditor | <custom data-type="status" data-id="id-5">PARTIAL</custom> | RPC errors are caught and toasted. But no field-level validation in create tenant modal. |
| EmptyStateAuditor | <custom data-type="status" data-id="id-6">FAIL</custom> | Dashboard says "All systems operational" when there are zero tenants. Misleading. |
| LoadingStateAuditor | <custom data-type="status" data-id="id-7">PASS</custom> | Loading spinners and skeletons are present. 8s timeout on dashboard. |
| MobileTouchAuditor | <custom data-type="status" data-id="id-8">N/A</custom> | Platform admin tools are desktop-only by design. Acceptable. |
| AccessibilityBaselineAuditor | <custom data-type="status" data-id="id-9">PARTIAL</custom> | Most buttons have aria-labels. Modal focus trapping not verified. |
| CopyClarityAuditor | <custom data-type="status" data-id="id-10">PARTIAL</custom> | "Platform-level access control and health" is unclear. Should be "Manage your institutions and packages." |
| TrustMarkerAuditor | <custom data-type="status" data-id="id-11">FAIL</custom> | No confirmation before tenant creation. No feature preview before package assignment. No audit trail in UI. |

#### Product Experience Council (25 personas)

| Persona | Verdict | Key Finding |
| --- | --- | --- |
| ProductUnderstanding | <custom data-type="status" data-id="id-12">FAIL</custom> | Screens don't explain the relationship between plan, package, entitlement, and feature. |
| FirstTimeUserJourney | <custom data-type="status" data-id="id-13">FAIL</custom> | A new platform admin would not know where to start. No onboarding wizard for platform roles. |
| DailyOperator | <custom data-type="status" data-id="id-14">PARTIAL</custom> | PackageBuilder is good for daily use. But tenant management is buried. |
| OccasionalUser | <custom data-type="status" data-id="id-15">FAIL</custom> | An implementation_officer who logs in weekly would forget the URLs. No sidebar links. |
| AdminExperience | <custom data-type="status" data-id="id-16">FAIL</custom> | No cohesive admin console. Tools are scattered across 6 pages. |
| StakeholderJourneyMapper | <custom data-type="status" data-id="id-17">FAIL</custom> | 5 platform roles have different needs but UI treats them all the same. |
| MobilePWAReality | <custom data-type="status" data-id="id-18">N/A</custom> | Platform admin is desktop-only. Acceptable. |
| DashboardIntelligence | <custom data-type="status" data-id="id-19">FAIL</custom> | Dashboard shows security metrics, not business metrics. No MRR, tenant health, churn risk. |
| AIAutomationUX | <custom data-type="status" data-id="id-20">N/A</custom> | No AI features in platform admin surface yet. |
| TrustSafetyUX | <custom data-type="status" data-id="id-21">PARTIAL</custom> | MFA + two-person approval for super_admin is good. But no audit trail visible. |
| SupportReductionUX | <custom data-type="status" data-id="id-22">FAIL</custom> | The current UX will generate support tickets from implementation_officers who can't find tools. |
| BuyerDecisionMakerUX | <custom data-type="status" data-id="id-23">FAIL</custom> | No package comparison view. A buyer can't see what each package includes side-by-side. |
| AccessibilityInclusion | <custom data-type="status" data-id="id-24">PARTIAL</custom> | Basic aria-labels present. Modal focus management needs verification. |
| VisualBrandConsistency | <custom data-type="status" data-id="id-25">PASS</custom> | Design tokens (CSS variables) are used consistently. |
| InformationArchitecture | <custom data-type="status" data-id="id-26">FAIL</custom> | Platform management is buried 3 levels deep. Most tools not in sidebar. |
| InteractionDesign | <custom data-type="status" data-id="id-27">PARTIAL</custom> | PackageBuilder drag-and-drop is good. But the rest is forms and tables with no guided interaction. |
| ContentUX | <custom data-type="status" data-id="id-28">PARTIAL</custom> | Labels are mostly clear. But "plan" vs "package" terminology is confusing. |
| DataTableListUX | <custom data-type="status" data-id="id-29">FAIL</custom> | Entitlements table shows truncated UUIDs. No search, filter, sort, or pagination. |
| FormInputUX | <custom data-type="status" data-id="id-30">FAIL</custom> | Create tenant form has no validation. Entitlement form requires UUID. |
| EmotionalComfort | <custom data-type="status" data-id="id-31">PARTIAL</custom> | No error anxiety (errors are toasted gracefully). But no success celebration either. |
| ConversionUXProduct | <custom data-type="status" data-id="id-32">N/A</custom> | Not a conversion flow. |
| PerformancePerception | <custom data-type="status" data-id="id-33">PASS</custom> | 8s timeout on dashboard. Lazy loading on routes. Acceptable. |
| DesignSystemConsistency | <custom data-type="status" data-id="id-34">PASS</custom> | CSS variables and component patterns are consistent. |
| RealLifeContext | <custom data-type="status" data-id="id-35">PARTIAL</custom> | An implementation_officer in the field would struggle with the hidden URLs. |
| LifecycleUser | <custom data-type="status" data-id="id-36">FAIL</custom> | No tenant lifecycle management. No health scores. No renewal tracking. No churn signals. |

#### Adversarial (2 personas)

| Persona | Verdict | Key Finding |
| --- | --- | --- |
| UXFrictionHunter | <custom data-type="status" data-id="id-37">FAIL</custom> | 8 friction points: hidden URLs, raw UUID, legacy plan, no confirmation, no next-step guidance, no search, no filter, no audit trail. |
| ComplaintBoxOS | <custom data-type="status" data-id="id-38">FAIL</custom> | "I'm an implementation officer and I can't find where to create a tenant. I had to ask the founder for the URL. Then I had to go to a different page to assign a package. Then I had to type a UUID. This is not a product, this is a debugging tool." |

### 6.3 Score Summary

| Category | Score | Passing | Failing |
| --- | --- | --- | --- |
| Tight Audit (12) | 5/12 | VisualHierarchy, ErrorState, LoadingState, AccessibilityBaseline, CopyClarity | FirstGlance, CTA, Navigation, FormFriction, EmptyState, TrustMarker |
| Product Experience (25) | 5/25 | MobilePWA, AIAutomation, VisualBrand, PerformancePerception, DesignSystem | 20 others |
| Adversarial (2) | 0/2 | — | UXFrictionHunter, ComplaintBoxOS |
| **Overall** | **10/39** | — | — |

## 7. Ideal Experience Design

### 7.1 Design Principles

1. **One hub, one purpose** — All platform management tools under one sidebar hub
2. **Guided over manual** — Wizards for complex flows, not raw forms
3. **Search over type** — Tenant name search, not UUID paste
4. **Preview before commit** — Show what features a tenant will get before assigning
5. **Business metrics, not just security** — Dashboard shows MRR, tenant health, churn risk
6. **Role-aware** — Different platform roles see different default views
7. **v5 terminology** — Package keys, not legacy plans; institute_owner, not admin
8. **Audit trail visible** — Every action shows who did it and when

### 7.2 New Information Architecture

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

### 7.3 Screen 1: Platform Operations Dashboard

**Purpose:** The first screen a platform admin sees. Replaces SuperAdminDashboard-V3.

**Key elements:**

* 3 CTAs at top: Create New Tenant, Assign Package, Invite User
* 4 stat cards: Total Tenants, MRR, Active %, Churn Risk
* Package distribution bar chart
* Recent tenants list (5 most recent)
* Platform health section (security alerts + implementation status)
* Empty state: "No tenants yet. Create your first tenant to get started."

### 7.4 Screen 2: Tenant Setup Wizard (4 Steps)

**Purpose:** Replace the create-tenant modal with a 4-step guided wizard.

**Step 1: Institution Details** — name, slug (auto-generated), discipline, color, domain

**Step 2: Package Selection** — 4 package cards (Free Core $0, Alumni Connect $49, Placements $99, Complete Campus $199) + add-on checkboxes (Alumni Giving, Accreditation, Languages) + billing cycle (monthly/annual/custom) + estimated cost

**Step 3: First Owner Invite** — owner email, owner name, send welcome email, additional team members with role dropdown (institute_owner, tenant_admin, admin, placement_officer)

**Step 4: Review & Create** — full summary (institution details, package, add-ons, billing, owner, team, features enabled) + warning about emails + "Create Tenant" button

**Success State:** "Tenant Created Successfully" + next-steps checklist (owner invited, owner completes onboarding, CSV upload, verify features, go-live checklist) + \[View Tenant\] \[Go to Dashboard\] \[Create Another\]

### 7.5 Screen 3: Tenant List + Detail

**List View:** Search by name, filter by package/status, sort, pagination. Tenant cards show name, package, status, member count, owner, MRR.

**Detail View:** 4 tabs — Overview, Package (with change package button), Members (with invite), Activity (audit trail).

### 7.6 Screen 4: Package Management (Redesigned)

**3 tabs:** Catalog (package cards with feature counts + tenant counts), Entitlements (searchable table with tenant names), Builder (embedded PackageBuilder).

**Redesigned assign modal:** Tenant name search (NOT UUID), package dropdown, billing cycle, add-on checkboxes, feature preview ("X features will be enabled"), confirm button.

### 7.7 Screen 5: Platform Users (Redesigned)

Platform roles dropdown: 5 roles. Tenant roles dropdown: 7 roles. Role descriptions on hover. Tenant association shown per user.

### 7.8 Screen 6: Role-Aware Dashboard Views

| Role | Default View | Key Widgets |
| --- | --- | --- |
| platform_owner | Full dashboard | All metrics + access control |
| platform_admin | Full dashboard (minus access control) | All metrics + tenant management |
| implementation_officer | Implementation queue | Pending implementations, CSV import status, go-live checklists |
| customer_success_manager | Health dashboard | Tenant health scores, churn risk, renewal calendar, QBR scheduler |
| account_manager | Revenue dashboard | MRR/ARR, expansion opportunities, package distribution, billing status |

## 8. Role-Aware Feature Matrix

| Feature | platform_owner | platform_admin | implementation_officer | customer_success_manager | account_manager |
| --- | --- | --- | --- | --- | --- |
| View dashboard | ✓ | ✓ | ✓ | ✓ | ✓ |
| Create tenant | ✓ | ✓ | ✓ | — | — |
| Edit tenant | ✓ | ✓ | ✓ | — | — |
| Suspend tenant | ✓ | ✓ | — | — | — |
| Assign package | ✓ | ✓ | — | — | ✓ |
| Change package | ✓ | ✓ | — | — | ✓ |
| Create package | ✓ | ✓ | — | — | — |
| Invite platform user | ✓ | ✓ | — | — | — |
| Assign platform role | ✓ | — | — | — | — |
| View tenant health | ✓ | ✓ | — | ✓ | — |
| View MRR/ARR | ✓ | ✓ | — | — | ✓ |
| View audit trail | ✓ | ✓ | — | — | — |
| Access control (MFA) | ✓ | — | — | — | — |
| CSV import | ✓ | ✓ | ✓ | — | — |
| Go-live checklist | ✓ | ✓ | ✓ | — | — |

**Full local report:** `apps/reports/b2f-platform-ux-deep-discovery-part2-2026-07-29.md`
