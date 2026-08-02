# Deep FSRD — `platform_admin` (Remote MCP + Code Audit)

**Run:** `reports/fados-runs/2026-08-01-0505/`  
**Data source:** ForgeCircle remote Supabase (via ForgeCircle MCP `execute_sql`)  
**Method:** Direct function inspection, `get_app_context` / `get_my_permissions` calls with `SET request.jwt.claims`, `db_health_check.sql`, component code audit  
**Mode:** Discovery / read-only

---

## 1. Environment Correction

The canonical test account in `apps/web/.env.e2e.local` (`V2_PLATFORM_ADMIN_EMAIL`) does **not** exist in the remote Supabase project.

```
SELECT COUNT(*) FROM public.profiles WHERE email LIKE '%@forgecircle.test';
-- result: 0
```

Therefore a **live production browser walkthrough is not possible** without creating a remote test account or receiving remote credentials.

I instead:
- Reconfigured the local Vite dev server to point to the remote Supabase via a temporary run-folder config (`vite.remote.config.js`).
- Confirmed the login fails with `invalid_credentials` because the test account is local-only.
- Ran the deep role-lifecycle analysis via the **ForgeCircle MCP** on the remote database.

The previous local-only walkthrough that returned `PGRST202` / `42703` errors was caused by the **local Supabase schema being stale**, not production defects.

## 2. Remote DB Health — PASS

Ran `supabase/scripts/db_health_check.sql` (core checks) via `execute_sql` against the remote project:

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| auth_rls_initplan | 0 | 0 | PASS |
| multiple_permissive | 0 | 0 | PASS |
| no_primary_key | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| is_admin_like_uses_canonical_perms | 1 | 1 | PASS |
| get_app_context_uses_entitlements | 1 | 1 | PASS |
| can_access_feature_uses_canonical | 1 | 1 | PASS |
| can_assign_tenant_role_exists | 1 | 1 | PASS |
| can_manage_platform_role_exists | 1 | 1 | PASS |
| legacy_tables_exist | 0 | 0 | PASS |

The production schema is healthy and the canonical V2/V3 authz functions exist.

## 3. `get_app_context` / `get_my_permissions` Shape Mismatch (P0)

### What the remote functions return

Remote `get_app_context()` returns a **single-string** V2 shape:

```json
{
  "authenticated": true,
  "user_id": "...",
  "platform_role": "platform_admin",
  "tenant_id": null,
  "tenant_name": null,
  "tenant_status": null,
  "tenant_role": null,
  "permissions": [...],
  "entitlements": [...],
  "entitlement_version": 0,
  "is_platform_admin": true,
  "is_platform_owner": false
}
```

Remote `get_my_permissions()` returns:

```json
{
  "permissions": [...],
  "tenant_role": null,
  "platform_role": "platform_admin",
  "is_platform_admin": true,
  "is_platform_owner": false
}
```

### What the frontend expects

`apps/web/src/utils/roleRouting.js` and `apps/web/src/contexts/AuthContext.js` expect a V3 shape with **arrays** and `active_tenant_id`:

```js
// roleRouting.js
const list = appContext?.platform_roles;  // expects Array
const list = appContext?.tenant_roles;    // expects Array
const active = list.find((m) => m.is_active && activeTenantId && m.tenant_id === activeTenantId);

// AuthContext.js
const role = getEffectiveRole(appContext, appContext.active_tenant_id);
const tenantRole = getEffectiveTenantRole(appContext, appContext?.active_tenant_id);
const platformRole = getEffectivePlatformRole(appContext);
```

### Impact

| Consumer | Failure mode |
|----------|--------------|
| `getEffectivePlatformRole()` | `appContext.platform_roles` is `undefined` → returns `null` |
| `getEffectiveTenantRole()` | `appContext.tenant_roles` is `undefined` and `active_tenant_id` is `undefined` (actual field is `tenant_id`) → returns `null` |
| `AuthContext.platformRole` | `null` |
| `AuthContext.tenantRole` | `null` |
| `getUserRole()` | **Falls back** to `appContext.platform_role \|\| appContext.tenant_role`, so it returns `'platform_admin'`. This masks the bug for routing but breaks label logic. |
| `PlatformDashboard` | Uses `platformRole` → falls back to `ROLE_LABELS[null] || (isSuperAdmin ? 'Super Admin' : ...)`; labels `platform_admin` as **"Super Admin"**. |
| `PlatformDashboard` | `userName` is fine, but the role label and CTA gating rely on `hasPermission`, which is also wrong (see next finding). |
| Tenant sidebar gating | `hasTenantRole = !!(appContext?.tenant_role && appContext.tenant_role !== 'student')` uses the string `tenant_role`, so it works. |

**Conclusion:** The frontend and the V2 backend have a structural mismatch on the authorization context. Either the backend must return `platform_roles`/`tenant_roles` arrays and `active_tenant_id`, or the frontend must be updated to consume `platform_role`/`tenant_role`/`tenant_id`.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roleRouting.js" lines="22-67" />  
<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js" lines="991-1086" />

## 4. `get_my_permissions` Over-Authorizes `platform_admin` and `platform_owner` (P0)

### Evidence

`get_my_permissions()` function body for `platform_admin`:

```sql
IF v_platform_role = 'platform_admin' THEN
  SELECT jsonb_agg(DISTINCT name) INTO v_permissions
  FROM permission_catalog WHERE is_platform_level = true;
  RETURN ...;
END IF;
```

`get_app_context()` uses `get_my_permissions(v_tenant_id)->'permissions'`, so it has the same defect.

### What the `role_catalog` actually assigns

`platform_admin` role has **13** permissions:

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

`platform_owner` role has **14** permissions (adds `platform.roleplay.swap`).

### What `get_my_permissions` returns

For a remote pure `platform_admin` user:

```json
[
  "platform.email.send",
  "platform.email.send_templated",
  "platform.entitlements.manage",
  "platform.impersonation.start",
  "platform.packages.manage",
  "platform.roleplay.swap",
  "platform.security.alert",
  "platform.settings.manage",
  "platform.smtp.configure",
  "platform.storage.backup",
  "platform.support.access",
  "platform.tenants.manage",
  "platform.users.invite"
]
```

It includes:
- `platform.impersonation.start` — not in `platform_admin` role
- `platform.roleplay.swap` — **owner-only** per `role_catalog`

For a remote `platform_owner` user, `get_my_permissions` returns **all 67 `permission_catalog` rows**, including many tenant-level permissions (`admin.console.access`, `tenant.members.manage`, etc.) that are **not** assigned to `platform_owner` in `role_catalog`.

### Impact

- Client-side route gates (`ProtectedRoute`, sidebar, `AdminGate`) see an inflated permission list.
- `platform_admin` can pass the `/founder-cockpit` gate (`platform.roleplay.swap`) and the impersonation gate (`platform.impersonation.start`).
- `platform_owner` receives the `admin.console.access` permission in the frontend, masking the `AdminGate` bug for owners, while a pure `platform_admin` (without tenant perms) is still blocked by `AdminGate`.
- The frontend `isSuperAdmin` / `isAdmin` flags are computed from `canonicalPermissions`, which are now fabrications, not the role's true permission set.

**Fix direction:** `get_my_permissions` must respect `role_permissions` for platform roles exactly as it (mostly) does for tenant roles.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js" lines="265-296" />

## 5. `get_current_user_flags` Still Uses `profiles.primary_role` (P2)

```sql
SELECT p.id, p.primary_role::text as role, ...
FROM profiles p WHERE p.id = auth.uid();
```

The `profiles.primary_role` column is a **legacy/constituent** display field, not the canonical membership role. For a `platform_admin` user it can return `admin` or `alumni`, causing the header/user menu to show the wrong role label. This was already observed in the local live run (`role: "admin"` while the canonical role was `platform_admin`).

## 6. `AdminGate` + Post-Login Redirect Still Broken (P0)

These code-level defects survive the remote analysis:

- `AdminGate` checks `isAdminLevelUser(canonicalPermissions)` (`admin.console.access` / `tenant.members.manage`). A pure `platform_admin` has neither, so `/platform/*` redirects to `/`.
- `Login.js` uses `data.user?.user_metadata?.role` for the post-login redirect, which is stale/legacy. The user we tested locally has `user_metadata.role = 'admin'`, so a `platform_admin` lands on `/admin-dashboard`.

Because of the `get_my_permissions` over-authorization, a `platform_owner` or hybrid `platform_admin`+`tenant_admin` may pass `AdminGate` and the redirect may appear to work, but a **pure** `platform_admin` is broken.

## 7. `roles.test.js` Still Stale (P1)

`npx jest src/utils/__tests__/roles.test.js` fails on:
- `isSuperAdmin('institute_owner')`
- `getRoleHomePath('platform_owner')`
- `getRoleHomePath('platform_admin')`
- `getRoleHomePath('institute_owner')`
- `canAccessAdminConsole(superAdminCtx)`
- `isAdminLevelUser(superAdminCtx)`

These now conflict with the V3 canonical role split (`RC-1` / `RC-2`). The tests must be rewritten to match the canonical code.

## 8. `PlatformUsersPage` / `SuperAdminPanel` Use Legacy Super-Admin Roles (P1)

- `PlatformUsersPage` displays and assigns canonical platform roles (`platform_admin`, `platform_owner`, etc.) via `assign_platform_role` RPC.
- `SuperAdminPanel` (Access Control, `/platform/access-control`) still treats roles as `super_admin` / `admin`:
  - `const newRole = makeSuperAdmin ? 'super_admin' : 'admin';`
  - Uses `requestSuperAdminChange` / `approveSuperAdminChange` RPCs with legacy role names.
  - Uses `isSuperAdminRole(admin.role)` to decide if a user is super admin.

These legacy role names (`super_admin`, `admin`) are not in `public.role_catalog`, so the Access Control panel will likely fail or apply the wrong role changes.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/SuperAdminPanel.js" lines="70-85" />  
<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Platform/PlatformUsersPage.jsx" lines="26-45" />

## 9. UI/UX Issues Confirmed in Code

- `PlatformDashboard` lacks `document.title` update.
- `TenantListPage` title is set, but `/platform/tenants/new` and `/platform/health` use generic or wrong titles.
- Axe-core "Some page content is not contained by landmarks" is a platform-shell layout issue.
- `getRoleHomePath` for `platform_admin` returns `/platform` correctly, but `Login.js` does not use `getUserRole()`.

## 10. Inherited `platform_owner` Audit Debt

The `platform_owner` multi-audit found 373 issues across the shared platform components (`PlatformDashboard`, `TenantListPage`, `TenantDetailPage`, `TenantSetupWizard`, `TemplateStudio`, `PlatformPackagesPage`, `PlatformUsersPage`). These same defects apply to the `platform_admin` platform pages because they consume the same components.

## 11. Fix Priority (Updated)

| Priority | Item | Evidence |
|----------|------|----------|
| **P0** | `get_my_permissions` over-authorizes platform roles | Remote `execute_sql` return shows `platform_admin` with `platform.roleplay.swap` and `platform.impersonation.start` |
| **P0** | `get_app_context` / frontend shape mismatch | Function returns `platform_role` string; frontend expects `platform_roles` array and `active_tenant_id` |
| **P0** | `AdminGate` blocks pure `platform_admin` | Code only checks `admin.console.access` / `tenant.members.manage` |
| **P0** | Post-login redirect uses `user_metadata.role` | `Login.js` line 135-139 |
| **P1** | `roles.test.js` stale | Jest failures |
| **P1** | `SuperAdminPanel` uses legacy `super_admin`/`admin` | `SuperAdminPanel.js` lines 70-85 |
| **P2** | `get_current_user_flags` uses `profiles.primary_role` | Function body |
| **P2/P3** | Axe, page titles, TanStack Query, PropTypes | Component audit |
