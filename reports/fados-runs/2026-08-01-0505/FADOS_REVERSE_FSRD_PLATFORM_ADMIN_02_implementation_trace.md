# Reverse FSRD — `platform_admin` (Part 2: Implementation Reconstruction)

This part traces the actual data flow and code paths that a `platform_admin` user follows from login to rendering the platform console.

---

## 1. Auth / login data flow

### 1.1 `Login.js` — post-login redirect

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/Login.js" lines="135-139" />

```javascript
const role = data.user?.user_metadata?.role;
navigate(getRoleHomePath(role), { replace: true });
```

**Evidence:** `Login.js` does **not** call `AuthContext.getUserRole()` or `getEffectiveRole()`. It reads `raw_user_meta_data.role` directly from the GoTrue user object.

**Consequence:** The redirect depends on whatever was stuffed into `auth.users.raw_user_meta_data.role` at account creation. For:
- `platform-admin-pure` → `role = 'platform_admin'` (we wrote it) → lands on `/platform`.
- `platform-admin-hybrid` → `role = 'admin'` (we wrote it because `primary_role` was `admin` and the new-user trigger mirrored it) → lands on `/admin-dashboard`.
- `platform-owner` → `role = 'platform_owner'` → lands on `/platform`.

This is the source of the hybrid `platform_admin` wrong-landing bug.

### 1.2 `AuthContext.js` — canonical role resolution

`AuthContext.getUserRole()` uses `getEffectiveRole(appContext)` and falls back to `'alumni'`.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js" lines="986-1001" />

The `appContext` comes from the `get_app_context()` RPC, which returns:

```json
{
  "authenticated": true,
  "user_id": "<uuid>",
  "platform_role": "platform_admin",
  "tenant_id": null,
  "tenant_name": null,
  "tenant_status": null,
  "tenant_role": null,
  "permissions": [ ... ],
  "entitlements": [ ... ],
  "entitlement_version": 0,
  "is_platform_owner": false,
  "is_platform_admin": true
}
```

For a pure `platform_admin`, `tenant_id`/`tenant_role` are `null` because there is no active `tenant_memberships` row.

### 1.3 `get_app_context()` function (DB)

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/contexts/AuthContext.js" lines="986-1001" /> (no direct snippet for SQL)

`get_app_context()`:
1. Gets `auth.uid()`.
2. Picks the active `platform_memberships` row with highest priority (`platform_owner` → 1, `platform_admin` → 2).
3. Calls `current_tenant_id()` to get a default tenant.
4. Looks up `tenant_memberships` if tenant is set.
5. Calls `get_my_permissions(v_tenant_id)` for the `permissions` array.
6. Builds the `entitlements` array from `tenant_entitlements` × `package_features` for the active tenant only.

**Key issue for pure `platform_admin`:** `tenant_id` is `null`, so `entitlements` is `[]`. The UI still tries to call `get_tenant_language_pack` and `profiles.avatar_url`, which fail with 400/406 because they assume a tenant context.

---

## 2. Permission resolution

### 2.1 `get_my_permissions(p_tenant_id)` function (DB)

```sql
CREATE OR REPLACE FUNCTION public.get_my_permissions(p_tenant_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 ...
```

Live source:

- For `platform_owner`: returns **all** 67 permissions from `permission_catalog`.
- For `platform_admin`: returns all permissions where `permission_catalog.is_platform_level = true`.
- For tenant roles: uses `role_permissions` joined to `role_catalog`.
- For `implementation_officer`: merges tenant permissions with all platform-level permissions.

**Critical finding:** `get_my_permissions` for `platform_admin` does **not** consult `public.role_permissions` for the `platform_admin` role. It only uses `is_platform_level = true`.

This means the `platform_admin` gets the full set of 13 platform-level permissions, including:
- `platform.impersonation.start`
- `platform.roleplay.swap`

even though `public.role_permissions` does not assign those two to `platform_admin`.

### 2.2 `has_platform_permission_for_user()` (the canonical check)

```sql
CREATE OR REPLACE FUNCTION public.has_platform_permission_for_user(p_user_id uuid, p_permission_name text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 ...
  SELECT EXISTS (
    SELECT 1
    FROM platform_memberships pm
    JOIN role_permissions rp ON rp.role_id = (SELECT rc.id FROM role_catalog rc WHERE rc.name = pm.platform_role::text)
    JOIN permission_catalog pc ON pc.id = rp.permission_id
    WHERE pm.user_id = p_user_id
      AND pm.is_active = true
      AND pc.name = p_permission_name
      AND pc.is_platform_level = true
  );
```

This is the **canonical** permission check: it joins `platform_memberships` → `role_permissions` → `permission_catalog` and uses the actual role of the user. It does **not** over-authorize.

### 2.3 `is_admin_like()` function (DB)

```sql
SELECT 
    has_platform_permission('platform.tenants.manage')
    OR has_any_tenant_permission_for_user(auth.uid(), 'tenant.members.manage')
    OR has_any_tenant_permission_for_user(auth.uid(), 'tenant.content.moderate');
```

The parameter-less `is_admin_like()` uses `has_platform_permission('platform.tenants.manage')` — another canonical helper that checks `platform_memberships` + `role_permissions`. It correctly returns `true` for `platform_admin` because `platform.tenants.manage` is in `role_permissions` for that role.

### 2.4 `can_access_feature()` function (DB)

`can_access_feature(p_feature_key, p_action)` has an **admin bypass**:

```sql
IF v_platform_role IN ('platform_owner', 'platform_admin')
   OR v_tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN
  RETURN true;
END IF;
```

This means any `platform_admin` is granted access to **every** feature in `feature_catalog` regardless of whether the role's `role_permissions` include the permission that the feature requires. It short-circuits before the `tenant_entitlements` / `feature_role_permissions` checks.

### 2.5 Frontend `capabilityAdapter.js`

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/capabilityAdapter.js" lines="32-55" />

- `ADMIN_CONSOLE_PERMISSIONS = ['admin.console.access', 'tenant.members.manage']` — no longer contains `platform.tenants.manage` (RC-1 fix applied).
- `SUPER_ADMIN_PERMISSIONS = ['platform.tenants.manage', 'platform.users.invite']`.
- `isAdminLevelUser` returns `true` only for admin console perms.
- `canPerformSuperAdminActions` returns `true` if user has `platform.tenants.manage` or `platform.users.invite`.
- `isPlatformLevelUser` returns `true` for `platform.tenants.manage`, `platform.users.invite`, or `platform.packages.manage`.

**Consequence:** A `platform_admin`:
- `isAdmin` → **false** (does not have `admin.console.access` / `tenant.members.manage`).
- `isSuperAdmin` (UI) → **true** (has `platform.tenants.manage` and `platform.users.invite` via `get_my_permissions` over-authorization).
- `isPlatformLevel` → **true**.

---

## 3. Route and gate implementation

### 3.1 `AdminRoutes.jsx` — platform routes

Every `/platform/*` route is wrapped with:

```jsx
<ProtectedRoute requiredPermission="<perm>">
  <AdminGate>
    ...
  </AdminGate>
</ProtectedRoute>
```

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/AdminRoutes.jsx" lines="179-193" />

- `ProtectedRoute` checks `appContext.permissions` (from `get_my_permissions`). Because `get_my_permissions` over-grants, `platform_admin` passes every `requiredPermission` (`platform.tenants.manage`, `platform.packages.manage`, `platform.security.alert`, etc.).
- `AdminGate` checks `AuthContext.isAdmin` (which is `isAdminLevelUser(canonicalPermissions)`). For `platform_admin`, `isAdmin` is **false**.
- `AdminGate` therefore `Navigate to="/"` for every `/platform/*` sub-route for a pure `platform_admin`.

**Live evidence:** `platform-admin-pure` reached `/platform` (because `Login.js` redirects there directly) but every child route (`/platform/health`, `/platform/tenants`, etc.) collapsed to `/`.

### 3.2 `AdminGate.js`

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminGate.js" lines="1-16" />

`AdminGate` is documented as protecting the general admin console, yet it is reused on platform routes. It is a tenant admin console gate, not a platform gate.

### 3.3 `/founder-cockpit` route

```jsx
<Route path="/founder-cockpit" element={
  <ProtectedRoute requiredPermission="platform.roleplay.swap">
    <FounderCockpit />
  </ProtectedRoute>
} />
```

`requiredPermission` is the correct permission, but `get_my_permissions('platform_admin')` returns `platform.roleplay.swap` (because it returns all `is_platform_level=true` perms), so a `platform_admin` passes this gate even though `role_permissions` does not grant it.

### 3.4 `/admin/support` route

```jsx
<Route path="/admin/support" element={
  <ProtectedRoute requiredPermission="admin.console.access">
    <AdminGate>
      <AdminSupportQueue />
    </AdminGate>
  </ProtectedRoute>
} />
```

`requiredPermission` is `admin.console.access`, which a `platform_admin` does **not** have. A pure `platform_admin` cannot access the support queue through this route, despite `role_permissions` granting `platform.support.access`. This is a gate mismatch (also noted in `role_ia_audit` RC-4).

---

## 4. Sidebar implementation

### 4.1 `sidebarNav.js` — Platform Operations hub

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/navigation/sidebarNav.js" lines="322-345" />

The hub is `platformOnly: true`. Items use `permission` gating. `Access Control` is marked:
- `permission: 'platform.security.alert'`
- `superAdminOnly: true`

### 4.2 `useSidebarNavigation.js`

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/hooks/useSidebarNavigation.js" lines="222-227" />

- `isSuperAdmin = canPerformSuperAdminActions({ permissions })` → true for `platform_admin`.
- `isPlatformLevel = isPlatformLevelUser(permissions)` → true.

Line 93: `if (item.superAdminOnly && !ctx.isSuperAdmin) return false;`

Because `isSuperAdmin` is `true` for `platform_admin`, the `Access Control` item is shown. But the route itself has `AdminGate`, which blocks the page. This creates a sidebar link that leads to a redirect for `platform_admin`.

---

## 5. RLS and data-layer checks

### 5.1 `tenants` table

| Command | Policy | Effective check |
|---------|--------|-----------------|
| `SELECT` | `tenants_select_own_or_platform` | `is_service_role()` OR tenant member OR `has_platform_permission('platform.tenants.manage')` |
| `INSERT` | `tenants_insert_platform_only` | `has_platform_permission('platform.tenants.manage')` |
| `UPDATE` | `tenants_update_platform_or_owner` | `has_platform_permission('platform.tenants.manage')` OR `has_tenant_permission(id, 'tenant.settings.manage')` |
| `DELETE` | `tenants_delete_platform_only` | `has_platform_permission('platform.tenants.manage')` |

This is **canonical** and correct for `platform_admin`.

### 5.2 `platform_memberships` table

- `SELECT` / `INSERT` / `UPDATE` / `DELETE` all use `has_platform_permission('platform.tenants.manage')`.

This is canonical and correct.

### 5.3 `packages`, `package_features`, `feature_catalog`

- `SELECT` → `true` (all authenticated users can read).
- `INSERT/UPDATE/DELETE` → `is_service_role()`.

This means a `platform_admin` can view packages but cannot write to `packages` via RLS. In practice the frontend may call RPCs or use service-role Supabase calls. If any frontend code uses `.from('packages').insert(...)`, it will fail for `platform_admin`.

### 5.4 `tenant_entitlements` table

- `SELECT` → `is_service_role()` OR member of the tenant.
- `INSERT/UPDATE/DELETE` → `is_service_role()` OR `has_tenant_permission(tenant_id, 'tenant.members.manage')`.

**Critical:** There is no `has_platform_permission('platform.entitlements.manage')` path. A pure `platform_admin` (no tenant) cannot write `tenant_entitlements`. A hybrid `platform_admin` with tenant `admin` can write because it has `tenant.members.manage`.

This contradicts the role catalog description that `platform_admin` "manages entitlements."

---

## 6. Component-level behavior

### 6.1 `PlatformDashboard.jsx`

Uses `appContext.permissions` to show/hide quick cards. Because `get_my_permissions` over-grants, it will show cards for features the canonical role does not have (e.g., founder cockpit, roleplay swap).

### 6.2 `PlatformHealthDashboard.jsx`

Calls `get_platform_health` and `get_tenant_health_summary` via `supabase.rpc(...)`. These RPCs return 404 on the remote project (not in PostgREST schema cache, or `public_legacy` schema issue). This is pre-existing and not role-specific.

### 6.3 `TemplateStudio.jsx`

Requires `platform.tenants.manage` (route check) but may also need `platform.email.send_templated` to send. The UI does not appear to gate the "send" action separately.

### 6.4 `SuperAdminPanel.jsx` (`/platform/access-control`)

Uses legacy role strings in some places (per earlier findings). The route `AdminGate` blocks `platform_admin`; the `superAdminOnly` sidebar item still shows it because `canPerformSuperAdminActions` is true.

---

## 7. Test coverage

### 7.1 `roles.test.js`

<ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/__tests__/roles.test.js" />

The test file still contains legacy role expectations and fails 4 assertions after the canonical role split. It is stale and does not validate the `platform_admin` home path or permission set.

### 7.2 E2E `platform-owner-05-support-misc.spec.ts`

Exists under `apps/web/tests/e2e/demo/`. No dedicated `platform-admin` E2E spec was found in the repo.
