# Live Production UI/UX Inspection & Error Fix — `platform_admin`

**Run:** `reports/fados-runs/2026-08-01-0505/`  
**Method:** Live headless Playwright against `http://localhost:3002` (Vite dev), production Supabase  
**Account:** canonical `V2_PLATFORM_ADMIN_EMAIL` (`apps/web/.env.e2e.local`)  
**Mode:** Discovery / read-only

---

## 1. Environment Status

| Check | Result |
|-------|--------|
| Vite dev server | Started on `http://localhost:3002` (ports 3000/3001 in use) |
| App `.env` points to production | `REACT_APP_SUPABASE_URL=https://sjksibkuxvduuuvakwqx.supabase.co` |
| Playwright Chromium | Installed and available |
| Canonical test credentials | Present in `apps/web/.env.e2e.local` (not printed) |
| ForgeCircle MCP | Available for DB verification |

Live inspector script: `reports/fados-runs/2026-08-01-0505/platform_admin_live_inspector.js`

## 2. Live Walkthrough Evidence

| Step | URL | Title | Result |
|------|-----|-------|--------|
| Login | `/login?test-mode=1` | Login page | Successful |
| Post-login redirect | `/admin-dashboard` | `Admin \| ForgeCircle` | **Unexpected** — should be `/platform` for platform admin |
| Direct `/platform` | `/platform` | `Platform Dashboard \| ForgeCircle` | Renders platform dashboard and sidebar |
| Direct `/platform/tenants` | `/platform/tenants` | `Platform Dashboard \| ForgeCircle` (title unchanged) | Tenant list renders, "4 total" |

### Console/Error Capture

Two identical `error` messages were emitted on the platform dashboard and tenants page:

```
Fix any of the following:
  Some page content is not contained by landmarks
```

- **Source:** `@axe-core/react` (development-only accessibility checker), wired in `apps/web/src/index.jsx`.
- **Impact:** Axe violations in the platform shell. If these pages are demoed in a browser with dev tools open, the audience sees accessibility errors.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/index.jsx" lines="29-34" />

### Network/RPC

All Supabase RPCs returned `200` or `204`. No HTTP 4xx/5xx network errors were captured during the walkthrough. The app successfully called `get_app_context`, `get_my_permissions`, `get_current_user_flags`, `can_access_feature`, etc.

## 3. UI/UX Findings

### UI-001 — Post-login redirect sends `platform_admin` to tenant admin dashboard (P0)
**Severity:** P0  
**Evidence:** Live inspector logged in as a user with `platform_roles: [{ role: 'platform_admin' }]` and was redirected to `http://localhost:3002/admin-dashboard` instead of `/platform`.

**Root cause:** `Login.js` uses `data.user?.user_metadata?.role` before the canonical `appContext` role. The test user's metadata appears to be `admin`, causing `getRoleHomePath` to choose the tenant admin path.

**Fix direction:** After a successful login, wait for `AuthContext.appContext` and use `getUserRole()` / `getEffectiveRole(appContext)` to compute the home path. Alternatively, update the sign-up seeders to write the canonical platform role into `user_metadata.role` for platform accounts.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/Login.js" lines="135-139" />

### UI-002 — `AdminGate` blocks the `/platform` hub for pure `platform_admin` (P0)
**Severity:** P0  
**Evidence:** `AdminGate` checks `AuthContext.isAdmin`, which is `isAdminLevelUser(canonicalPermissions)`. A pure `platform_admin` has neither `admin.console.access` nor `tenant.members.manage`, so `isAdmin === false` and `AdminGate` redirects to `/`.

The live inspector used a hybrid test account that also held `admin.console.access`, which is why the page rendered.

**Fix direction:** Remove `AdminGate` from `/platform/*` routes (the `ProtectedRoute` with `requiredPermission` is sufficient) or introduce a `PlatformGate` that checks `isPlatformLevelUser`/`isAdminLike`. Do not reuse `AdminGate` for platform routes.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/routes/AdminRoutes.jsx" lines="179-193" />  
<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminGate.js" lines="1-20" />

### UI-003 — Page title is generic on `/platform/tenants` (P2)
**Severity:** P2  
**Evidence:** Navigating to `/platform/tenants` keeps the title `Platform Dashboard | ForgeCircle`. No dynamic `document.title` update was observed.

**Fix direction:** Set `document.title` in each platform page (`PlatformDashboard`, `TenantListPage`, `TenantDetailPage`, etc.). This was already flagged in the `platform_owner` audit as SEO-002.

### UI-004 — Axe-core "content not contained by landmarks" violations (P2)
**Severity:** P2  
**Evidence:** Two identical axe errors on `/platform` and `/platform/tenants`.

**Fix direction:** Wrap page content in `<main>`, `<aside>`, `<nav>`, or `<section aria-labelledby="...">` landmarks. The platform shell likely renders the sidebar and content outside any landmark region.

### UI-005 — `/platform/tenants` title/heading gap (P3)
The body text preview for `/platform/tenants` is truncated at "Search tenants by name or slu" (truncated in text extraction). No obvious "empty state" handling was exercised, but the search placeholder should be fully visible.

## 4. Screenshot Evidence

| File | Captured at |
|------|-------------|
| `live_inspector_post_login.png` | After login, on `/admin-dashboard` |
| `live_inspector_platform.png` | On `/platform` |
| `live_inspector_tenants.png` | On `/platform/tenants` |

## 5. Comparison with Existing `platform_owner` UI Audit

The prior `fsrd_platform_owner_multi_audit_2026-08-01` report identified 373 findings across 12 dimensions, including:
- Missing `React.memo` on child components
- Manual `useState + useEffect` data fetching instead of TanStack Query
- Context values not memoized (`AuthContext`, `RoleplayContext`, `ViewAsRoleContext`)
- `PackageEditorModal.handleSubmit` without try/catch
- Missing loading toasts for long operations
- Weak form validation in `TenantSetupWizard`
- No PropTypes on Platform components
- No dynamic page titles / noindex on platform admin pages
- Hardcoded route paths in `PlatformTenantSetupPage.jsx`

Most of these apply equally to the `platform_admin` platform pages because they share the same `PlatformDashboard`, `TenantListPage`, `TenantDetailPage`, `TenantSetupWizard`, `TemplateStudio`, `PlatformPackagesPage`, and `PlatformUsersPage` components.

<ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/reports/fsrd_platform_owner_multi_audit_2026-08-01/00_EXECUTIVE_SUMMARY.md" />

---

## 6. Error-Fix Playbook Checklist (Platform Admin)

- [ ] Fix post-login redirect to use canonical `getUserRole()`
- [ ] Fix `AdminGate` so `/platform/*` is reachable by pure `platform_admin`
- [ ] Add `document.title` updates to all platform pages
- [ ] Add `<main>` / landmark wrappers to platform shell
- [ ] Update `roles.test.js` to match RC-1/RC-2 canonical role split
- [ ] Add a platform-admin-specific Playwright spec to the demo suite (reusable for future runs)
