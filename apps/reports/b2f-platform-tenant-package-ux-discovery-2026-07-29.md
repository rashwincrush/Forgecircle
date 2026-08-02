# Platform/Tenant/Package UI/UX Discovery

**Date:** 2026-07-29  
**Scope:** Experience of `platform_owner`, `platform_admin`, and `implementation_officer` users when creating tenants and assigning packages. Read-only discovery. Pricing is out of scope.  
**Route source:** `forge-router` (Founder OS DB V1) → `HumanLensUIUXAuditCouncil` with `AdminExperience`, `FirstTimeUserJourney`, `InformationArchitecture`, `ProductUnderstanding` lenses.  
**Artifacts reviewed:**
- `apps/web/src/pages/InstitutionSignupPage.jsx`
- `apps/web/src/pages/InstitutionSetupPage.jsx`
- `apps/web/src/pages/InstitutionAdminPage.jsx`
- `apps/web/src/components/Founder/TenantManagementPanel.jsx`
- `apps/web/src/components/Founder/FounderCockpit.jsx`
- `apps/web/src/components/Admin/PackageManagementConsole.jsx`
- `apps/web/src/components/Admin/PackageBuilder.jsx`
- `apps/web/src/components/Admin/PlatformUserManagement.jsx`
- `apps/web/src/components/Admin/SuperAdminPanel.js`
- `apps/web/src/components/Dashboard/SuperAdminDashboard-V3.jsx`
- `apps/web/src/routes/AdminRoutes.jsx`
- `apps/web/src/routes/DashboardRoutes.jsx`
- `apps/web/src/navigation/sidebarNav.js`
- `apps/web/src/utils/roleRouting.js`
- `supabase/migrations/20260729000000_rpc_gap_closure.sql` (`create_tenant`, `create_institution`)
- `apps/web/src/services/templateService.js`

---

## 1. Executive summary

The current platform-role experience for creating a tenant and giving it the right package is **fragmented, power-user-oriented, and not aligned with the approved Pakka v5 structure**. A platform admin has to know three separate screens and two different data models (`plan` on `tenants` vs `tenant_entitlements` linked to `packages`). There is no guided "create institution → pick package → invite first owner" wizard. The UI still speaks the legacy `starter / growth / enterprise` language while the DB has moved to package/entitlement-driven feature flags.

**Verdict:** The platform tenant/package UX is currently **not intuitive** for a first-time platform admin. It is usable for a technical founder who knows the URLs, but it will break down for `implementation_officer` staff or self-serve institutional buyers.

---

## 2. Who is the user?

| Role | What they need to do | Current first screen after login |
|------|----------------------|----------------------------------|
| `platform_owner` | Create/manage tenants, assign packages, manage platform staff | `/super-admin-dashboard` (sparse stats, no tenant CTA) |
| `platform_admin` | Same as owner, minus access-control approvals | `/super-admin-dashboard` |
| `implementation_officer` | Set up a new college, onboard first admin, verify package features | `/admin-dashboard` (no tenant/package tooling) |

Routing: <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roleRouting.js" lines="88-97" />

---

## 3. Current flows

### 3.1 Self-serve institutional signup (non-platform user)

**Path:** `/institution/signup` → `/institution/setup` → `/admin/institution`

1. User fills: name, slug, discipline, primary color, optional domain. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/pages/InstitutionSignupPage.jsx" lines="21-86" />
2. `create_institution` RPC creates the tenant with `plan = 'starter'` and makes the caller `admin`. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/migrations/20260729000000_rpc_gap_closure.sql" lines="3350-3391" />
3. Setup wizard asks for discipline template, branding, and invites. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/pages/InstitutionSetupPage.jsx" lines="189-212" />
4. Dashboard shows `plan: starter` pill and member/invite counts. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/pages/InstitutionAdminPage.jsx" lines="81-90" />

**What is missing:**
- No package/plan selection during signup.
- First member is `admin`, not `institute_owner`.
- No `tenant_entitlements` row is created; the tenant is on the legacy `plan` column only.
- No free-core vs paid choice; everyone lands on `starter`.

### 3.2 Platform admin creates a tenant manually

**Path:** `/founder-cockpit` → scroll to **Tenant Management** → click **Create New Tenant** → fill modal → save

1. `FounderCockpit` is the only place with `TenantManagementPanel`. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Founder/FounderCockpit.jsx" lines="402-405" />
2. Create modal asks for slug, name, **Plan** (`starter`/`growth`/`enterprise`), primary color, domain, active toggle. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Founder/TenantManagementPanel.jsx" lines="128-196" />
3. `create_tenant` RPC only accepts those three legacy plans. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/migrations/20260729000000_rpc_gap_closure.sql" lines="3983-3986" />
4. After creation the admin can add members by email, but only from the legacy `TENANT_ROLE_OPTIONS` list (`viewer`, `member`, `coordinator`, `admin`). <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Founder/TenantManagementPanel.jsx" lines="240-324" />

**What is missing:**
- No link from the main sidebar to this flow. A platform admin must know `/founder-cockpit`.
- No package selection; only a legacy `plan` field.
- No "invite institute owner" step.
- No entitlement provisioning.

### 3.3 Assigning a package to a tenant

**Path:** `/admin/packages` → **Tenant Entitlements** tab → **Assign Entitlement** → type tenant UUID, pick package, set billing, check add-on

1. Package list is shown with price and feature mapping. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PackageManagementConsole.jsx" lines="292-419" />
2. Entitlements tab shows a table. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PackageManagementConsole.jsx" lines="425-503" />
3. Assign modal requires the admin to paste/type a raw tenant UUID, select a package from a dropdown, choose `monthly/annual/custom`, and a checkbox for add-on. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PackageManagementConsole.jsx" lines="555-632" />

**What is missing:**
- No tenant search/name picker; raw UUID is error-prone.
- No "is this an add-on or base package?" guidance.
- No preview of what features the tenant will get.
- No connection to the tenant creation flow.

### 3.4 Creating/editing packages

**Path:** `/admin/packages` (view list) or `/admin/package-builder` (drag-and-drop builder)

- Package Management Console lists packages and allows adding/removing features from a hardcoded dropdown of 5 feature keys. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PackageManagementConsole.jsx" lines="385-405" />
- Package Builder is a full drag-and-drop feature catalog with pricing and dependency validation. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/PackageBuilder.jsx" lines="45-335" />

**What is missing:**
- Two different tools for the same concept.
- Package Builder does not surface the Pakka v5 package names (`free_core`, `alumni_connect`, `placements`, `complete_campus`).
- Package Management Console add-feature dropdown is not driven by `feature_catalog`.

---

## 4. Navigation discoverability

| Screen | Sidebar link? | Route | How a platform admin finds it |
|--------|--------------|-------|-------------------------------|
| Super admin dashboard | Yes (Home) | `/super-admin-dashboard` | Auto-redirect after login |
| Founder Cockpit (tenant mgmt) | **No** | `/founder-cockpit` | Must know URL |
| Platform Users | Yes (Platform Owner → *no, it's not in sidebar*) | `/admin/platform-users` | Must know URL or find via System Dashboard in cockpit |
| Packages | Yes | `/admin/packages` | Sidebar: Platform Owner → Packages |
| Package Builder | **No** | `/admin/package-builder` | Must know URL or navigate from Packages console |
| Feature Coverage | Yes | `/admin/feature-coverage` | Sidebar: Platform Owner → Feature Coverage |
| Access Control | Yes | `/admin/super-admin` | Sidebar: Platform Owner → Access Control |

Sidebar config: <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/navigation/sidebarNav.js" lines="300-317" />

**Key finding:** The most important platform task — **creating a tenant** — is not in the sidebar. It is buried in the Founder Cockpit, which itself is not linked from anywhere except by direct URL.

---

## 5. Data model mismatch

The UI is currently straddling two generations of the product model:

| Concept | Legacy UI | Pakka v5 | Problem |
|---------|-----------|----------|---------|
| Package/plan | `tenants.plan` = `starter\|growth\|enterprise` | `tenant_entitlements.package_id` linked to `packages.package_key` (`free_core`, `alumni_connect`, `placements`, `complete_campus` + add-ons) | A tenant can have a `plan` and no entitlement, or vice versa. |
| First user role | `admin` | `institute_owner` | Self-serve creates an `admin`, not the accountable owner. |
| Role labels | `viewer`, `coordinator`, `member`, `admin` | `institute_owner`, `tenant_admin`, `admin`, `placement_officer`, `alumni`, `student`, `employer` | Tenant member modal shows legacy/ambiguous options. |
| Add-ons | checkbox `is_addon` | dedicated package rows (`alumni_giving_addon`, `accreditation_addon`, `lang_*_addon`) | No clear add-on UX; every entitlement is just a package. |

---

## 6. Intuitiveness scorecard

| Task | Ease (1-5) | Notes |
|------|------------|-------|
| Create a tenant as platform admin | 2/5 | Hidden in Founder Cockpit; no sidebar link; legacy plan dropdown. |
| Assign the right package to that tenant | 2/5 | Raw UUID, no tenant search, no feature preview, no add-on guidance. |
| Invite the first institute owner | 2/5 | Add-member modal has wrong role list and no "set as default owner" step. |
| Understand what a tenant can actually use | 3/5 | "Effective Features" tab is useful but requires clicking into Package Management. |
| Build a new package | 4/5 | Package Builder is polished and dependency-aware. |
| Upgrade/downgrade a tenant | 1/5 | Revoke + re-assign only; no change-package flow. |
| Self-serve signup for an institution | 4/5 | Clean wizard, but silently locks the tenant to `starter` and the user to `admin`. |

---

## 7. Gaps vs Pakka v5

1. **Free Core is invisible.** The self-serve flow does not offer `free_core`; it defaults to `starter`. There is no free/trial package selection.
2. **No package-aware tenant creation.** The create-tenant modal should ask: "Which package?" (Free Core / Alumni Connect / Placements / Complete Campus) and which add-ons, not just legacy `plan`.
3. **No `institute_owner` provisioning.** The first user of a tenant should be `institute_owner`, with an option to invite `tenant_admin`/`admin`/`placement_officer` during setup.
4. **No package upgrade wizard.** A platform admin should be able to open a tenant and change its package in one action.
5. **Navigation is incomplete.** `/founder-cockpit` must be reachable from the sidebar; tenant management should be a top-level platform hub.
6. **Role selectors are stale.** `TenantManagementPanel` and `PlatformUserManagement` still show `viewer/coordinator/member/super_admin` instead of the 7 v5 tenant roles.
7. **Feature gating is bypassed.** `TIER_GATES` is empty, so plan/package selection may not actually change what users see. <ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/hooks/useFeatureFlag.js" lines="14-19" />

---

## 8. What will break if v5 is launched as-is

- `create_tenant` rejects `free_core`/`alumni_connect`/`placements`/`complete_campus`.
- `create_institution` always sets `plan = 'starter'` and never creates `tenant_entitlements`.
- The create/edit tenant modal shows `starter/growth/enterprise`, contradicting the v5 package names.
- The assign-entitlement modal requires the admin to know a tenant UUID and package key.
- Self-serve users cannot select a package, so they cannot self-serve into `Alumni Connect` or `Placements`.

---

## 9. Persona/council verdict

| Lens | Verdict |
|------|---------|
| **AdminExperience** | Not acceptable for platform operations. Too many URLs, too much raw data, no guided flow. |
| **FirstTimeUserJourney** | A new platform admin would not know where to start. `/super-admin-dashboard` has no CTA for tenant creation. |
| **InformationArchitecture** | Platform capabilities are split across `/founder-cockpit`, `/admin/packages`, `/admin/package-builder`, `/admin/platform-users`. No unifying hub. |
| **ProductUnderstanding** | The screens do not explain the relationship between plan, package, entitlement, and feature. |
| **HumanLensUIUXAuditCouncil** | **Conditional go.** The underlying components (Package Builder, Effective Features, Founder Cockpit) are strong, but the end-to-end tenant/package workflow must be rebuilt before launch. |

---

## 10. Recommendations (P0 → P2)

### P0 — Fix before v5 launch

1. **Create a single "Tenant + Package" setup wizard** at `/admin/tenants/new` (or `/founder-cockpit/tenants/new`) with steps:
   - Institution details (name, slug, discipline, branding)
   - Package selection (Free Core / Alumni Connect / Placements / Complete Campus + add-ons)
   - First owner invite (email → `institute_owner`)
   - Review + create
2. **Replace the legacy `plan` dropdown** in `TenantManagementPanel` with a package selector driven by `packages.package_key` and a multi-select add-on picker.
3. **Update `create_tenant` / `create_institution` RPCs** to accept v5 package keys and seed `tenant_entitlements` for the selected package.
4. **Add a "Tenant Entitlements" inline panel** inside `TenantManagementPanel` so the admin can view/change packages without leaving the tenant context.
5. **Add Tenant Management to the sidebar** under a top-level "Platform" hub: Tenants, Packages, Feature Coverage, Platform Users, Access Control.

### P1 — Strongly recommended

6. **Fix role selectors** in `TenantManagementPanel` and `PlatformUserManagement` to use the 7 v5 tenant roles and 3 platform roles.
7. **Add tenant search to the Assign Entitlement modal** instead of raw UUID.
8. **Show a package feature preview** before assigning, so the admin knows what the tenant gets.
9. **Merge Package Management Console and Package Builder** or at least add a "Create package" button in the console and an "Edit package" path in the builder.

### P2 — Polish

10. **Add package-aware empty states** in the super-admin dashboard (e.g., "You have X tenants on Free Core, Y on Complete Campus").
11. **Add a self-serve package chooser** during `/institution/signup` so institutions can start on Free Core or request a paid package.
12. **Restore `TIER_GATES` or replace with package-based feature enforcement** so package selection actually changes the product experience.

---

## 11. Files to change (implementation map)

| File | Change |
|------|--------|
| `apps/web/src/navigation/sidebarNav.js` | Add "Platform" hub with Tenants, Packages, Package Builder, Platform Users, Access Control. |
| `apps/web/src/components/Founder/TenantManagementPanel.jsx` | Replace `plan` dropdown with package picker; add inline entitlement editor; update role options. |
| `apps/web/src/pages/InstitutionSignupPage.jsx` | Add package selection step for self-serve. |
| `apps/web/src/pages/InstitutionSetupPage.jsx` | Invite first owner as `institute_owner` and seed package entitlements. |
| `apps/web/src/components/Admin/PackageManagementConsole.jsx` | Add tenant search in assign modal; drive add-feature dropdown from `feature_catalog`; merge builder or link it. |
| `apps/web/src/components/Admin/PlatformUserManagement.jsx` | Use v5 platform and tenant role options. |
| `supabase/migrations/...` | Update `create_tenant`, `create_institution`, `update_tenant` to accept v5 package keys and manage `tenant_entitlements`. |
| `apps/web/src/components/Admin/PackageBuilder.jsx` | Add v5 package presets and default feature mappings. |
| `apps/web/src/components/Dashboard/SuperAdminDashboard-V3.jsx` | Add CTAs: Create Tenant, Manage Packages, View Entitlements. |

---

## 12. Bottom line

**The platform admin experience today is a set of powerful but disconnected internals.** It was built for a founder who knows every URL and every RPC. To make `implementation_officer` a real role and to allow self-serve institutional signups, the tenant/package flow needs to become a single, guided, package-aware workflow with the v5 names and roles wired end-to-end.
