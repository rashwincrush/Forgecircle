# Fix Queue — `platform_admin` Autopilot

**Run:** `reports/fados-runs/2026-08-01-0505/`  
**Mode:** Discovery / read-only — fixes require user approval and a clean working tree

---

## Fix Queue

| ID | Severity | Area | Finding | Proposed Fix | Files to Change | Verification |
|----|----------|------|---------|--------------|-----------------|--------------|
| FQ-001 | **P0** | Routing | `AdminGate` blocks `/platform/*` for pure `platform_admin` because `isAdmin` checks `admin.console.access`/`tenant.members.manage` | Remove `AdminGate` from `/platform/*` routes OR introduce a `PlatformGate` using `isPlatformLevelUser`/`isAdminLike`; keep `ProtectedRoute` as the permission source of truth | `apps/web/src/routes/AdminRoutes.jsx`, `apps/web/src/components/Admin/AdminGate.js` (or new `PlatformGate.js`) | Log in as a pure `platform_admin`; navigate to `/platform`, `/platform/tenants`, `/platform/packages` without redirect |
| FQ-002 | **P0** | Auth / Onboarding | Post-login redirect uses `user_metadata.role` (often `admin`) instead of canonical `getUserRole()` | In `Login.js`, after a successful sign-in, defer the home-path decision until `AuthContext.appContext` resolves and use `getUserRole()` / `getEffectiveRole(appContext)` | `apps/web/src/components/Auth/Login.js` | Live Playwright: `platform_admin` test account lands on `/platform` after login |
| FQ-003 | **P1** | Testing | `roles.test.js` fails 4 assertions because it still expects the pre-RC-1/RC-2 role mapping | Update test fixtures and expectations to match canonical `capabilityAdapter.js`, `roleIdentity.js`, and `roleRouting.js` | `apps/web/src/utils/__tests__/roles.test.js` | `npx jest src/utils/__tests__/roles.test.js` passes |
| FQ-004 | **P1** | Data / Seeding | `V2_PLATFORM_ADMIN_EMAIL` test account is a hybrid tenant admin + platform admin, masking the `AdminGate` bug | Create a **pure** `platform_admin` test account for E2E; or document that the existing account is hybrid and add an assertion in the demo spec | `apps/web/.env.e2e.local` (config), seed SQL, `tests/e2e/fixtures/canonicalAccounts.ts` | `get_app_context` for the pure account has only platform permissions, no `admin.console.access` |
| FQ-005 | **P2** | SEO / UX | Platform pages lack dynamic `document.title` | Set `document.title` in each platform page component | `apps/web/src/components/Platform/*.jsx` | Browser tab title reflects the page (e.g., "Tenants | ForgeCircle") |
| FQ-006 | **P2** | Accessibility | Axe-core reports "Some page content is not contained by landmarks" on `/platform` and `/platform/tenants` | Wrap main content in a `<main>` landmark; ensure sidebar is `<nav>` and page regions use proper landmarks | `apps/web/src/components/Platform/PlatformDashboard.jsx`, `TenantListPage.jsx`, shell layout | No axe errors in dev console on platform pages |
| FQ-007 | **P2** | UI/UX | `get_current_user_flags` returns tenant role (`admin`) for a user whose canonical role is `platform_admin` | Update `get_current_user_flags()` (or its consumer) to return the effective role from `get_app_context` / platform membership when a platform role exists | `supabase/migrations/*` function body for `get_current_user_flags`, `AuthContext.js` consumer | Header and user menu show "Platform Admin" for hybrid users |
| FQ-008 | **P2** | UI/UX | Hardcoded `/admin/super-admin` and `/admin/tenants` paths in `PlatformTenantSetupPage.jsx` | Replace hardcoded strings with the canonical `/platform/tenants` paths | `apps/web/src/pages/PlatformTenantSetupPage.jsx` | Search repo for remaining hardcoded super-admin paths; no `404` on tenant setup |
| FQ-009 | **P3** | Performance | Platform pages use manual `useState + useEffect` instead of TanStack Query | Migrate data fetching to `@tanstack/react-query` hooks for caching, stale-time, and background refetch | `apps/web/src/components/Platform/*.jsx` | No redundant network calls on re-render; stale data handled |
| FQ-010 | **P3** | Code Quality | Platform components lack PropTypes/TypeScript prop validation | Add `prop-types` or convert to `.tsx` for key props | `apps/web/src/components/Platform/*.jsx` | Lint/build passes |

## Rollback Notes

| Fix | Rollback action |
|-----|-----------------|
| FQ-001 | Revert `AdminRoutes.jsx` to wrap `/platform/*` in `AdminGate` |
| FQ-002 | Revert `Login.js` home-path logic to use `user_metadata.role` |
| FQ-003 | Revert `roles.test.js` to previous commit |
| FQ-004 | Restore previous `.env.e2e.local` or seed state |
| FQ-005-FQ-010 | Revert respective file edits |

## Test Matrix for Fix Verification

1. **Unit:** `npx jest src/utils/__tests__/roles.test.js`
2. **Live (headless):** `node reports/fados-runs/2026-08-01-0505/platform_admin_live_inspector.js` (or a permanent spec in `tests/e2e/demo/`)
3. **Build:** `cd apps/web && pnpm build`
4. **Lint:** `cd apps/web && pnpm lint`
5. **DB health check:** `supabase/scripts/db_health_check.sql` (if any function changes)

## Approval Gate

Do **not** proceed to Fix Mode until:
- [ ] User explicitly approves this queue
- [ ] Working tree is reviewed (175 changed files, 30+ untracked migrations, `PackageManagementConsole.jsx` deleted)
- [ ] A clean branch or stash plan is agreed
- [ ] Production deployment window is confirmed
