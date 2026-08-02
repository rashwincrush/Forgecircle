# Reverse FSRD — `platform_admin` (Part 3: Findings, Gaps, and Fix Plan)

## Executive Summary

| Spec (canonical) | Implementation (actual) | Verdict |
|------------------|-------------------------|---------|
| `platform_admin` manages tenants, packages, entitlements, support, etc. | `platform_admin` is blocked from all `/platform/*` sub-routes by `AdminGate` because it does not have `admin.console.access`. | **P0** |
| `platform_admin` has 11 platform permissions in `role_permissions` | `get_my_permissions('platform_admin')` returns all 13 `is_platform_level=true` permissions. | **P0** (over-authorization) |
| `platform_admin` should NOT have `platform.roleplay.swap` or `platform.impersonation.start` | Both are returned by `get_my_permissions` and allow `/founder-cockpit` and view-as. | **P0/P1** |
| Post-login redirect should be `/platform` | `Login.js` uses `user_metadata.role`, so a hybrid `platform_admin` lands on `/admin-dashboard`. | **P0** |
| `platform_admin` should manage `tenant_entitlements` | RLS on `tenant_entitlements` requires `tenant.members.manage`, not `platform.entitlements.manage`. | **P1** |
| Sidebar should show only platform items | `isSuperAdmin` (UI) is `true` for `platform_admin`, causing `Access Control` to be shown even though the route is blocked. | **P1** |
| Pure `platform_admin` has no tenant | Platform shell still calls `get_tenant_language_pack` and `profiles.avatar_url`, causing 400/406. | **P2** |

---

## 1. Data flow map (reverse-engineered)

```
Login (supabase.auth.signInWithPassword)
        │
        ▼
GoTrue returns user object with raw_user_meta_data.role
        │
        ▼
Login.js: navigate(getRoleHomePath(data.user.user_metadata.role))
        │
        ▼
Browser loads /platform (or /admin-dashboard for hybrid)
        │
        ▼
AuthContext calls get_app_context() / get_my_permissions()
        │
        ▼
get_app_context() reads platform_memberships, current_tenant_id(), tenant_memberships
        │
        ▼
get_my_permissions('platform_admin') returns ALL is_platform_level=true perms
        │
        ▼
appContext.permissions is fed into:
  - isAdmin (isAdminLevelUser)     → false for platform_admin
  - isSuperAdmin (canPerformSuperAdminActions) → true (because has platform.tenants.manage)
  - isPlatformLevel                → true
  - hasPermission                  → uses the over-granted list
  - useSidebarNavigation
        │
        ▼
ProtectedRoute on /platform/* passes (has requiredPermission)
        │
        ▼
AdminGate blocks because isAdmin === false
        │
        ▼
User is redirected to /, then home redirect brings them back to /platform
        │
        ▼
Only the dashboard shell renders; deep routes are never reached
```

---

## 2. Gaps and root causes

### G-1 (P0) — `get_my_permissions` over-authorizes `platform_admin`

**Evidence:**

```sql
-- What the role should have (canonical)
SELECT pc.name FROM role_permissions rp
JOIN role_catalog rc ON rp.role_id = rc.id
JOIN permission_catalog pc ON rp.permission_id = pc.id
WHERE rc.name = 'platform_admin' AND pc.is_platform_level = true
ORDER BY pc.name;
```

Returns 11 permissions (missing `platform.impersonation.start`, `platform.roleplay.swap`).

```sql
-- What the function returns
SELECT name FROM permission_catalog WHERE is_platform_level = true ORDER BY name;
```

Returns 13 permissions (includes the two above).

**Root cause:** `get_my_permissions` has a special branch for `v_platform_role = 'platform_admin'` that does:

```sql
SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog WHERE is_platform_level = true;
```

It ignores `role_permissions` for platform roles. Only the tenant-role branch uses `role_permissions`.

**Fix:** Use the canonical join pattern for platform admin:

```sql
SELECT jsonb_agg(DISTINCT pc.name)
FROM platform_memberships pm
JOIN role_permissions rp ON rp.role_id = (SELECT id FROM role_catalog WHERE name = pm.platform_role::text)
JOIN permission_catalog pc ON pc.id = rp.permission_id
WHERE pm.user_id = v_user_id AND pm.is_active = true AND pc.is_platform_level = true;
```

This reuses `has_platform_permission_for_user` logic. For `platform_owner` the existing all-perms grant can be kept or narrowed; that is a separate decision.

---

### G-2 (P0) — `AdminGate` is used on `/platform/*` routes

**Evidence:**

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/AdminRoutes.jsx" lines="179-193" />

`AdminGate` is documented as a tenant admin console guard. It checks `isAdminLevelUser(permissions)`, which requires `admin.console.access` or `tenant.members.manage`. `platform_admin` does not have either.

**Consequence:** Every `/platform/*` route is accessible to `platform_owner` (because `get_my_permissions` grants `admin.console.access`) but not to `platform_admin`.

**Fix options:**

1. **Remove `AdminGate` from all `/platform/*` routes.** `ProtectedRoute` with `requiredPermission` is sufficient. The comment on `AdminGate` already says it protects the admin console, not platform ops.
2. **Create a `PlatformGate` component** that checks `isPlatformLevelUser(permissions)` and/or the specific `requiredPermission`, and replace `AdminGate` on platform routes.
3. **Change `isAdmin` computation** for platform routes to `isPlatformLevelUser` — but this conflates admin console with platform level and is not recommended.

Recommended: Option 1 or 2. Platform routes should use the permission they already declare.

---

### G-3 (P0) — `Login.js` uses legacy `user_metadata.role` instead of canonical `getUserRole()`

**Evidence:**

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/Login.js" lines="135-139" />

`Login.js` calls `navigate(getRoleHomePath(data.user?.user_metadata?.role))`.

`AuthContext.getUserRole()` is canonical and returns `platform_admin` from `appContext`, but `Login.js` does not consume `AuthContext` for this decision.

**Consequence:** A hybrid `platform_admin` whose `raw_user_meta_data.role` is `admin` lands on `/admin-dashboard`.

**Fix:**

```javascript
const { getUserRole } = useAuth();
...
const role = getUserRole();
navigate(getRoleHomePath(role), { replace: true });
```

This requires waiting for `AuthContext` to finish loading `appContext`, or using the `data.user` metadata only as a fallback while the canonical context loads.

---

### G-4 (P1) — `/admin/support` route requires `admin.console.access`

**Evidence:**

```jsx
<Route path="/admin/support" element={
  <ProtectedRoute requiredPermission="admin.console.access">
    <AdminGate>
      <AdminSupportQueue />
    </AdminGate>
  </ProtectedRoute>
} />
```

`platform_admin` is granted `platform.support.access` in `role_permissions`, not `admin.console.access`.

**Consequence:** A pure `platform_admin` cannot access support tickets through the intended route, even though the sidebar may show it.

**Fix:** Change to `requiredPermission="platform.support.access"` and remove `AdminGate` (or replace with a permission gate).

---

### G-5 (P1) — `isSuperAdmin` UI flag is true for `platform_admin`

**Evidence:**

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/hooks/useSidebarNavigation.js" lines="222-227" />

`isSuperAdmin = canPerformSuperAdminActions({ permissions })` and `SUPER_ADMIN_PERMISSIONS = ['platform.tenants.manage', 'platform.users.invite']`.

Because `get_my_permissions` over-grants `platform.tenants.manage` and `platform.users.invite`, `isSuperAdmin` is `true` for `platform_admin`.

**Consequence:**
- `Access Control` sidebar item is shown (it has `superAdminOnly: true` in `sidebarNav.js`).
- Any other `superAdminOnly` items in the sidebar are shown.
- The actual `/platform/access-control` route is blocked by `AdminGate`, so the link is broken.

**Fix:**
- Change `SUPER_ADMIN_PERMISSIONS` to `['platform.roleplay.swap']` (only `platform_owner` has it), or
- Stop using `isSuperAdmin` for platform-only UI and use `isPlatformLevel` + the item's `permission`.

---

### G-6 (P1) — `can_access_feature` has an unconditional admin bypass

**Evidence:** `can_access_feature` returns `true` for any `platform_admin` before checking `tenant_entitlements` or `feature_role_permissions`.

**Consequence:** `platform_admin` can access any feature in `feature_catalog` regardless of package/entitlement.

**Fix:** Remove the bypass for `platform_admin` (keep for `platform_owner` if desired). Instead, check whether the platform role has the permission required by the feature (`feature_permission_requirements`) or is listed in `feature_role_permissions`.

---

### G-7 (P1) — `tenant_entitlements` RLS does not honor `platform.entitlements.manage`

**Evidence:**

RLS on `tenant_entitlements`:

- `INSERT`/`UPDATE`/`DELETE`: `is_service_role() OR has_tenant_permission(tenant_id, 'tenant.members.manage')`.

A pure `platform_admin` has no tenant, so it cannot modify entitlements. The role catalog says `platform_admin` "manages entitlements."

**Fix:** Add `has_platform_permission('platform.entitlements.manage')` as an OR condition in the RLS policies for `tenant_entitlements`.

---

### G-8 (P2) — Platform shell assumes a tenant context

**Evidence from live walkthrough:**

- `get_tenant_language_pack` returns 400 `No tenant found for current user` for `platform-admin-pure`.
- `profiles?select=avatar_url&id=eq.<uuid>` returns 406 `Cannot coerce the result to a single JSON object`.

**Consequence:** Console warnings and fallback behavior for any `platform_admin` without a tenant membership.

**Fix:**
- Guard `get_tenant_language_pack` when `current_tenant_id()` is null; use platform default language.
- Avatar lookup should handle `null` result gracefully; the current code throws `PGRST116`.

---

### G-9 (P2) — `roles.test.js` is stale

**Evidence:** `apps/web/src/utils/__tests__/roles.test.js` has 4 failing assertions related to the canonical role split and does not cover `platform_admin` routing.

**Fix:** Update tests for canonical permissions and role home paths.

---

### G-10 (P2) — `roleIdentity.isSuperAdmin` includes `institute_owner`

**Evidence:**

```javascript
return role === 'platform_owner' || role === 'platform_admin' || role === 'institute_owner';
```

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roleIdentity.js" lines="111-114" />

`institute_owner` is a tenant role. It should not pass `superAdminOnly` checks.

**Fix:** Remove `institute_owner` from `isSuperAdmin` (per role audit RC-2).

---

## 3. What the live walkthrough confirmed

| Account | Post-login URL | `/platform` | Sub-routes (`/platform/*`) | Access Control visible? | Support route? |
|---------|----------------|-------------|----------------------------|------------------------|----------------|
| `platform-admin-pure` | `/platform` | Loads dashboard | **All redirect to `/`** | Visible (broken) | Likely blocked |
| `platform-admin-hybrid` | `/admin-dashboard` (wrong) | Loads dashboard (manual) | **All redirect to `/`** | Visible (broken) | May load if tenant admin |
| `platform-owner` | `/platform` | Loads dashboard | **All load correctly** | Visible (works) | Works |

The live evidence matches the reconstructed flow:

1. `Login.js` wrong-redirect for hybrid is G-3.
2. `AdminGate` blocking sub-routes for pure is G-2.
3. `get_my_permissions` over-granting `admin.console.access` to `platform_owner` is G-1.

---

## 4. Security risk register

| # | Risk | Severity | Source |
|---|------|----------|--------|
| 1 | `platform_admin` can access `/founder-cockpit` because `get_my_permissions` grants `platform.roleplay.swap` | High | G-1, G-6 |
| 2 | `platform_admin` can invoke feature actions on all catalogued features due to `can_access_feature` admin bypass | Medium-High | G-6 |
| 3 | `platform_admin` passes `superAdminOnly` UI checks due to `canPerformSuperAdminActions` using `platform.tenants.manage` | Medium | G-5 |
| 4 | `institute_owner` treated as super admin in `roleIdentity.js` | Medium | G-10 |

---

## 5. Recommended fix order

1. **G-1** — Make `get_my_permissions` use `role_permissions` for platform admin (and optionally platform owner). This is the root of several UI/UX and security issues.
2. **G-2** — Remove `AdminGate` from `/platform/*` routes or replace with `PlatformGate`. This is the root cause of the live P0 blocking.
3. **G-3** — Fix `Login.js` to use canonical `getUserRole()` from `AuthContext`.
4. **G-4** — Fix `/admin/support` route permission to `platform.support.access`.
5. **G-5** — Tighten `isSuperAdmin` / `SUPER_ADMIN_PERMISSIONS` so `platform_admin` is not super-admin in the UI.
6. **G-7** — Update `tenant_entitlements` RLS to honor `platform.entitlements.manage`.
7. **G-6** — Remove or narrow `can_access_feature` admin bypass.
8. **G-8** — Handle null tenant context in platform shell.
9. **G-10** — Remove `institute_owner` from `isSuperAdmin`.
10. **G-9** — Update `roles.test.js` and add `platform_admin` E2E coverage.

---

## 6. Reverse-engineering methodology notes

- Evidence source priority: live DB `pg_get_functiondef` and `pg_policies` (highest), live Playwright walkthrough (high), existing `role_ia_audit_2026-08-02` (medium-high), code files (high), previous FSRD reports (medium).
- Documentation (role catalog, code comments) was treated as intent only, not truth. Truth was verified against running SQL and live browser behavior.
- All platform routes were traced from `AdminRoutes.jsx` through `ProtectedRoute`/`AdminGate` to `AuthContext` and then to `get_my_permissions`/`get_app_context` in the DB.
- The `role_permissions` table was used as the canonical permission set for `platform_admin`; anything granted beyond it was flagged as over-authorization.

---

## 7. References

- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_REVERSE_FSRD_PLATFORM_ADMIN_01_scope_spec.md" />
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_REVERSE_FSRD_PLATFORM_ADMIN_02_implementation_trace.md" />
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/reports/role_ia_audit_2026-08-02/05_role_audit_platform_roles.md" />
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/reports/role_ia_audit_2026-08-02/07_root_causes_and_fix_plan.md" />
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_LIVE_UI_EVIDENCE_PLATFORM_ADMIN.md" />
