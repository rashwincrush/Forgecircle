# Platform UX Deep Discovery — Part 2: Council Verdict + Ideal Experience Design

**Date:** 2026-07-29
**Council:** `HumanLensUIUXAuditCouncil` (39 personas)
**Lenses applied:** All 19 persona lenses + 41 sub-lenses

---

## 6. HumanLensUIUXAuditCouncil — Consolidated Verdict

### 6.1 Council Decision

**VERDICT: CONDITIONAL GO — rebuild required before v5 launch**

The underlying components (PackageBuilder, FeatureCoverageConsole, Founder Cockpit) are strong individual tools, but the end-to-end platform admin workflow is fragmented across 6 disconnected pages, 3 of which are not in the sidebar. The current experience was built for a technical founder who knows every URL. It will not work for `implementation_officer` staff, `customer_success_manager` staff, or self-serve institutional buyers.

**Conditions for GO:**
1. A unified Tenant + Package Setup Wizard must exist at a sidebar-reachable URL
2. The sidebar must have a top-level "Platform Operations" hub with all 7 platform tools
3. Role selectors must use the v5 7-tenant-role and 5-platform-role lists
4. `create_tenant` and `create_institution` RPCs must accept v5 package keys and seed entitlements
5. The SuperAdminDashboard must show business metrics, not just security alerts
6. The entitlement assignment must use tenant name search, not raw UUIDs

### 6.2 Per-Persona Verdicts

#### Tight Audit Council (12 personas)

| Persona | Verdict | Key Finding |
|---------|---------|-------------|
| **FirstGlanceClarityAuditor** | FAIL | SuperAdminDashboard has no CTA. A first-time platform admin doesn't know where to start. |
| **VisualHierarchyAuditor** | PASS | PackageBuilder has good visual hierarchy. Stat cards on dashboard are clean. |
| **CTAActionClarityAuditor** | FAIL | No "Create Tenant" CTA on the dashboard. No "Assign Package" CTA after tenant creation. |
| **NavigationMemoryAuditor** | FAIL | Tenant Management is not in the sidebar. Platform Users not in sidebar. Package Builder not in sidebar. |
| **FormFrictionAuditor** | FAIL | Entitlement assign requires raw UUID. Tenant create uses legacy plan dropdown. |
| **ErrorStateAuditor** | PARTIAL | RPC errors are caught and toasted. But no field-level validation in create tenant modal. |
| **EmptyStateAuditor** | FAIL | Dashboard says "All systems operational" when there are zero tenants. Misleading. |
| **LoadingStateAuditor** | PASS | Loading spinners and skeletons are present. 8s timeout on dashboard. |
| **MobileTouchAuditor** | NOT TESTED | Platform admin tools are desktop-only by design. Acceptable. |
| **AccessibilityBaselineAuditor** | PARTIAL | Most buttons have aria-labels. Modal focus trapping not verified. |
| **CopyClarityAuditor** | PARTIAL | "Platform-level access control and health" is unclear. Should be "Manage your institutions and packages." |
| **TrustMarkerAuditor** | FAIL | No confirmation before tenant creation. No feature preview before package assignment. No audit trail in UI. |

#### Product Experience Council (25 personas)

| Persona | Verdict | Key Finding |
|---------|---------|-------------|
| **ProductUnderstanding** | FAIL | The screens don't explain the relationship between plan, package, entitlement, and feature. |
| **FirstTimeUserJourney** | FAIL | A new platform admin would not know where to start. No onboarding wizard for platform roles. |
| **DailyOperator** | PARTIAL | PackageBuilder is good for daily use. But tenant management is buried. |
| **OccasionalUser** | FAIL | An implementation_officer who logs in weekly would forget the URLs. No sidebar links. |
| **AdminExperience** | FAIL | No cohesive admin console. Tools are scattered across 6 pages. |
| **StakeholderJourneyMapper** | FAIL | 5 platform roles have different needs but UI treats them all the same. |
| **MobilePWAReality** | N/A | Platform admin is desktop-only. Acceptable. |
| **DashboardIntelligence** | FAIL | Dashboard shows security metrics, not business metrics. No MRR, tenant health, churn risk. |
| **AIAutomationUX** | N/A | No AI features in platform admin surface yet. |
| **TrustSafetyUX** | PARTIAL | MFA + two-person approval for super_admin is good. But no audit trail visible. |
| **SupportReductionUX** | FAIL | The current UX will generate support tickets from implementation_officers who can't find tools. |
| **BuyerDecisionMakerUX** | FAIL | No package comparison view. A buyer can't see what each package includes side-by-side. |
| **AccessibilityInclusion** | PARTIAL | Basic aria-labels present. Modal focus management needs verification. |
| **VisualBrandConsistency** | PASS | Design tokens (CSS variables) are used consistently. |
| **InformationArchitecture** | FAIL | Platform management is buried 3 levels deep. Most tools not in sidebar. |
| **InteractionDesign** | PARTIAL | PackageBuilder drag-and-drop is good. But the rest is forms and tables with no guided interaction. |
| **ContentUX** | PARTIAL | Labels are mostly clear. But "plan" vs "package" terminology is confusing. |
| **DataTableListUX** | FAIL | Entitlements table shows truncated UUIDs. No search, filter, sort, or pagination. |
| **FormInputUX** | FAIL | Create tenant form has no validation. Entitlement form requires UUID. |
| **EmotionalComfort** | PARTIAL | No error anxiety (errors are toasted gracefully). But no success celebration either. |
| **ConversionUXProduct** | N/A | Not a conversion flow. |
| **PerformancePerception** | PASS | 8s timeout on dashboard. Lazy loading on routes. Acceptable. |
| **DesignSystemConsistency** | PASS | CSS variables and component patterns are consistent. |
| **RealLifeContext** | PARTIAL | An implementation_officer in the field would struggle with the hidden URLs. |
| **LifecycleUser** | FAIL | No tenant lifecycle management. No health scores. No renewal tracking. No churn signals. |

#### Adversarial (2 personas)

| Persona | Verdict | Key Finding |
|---------|---------|-------------|
| **UXFrictionHunter** | 8 friction points found | Hidden URLs, raw UUID, legacy plan, no confirmation, no next-step guidance, no search, no filter, no audit trail. |
| **ComplaintBoxOS** | "I'm an implementation officer and I can't find where to create a tenant. I had to ask the founder for the URL. Then I had to go to a different page to assign a package. Then I had to type a UUID. This is not a product, this is a debugging tool." |

### 6.3 Score Summary

| Category | Score | Passing | Failing |
|----------|-------|---------|---------|
| Tight Audit (12) | 5/12 | VisualHierarchy, ErrorState, LoadingState, AccessibilityBaseline, CopyClarity | FirstGlance, CTA, Navigation, FormFriction, EmptyState, TrustMarker |
| Product Experience (25) | 5/25 | MobilePWA, AIAutomation, VisualBrand, PerformancePerception, DesignSystem | 20 others |
| Adversarial (2) | 0/2 | — | UXFrictionHunter, ComplaintBoxOS |
| **Overall** | **10/39** | — | — |

---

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
  ├── Dashboard          (/platform)                    ← NEW: business metrics
  ├── Tenants            (/platform/tenants)            ← NEW: tenant list + detail
  ├── Create Tenant      (/platform/tenants/new)        ← NEW: setup wizard
  ├── Packages           (/platform/packages)           ← MOVED: from /admin/packages
  ├── Package Builder    (/platform/package-builder)    ← MOVED: from /admin/package-builder
  ├── Platform Users     (/platform/users)              ← MOVED: from /admin/platform-users
  ├── Feature Coverage   (/platform/feature-coverage)   ← MOVED: from /admin/feature-coverage
  └── Access Control     (/platform/access-control)     ← MOVED: from /admin/super-admin
```

**Key changes:**
- "Platform Operations" is a new top-level sidebar hub (not buried under Admin)
- All 8 platform tools are in one place
- "Create Tenant" is a dedicated route with a wizard, not a modal
- The old `/founder-cockpit` remains for QA/testing but is no longer the only way to manage tenants

### 7.3 Screen 1: Platform Operations Dashboard (`/platform`)

**Purpose:** The first screen a platform admin sees. Replaces SuperAdminDashboard-V3.

**Layout:**

```
┌─────────────────────────────────────────────────────────────┐
│  Welcome back, Ashwin                                        │
│  Manage your institutions, packages, and platform health.   │
│                                                              │
│  [Create New Tenant]  [Assign Package]  [Invite User]       │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐           │
│  │ Tenants │ │  MRR    │ │ Active  │ │ Churn   │           │
│  │   12    │ │ $4.2k   │ │   10    │ │   2     │           │
│  │ +2 this │ │ +12%    │ │  83%    │ │ Risk    │           │
│  │  month  │ │  MoM    │ │         │ │         │           │
│  └─────────┘ └─────────┘ └─────────┘ └─────────┘           │
├─────────────────────────────────────────────────────────────┤
│  Package Distribution                                       │
│  ┌──────────────────────────────────────────┐               │
│  │ Free Core        ████████ 4              │               │
│  │ Alumni Connect   ██████ 3                │               │
│  │ Placements       ████ 2                  │               │
│  │ Complete Campus  ████ 2                  │               │
│  │ + Add-ons: Alumni Giving (3), Lang (1)   │               │
│  └──────────────────────────────────────────┘               │
├─────────────────────────────────────────────────────────────┤
│  Recent Tenants              [View All →]                   │
│  ┌──────────────────────────────────────────────┐           │
│  │ ● IIT Bombay      Complete Campus   Active    │           │
│  │ ● NIT Trichy      Alumni Connect    Active    │           │
│  │ ● BITS Pilani     Placements        Provision │           │
│  │ ● VIT Vellore     Free Core         Active    │           │
│  └──────────────────────────────────────────────┘           │
├─────────────────────────────────────────────────────────────┤
│  Platform Health                                            │
│  ✓ All systems operational                                  │
│  ⚠ 2 tenants need attention (churn risk)                    │
│  ⓘ 1 implementation in progress (BITS Pilani)               │
└─────────────────────────────────────────────────────────────┘
```

**Design decisions (per lens):**
- **FirstGlanceClarityAuditor:** 3 CTAs at top — Create Tenant, Assign Package, Invite User
- **DashboardIntelligence:** 4 business metrics (tenants, MRR, active %, churn risk)
- **EmptyStateAuditor:** When 0 tenants: "No tenants yet. Create your first tenant to get started." with a CTA button
- **CopyClarityAuditor:** "Manage your institutions, packages, and platform health" — not "access control and health"
- **TrustMarkerAuditor:** Package distribution shows real data, not just "Live"
- **NavigationMemoryAuditor:** "View All →" links to `/platform/tenants`

### 7.4 Screen 2: Tenant Setup Wizard (`/platform/tenants/new`)

**Purpose:** Replace the create-tenant modal with a 4-step guided wizard.

**Step 1: Institution Details**
```
┌─────────────────────────────────────────────────────────────┐
│  Create New Tenant                              Step 1 of 4 │
│  ──────────────────────────────────────────────── ●○○○      │
│                                                              │
│  Institution Name *                                          │
│  [e.g., IIT Bombay                              ]            │
│                                                              │
│  URL Slug *                  (auto-generated from name)      │
│  [iit-bombay                                    ]            │
│  forgecircle.com/iit-bombay                                 │
│                                                              │
│  Discipline *                                               │
│  [Engineering ▼]                                             │
│                                                              │
│  Primary Color              (used for white-label branding)  │
│  [█ #1B4332]                                                │
│                                                              │
│  Custom Domain              (optional)                       │
│  [alumni.iitb.ac.in                             ]            │
│                                                              │
│                              [Cancel]  [Next →]              │
└─────────────────────────────────────────────────────────────┘
```

**Step 2: Package Selection**
```
┌─────────────────────────────────────────────────────────────┐
│  Create New Tenant                              Step 2 of 4 │
│  ──────────────────────────────────────────────── ●●○○      │
│                                                              │
│  Choose a Package                                           │
│                                                              │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌────────┐│
│  │  Free Core  │ │   Alumni    │ │  Placements │ │Complete ││
│  │             │ │   Connect   │ │             │ │ Campus  ││
│  │  $0/mo      │ │  $49/mo     │ │  $99/mo     │ │ $199/mo ││
│  │             │ │             │ │             │ │         ││
│  │  ✓ Directory│ │ ✓ Directory │ │ ✓ Directory │ │ ✓ All   ││
│  │  ✓ Profile  │ │ ✓ Profile   │ │ ✓ Profile   │ │   16    ││
│  │  ✓ Events   │ │ ✓ Events    │ │ ✓ Events    │ │   featu- ││
│  │  (5 feat.)  │ │ ✓ Groups    │ │ ✓ Jobs      │ │   res   ││
│  │             │ │ ✓ Mentorship│ │ ✓ Placements│ │         ││
│  │             │ │ ✓ Messaging │ │ ✓ Mentorship│ │         ││
│  │             │ │ (10 feat.)  │ │ (12 feat.)  │ │         ││
│  │  [Select]   │ │  [Select]   │ │  [Select]   │ │[Select] ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └────────┘│
│                                                              │
│  Add-ons                                                    │
│  ☐ Alumni Giving      (+$29/mo)   "Donation tracking"       │
│  ☐ Accreditation      (+$49/mo)   "NBA/NAAC evidence"       │
│  ☐ Language: Hindi    (+$19/mo)   "Multi-language UI"       │
│  ☐ Language: Spanish  (+$19/mo)   "Multi-language UI"       │
│                                                              │
│  Billing Cycle                                              │
│  ○ Monthly    ● Annual (save 17%)    ○ Custom                │
│                                                              │
│  Estimated: $199/mo × 12 = $2,388/yr                        │
│                                                              │
│                      [← Back]  [Cancel]  [Next →]           │
└─────────────────────────────────────────────────────────────┘
```

**Step 3: First Owner Invite**
```
┌─────────────────────────────────────────────────────────────┐
│  Create New Tenant                              Step 3 of 4 │
│  ──────────────────────────────────────────────── ●●●○      │
│                                                              │
│  Invite the Institution Owner                               │
│                                                              │
│  The first user will be assigned as institute_owner          │
│  with full admin rights over this tenant.                    │
│                                                              │
│  Owner Email *                                              │
│  [alumni.cell@iitb.ac.in                        ]            │
│                                                              │
│  Owner Name (optional)                                      │
│  [Dr. Rajesh Kumar                              ]            │
│                                                              │
│  ☐ Send welcome email with setup instructions               │
│  ☐ Send onboarding checklist (implementation_officer)       │
│                                                              │
│  Additional Team Members (optional)                          │
│  ┌──────────────────────────────┐                           │
│  │ Email              Role       │                           │
│  │ [              ]   [Admin ▼]  │  [+ Add]                  │
│  │ [              ]   [PO   ▼]   │                           │
│  └──────────────────────────────┘                           │
│  Roles: Institute Owner, Tenant Admin, Admin,               │
│         Placement Officer                                    │
│                                                              │
│                      [← Back]  [Cancel]  [Next →]           │
└─────────────────────────────────────────────────────────────┘
```

**Step 4: Review & Create**
```
┌─────────────────────────────────────────────────────────────┐
│  Create New Tenant                              Step 4 of 4 │
│  ──────────────────────────────────────────────── ●●●●      │
│                                                              │
│  Review & Confirm                                           │
│                                                              │
│  ┌──────────────────────────────────────────────┐           │
│  │ Institution:  IIT Bombay                     │           │
│  │ Slug:         iit-bombay                     │           │
│  │ Discipline:   Engineering                    │           │
│  │ Color:        #1B4332                        │           │
│  │ Domain:       alumni.iitb.ac.in              │           │
│  ├──────────────────────────────────────────────┤           │
│  │ Package:      Complete Campus ($199/mo)      │           │
│  │ Add-ons:      Alumni Giving (+$29/mo)        │           │
│  │ Billing:      Annual ($2,736/yr)             │           │
│  ├──────────────────────────────────────────────┤           │
│  │ Owner:        alumni.cell@iitb.ac.in         │           │
│  │ Team:         2 additional members           │           │
│  ├──────────────────────────────────────────────┤           │
│  │ Features enabled:                            │           │
│  │ ✓ Directory ✓ Profile ✓ Events ✓ Groups      │           │
│  │ ✓ Jobs ✓ Placements ✓ Mentorship ✓ Messaging│           │
│  │ ✓ Notifications ✓ Analytics ✓ CSV ✓ Alumni   │           │
│  │   Giving ✓ Accreditation ✓ Languages         │           │
│  └──────────────────────────────────────────────┘           │
│                                                              │
│  ⚠ This will create the tenant and send invitation          │
│    emails. This action can be undone (suspend tenant).      │
│                                                              │
│              [← Back]  [Cancel]  [Create Tenant ✓]          │
└─────────────────────────────────────────────────────────────┘
```

**Success State:**
```
┌─────────────────────────────────────────────────────────────┐
│  ✓ Tenant Created Successfully                              │
│                                                              │
│  IIT Bombay is now provisioned with Complete Campus.        │
│                                                              │
│  What's next:                                               │
│  1. ✓ Owner invited (alumni.cell@iitb.ac.in)                │
│  2. ⬜ Owner completes onboarding wizard                     │
│  3. ⬜ Implementation officer uploads student CSV            │
│  4. ⬜ Verify feature access (check Feature Coverage)        │
│  5. ⬜ Go-live checklist                                     │
│                                                              │
│  [View Tenant]  [Go to Dashboard]  [Create Another]         │
└─────────────────────────────────────────────────────────────┘
```

**Design decisions (per lens):**
- **FormFrictionAuditor:** Slug auto-generates from name. Package cards are visual, not a dropdown. Add-ons are checkboxes with prices.
- **CTAActionClarityAuditor:** Each step has clear Next/Back. Final step says "Create Tenant ✓" not "Submit."
- **TrustMarkerAuditor:** Review step shows exactly what will happen. Warning about emails. "Can be undone" reduces anxiety.
- **EmptyStateAuditor:** Success state has a checklist with next steps, not just a toast.
- **CopyClarityAuditor:** "Institution Owner" not "admin." "Package" not "plan." "Complete Campus" not "enterprise."
- **ProductUnderstanding:** Package cards show feature counts and key features. User understands what they're buying.
- **FirstTimeUserJourney:** 4 steps with progress indicator. Each step is simple. No jargon.
- **AdminExperience:** One wizard replaces 3 pages and 20 steps.

### 7.5 Screen 3: Tenant List + Detail (`/platform/tenants`)

**Purpose:** Replace the buried TenantManagementPanel with a searchable, filterable tenant list.

**List View:**
```
┌─────────────────────────────────────────────────────────────┐
│  Tenants                                    [+ Create New]  │
│                                                              │
│  [Search by name...        ] [Package ▼] [Status ▼] [Sort ▼]│
│                                                              │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ ● IIT Bombay     Complete Campus    Active    142 mem │   │
│  │   Owner: Dr. Rajesh Kumar    MRR: $199/mo            │   │
│  │   [View Detail →]                                    │   │
│  ├──────────────────────────────────────────────────────┤   │
│  │ ● NIT Trichy     Alumni Connect      Active     87 mem│   │
│  │   Owner: Dr. Suresh Nair      MRR: $49/mo            │   │
│  │   [View Detail →]                                    │   │
│  ├──────────────────────────────────────────────────────┤   │
│  │ ● BITS Pilani    Placements          Provision   0 mem│   │
│  │   Owner: (pending invite)     MRR: $0                │   │
│  │   [View Detail →]                                    │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                              │
│  Showing 3 of 12 tenants                    [1] 2  3  →     │
└─────────────────────────────────────────────────────────────┘
```

**Detail View (inline expansion or `/platform/tenants/:id`):**
```
┌─────────────────────────────────────────────────────────────┐
│  IIT Bombay                              [Edit] [Suspend]   │
│  ─────────────────────────────────────                       │
│                                                              │
│  ┌─ Overview ─┬─ Package ─┬─ Members ─┬─ Activity ─┐       │
│                                                              │
│  [Overview Tab]                                             │
│  Status: Active    Created: Jul 15, 2026                    │
│  Slug: iit-bombay   Domain: alumni.iitb.ac.in               │
│  Color: █ #1B4332   Discipline: Engineering                 │
│  Members: 142      Owner: Dr. Rajesh Kumar                  │
│                                                              │
│  [Package Tab]                                              │
│  Current Package: Complete Campus ($199/mo, annual)         │
│  Add-ons: Alumni Giving (+$29/mo)                           │
│  Features enabled: 14 of 16                                 │
│                                                              │
│  [Change Package →]   [Add Add-on →]   [Remove Add-on →]    │
│                                                              │
│  [Members Tab]                                              │
│  ┌──────────────────────────────────────────────┐           │
│  │ Dr. Rajesh Kumar   institute_owner           │           │
│  │ Priya Sharma       tenant_admin              │           │
│  │ Amit Patel         placement_officer         │           │
│  │ [+ Invite Member]                            │           │
│  └──────────────────────────────────────────────┘           │
│                                                              │
│  [Activity Tab]                                             │
│  Jul 29 14:32  Package upgraded to Complete Campus          │
│  Jul 28 10:15  12 members added via CSV import              │
│  Jul 15 09:00  Tenant created by platform_admin             │
└─────────────────────────────────────────────────────────────┘
```

**Design decisions (per lens):**
- **DataTableListUX:** Search, filter by package/status, sort, pagination. Tenant names, not UUIDs.
- **NavigationMemoryAuditor:** Tenant list is in the sidebar under Platform Operations.
- **AdminExperience:** Tabs for Overview, Package, Members, Activity — all in one place.
- **TrustMarkerAuditor:** Activity tab shows audit trail. Suspend requires confirmation.
- **StakeholderJourneyMapper:** Different tabs serve different platform roles (implementation_officer uses Activity, customer_success_manager uses Package).

### 7.6 Screen 4: Package Management (Redesigned `/platform/packages`)

**Purpose:** Merge PackageManagementConsole + PackageBuilder into one cohesive tool.

**Layout:**
```
┌─────────────────────────────────────────────────────────────┐
│  Packages                              [+ Create Package]   │
│                                                              │
│  ┌─ Catalog ─┬─ Entitlements ─┬─ Builder ─┐                │
│                                                              │
│  [Catalog Tab]                                              │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌────────┐│
│  │ Free Core   │ │ Alumni      │ │ Placements  │ │Complete ││
│  │ $0/mo       │ │ Connect     │ │ $99/mo      │ │ Campus  ││
│  │ 5 features  │ │ $49/mo      │ │ 12 features │ │ $199/mo ││
│  │ 4 tenants   │ │ 10 features │ │ 2 tenants   │ │ 2 tena. ││
│  │ [Edit]      │ │ 3 tenants   │ │ [Edit]      │ │ [Edit]  ││
│  │             │ │ [Edit]      │ │             │ │         ││
│  └─────────────┘ └─────────────┘ └─────────────┘ └────────┘│
│                                                              │
│  [Entitlements Tab]                                         │
│  [Search tenant... ] [Package ▼] [Status ▼]                 │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ IIT Bombay    Complete Campus   Active   $199/mo     │   │
│  │ NIT Trichy    Alumni Connect    Active   $49/mo      │   │
│  │ BITS Pilani   Placements        Pending  $99/mo      │   │
│  │                                              [Assign]│   │
│  └──────────────────────────────────────────────────────┘   │
│                                                              │
│  [Assign Modal — REDESIGNED]                                │
│  Tenant: [Search by name...        ▼]  ← NOT UUID           │
│  Package: [Complete Campus         ▼]                       │
│  Billing: ○ Monthly  ● Annual  ○ Custom                     │
│  Add-on:  ☐ Alumni Giving  ☐ Accreditation                  │
│  Preview: 14 features will be enabled                       │
│  [Cancel]  [Assign Package ✓]                               │
│                                                              │
│  [Builder Tab]                                              │
│  (existing PackageBuilder drag-and-drop, embedded here)     │
└─────────────────────────────────────────────────────────────┘
```

**Design decisions (per lens):**
- **InformationArchitecture:** 3 tabs in one page: Catalog, Entitlements, Builder. No more 2 separate tools.
- **FormFrictionAuditor:** Assign modal uses tenant name search, not UUID.
- **TrustMarkerAuditor:** Preview shows how many features will be enabled before assigning.
- **DataTableListUX:** Entitlements table shows tenant names, search, filter.
- **ProductUnderstanding:** Catalog tab shows package cards with feature counts and tenant counts.

### 7.7 Screen 5: Platform Users (Redesigned `/platform/users`)

**Purpose:** Fix role selectors and add missing platform roles.

**Changes:**
- Platform roles dropdown: 5 roles (platform_owner, platform_admin, implementation_officer, customer_success_manager, account_manager)
- Tenant roles dropdown: 7 roles (institute_owner, tenant_admin, admin, placement_officer, alumni, student, employer)
- Add role descriptions on hover/tooltip
- Show which tenant each user is associated with

### 7.8 Screen 6: Platform Operations Dashboard — Role-Aware Views

| Role | Default View | Key Widgets |
|------|-------------|-------------|
| `platform_owner` | Full dashboard | All metrics + access control |
| `platform_admin` | Full dashboard (minus access control) | All metrics + tenant management |
| `implementation_officer` | Implementation queue | Pending implementations, CSV import status, go-live checklists |
| `customer_success_manager` | Health dashboard | Tenant health scores, churn risk, renewal calendar, QBR scheduler |
| `account_manager` | Revenue dashboard | MRR/ARR, expansion opportunities, package distribution, billing status |

---

## 8. Role-Aware Feature Matrix

| Feature | platform_owner | platform_admin | implementation_officer | customer_success_manager | account_manager |
|---------|:-:|:-:|:-:|:-:|:-:|
| View dashboard | ✓ | ✓ | ✓ | ✓ | ✓ |
| Create tenant | ✓ | ✓ | ✓ | — | — |
| Edit tenant | ✓ | ✓ | ✓ | — | — |
| Suspend tenant | ✓ | ✓ | — | — | — |
| Assign package | ✓ | ✓ | — | — | ✓ |
| Change package | ✓ | ✓ | — | — | ✓ |
| Create package | ✓ | ✓ | — | — | — |
| Edit package | ✓ | ✓ | — | — | — |
| Invite platform user | ✓ | ✓ | — | — | — |
| Assign platform role | ✓ | — | — | — | — |
| View tenant health | ✓ | ✓ | — | ✓ | — |
| View MRR/ARR | ✓ | ✓ | — | — | ✓ |
| View audit trail | ✓ | ✓ | — | — | — |
| Access control (MFA) | ✓ | — | — | — | — |
| CSV import | ✓ | ✓ | ✓ | — | — |
| Go-live checklist | ✓ | ✓ | ✓ | — | — |

---

*End of Part 2. Part 3 contains the implementation roadmap with phases, files, RPCs, and tests.*
