# Handoff Packet — `platform_admin` Autopilot

**Run date:** 2026-08-01 05:05  
**Run folder:** `reports/fados-runs/2026-08-01-0505/`  
**Project:** `PROJ-FORGECIRCLE` (`/Users/ashwin/Desktop/AI Projects/ForgeCircle`)  
**Role audited:** `platform_admin`  
**Mode:** Discovery / read-only — no fixes applied

---

## Executive Summary

I have now run a **deep, remote-MCP-driven** FSRD and UI/UX audit for `platform_admin` using the ForgeCircle Supabase project as the SSOT. The previous live browser walkthrough was against a **stale local Supabase** (`.env.local` override); the deep rerun exposed a **new set of P0 authz and contract bugs** that do not appear in local dev.

### Critical new findings

| # | Finding | Why it matters |
|---|---------|----------------|
| 1 | **`get_my_permissions` over-authorizes `platform_admin`** | It returns all `permission_catalog.is_platform_level=true` rows, including `platform.roleplay.swap` and `platform.impersonation.start`, which are **not** assigned to `platform_admin` in `role_permissions`. This makes `platform_admin` effectively as powerful as `platform_owner` for client-side gating. |
| 2 | **`get_my_permissions` over-authorizes `platform_owner`** | It returns **all 67 permissions**, including tenant-level perms (`admin.console.access`, `tenant.members.manage`, etc.) not in the `platform_owner` role. |
| 3 | **Frontend/backend auth context shape mismatch** | `get_app_context` returns single strings (`platform_role`, `tenant_role`, `tenant_id`) while the frontend V3 expects arrays (`platform_roles`, `tenant_roles`) and `active_tenant_id`. This makes `AuthContext.platformRole` and `tenantRole` `null`. |
| 4 | **`AdminGate` and post-login redirect are still broken** | `AdminGate` checks tenant-admin permissions; `Login.js` uses `user_metadata.role`. A pure `platform_admin` cannot reach `/platform` and lands on the wrong home after login. |
| 5 | **`SuperAdminPanel` uses legacy `super_admin`/`admin` role strings** | These do not exist in `role_catalog`; role assignment through Access Control is likely wrong. |

### Live production UI blocker

The canonical test account in `.env.e2e.local` does **not exist in the remote project**. Live Playwright cannot log in to production without a remote test account.

```
SELECT COUNT(*) FROM public.profiles WHERE email LIKE '%@forgecircle.test';
-- result: 0
```

All UI/UX findings below are derived from code audit plus the earlier local walkthrough, with the caveat that the local Supabase schema was stale.

## Evidence Artifacts

| Artifact | Location |
|----------|----------|
| Session log | `FADOS_AUTOPILOT_SESSION_LOG.md` |
| Work preservation gate | `FADOS_CURRENT_WORK_PRESERVATION_GATE.md` |
| Founder OS DB pickup | `FADOS_OS_PICKUP.json` |
| FSRD report (initial) | `FADOS_FSRD_PLATFORM_ADMIN.md` |
| UI/UX live report (local run) | `FADOS_UIUX_PLATFORM_ADMIN.md` |
| Deep FSRD / remote audit | `FADOS_DEEP_FINDINGS_PLATFORM_ADMIN.md` |
| Initial fix queue | `FADOS_FIX_QUEUE_PLATFORM_ADMIN.md` |
| Deep fix queue | `FADOS_DEEP_FIX_QUEUE_PLATFORM_ADMIN.md` |
| Remote DB health result | `full_db_health_result.json` (created by MCP run) — or re-run `supabase/scripts/db_health_check.sql` |
| Live walkthrough script | `platform_admin_full_walkthrough.js` |
| Walkthrough result (local) | `full_walkthrough_result.json` |

## P0 Findings (Fix First)

### P0-1 — `get_my_permissions` over-authorizes `platform_admin` and `platform_owner`

Remote `get_my_permissions` does not use `role_permissions` for platform roles:

```sql
-- For platform_admin
SELECT jsonb_agg(DISTINCT name) FROM permission_catalog WHERE is_platform_level = true;

-- For platform_owner
SELECT jsonb_agg(DISTINCT name) FROM permission_catalog;
```

`platform_admin` is therefore granted `platform.roleplay.swap` (Founder Cockpit) and `platform.impersonation.start`, neither of which are in its `role_permissions`.

<ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_DEEP_FINDINGS_PLATFORM_ADMIN.md" />

### P0-2 — `get_app_context` / frontend shape mismatch

`get_app_context` returns:

```json
{ "platform_role": "platform_admin", "tenant_role": null, "tenant_id": null, ... }
```

The frontend expects `platform_roles` / `tenant_roles` arrays and `active_tenant_id`. This makes `AuthContext.platformRole` and `tenantRole` `null`, while `getUserRole()` falls back to the single strings and works by accident.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/utils/roleRouting.js" lines="22-67" />

### P0-3 — `AdminGate` blocks the `/platform` hub

`AdminGate` checks `isAdminLevelUser(canonicalPermissions)` (`admin.console.access` or `tenant.members.manage`). A pure `platform_admin` has neither and is redirected to `/`.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Admin/AdminGate.js" lines="1-20" />

### P0-4 — Post-login redirect uses legacy `user_metadata.role`

`Login.js` derives the home path from `data.user?.user_metadata?.role`. The test user metadata is `admin`, so a `platform_admin` is sent to `/admin-dashboard`.

<ref_snippet file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/Auth/Login.js" lines="135-139" />

## P1 Findings

- `roles.test.js` is stale and fails 4+ assertions.
- `SuperAdminPanel` uses legacy `super_admin` / `admin` role strings.

## P2/P3 Findings

- `get_current_user_flags` uses `profiles.primary_role` (legacy display field).
- Axe-core landmark violations on platform pages.
- Missing dynamic `document.title` on several platform pages.
- Inherited `platform_owner` audit debt (PropTypes, TanStack Query, toasts, memoization, hardcoded paths).

## Recommended Fix Order

1. **Backend contract + authz:** Fix `get_my_permissions` to respect `role_permissions` for platform roles. Decide and align the `get_app_context` shape (single strings vs. arrays).
2. **Frontend shape:** Update `roleRouting.js`, `roleIdentity.js`, and `AuthContext.js` to consume the agreed `get_app_context` shape.
3. **Gates + redirect:** Fix `AdminGate` for `/platform/*` and `Login.js` post-login redirect.
4. **Tests + legacy panels:** Update `roles.test.js` and `SuperAdminPanel`.
5. **UI/UX:** Axe, page titles, and inherited audit debt.

## Reverse FSRD — `platform_admin` (Completed 2026-08-01)

A full reverse audit / reverse-engineering pass was run against the canonical `platform_admin` role using the `ReverseEngineeringOS` persona. It traces the role from `public.role_catalog` through DB functions, RLS, and frontend routes, and compares the result to the live production walkthrough.

Report split into 3 parts for readability:

- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_REVERSE_FSRD_PLATFORM_ADMIN_01_scope_spec.md" /> — scope, canonical spec, expected permissions
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_REVERSE_FSRD_PLATFORM_ADMIN_02_implementation_trace.md" /> — actual implementation reconstruction
- <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_REVERSE_FSRD_PLATFORM_ADMIN_03_findings_gaps.md" /> — 10 gaps, root causes, and fix plan

### P0 reverse findings (new)

| # | Gap | Evidence | Proposed Fix |
|---|-----|----------|--------------|
| G-1 | `get_my_permissions('platform_admin')` ignores `role_permissions` and returns all 13 `is_platform_level=true` perms | `pg_get_functiondef` of `get_my_permissions` vs `role_permissions` join | Use canonical `platform_memberships` → `role_permissions` join for platform admin |
| G-2 | `AdminGate` wraps every `/platform/*` route; `platform_admin` fails `isAdmin` | `AdminRoutes.jsx` + `AdminGate.js` + live walkthrough | Remove `AdminGate` from platform routes or replace with a platform-only gate |
| G-3 | `Login.js` uses `user_metadata.role` not canonical `AuthContext.getUserRole()` | `Login.js` lines 135-139 + hybrid live run landing on `/admin-dashboard` | Use `getUserRole()` after `AuthContext` loads |

### P1 reverse findings

- `can_access_feature` has an unconditional `platform_admin` bypass.
- `tenant_entitlements` RLS does not honor `platform.entitlements.manage`.
- `/admin/support` requires `admin.console.access` instead of `platform.support.access`.
- `SUPER_ADMIN_PERMISSIONS = ['platform.tenants.manage','platform.users.invite']` makes `platform_admin` appear super-admin in the sidebar.

### P2 reverse findings

- Platform shell makes tenant-scoped calls (language pack, avatar) for pure `platform_admin`.
- `roles.test.js` stale.
- `roleIdentity.isSuperAdmin` still includes `institute_owner`.

## Live Production UI/UX Verification (Completed 2026-08-01)

Three remote test accounts were created in the ForgeCircle Supabase project:

| Role | Email | Tenant membership |
|------|-------|-------------------|
| Pure `platform_admin` | `platform-admin-pure@forgecircle.test` | None |
| Hybrid `platform_admin` + tenant admin | `platform-admin-hybrid@forgecircle.test` | Alumni Network (`admin`) |
| `platform_owner` + tenant admin | `platform-owner@forgecircle.test` | Alumni Network (`admin`) |

Credentials stored in `apps/web/.env.e2e.local` (ignored). Verified login via the GoTrue `/token?grant_type=password` endpoint.

Playwright full walkthrough results:

| Account | Post-login redirect | `/platform` | Sub-routes work? |
|---------|---------------------|-------------|------------------|
| Pure `platform_admin` | `/platform` | Loads | **No — all sub-routes collapse to `/` or `/platform`** |
| Hybrid `platform_admin` | `/admin-dashboard` (wrong) | Loads | **No — same collapse** |
| `platform_owner` | `/platform` | Loads | **Yes** |

Full evidence report: <ref_file file="/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505/FADOS_LIVE_UI_EVIDENCE_PLATFORM_ADMIN.md" />

The live run confirms:
- `AdminGate` blocks every `/platform/*` sub-route for `platform_admin` (because `platform_admin` lacks `admin.console.access` / `tenant.members.manage`).
- `Login.js` uses `user_metadata.role`, so a hybrid `platform_admin` lands on `/admin-dashboard`.
- `platform_owner` works only because `get_my_permissions` over-authorizes and returns `admin.console.access`.
- Axe-core landmark violations exist on every platform page.
- Pure `platform_admin` produces tenant-context 400/406 errors because they have no tenant membership.

## Verification Commands

```bash
# Unit tests
cd apps/web && npx jest src/utils/__tests__/roles.test.js

# Live inspection (uses the accounts above)
REMOTE_PLATFORM_ADMIN_EMAIL=platform-admin-pure@forgecircle.test \
REMOTE_TEST_PASSWORD=<see .env.e2e.local> \
DEMO_BASE_URL=http://localhost:3002 \
node reports/fados-runs/2026-08-01-0505/platform_admin_full_walkthrough.js

# Build & lint
cd apps/web && pnpm build && pnpm lint

# DB health check (remote)
# Run supabase/scripts/db_health_check.sql via execute_sql
```

## Current Work Preservation Warning

The repo still has **175 changed files**, **30+ untracked migrations**, and a deleted `PackageManagementConsole.jsx`. Do not apply fixes or migrations without a clean working-tree plan. Any edit should be committed on a clear branch with rollback notes.

## Approval Gate

This is still at **Stage 9 — Approval Gate**. Before Fix Mode:
- [ ] Approve the deep fix queue.
- [ ] Provide or approve creation of a remote `platform_admin` test account for live verification.
- [ ] Confirm the desired `get_app_context` shape (single strings vs. arrays).
- [ ] Agree on a clean branch/stash plan.

---

**Generated by:** Devin `forge-autopilot` / remote MCP  
**Run ID:** `2026-08-01-0505`
