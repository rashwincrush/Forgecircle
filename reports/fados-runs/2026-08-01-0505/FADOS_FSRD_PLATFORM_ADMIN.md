# Full-Spectrum Role Drill (FSRD) — `platform_admin`

**Run:** `reports/fados-runs/2026-08-01-0505/`  
**Role:** `platform_admin` (ForgeCircle)  
**Method:** DB catalog + code + live browser evidence + unit-test verification  
**Mode:** Discovery / read-only

---

## 1. Canonical Role Definition

| Attribute | Value | Evidence |
|-----------|-------|----------|
| `role_catalog.id` | `d645d5a4-55a9-4f8f-964d-d61ec66dfde3` | `public.role_catalog` |
| `name` | `platform_admin` | `public.role_catalog` |
| `display_name` | `Platform Admin` | `public.role_catalog` |
| `description` | Platform-wide administration — manages tenants, packages, entitlements | `public.role_catalog` |
| `layer` | `platform` | `public.role_catalog` |
| `is_platform_role` | `true` | `public.role_catalog` |
| `is_tenant_role` | `false` | `public.role_catalog` |
| `priority` | `20` | `public.role_catalog` |
| Active platform memberships | `12` | `public.platform_memberships` |

## 2. Permission Surface

`platform_admin` is granted **13** canonical permissions (all platform-scoped except `profile.settings.access` and `notifications.access`):

```
notifications.access
platform.email.send
platform.email.send_templated
platform.entitlements.manage
platform.packages.manage
platform.security.alert
platform.settings.manage
platform.smtp.configure
platform.storage.backup
platform.support.access
platform.tenants.manage
platform.users.invite
profile.settings.access
```

**Key gaps vs. `platform_owner`:**
- `platform_admin` is **missing** `platform.roleplay.swap` (Founder Cockpit / QA tool)
- `platform_admin` has `platform.security.alert` (Access Control visible), unlike CSM/AM/IO

**Implication:** `platform_admin` is a true platform operator, but the codebase sometimes treats it as a tenant admin due to stale `user_metadata.role` values and legacy home-path logic.

## 3. UI Routes & Navigation

### Platform hub (`/platform/*`)
Declared in `apps/web/src/routes/AdminRoutes.jsx`:

| Path | Component | `requiredPermission` | `AdminGate`? | Notes |
|------|-----------|---------------------|--------------|-------|
| `/platform` | `PlatformDashboard` | `platform.tenants.manage` | YES | Home for platform admin |
| `/platform/health` | `PlatformHealthDashboard` | `platform.tenants.manage` | YES | |
| `/platform/tenants` | `TenantListPage` | `platform.tenants.manage` | YES | |
| `/platform/tenants/:id` | `TenantDetailPage` | `platform.tenants.manage` | YES | |
| `/platform/tenants/new` | `TenantSetupWizard` | `platform.tenants.manage` | YES | |
| `/platform/packages` | `PlatformPackagesPage` | `platform.packages.manage` | YES | |
| `/platform/template-studio` | `TemplateStudio` | `platform.tenants.manage` | YES | |
| `/platform/users` | `PlatformUsersPage` | `platform.users.invite` | YES | |
| `/platform/feature-coverage` | `FeatureCoverageConsole` | `platform.packages.manage` | YES | |
| `/platform/access-control` | `SuperAdminPanel` | `platform.security.alert` | YES | `superAdminOnly` sidebar flag |
| `/founder-cockpit` | `FounderCockpit` | `platform.roleplay.swap` | NO | Platform owner only |

### Sidebar (`apps/web/src/navigation/sidebarNav.js`)
- Group `Platform Operations` has `platformOnly: true`.
- Items are gated by `isPlatformLevelUser(permissions)` (`platform.tenants.manage`, `platform.users.invite`, `platform.packages.manage`).
- `Access Control` item has `superAdminOnly: true` but `canPerformSuperAdminActions` is satisfied by `platform.tenants.manage` OR `platform.users.invite` — both granted to `platform_admin`, so the item is visible.

## 4. Role Lifecycle Findings

### FSRD-001 — `AdminGate` blocks platform-level users from `/platform/*` (P0)
`AdminGate` only checks `AuthContext.isAdmin`, which equals `isAdminLevelUser(canonicalPermissions)` (`admin.console.access` or `tenant.members.manage`).

- `platform_admin` does **not** have `admin.console.access` or `tenant.members.manage`.
- Therefore `isAdmin === false` and `AdminGate` redirects platform admins to `/`.
- But the sidebar renders `/platform` because `isPlatformLevelUser` is true.
- **Result:** a pure `platform_admin` cannot open the Platform Operations hub, even though the nav is shown.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminGate.js" lines="1-20" />  
<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js" lines="1100-1104" />

### FSRD-002 — Post-login redirect uses stale `user_metadata.role` instead of canonical role (P0/P1)
`Login.js` derives the post-login home path from `data.user?.user_metadata?.role`, then falls back to `role` from `useAuth`.

- The canonical test account has `platform_roles: [{ role: 'platform_admin' }]` but `user_metadata.role` appears to be `admin`.
- The live inspector logged in as a user with a platform role and was redirected to `/admin-dashboard` (`tenant admin home`) instead of `/platform`.
- `getRoleHomePath('platform_admin')` correctly returns `/platform`, so the redirect source is not the canonical role but the legacy metadata.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/Login.js" lines="135-139" />  
<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roleRouting.js" lines="85-93" />

### FSRD-003 — `roles.test.js` is stale and fails on 4 assertions (P1)
`cd apps/web && npx jest src/utils/__tests__/roles.test.js` fails:

| Failing assertion | Stale expectation | Current canonical code |
|-------------------|-------------------|------------------------|
| `isSuperAdmin('institute_owner')` | `true` | `false` (RC-2 fix, 2026-08-02) |
| `getRoleHomePath('platform_owner')` | `/super-admin-dashboard` | `/platform` |
| `getRoleHomePath('platform_admin')` | `/super-admin-dashboard` | `/platform` |
| `getRoleHomePath('institute_owner')` | `/super-admin-dashboard` | `/admin-dashboard` |
| `canAccessAdminConsole(superAdminCtx)` | `true` | `false` (platform roles do not pass admin console gate) |
| `isAdminLevelUser(superAdminCtx)` | `true` | `false` (same) |

These failures show that the role-identity/capability split was implemented but the unit tests were not updated, creating a silent regression risk.

<ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/__tests__/roles.test.js" />

### FSRD-004 — `get_current_user_flags` returns tenant role, not platform role, for hybrid users (P2)
The live inspector showed the test user has `platform_roles: [{ role: 'platform_admin' }]` and `tenant_roles: [{ role: 'admin' }]`, but `get_current_user_flags` returned `role: 'admin'`. This causes UI labels and header quick actions to render the tenant admin identity while the user is actually a platform admin.

## 5. Permission/Feature Cross-Check

| Capability | Required permission | `platform_admin` has it? | Notes |
|------------|---------------------|--------------------------|-------|
| View Platform Dashboard | `platform.tenants.manage` | YES | Route blocked by `AdminGate` for pure platform admin |
| Invite platform users | `platform.users.invite` | YES | Route `/platform/users` rendered via `PlatformUsersPage` |
| Manage packages | `platform.packages.manage` | YES | Route `/platform/packages` |
| Access Control | `platform.security.alert` | YES | Sidebar `superAdminOnly`; `platform_admin` can see it |
| Founder Cockpit | `platform.roleplay.swap` | NO | Correctly platform_owner-only |
| Data upload/download | `data.upload` / `data.download` | NO | Listed as missing in walkthrough intro |
| Manage Placement | `placement_drives.manage` | NO | Walkthrough intro marks as missing |
| Manage Tenant Members | `tenant.members.manage` | NO | Correctly out of scope for pure platform admin |

## 6. Data/Seed Anomalies

- The `V2_PLATFORM_ADMIN_EMAIL` canonical test account is configured as a **hybrid** user (both `platform_admin` and `tenant` `admin`). This masks the `AdminGate` bug in manual demos because `admin.console.access` satisfies the gate.
- A pure `platform_admin` (no tenant role) would be denied by `AdminGate` and would be an unusable account in the current build.

---

## Rollback Notes

- Any fix to `AdminGate` or `Login.js` should be verified against `roles.test.js` (which must first be updated).
- Do not modify `public.role_catalog` or `public.role_permissions` without a migration; permissions are the SSOT and are referenced by RLS and route gates.
