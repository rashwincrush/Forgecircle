# Live UI/UX Evidence — `platform_admin` (Remote Supabase)

**Run:** 2026-08-01  
**Environment:** ForgeCircle remote Supabase + Vite dev server on `http://localhost:3002`  
**Method:** Playwright full route walkthrough against 3 fresh remote test accounts  
**Test accounts created:**

| Role | Email | Tenant membership |
|------|-------|-------------------|
| Pure `platform_admin` | `platform-admin-pure@forgecircle.test` | None |
| Hybrid `platform_admin` + tenant admin | `platform-admin-hybrid@forgecircle.test` | Alumni Network (`admin`) |
| `platform_owner` + tenant admin | `platform-owner@forgecircle.test` | Alumni Network (`admin`) |

Credentials stored in `apps/web/.env.e2e.local` (ignored). Test password set to `FC-Demo-2026!`.

---

## Executive Summary

| Account | Post-login redirect | `/platform` loads? | Sub-routes (`/platform/health`, `/platform/tenants`, …) load? | Key errors |
|---------|---------------------|--------------------|---------------------------------------------------------------|------------|
| Pure `platform_admin` | `/platform` (correct) | Yes | **No — every route collapses to `/` or `/platform` and shows the dashboard shell** | Axe landmark; 400 `get_tenant_language_pack`; 406 avatar lookup (no tenant) |
| Hybrid `platform_admin` + `admin` | `/admin-dashboard` (wrong) | Yes, but all URLs collapse | **No — same collapse as pure** | Axe landmark only; tenant context works because of membership |
| `platform_owner` + `admin` | `/platform` (correct) | Yes | **Yes — all route titles and URLs correct** | Axe landmark only; opened a tenant detail link that was actually `/platform/tenants/new` (script bug) |

---

## Findings confirmed by live production walkthrough

### P0-1 — `AdminGate` blocks all `/platform/*` sub-routes for `platform_admin`

`AdminRoutes.jsx` wraps every `/platform/*` route with:

```jsx
<ProtectedRoute requiredPermission="platform.tenants.manage">
  <AdminGate>
    ...
  </AdminGate>
</ProtectedRoute>
```

- `ProtectedRoute` passes for `platform_admin` because it has `platform.tenants.manage`.
- `AdminGate` checks `isAdmin` (requires `admin.console.access` or `tenant.members.manage`).
- A pure `platform_admin` does **not** have those, so `AdminGate` redirects to `/`.
- The dashboard is shown at `/` because the app then redirects back to the role home, but sub-routes never render.

This is confirmed by the walkthrough: only the `/platform` index loads; all deeper routes become `http://localhost:3002/` or `http://localhost:3002/platform` with the same dashboard text.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminGate.js" lines="1-16" />

### P0-2 — Post-login redirect uses legacy `user_metadata.role`

- Pure `platform_admin` metadata `role = 'platform_admin'` → lands on `/platform` (correct by accident).
- Hybrid `platform_admin` metadata `role = 'admin'` (set by the new-user trigger because `primary_role = 'admin'`) → `Login.js` redirects to `/admin-dashboard` (wrong).
- `platform_owner` metadata `role = 'platform_owner'` → lands on `/platform` (correct).

This means a hybrid `platform_admin` is dropped into the tenant admin console after login and cannot reach `/platform` without manually typing the URL.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/Login.js" lines="135-139" />

### P0-3 — `get_my_permissions` over-authorization does not fix the gate

Because `get_my_permissions('platform_admin')` returns only `is_platform_level = true` permissions, it does **not** include `admin.console.access`. So `isAdmin` stays `false` and `AdminGate` still blocks. However, `platform_owner` receives an inflated permission list (all 67 catalog rows, including `admin.console.access`) and passes `AdminGate`.

This confirms the `get_my_permissions` over-authorization is the only reason `platform_owner` can use the platform UI, while a canonical `platform_admin` cannot.

### P1 — Axe-core landmark violation on every platform page

Every route for all three accounts logs:

```
[error] Fix any of the following: Some page content is not contained by landmarks
```

This is a shared platform-shell layout issue.

### P2 — Tenant context missing for pure `platform_admin`

Pure `platform_admin` user has no `tenant_memberships` row. The UI still calls `get_tenant_language_pack` and `profiles?select=avatar_url`, producing:

- `400 get_tenant_language_pack` — `No tenant found for current user`
- `406 profiles?select=avatar_url` — `Cannot coerce the result to a single JSON object`

This indicates some tenant-scoped UI components are mounted on platform pages and do not handle a platform-only user.

### P2 — `/admin/support` uses a different permission and may not be reachable

The walkthrough hit `/admin/support` for all three accounts. For pure and hybrid it collapsed to `/` or `/platform`. For `platform_owner` it collapsed to `/`? Actually the owner output shows the same as other pages (landmark error only). The route may be gated differently.

---

## Screenshot / Result Artifacts

All in `reports/fados-runs/2026-08-01-0505/`:

| Account | Result JSON | Screenshots prefix |
|---------|-------------|--------------------|
| Pure `platform_admin` | `full_walkthrough_result.json` | `full_*.png` |
| Hybrid | `hybrid_walkthrough_result.json` | `hybrid_*.png` |
| `platform_owner` | `owner_walkthrough_result.json` | `owner_*.png` |

---

## Recommended next step

Run the fix queue in the following order:

1. Remove `AdminGate` from `/platform/*` routes (or replace with a `PlatformGate`).
2. Fix `Login.js` to use canonical `getUserRole()` from `AuthContext`.
3. Fix `get_my_permissions` for `platform_admin` / `platform_owner` to respect `role_permissions`.
4. Fix platform-shell landmark / tenant-context assumptions for users with no tenant.
