---
id: 6160594
title: Part 3: Implementation Roadmap
parent_id: 6094923
---

# Part 3: Implementation Roadmap

**Date:** 29 July 2026  
**Scope:** Phased implementation plan for the ideal platform admin experience  
**Council:** HumanLensUIUXAuditCouncil (39 personas)

## 9. Implementation Phases

### Phase 0: Foundation Fixes (P0 — must do before v5 launch)

**Goal:** Fix the data model and role labels so the UI can be built on top.

#### 0.1 Database — Update RPCs to accept v5 package keys

| RPC | Current | Required |
| --- | --- | --- |
| create_tenant | Accepts plan (starter/growth/enterprise) | Accept package_key + addon_keys\[\] + billing_cycle + owner_email |
| create_institution | Sets plan='starter', makes caller 'admin' | Accept package_key, make caller 'institute_owner', seed tenant_entitlements |
| update_tenant | Updates plan | Accept package_key change, update tenant_entitlements |

**New RPC needed:** `provision_tenant_with_package`

* Input: slug, display_name, discipline, primary_color, domain, package_key, addon_keys\[\], billing_cycle, owner_email, team_members\[\]
* Creates tenant + tenant_entitlements + invites owner as institute_owner + invites team members
* Returns tenant_id + entitlement_ids + invitation_status

#### 0.2 Frontend — Fix role labels

**File:** `apps/web/src/utils/roleLabels.js`

| Array | Before (current) | After (v5) |
| --- | --- | --- |
| TENANT_ROLES | 13 roles (incl. 6 eliminated: viewer, recruiter, mentor, faculty, staff, moderator) | 7 roles: institute_owner, tenant_admin, admin, placement_officer, alumni, student, employer |
| PLATFORM_ROLES | 3 roles (missing 2) | 5 roles: platform_owner, platform_admin, implementation_officer, customer_success_manager, account_manager |

#### 0.3 Frontend — Add Platform Operations hub to sidebar

**File:** `apps/web/src/navigation/sidebarNav.js`

Add a new top-level group with 8 items: Dashboard, Tenants, Create Tenant, Packages, Platform Users, Feature Coverage, Access Control.

#### 0.4 Frontend — Add platform routes

**File:** `apps/web/src/routes/AdminRoutes.jsx`

Add `/platform/*` routes (keep old ones as redirects).

### Phase 1: Platform Operations Dashboard (P0)

**Goal:** Replace SuperAdminDashboard-V3 with a business metrics dashboard.

**New file:** `apps/web/src/components/Platform/PlatformDashboard.jsx`

**Key features:**

* 3 CTAs at top: Create New Tenant, Assign Package, Invite User
* 4 stat cards: Total Tenants, MRR, Active %, Churn Risk
* Package distribution bar chart
* Recent tenants list (5 most recent)
* Platform health section
* Empty state: "No tenants yet. Create your first tenant."

**New RPC:** `get_platform_dashboard_summary`

### Phase 2: Tenant Setup Wizard (P0)

**Goal:** Replace the create-tenant modal with a 4-step guided wizard.

**New file:** `apps/web/src/components/Platform/TenantSetupWizard.jsx`

**4 steps:**

1. Institution Details (name, slug, discipline, color, domain)
2. Package Selection (4 package cards + add-on checkboxes + billing cycle)
3. First Owner Invite (email, name, team members)
4. Review & Create (summary + confirmation + create)

**New sub-components:** Step1InstitutionDetails, Step2PackageSelection, Step3OwnerInvite, Step4ReviewCreate, WizardSuccess, PackageCard, AddOnPicker

**New API:** `provisionTenantWithPackage`

### Phase 3: Tenant List + Detail (P1)

**Goal:** Replace buried TenantManagementPanel with a searchable tenant list + detail page.

**New files:** TenantListPage, TenantDetailPage, TenantSearchBar, TenantCard

**Tenant Detail tabs:** Overview, Package (with change package), Members (with invite), Activity (audit trail)

**New RPCs:** `get_tenant_detail`, `change_tenant_package`

### Phase 4: Package Management Redesign (P1)

**Goal:** Merge PackageManagementConsole + PackageBuilder into one tool with tenant name search.

**New file:** `apps/web/src/components/Platform/PackageManagementRedesigned.jsx`

**3 tabs:** Catalog, Entitlements, Builder

**Redesigned assign modal:** Tenant name search (NOT UUID), package dropdown, billing, add-ons, feature preview, confirm

### Phase 5: Platform Users Redesign (P1)

**Goal:** Fix role selectors and add missing platform roles.

**File:** `apps/web/src/components/Admin/PlatformUserManagement.jsx`

Import PLATFORM_ROLES and TENANT_ROLES from roleLabels.js. Add role descriptions as tooltips. Show tenant association.

### Phase 6: Role-Aware Dashboard Views (P2)

**Goal:** Show different default views for different platform roles.

**New sub-components:** ImplementationQueue, TenantHealthWidget, RevenueWidget

| Role | Default View |
| --- | --- |
| platform_owner | Full dashboard + access control |
| platform_admin | Full dashboard (minus access control) |
| implementation_officer | Implementation queue + CSV import + go-live checklists |
| customer_success_manager | Health dashboard + churn risk + renewal calendar |
| account_manager | Revenue dashboard + MRR/ARR + expansion opportunities |

### Phase 7: Cleanup + Redirects (P2)

**Goal:** Remove deprecated routes and components.

* Remove Hub 7 from sidebar
* Add redirects: /admin/packages → /platform/packages, etc.
* Mark FounderCockpit as QA-only
* Mark PackageManagementConsole as deprecated
* Update personas.config.js SYSTEM_PANELS

## 10. Complete File Map

### New Files (22)

| File | Phase | Purpose |
| --- | --- | --- |
| apps/web/src/components/Platform/PlatformDashboard.jsx | 1 | Business metrics dashboard |
| apps/web/src/components/Platform/PlatformDashboard.css | 1 | Dashboard styles |
| apps/web/src/api/platform.js | 1 | Platform API calls |
| apps/web/src/components/Platform/TenantSetupWizard.jsx | 2 | 4-step tenant creation wizard |
| apps/web/src/components/Platform/wizard/Step1InstitutionDetails.jsx | 2 | Wizard step 1 |
| apps/web/src/components/Platform/wizard/Step2PackageSelection.jsx | 2 | Wizard step 2 |
| apps/web/src/components/Platform/wizard/Step3OwnerInvite.jsx | 2 | Wizard step 3 |
| apps/web/src/components/Platform/wizard/Step4ReviewCreate.jsx | 2 | Wizard step 4 |
| apps/web/src/components/Platform/wizard/WizardSuccess.jsx | 2 | Post-creation success state |
| apps/web/src/components/Platform/PackageCard.jsx | 2 | Reusable package card |
| apps/web/src/components/Platform/AddOnPicker.jsx | 2 | Reusable add-on checkbox list |
| apps/web/src/components/Platform/TenantListPage.jsx | 3 | Searchable tenant list |
| apps/web/src/components/Platform/TenantDetailPage.jsx | 3 | Tenant detail with tabs |
| apps/web/src/components/Platform/TenantSearchBar.jsx | 3 | Reusable tenant search |
| apps/web/src/components/Platform/TenantCard.jsx | 3 | Reusable tenant card |
| apps/web/src/components/Platform/PackageManagementRedesigned.jsx | 4 | Merged package management |
| apps/web/src/components/Platform/widgets/ImplementationQueue.jsx | 6 | Implementation_officer view |
| apps/web/src/components/Platform/widgets/TenantHealthWidget.jsx | 6 | CSM view |
| apps/web/src/components/Platform/widgets/RevenueWidget.jsx | 6 | Account manager view |
| supabase/migrations/...\_provision_tenant_with_package.sql | 0 | New RPC |
| supabase/migrations/...\_update_create_tenant_for_v5.sql | 0 | Update RPC |
| supabase/migrations/...\_update_create_institution_for_v5.sql | 0 | Update RPC |

### Files to Change (12)

| File | Phase | Change |
| --- | --- | --- |
| apps/web/src/utils/roleLabels.js | 0 | Update TENANT_ROLES (7) and PLATFORM_ROLES (5) |
| apps/web/src/navigation/sidebarNav.js | 0 | Add Platform Operations hub |
| apps/web/src/routes/AdminRoutes.jsx | 0 | Add /platform/\* routes |
| apps/web/src/utils/roleRouting.js | 1 | Platform roles → /platform |
| apps/web/src/api/tenants.js | 2,3 | Add provisionTenantWithPackage, getTenantDetail, changeTenantPackage, searchTenants |
| apps/web/src/components/Admin/PlatformUserManagement.jsx | 5 | Import roles from roleLabels, add missing roles |
| apps/web/src/components/Founder/TenantManagementPanel.jsx | 7 | Mark as deprecated, redirect to /platform/tenants |
| apps/web/src/components/Admin/PackageManagementConsole.jsx | 7 | Mark as deprecated, redirect to /platform/packages |
| apps/web/src/components/Founder/personas.config.js | 7 | Update SYSTEM_PANELS routes |
| apps/web/src/components/Dashboard/SuperAdminDashboard-V3.jsx | 7 | Redirect to /platform |
| supabase/applied_migrations_log.sql | 0 | Append migration log |
| apps/web/src/components/Platform/PlatformDashboard.jsx | 6 | Add role-aware views |

### New Tests (7)

| File | Phase |
| --- | --- |
| apps/web/src/components/Platform/\__tests_\_/PlatformDashboard.test.jsx | 1 |
| apps/web/src/components/Platform/\__tests_\_/TenantSetupWizard.test.jsx | 2 |
| apps/web/src/components/Platform/wizard/\__tests_\_/Step2PackageSelection.test.jsx | 2 |
| apps/web/src/components/Platform/\__tests_\_/TenantListPage.test.jsx | 3 |
| apps/web/src/components/Platform/\__tests_\_/TenantDetailPage.test.jsx | 3 |
| apps/web/src/components/Platform/\__tests_\_/PackageManagementRedesigned.test.jsx | 4 |
| apps/web/src/api/\__tests_\_/platform.test.js | 1 |

## 11. New RPCs Summary

| RPC | Phase | Purpose |
| --- | --- | --- |
| provision_tenant_with_package | 0 | Create tenant + assign package + invite owner in one call |
| update_create_tenant_for_v5 | 0 | Update create_tenant to accept package_key |
| update_create_institution_for_v5 | 0 | Update create_institution to accept package_key + make institute_owner |
| get_platform_dashboard_summary | 1 | Business metrics for platform dashboard |
| get_tenant_detail | 3 | Full tenant detail with entitlements + members + activity |
| change_tenant_package | 3 | Upgrade/downgrade tenant package |
| search_tenants | 4 | Search tenants by name for dropdowns |

## 12. Before/After Comparison

| Metric | Before (current) | After (target) |
| --- | --- | --- |
| Steps to create tenant + assign package | 20 steps across 3 pages | 4 steps in 1 wizard |
| Tools in sidebar | 4 of 7 | 8 of 8 |
| Platform roles in UI | 3 of 5 | 5 of 5 |
| Tenant roles in UI | 4 (stale) + 6 (eliminated) | 7 (v5 canonical) |
| Entitlement assign input | Raw UUID | Tenant name search |
| Dashboard metrics | 3 (security only) | 4+ (business + security) |
| Package feature preview | None | Before assignment |
| Audit trail in UI | None | Activity tab per tenant |
| Tenant lifecycle | None | Status + health + churn risk |
| Role-aware views | None | 5 role-specific dashboards |
| Council score | 10/39 | Target: 30+/39 |

## 13. Verification Plan

| Phase | Verification |
| --- | --- |
| 0 | pnpm lint + pnpm build + pnpm test + db_health_check.sql |
| 1 | Dashboard renders with 0 tenants (empty state) + with 12 tenants (populated) |
| 2 | Wizard completes end-to-end: creates tenant + entitlements + invites owner |
| 3 | Tenant list search works + detail page shows all 4 tabs |
| 4 | Assign modal uses tenant name search + feature preview shows correct count |
| 5 | Platform role dropdown shows 5 roles + tenant role dropdown shows 7 roles |
| 6 | Each platform role sees their default view |
| 7 | Old routes redirect correctly + no broken links |

## 14. Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| provision_tenant_with_package RPC is complex | Medium | High | Build incrementally: first update create_tenant, then add entitlement seeding, then add owner invite |
| Role label change breaks existing code | Medium | Medium | Search for all imports of TENANT_ROLES and PLATFORM_ROLES before changing |
| Sidebar restructure confuses existing users | Low | Low | Keep old routes as redirects for 2 weeks |
| Package cards show wrong feature counts | Low | Medium | Drive from feature_catalog table, not hardcoded |
| Dashboard RPC is slow with 50+ tenants | Low | Medium | Add LIMIT 5 to recent tenants + cache package distribution |

## 15. Priority Order

```
Phase 0 (Foundation)     ████ P0 — must do first
Phase 1 (Dashboard)      ████ P0 — first thing users see
Phase 2 (Wizard)         ████ P0 — core workflow
Phase 3 (Tenant List)    ███  P1 — replaces buried panel
Phase 4 (Packages)       ███  P1 — fixes UUID problem
Phase 5 (Platform Users) ██   P1 — fixes role selectors
Phase 6 (Role-Aware)     ██   P2 — polish for scale
Phase 7 (Cleanup)        █    P2 — remove deprecated code
```

**Minimum viable v5 launch:** Phases 0-2 (foundation + dashboard + wizard)  
**Recommended v5 launch:** Phases 0-5 (adds tenant list + packages + users)  
**Full platform operations:** Phases 0-7 (adds role-aware views + cleanup)

## 16. Council Final Statement

**HumanLensUIUXAuditCouncil verdict:**

The current platform admin experience is a collection of powerful internal tools that were never assembled into a product. The individual components (PackageBuilder, FeatureCoverageConsole, SuperAdminPanel) are well-built, but the end-to-end workflow is broken for anyone who doesn't know every URL.

The proposed redesign — a unified Platform Operations hub with a guided tenant setup wizard, business metrics dashboard, and searchable tenant management — addresses every P0 and P1 finding from all 39 council personas.

**Conditional GO: Proceed with Phases 0-2 before v5 launch. Phases 3-5 before scaling to 50+ tenants. Phases 6-7 before handing off to non-founder staff.**

**Full local report:** `apps/reports/b2f-platform-ux-deep-discovery-part3-2026-07-29.md`
