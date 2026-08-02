# Platform UX Deep Discovery — Part 3: Implementation Roadmap

**Date:** 2026-07-29
**Scope:** Phased implementation plan for the ideal platform admin experience
**Council:** `HumanLensUIUXAuditCouncil` (39 personas)
**Related reports:** Part 1 (discovery), Part 2 (design)

---

## 9. Implementation Phases

### Phase 0: Foundation Fixes (P0 — must do before v5 launch)

**Goal:** Fix the data model and role labels so the UI can be built on top.

**Duration estimate:** 2-3 focused sessions

#### 0.1 Database — Update RPCs to accept v5 package keys

| RPC | Current | Required |
|-----|---------|----------|
| `create_tenant` | Accepts `plan` (starter/growth/enterprise) | Accept `package_key` (free_core/alumni_connect/placements/complete_campus) + `addon_keys[]` + `billing_cycle` + `owner_email` |
| `create_institution` | Sets `plan='starter'`, makes caller `admin` | Accept `package_key`, make caller `institute_owner`, seed `tenant_entitlements` |
| `update_tenant` | Updates `plan` | Accept `package_key` change, update `tenant_entitlements` |

**New RPC needed:** `provision_tenant_with_package`
- Input: slug, display_name, discipline, primary_color, domain, package_key, addon_keys[], billing_cycle, owner_email, team_members[]
- Creates tenant
- Creates `tenant_entitlements` for base package + add-ons
- Invites owner as `institute_owner`
- Invites team members with specified roles
- Returns tenant_id + entitlement_ids + invitation_status

**Files to change:**
- `supabase/migrations/YYYYMMDD_HHMMSS_provision_tenant_with_package.sql` (NEW)
- `supabase/migrations/YYYYMMDD_HHMMSS_update_create_tenant_for_v5.sql` (NEW)
- `supabase/migrations/YYYYMMDD_HHMMSS_update_create_institution_for_v5.sql` (NEW)
- `supabase/applied_migrations_log.sql` (append)

#### 0.2 Frontend — Fix role labels

**File:** `apps/web/src/utils/roleLabels.js`

```javascript
// BEFORE (current — has 6 eliminated roles)
export const TENANT_ROLES = [
  'viewer', 'student', 'alumni', 'employer', 'recruiter', 'mentor',
  'faculty', 'staff', 'moderator', 'placement_officer', 'admin',
  'tenant_admin', 'institute_owner',
];
export const PLATFORM_ROLES = ['platform_owner', 'platform_admin', 'implementation_officer'];

// AFTER (v5 — 7 tenant roles, 5 platform roles)
export const TENANT_ROLES = [
  'institute_owner', 'tenant_admin', 'admin', 'placement_officer',
  'alumni', 'student', 'employer',
];
export const PLATFORM_ROLES = [
  'platform_owner', 'platform_admin', 'implementation_officer',
  'customer_success_manager', 'account_manager',
];
```

**Files to change:**
- `apps/web/src/utils/roleLabels.js` (update arrays)
- `apps/web/src/components/Admin/PlatformUserManagement.jsx` (update PLATFORM_ROLES and TENANT_ROLES constants)
- `apps/web/src/components/Founder/TenantManagementPanel.jsx` (update role dropdown in add member modal)

#### 0.3 Frontend — Add Platform Operations hub to sidebar

**File:** `apps/web/src/navigation/sidebarNav.js`

Add a new top-level group BEFORE the admin hubs:

```javascript
// ─── PLATFORM OPERATIONS (super-admin-only, top-level hub) ───
{
  id: 'platform-operations',
  label: 'Platform',
  icon: BuildingOffice2Icon,
  adminOnly: true,
  superAdminOnly: true,
  items: [
    { path: '/platform', label: 'Dashboard', icon: ChartBarIcon, permission: 'manage_settings', testId: 'nav-platform-dashboard', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    { path: '/platform/tenants', label: 'Tenants', icon: BuildingOffice2Icon, permission: 'manage_settings', testId: 'nav-platform-tenants', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    { path: '/platform/packages', label: 'Packages', icon: CubeIcon, permission: 'manage_settings', testId: 'nav-platform-packages', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    { path: '/platform/users', label: 'Platform Users', icon: UsersIcon, permission: 'manage_settings', testId: 'nav-platform-users', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    { path: '/platform/feature-coverage', label: 'Feature Coverage', icon: CheckBadgeIcon, permission: 'manage_settings', testId: 'nav-platform-feature-coverage', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    { path: '/platform/access-control', label: 'Access Control', icon: KeyIcon, permission: 'manage_settings', testId: 'nav-platform-access-control', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true, danger: true },
  ],
},
```

**Note:** Keep the old Hub 7 (`admin-platform-owner`) as a redirect to `/platform` for backward compatibility, then remove it in Phase 2.

**Files to change:**
- `apps/web/src/navigation/sidebarNav.js` (add platform-operations group)
- `apps/web/src/hooks/useSidebarNavigation.js` (no change needed — filterNavGroups already handles superAdminOnly)

#### 0.4 Frontend — Add platform routes

**File:** `apps/web/src/routes/AdminRoutes.jsx`

Add new routes (keep old ones as redirects):

```jsx
{/* Platform Operations — new unified hub */}
{isEnabled('admin_console_enabled') && (
  <>
    <Route path="/platform" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><PlatformDashboard /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/tenants" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><TenantListPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/tenants/new" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><TenantSetupWizard /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/tenants/:id" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><TenantDetailPage /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/packages" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><PackageManagementRedesigned /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/users" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><PlatformUserManagementRedesigned /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/feature-coverage" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><FeatureCoverageConsole /></ErrorBoundary></AdminGate></ProtectedRoute>} />
    <Route path="/platform/access-control" element={<ProtectedRoute requiredPermission="platform.tenants.manage"><AdminGate><ErrorBoundary><SuperAdminPanel /></ErrorBoundary></AdminGate></ProtectedRoute>} />
  </>
)}
```

**Files to change:**
- `apps/web/src/routes/AdminRoutes.jsx` (add platform routes)

---

### Phase 1: Platform Operations Dashboard (P0)

**Goal:** Replace SuperAdminDashboard-V3 with a business metrics dashboard.

**New file:** `apps/web/src/components/Platform/PlatformDashboard.jsx`

**Key features:**
1. 3 CTAs at top: Create New Tenant, Assign Package, Invite User
2. 4 stat cards: Total Tenants, MRR, Active %, Churn Risk
3. Package distribution bar chart
4. Recent tenants list (5 most recent)
5. Platform health section (security alerts + implementation status)
6. Empty state: "No tenants yet. Create your first tenant."

**New RPC needed:** `get_platform_dashboard_summary`
- Returns: tenant_count, mrr_cents, active_count, churn_risk_count, package_distribution[], recent_tenants[], security_alerts, pending_implementations

**Files to create:**
- `apps/web/src/components/Platform/PlatformDashboard.jsx` (NEW)
- `apps/web/src/components/Platform/PlatformDashboard.css` (NEW)
- `apps/web/src/api/platform.js` (NEW — `getPlatformDashboardSummary`)

**Files to change:**
- `apps/web/src/utils/roleRouting.js` (update `getRoleHomePath` for platform roles → `/platform`)
- `supabase/migrations/YYYYMMDD_HHMMSS_platform_dashboard_summary_rpc.sql` (NEW)

**Tests:**
- `apps/web/src/components/Platform/__tests__/PlatformDashboard.test.jsx` (NEW)

---

### Phase 2: Tenant Setup Wizard (P0)

**Goal:** Replace the create-tenant modal with a 4-step guided wizard.

**New file:** `apps/web/src/components/Platform/TenantSetupWizard.jsx`

**4 steps:**
1. Institution Details (name, slug, discipline, color, domain)
2. Package Selection (4 package cards + add-on checkboxes + billing cycle)
3. First Owner Invite (email, name, team members)
4. Review & Create (summary + confirmation + create)

**New API function:** `provisionTenantWithPackage`
- Calls `provision_tenant_with_package` RPC
- Returns tenant_id + entitlement_ids + invitation_status

**New sub-components:**
- `apps/web/src/components/Platform/wizard/Step1InstitutionDetails.jsx` (NEW)
- `apps/web/src/components/Platform/wizard/Step2PackageSelection.jsx` (NEW)
- `apps/web/src/components/Platform/wizard/Step3OwnerInvite.jsx` (NEW)
- `apps/web/src/components/Platform/wizard/Step4ReviewCreate.jsx` (NEW)
- `apps/web/src/components/Platform/wizard/WizardSuccess.jsx` (NEW)

**Files to create:**
- `apps/web/src/components/Platform/TenantSetupWizard.jsx` (NEW)
- `apps/web/src/components/Platform/wizard/*.jsx` (5 NEW files)
- `apps/web/src/components/Platform/PackageCard.jsx` (NEW — reusable package card)
- `apps/web/src/components/Platform/AddOnPicker.jsx` (NEW — reusable add-on checkbox list)

**Files to change:**
- `apps/web/src/api/tenants.js` (add `provisionTenantWithPackage`)
- `apps/web/src/api/platform.js` (add `getPackages` with feature counts, `getAddOns`)

**Tests:**
- `apps/web/src/components/Platform/__tests__/TenantSetupWizard.test.jsx` (NEW)
- `apps/web/src/components/Platform/wizard/__tests__/Step2PackageSelection.test.jsx` (NEW)

---

### Phase 3: Tenant List + Detail (P1)

**Goal:** Replace buried TenantManagementPanel with a searchable tenant list + detail page.

**New files:**
- `apps/web/src/components/Platform/TenantListPage.jsx` (NEW)
- `apps/web/src/components/Platform/TenantDetailPage.jsx` (NEW)
- `apps/web/src/components/Platform/TenantSearchBar.jsx` (NEW)
- `apps/web/src/components/Platform/TenantCard.jsx` (NEW)

**Tenant Detail tabs:**
- Overview (status, slug, domain, color, discipline, member count, owner)
- Package (current package, add-ons, features enabled, change package button)
- Members (list + invite + remove)
- Activity (audit trail)

**New RPC needed:** `get_tenant_detail`
- Returns: tenant info + current entitlements + members + recent activity

**New RPC needed:** `change_tenant_package`
- Input: tenant_id, new_package_key, new_addon_keys[], billing_cycle
- Updates `tenant_entitlements` (revoke old, grant new)
- Returns updated entitlements

**Files to change:**
- `apps/web/src/api/tenants.js` (add `getTenantDetail`, `changeTenantPackage`)

**Tests:**
- `apps/web/src/components/Platform/__tests__/TenantListPage.test.jsx` (NEW)
- `apps/web/src/components/Platform/__tests__/TenantDetailPage.test.jsx` (NEW)

---

### Phase 4: Package Management Redesign (P1)

**Goal:** Merge PackageManagementConsole + PackageBuilder into one tool with tenant name search.

**New file:** `apps/web/src/components/Platform/PackageManagementRedesigned.jsx`

**3 tabs:**
1. Catalog (package cards with feature counts + tenant counts + edit button)
2. Entitlements (searchable table with tenant names + redesigned assign modal)
3. Builder (embed existing PackageBuilder)

**Redesigned assign modal:**
- Tenant: searchable dropdown (NOT UUID)
- Package: dropdown
- Billing: monthly/annual/custom
- Add-ons: checkboxes
- Preview: "X features will be enabled"
- Confirm button

**Files to change:**
- `apps/web/src/components/Admin/PackageManagementConsole.jsx` (mark as deprecated, redirect to `/platform/packages`)
- `apps/web/src/api/tenants.js` (add `searchTenants` for the dropdown)

**Tests:**
- `apps/web/src/components/Platform/__tests__/PackageManagementRedesigned.test.jsx` (NEW)

---

### Phase 5: Platform Users Redesign (P1)

**Goal:** Fix role selectors and add missing platform roles.

**File to change:** `apps/web/src/components/Admin/PlatformUserManagement.jsx`

**Changes:**
- Import `PLATFORM_ROLES` and `TENANT_ROLES` from `roleLabels.js` (instead of hardcoding)
- Add role descriptions as tooltips
- Show tenant association for each user
- Add `customer_success_manager` and `account_manager` to platform role dropdown

**Tests:**
- Update existing tests in `tests_archive/apps/web/src/components/Admin/__tests__/`

---

### Phase 6: Role-Aware Dashboard Views (P2)

**Goal:** Show different default views for different platform roles.

**File to change:** `apps/web/src/components/Platform/PlatformDashboard.jsx`

**Changes:**
- Check `getEffectivePlatformRole()` from `roleRouting.js`
- `platform_owner`: full dashboard + access control widget
- `platform_admin`: full dashboard (minus access control)
- `implementation_officer`: implementation queue + CSV import status + go-live checklists
- `customer_success_manager`: health dashboard + churn risk + renewal calendar
- `account_manager`: revenue dashboard + MRR/ARR + expansion opportunities

**New sub-components:**
- `apps/web/src/components/Platform/widgets/ImplementationQueue.jsx` (NEW)
- `apps/web/src/components/Platform/widgets/TenantHealthWidget.jsx` (NEW)
- `apps/web/src/components/Platform/widgets/RevenueWidget.jsx` (NEW)

---

### Phase 7: Cleanup + Redirects (P2)

**Goal:** Remove deprecated routes and components.

**Changes:**
- Remove Hub 7 (`admin-platform-owner`) from sidebar
- Add redirects: `/admin/packages` → `/platform/packages`, `/admin/super-admin` → `/platform/access-control`, etc.
- Mark `FounderCockpit` as QA-only (remove TenantManagementPanel from it)
- Mark `PackageManagementConsole` as deprecated
- Update `personas.config.js` SYSTEM_PANELS to point to `/platform/*` routes
- Update `roleRouting.js` to remove `super_admin` legacy mapping (keep for backward compat but prefer canonical roles)

---

## 10. Complete File Map

### New Files (22)

| File | Phase | Purpose |
|------|-------|---------|
| `apps/web/src/components/Platform/PlatformDashboard.jsx` | 1 | Business metrics dashboard |
| `apps/web/src/components/Platform/PlatformDashboard.css` | 1 | Dashboard styles |
| `apps/web/src/api/platform.js` | 1 | Platform API calls |
| `apps/web/src/components/Platform/TenantSetupWizard.jsx` | 2 | 4-step tenant creation wizard |
| `apps/web/src/components/Platform/wizard/Step1InstitutionDetails.jsx` | 2 | Wizard step 1 |
| `apps/web/src/components/Platform/wizard/Step2PackageSelection.jsx` | 2 | Wizard step 2 |
| `apps/web/src/components/Platform/wizard/Step3OwnerInvite.jsx` | 2 | Wizard step 3 |
| `apps/web/src/components/Platform/wizard/Step4ReviewCreate.jsx` | 2 | Wizard step 4 |
| `apps/web/src/components/Platform/wizard/WizardSuccess.jsx` | 2 | Post-creation success state |
| `apps/web/src/components/Platform/PackageCard.jsx` | 2 | Reusable package card component |
| `apps/web/src/components/Platform/AddOnPicker.jsx` | 2 | Reusable add-on checkbox list |
| `apps/web/src/components/Platform/TenantListPage.jsx` | 3 | Searchable tenant list |
| `apps/web/src/components/Platform/TenantDetailPage.jsx` | 3 | Tenant detail with tabs |
| `apps/web/src/components/Platform/TenantSearchBar.jsx` | 3 | Reusable tenant search |
| `apps/web/src/components/Platform/TenantCard.jsx` | 3 | Reusable tenant card |
| `apps/web/src/components/Platform/PackageManagementRedesigned.jsx` | 4 | Merged package management |
| `apps/web/src/components/Platform/widgets/ImplementationQueue.jsx` | 6 | Implementation_officer view |
| `apps/web/src/components/Platform/widgets/TenantHealthWidget.jsx` | 6 | CSM view |
| `apps/web/src/components/Platform/widgets/RevenueWidget.jsx` | 6 | Account manager view |
| `supabase/migrations/..._provision_tenant_with_package.sql` | 0 | New RPC |
| `supabase/migrations/..._update_create_tenant_for_v5.sql` | 0 | Update RPC |
| `supabase/migrations/..._update_create_institution_for_v5.sql` | 0 | Update RPC |

### Files to Change (12)

| File | Phase | Change |
|------|-------|--------|
| `apps/web/src/utils/roleLabels.js` | 0 | Update TENANT_ROLES (7) and PLATFORM_ROLES (5) |
| `apps/web/src/navigation/sidebarNav.js` | 0 | Add Platform Operations hub |
| `apps/web/src/routes/AdminRoutes.jsx` | 0 | Add /platform/* routes |
| `apps/web/src/utils/roleRouting.js` | 1 | Platform roles → /platform |
| `apps/web/src/api/tenants.js` | 2,3 | Add provisionTenantWithPackage, getTenantDetail, changeTenantPackage, searchTenants |
| `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 5 | Import roles from roleLabels, add missing roles |
| `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 7 | Mark as deprecated, redirect to /platform/tenants |
| `apps/web/src/components/Admin/PackageManagementConsole.jsx` | 7 | Mark as deprecated, redirect to /platform/packages |
| `apps/web/src/components/Founder/personas.config.js` | 7 | Update SYSTEM_PANELS routes |
| `apps/web/src/components/Dashboard/SuperAdminDashboard-V3.jsx` | 7 | Redirect to /platform |
| `supabase/applied_migrations_log.sql` | 0 | Append migration log |
| `apps/web/src/components/Platform/PlatformDashboard.jsx` | 6 | Add role-aware views |

### New Tests (7)

| File | Phase |
|------|-------|
| `apps/web/src/components/Platform/__tests__/PlatformDashboard.test.jsx` | 1 |
| `apps/web/src/components/Platform/__tests__/TenantSetupWizard.test.jsx` | 2 |
| `apps/web/src/components/Platform/wizard/__tests__/Step2PackageSelection.test.jsx` | 2 |
| `apps/web/src/components/Platform/__tests__/TenantListPage.test.jsx` | 3 |
| `apps/web/src/components/Platform/__tests__/TenantDetailPage.test.jsx` | 3 |
| `apps/web/src/components/Platform/__tests__/PackageManagementRedesigned.test.jsx` | 4 |
| `apps/web/src/api/__tests__/platform.test.js` | 1 |

---

## 11. New RPCs Summary

| RPC | Phase | Purpose |
|-----|-------|---------|
| `provision_tenant_with_package` | 0 | Create tenant + assign package + invite owner in one call |
| `update_create_tenant_for_v5` | 0 | Update create_tenant to accept package_key |
| `update_create_institution_for_v5` | 0 | Update create_institution to accept package_key + make institute_owner |
| `get_platform_dashboard_summary` | 1 | Business metrics for platform dashboard |
| `get_tenant_detail` | 3 | Full tenant detail with entitlements + members + activity |
| `change_tenant_package` | 3 | Upgrade/downgrade tenant package |
| `search_tenants` | 4 | Search tenants by name for dropdowns |

---

## 12. Before/After Comparison

| Metric | Before (current) | After (target) |
|--------|-----------------|----------------|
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

---

## 13. Verification Plan

### Per-Phase Verification

| Phase | Verification |
|-------|-------------|
| 0 | `pnpm lint` + `pnpm build` + `pnpm test` + `db_health_check.sql` |
| 1 | Dashboard renders with 0 tenants (empty state) + with 12 tenants (populated) |
| 2 | Wizard completes end-to-end: creates tenant + entitlements + invites owner |
| 3 | Tenant list search works + detail page shows all 4 tabs |
| 4 | Assign modal uses tenant name search + feature preview shows correct count |
| 5 | Platform role dropdown shows 5 roles + tenant role dropdown shows 7 roles |
| 6 | Each platform role sees their default view |
| 7 | Old routes redirect correctly + no broken links |

### Council Re-Audit

After Phase 4, re-run `HumanLensUIUXAuditCouncil` with the same 39 personas to verify:
- FirstGlanceClarityAuditor: Dashboard has CTAs → PASS
- NavigationMemoryAuditor: All tools in sidebar → PASS
- FormFrictionAuditor: No raw UUIDs → PASS
- EmptyStateAuditor: Dashboard empty state is helpful → PASS
- TrustMarkerAuditor: Review step + audit trail → PASS
- AdminExperience: One cohesive hub → PASS
- InformationArchitecture: Top-level Platform hub → PASS
- DashboardIntelligence: Business metrics → PASS
- DataTableListUX: Searchable tenant list → PASS
- StakeholderJourneyMapper: Role-aware views → PASS

**Target: 30/39 personas PASS (up from 10/39)**

---

## 14. Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| `provision_tenant_with_package` RPC is complex | Medium | High | Build incrementally: first update `create_tenant`, then add entitlement seeding, then add owner invite |
| Role label change breaks existing code | Medium | Medium | Search for all imports of `TENANT_ROLES` and `PLATFORM_ROLES` before changing |
| Sidebar restructure confuses existing users | Low | Low | Keep old routes as redirects for 2 weeks |
| Package cards show wrong feature counts | Low | Medium | Drive from `feature_catalog` table, not hardcoded |
| Dashboard RPC is slow with 50+ tenants | Low | Medium | Add `LIMIT 5` to recent tenants + cache package distribution |

---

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

---

## 16. Council Final Statement

> **HumanLensUIUXAuditCouncil verdict:**
>
> The current platform admin experience is a collection of powerful internal tools that were never assembled into a product. The individual components (PackageBuilder, FeatureCoverageConsole, SuperAdminPanel) are well-built, but the end-to-end workflow is broken for anyone who doesn't know every URL.
>
> The proposed redesign — a unified Platform Operations hub with a guided tenant setup wizard, business metrics dashboard, and searchable tenant management — addresses every P0 and P1 finding from all 39 council personas.
>
> **Conditional GO: Proceed with Phases 0-2 before v5 launch. Phases 3-5 before scaling to 50+ tenants. Phases 6-7 before handing off to non-founder staff.**

---

*End of Part 3. This completes the deep discovery and implementation plan.*

**Reports:**
- Part 1: `apps/reports/b2f-platform-ux-deep-discovery-part1-2026-07-29.md`
- Part 2: `apps/reports/b2f-platform-ux-deep-discovery-part2-2026-07-29.md`
- Part 3: `apps/reports/b2f-platform-ux-deep-discovery-part3-2026-07-29.md`
