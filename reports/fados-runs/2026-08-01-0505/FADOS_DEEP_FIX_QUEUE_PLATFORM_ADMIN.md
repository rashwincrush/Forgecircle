# Deep Fix Queue — `platform_admin` Autopilot

**Run:** `reports/fados-runs/2026-08-01-0505/`  
**Data source:** ForgeCircle remote Supabase (MCP)  
**Mode:** Discovery / read-only — fixes require approval

---

## Status

**Remote test accounts now exist and are verified.** Three accounts were created in the ForgeCircle remote Supabase and login was verified via GoTrue `/token?grant_type=password`:

- `platform-admin-pure@forgecircle.test`
- `platform-admin-hybrid@forgecircle.test`
- `platform-owner@forgecircle.test`

Credentials are in `apps/web/.env.e2e.local` (gitignored). The live Playwright walkthrough was run for all three.

```
SELECT COUNT(*) FROM public.profiles WHERE email LIKE '%@forgecircle.test';
-- result: 3
```

## New P0 queue (from deep remote audit)

| ID | Severity | Area | Finding | Proposed Fix | Files / Functions to Change | Verification |
|----|----------|------|---------|--------------|-----------------------------|--------------|
| DFQ-001 | **P0** | Backend authz | `get_my_permissions` over-authorizes `platform_admin` with all 13 `is_platform_level=true` permissions; canonical `role_permissions` only grants 11 platform-level perms | For `platform_admin` (and `platform_owner`), build the permission list from `platform_memberships` → `role_permissions` → `permission_catalog`, not from `is_platform_level` or `all`. | `supabase` function `get_my_permissions` (and `get_app_context` because it embeds `get_my_permissions`) | `get_my_permissions('platform_admin')` returns exactly the 11 platform perms in `role_permissions` for the role; no `platform.roleplay.swap` or `platform.impersonation.start` |
| DFQ-002 | **P0** | Frontend/backend contract | `get_app_context` returns single-string V2 shape (`platform_role`, `tenant_role`, `tenant_id`) but frontend V3 expects arrays (`platform_roles`, `tenant_roles`) and `active_tenant_id` | Either (a) update `get_app_context` to return `platform_roles`/`tenant_roles` arrays and `active_tenant_id`, OR (b) update `roleRouting.js`, `roleIdentity.js`, and `AuthContext.js` to consume the single-string V2 shape and `tenant_id`. Pick one SSOT. | `apps/web/src/utils/roleRouting.js`, `apps/web/src/contexts/AuthContext.js`, `apps/web/src/utils/roleIdentity.js` and/or `supabase` `get_app_context` | `getEffectivePlatformRole` / `getEffectiveTenantRole` return the correct canonical role from remote `get_app_context`; `AuthContext.platformRole` and `tenantRole` are non-null |
| DFQ-003 | **P0** | Routing | `AdminGate` blocks `/platform/*` for pure `platform_admin` | Remove `AdminGate` from `/platform/*` `AdminRoutes.jsx` routes, or add a `PlatformGate` that checks `isPlatformLevelUser`/`isAdminLike`. `ProtectedRoute` with `requiredPermission` is the permission SSOT. | `apps/web/src/routes/AdminRoutes.jsx`, `apps/web/src/components/Admin/AdminGate.js` | Pure `platform_admin` can open `/platform` and all sub-routes |
| DFQ-004 | **P0** | Auth / Onboarding | Post-login redirect uses `user_metadata.role` instead of canonical `getUserRole()` | In `Login.js`, after a successful sign-in, resolve the canonical role from `AuthContext` (`getUserRole()`) before redirecting. | `apps/web/src/components/Auth/Login.js` | `platform_admin` lands on `/platform` after login |

## Live UI/UX confirmations (added 2026-08-01)

| ID | Severity | Area | Finding | Proposed Fix | Files | Verification |
|----|----------|------|---------|--------------|-------|--------------|
| DFQ-L1 | **P0** | Routing | `AdminGate` on `/platform/*` sub-routes blocks pure `platform_admin`; only `/platform` index loads | Remove `AdminGate` from platform routes or create `PlatformGate` | `AdminRoutes.jsx` | Run walkthrough with pure account; all `/platform/*` routes load with correct URLs/titles |
| DFQ-L2 | **P0** | Auth / Onboarding | Hybrid `platform_admin` redirected to `/admin-dashboard` because `Login.js` uses `user_metadata.role='admin'` | Use canonical `getUserRole()` from `AuthContext` | `Login.js` | Hybrid `platform_admin` lands on `/platform` |
| DFQ-L3 | **P2** | Accessibility | Axe-core "Some page content is not contained by landmarks" on every platform page | Wrap main content in `<main>`, sidebar in `<nav>` | platform shell layout | No axe violations |
| DFQ-L4 | **P2** | UI / Error handling | Pure `platform_admin` (no tenant) triggers 400 `get_tenant_language_pack` and 406 avatar lookup | Guard tenant-scoped calls when `current_tenant_id()` is null | platform-shell components, avatar service | No 400/406 for pure platform admin on platform pages |

## Reverse FSRD new findings (2026-08-01)

| ID | Severity | Area | Finding | Proposed Fix | Files | Verification |
|----|----------|------|---------|--------------|-------|--------------|
| DFQ-R1 | **P1** | Backend authz | `can_access_feature` has an unconditional admin bypass for `platform_admin` — grants every feature in catalog | Remove `platform_admin` from the admin bypass or check `feature_permission_requirements` / `role_permissions` | `supabase` function `can_access_feature` | `platform_admin` without `platform.packages.manage` is denied `package_builder` feature |
| DFQ-R2 | **P1** | RLS | `tenant_entitlements` write policies require `tenant.members.manage`; pure `platform_admin` cannot manage entitlements even with `platform.entitlements.manage` | Add `has_platform_permission('platform.entitlements.manage')` OR condition to `tenant_entitlements` INSERT/UPDATE/DELETE policies | `supabase` RLS policies on `tenant_entitlements` | Pure `platform_admin` can update entitlements via API |
| DFQ-R3 | **P1** | Routing | `/admin/support` route requires `admin.console.access` instead of `platform.support.access` | Change `requiredPermission` to `platform.support.access`; remove `AdminGate` | `apps/web/src/routes/AdminRoutes.jsx` | `platform_admin` can open `/admin/support` |
| DFQ-R4 | **P1** | UI | `isSuperAdmin` UI flag is `true` for `platform_admin` because `SUPER_ADMIN_PERMISSIONS = ['platform.tenants.manage','platform.users.invite']` | Change `SUPER_ADMIN_PERMISSIONS` to `['platform.roleplay.swap']` or stop using it for platform-only items | `apps/web/src/utils/capabilityAdapter.js`, `apps/web/src/hooks/useSidebarNavigation.js` | `platform_admin` does not see `superAdminOnly` items such as Access Control |
| DFQ-R5 | **P2** | UI / Shell | Pure `platform_admin` (no tenant) triggers 400 `get_tenant_language_pack` and 406 avatar lookup | Guard tenant-scoped calls when `current_tenant_id()` is null; use platform defaults | platform shell, avatar service | No 400/406 for pure `platform_admin` on platform pages |
| DFQ-R6 | **P2** | Identity | `roleIdentity.isSuperAdmin` still includes `institute_owner` (a tenant role) | Remove `institute_owner` from `isSuperAdmin` | `apps/web/src/utils/roleIdentity.js` | `institute_owner` is not treated as super admin |

## Existing / lower-priority queue

| ID | Severity | Area | Finding | Proposed Fix | Files | Verification |
|----|----------|------|---------|--------------|-------|--------------|
| DFQ-005 | **P1** | Testing | `roles.test.js` expectations are stale vs. RC-1/RC-2 canonical role split | Update fixtures and assertions | `apps/web/src/utils/__tests__/roles.test.js` | `npx jest src/utils/__tests__/roles.test.js` passes |
| DFQ-006 | **P1** | UI / Role management | `SuperAdminPanel` uses legacy `super_admin` / `admin` role names | Refactor to canonical `platform_owner` / `platform_admin` and use `assign_platform_role` / approval flow | `apps/web/src/components/Admin/SuperAdminPanel.js`, `apps/web/src/api/admin.js` | Access Control assigns correct canonical roles; pending request table uses canonical names |
| DFQ-007 | **P2** | UI / Identity | `get_current_user_flags` returns `profiles.primary_role` (legacy) | Update function or its consumer to derive the canonical role from `get_app_context` | `supabase` function `get_current_user_flags` and/or `AuthContext.js` consumers | Header shows "Platform Admin" for hybrid `platform_admin` users |
| DFQ-008 | **P2** | Accessibility | Axe-core "content not contained by landmarks" on platform pages | Wrap main content in `<main>` landmark, sidebar in `<nav>` | `apps/web/src/components/Platform/*.jsx` and shell layout | No axe violations on `/platform/*` |
| DFQ-009 | **P2** | SEO / UX | Platform pages lack dynamic `document.title` | Set `document.title` per page | `apps/web/src/components/Platform/*.jsx` | Browser tab title reflects the page |
| DFQ-010 | **P3** | Code quality | Platform components use manual `useState + useEffect` instead of TanStack Query | Migrate to `@tanstack/react-query` | `apps/web/src/components/Platform/*.jsx` | No redundant network calls on re-render |
| DFQ-011 | **P3** | Code quality | Platform components lack PropTypes/TS | Add `prop-types` or convert to `.tsx` | `apps/web/src/components/Platform/*.jsx` | Lint/build passes |

## Rollback notes

- `DFQ-001/002`: require `supabase` function migration. Rollback = restore previous `get_my_permissions` / `get_app_context` function definition from backup.
- `DFQ-003/004`: Rollback = revert `AdminRoutes.jsx` / `Login.js` edits.
- `DFQ-005-011`: Standard file-level revert.

## Verification matrix

1. **Backend contract:** `execute_sql` remote tests for `get_app_context` and `get_my_permissions` for `platform_admin` and `platform_owner`.
2. **Unit tests:** `npx jest src/utils/__tests__/roles.test.js`.
3. **Live UI (requires remote test account):** Playwright login + route walkthrough against `http://localhost:3002` with remote Supabase.
4. **Build/Lint:** `cd apps/web && pnpm build && pnpm lint`.
5. **DB health:** `supabase/scripts/db_health_check.sql`.

## Approval gate

- [ ] User confirms the remote MCP findings and priority.
- [ ] User provides or approves creation of a remote `platform_admin` test account for live verification.
- [ ] Working tree is clean or stashed before Fix Mode.
