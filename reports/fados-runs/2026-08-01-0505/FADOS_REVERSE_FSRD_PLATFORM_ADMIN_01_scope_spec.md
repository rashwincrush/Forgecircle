# Reverse FSRD — `platform_admin` (Part 1: Scope & Canonical Spec)

**Persona:** `ReverseEngineeringOS` from Founder OS DB (canonical reverse engineering / code-archaeology persona)  
**Role under audit:** `platform_admin`  
**Date:** 2026-08-01 (live run against remote Supabase)  
**Existing related work:** `apps/reports/role_ia_audit_2026-08-02/` (role identity architecture audit) and `apps/reports/fsrd_platform_owner_2026-08-02/CLOSURE_REPORT.md` (parallel platform_owner FSRD)

---

## SCOPE FREEZE BLOCK

| Field | Value |
|-------|-------|
| User request | Reverse-audit / reverse-engineer the `platform_admin` role from canonical spec through to implementation; identify all gaps and issues. |
| Interpreted task | Reconstruct what the `platform_admin` role is *supposed* to do, then trace how the DB, backend functions, RLS, and frontend actually implement it, flagging every drift. |
| In scope | `public.role_catalog`, `public.role_permissions`, `public.permission_catalog`; backend functions `get_my_permissions`, `get_app_context`, `can_access_feature`, `has_platform_permission_for_user`, `is_admin_like`, RLS policies on platform/tenant tables; `apps/web/src/routes/AdminRoutes.jsx`, `apps/web/src/components/Admin/AdminGate.js`, `apps/web/src/contexts/AuthContext.js`, `apps/web/src/utils/capabilityAdapter.js`, `apps/web/src/utils/roleRouting.js`, `apps/web/src/utils/roleIdentity.js`, `apps/web/src/hooks/useSidebarNavigation.js`, `apps/web/src/navigation/sidebarNav.js`, `apps/web/src/components/Auth/Login.js`; live UI evidence from `platform-admin-pure@forgecircle.test` and `platform-admin-hybrid@forgecircle.test` walkthroughs. |
| Out of scope | Actual code patches, seed/migration edits, PII cleanup beyond deletion of raw RPC artifacts, other roles unless they illuminate `platform_admin`. |
| Allowed actions | Read-only file and DB inspection; create markdown reports; delete raw PII artifacts we created. |
| Forbidden actions | Push migrations, edit source code, deploy, touch secrets/credentials, run destructive SQL. |
| Risk level | 2 (read-only, but touches production remote DB) |
| Touches production | true (read-only queries) |
| Touches secrets | false (no secret reads) |
| Required confirmation | User explicitly requested the drill; proceeding under `ReverseEngineeringOS` read-only mode. |

---

## 1. Canonical role definition

### 1.1 `public.role_catalog`

| Column | Value |
|--------|-------|
| `name` | `platform_admin` |
| `display_name` | Platform Admin |
| `description` | Platform-wide administration — manages tenants, packages, entitlements |
| `layer` | `platform` |
| `is_platform_role` | true |
| `is_tenant_role` | false |
| `priority` | 20 (below `platform_owner` at 10) |
| `is_deprecated` | false |

### 1.2 Expected story (from role architecture audit)

The `platform_admin` is a platform staff role. It operates at the SaaS-operator level:

- Manages tenants (create, edit, suspend, configure).
- Manages packages and feature coverage.
- Manages entitlements.
- Can send platform email / templated email.
- Can access support tickets.
- Can configure SMTP and storage backup.
- Does **NOT** have tenant admin console access (no `admin.console.access`).
- Does **NOT** manage tenant members or content.
- Does **NOT** have `platform.roleplay.swap` (founder cockpit / roleplay swap is `platform_owner` only).

### 1.3 Canonical permissions from `public.role_permissions`

Live remote query (`platform_admin`):

| Permission | `is_platform_level` | `category` | Should be in role? |
|------------|--------------------|------------|-------------------|
| `notifications.access` | false | notifications | base profile permission (✅) |
| `platform.email.send` | true | platform | ✅ |
| `platform.email.send_templated` | true | platform | ✅ |
| `platform.entitlements.manage` | true | platform | ✅ |
| `platform.packages.manage` | true | platform | ✅ |
| `platform.security.alert` | true | platform | ✅ (access-control / security alerts) |
| `platform.settings.manage` | true | platform | ⚠️ not listed in prior role audit; present in DB |
| `platform.smtp.configure` | true | platform | ✅ |
| `platform.storage.backup` | true | platform | ✅ |
| `platform.support.access` | true | platform | ✅ |
| `platform.tenants.manage` | true | platform | ✅ |
| `platform.users.invite` | true | platform | ✅ |
| `profile.settings.access` | false | profile | base profile permission (✅) |

**Total:** 13 rows in `role_permissions` (11 platform-level + 2 base user permissions).

### 1.4 Permission catalog — all platform-level permissions

```sql
SELECT name FROM public.permission_catalog WHERE is_platform_level = true;
```

Result:

1. `platform.email.send`
2. `platform.email.send_templated`
3. `platform.entitlements.manage`
4. `platform.impersonation.start`
5. `platform.packages.manage`
6. `platform.roleplay.swap`
7. `platform.security.alert`
8. `platform.settings.manage`
9. `platform.smtp.configure`
10. `platform.storage.backup`
11. `platform.support.access`
12. `platform.tenants.manage`
13. `platform.users.invite`

`platform.impersonation.start` and `platform.roleplay.swap` are **NOT** in `role_permissions` for `platform_admin` but **ARE** platform-level. This is the first spec ↔ implementation gap.

---

## 2. Expected UI surface (from `role_ia_audit_2026-08-02` + `sidebarNav.js`)

### 2.1 Sidebar hub

Only the **Platform Operations** hub should be visible to `platform_admin` (when `admin_console_enabled` flag is on). Expected items:

| Item | Route | Required permission |
|------|-------|---------------------|
| Dashboard | `/platform` | `platform.tenants.manage` |
| Platform Health | `/platform/health` | `platform.tenants.manage` |
| Tenants | `/platform/tenants` | `platform.tenants.manage` |
| Create Tenant | `/platform/tenants/new` | `platform.tenants.manage` |
| Packages | `/platform/packages` | `platform.packages.manage` |
| Template Studio | `/platform/template-studio` | `platform.tenants.manage` |
| Platform Users | `/platform/users` | `platform.users.invite` |
| Feature Coverage | `/platform/feature-coverage` | `platform.packages.manage` |
| Access Control | `/platform/access-control` | `platform.security.alert` (also marked `superAdminOnly` in code) |
| Support Tickets | `/admin/support` | `platform.support.access` |

### 2.2 Header

Standard header items (profile, notifications, help, logout). `Messages` and `Notifications` are shown but may be tenant-scoped; a pure platform admin has no tenant, so tenant-scoped items should be hidden.

### 2.3 Home dashboard

Canonical `getRoleHomePath('platform_admin')` returns `/platform`.

---

## 3. Reference artifacts

- `apps/reports/role_ia_audit_2026-08-02/05_role_audit_platform_roles.md` — prior role identity audit for all platform roles.
- `apps/reports/role_ia_audit_2026-08-02/07_root_causes_and_fix_plan.md` — root cause analysis (some fixes already in code, some caused regressions).
- `reports/fados-runs/2026-08-01-0505/FADOS_LIVE_UI_EVIDENCE_PLATFORM_ADMIN.md` — live Playwright walkthrough against remote test accounts created in this session.
