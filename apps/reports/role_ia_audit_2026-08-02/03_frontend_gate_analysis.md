# Part 3: Frontend Gate Analysis — How the UI Filters Per Role

**Source:** Code analysis of the frontend gate chain

---

## The Gate Chain (5 layers)

```
User logs in
  → AuthContext loads get_app_context() RPC
  → AuthContext resolves: role, permissions, isAdmin, isSuperAdmin, isPlatformLevel
  → Router renders routes (AdminRoutes.jsx)
    → ProtectedRoute checks: requiredPermission
    → AdminGate checks: isAdmin
  → Sidebar renders (useSidebarNavigation.js)
    → filterNavGroups() filters groups by: adminOnly, platformOnly, tenantScoped, etc.
    → filterNavItem() filters items by: employerOnly, employerHidden, platformOnly, etc.
  → Header renders (Header.js)
    → Role-gated items: Company link (employer only), Quick Action (role-specific)
    → Universal items: Profile, Security, Notifications, Help, Contact, Logout
```

---

## Layer 1: AuthContext (role + permission resolution)

**File:** `AuthContext.js`

```javascript
// Line 1102: isAdmin is derived from canonical permissions
const isAdmin = isAdminLevelUser(canonicalPermissions);

// isAdminLevelUser checks:
// ADMIN_CONSOLE_PERMISSIONS = ['admin.console.access', 'platform.tenants.manage', 'tenant.members.manage']
// SUPER_ADMIN_PERMISSIONS = ['platform.tenants.manage', 'platform.users.invite']
// isAdminLevelUser = hasAnyPermission(perms, [...ADMIN_CONSOLE_PERMISSIONS, ...SUPER_ADMIN_PERMISSIONS])
```

**Who passes `isAdmin = true`:**

| Role | Has `admin.console.access`? | Has `platform.tenants.manage`? | Has `tenant.members.manage`? | `isAdmin` |
|------|---------------------------|-------------------------------|------------------------------|-----------|
| platform_owner | No | **Yes** | No | **true (LEAK)** |
| platform_admin | No | **Yes** | No | **true (LEAK)** |
| customer_success_manager | No | **Yes** | No | **true (LEAK)** |
| account_manager | No | **Yes** | No | **true (LEAK)** |
| implementation_officer | No | **Yes** | No | **true (LEAK)** |
| platform_support | No | No | No | false (clean) |
| institute_owner | **Yes** | No | **Yes** | true (correct) |
| tenant_admin | **Yes** | No | **Yes** | true (correct) |
| admin | **Yes** | No | No | true (correct) |
| placement_officer | No | No | No | false (clean) |
| employer | No | No | No | false (clean) |
| alumni | No | No | No | false (clean) |
| student | No | No | No | false (clean) |

**5 platform roles incorrectly pass `isAdmin = true`.**

---

## Layer 2: ProtectedRoute (route-level permission gate)

**File:** `ProtectedRoute.js`

```javascript
// Line 90: Canonical permission gate
if (requiredPermission && !effectiveHasPermission(requiredPermission)) {
  return <Navigate to="/access-denied" />;
}
```

This gate is **correct** — it checks the exact permission required. The problem is that many admin routes require `admin.console.access` which platform roles don't have, BUT they pass `AdminGate` which is a second gate that uses `isAdmin` (the leaky check).

---

## Layer 3: AdminGate (admin console gate)

**File:** `AdminGate.js`

```javascript
// Line 22: AdminGate checks isAdmin (the LEAKY check)
if (isAdmin) return children;
return <Navigate to="/" replace />;
```

**Who passes AdminGate:**

| Role | `isAdmin` | Passes AdminGate? | Should pass? |
|------|-----------|-------------------|-------------|
| platform_owner | true (leak) | **Yes** | **No** |
| platform_admin | true (leak) | **Yes** | **No** |
| customer_success_manager | true (leak) | **Yes** | **No** |
| account_manager | true (leak) | **Yes** | **No** |
| implementation_officer | true (leak) | **Yes** | **No** |
| platform_support | false | No | No (correct) |
| institute_owner | true | Yes | Yes (correct) |
| tenant_admin | true | Yes | Yes (correct) |
| admin | true | Yes | Yes (correct) |

**5 platform roles incorrectly pass AdminGate.**

However, ProtectedRoute's `requiredPermission` check runs BEFORE AdminGate. So a route requiring `tenant.content.moderate` will block a platform_owner (who doesn't have that permission) BEFORE AdminGate is reached.

**But routes requiring `admin.console.access` will block platform roles correctly** (they don't have it).

**The real leak is in the SIDEBAR, not the routes.** The sidebar uses `isAdmin` to show/hide groups, not `requiredPermission`. So the platform owner SEES the admin sidebar items but gets "Access Denied" when clicking most of them.

---

## Layer 4: Sidebar Filtering (useSidebarNavigation.js)

**File:** `useSidebarNavigation.js`

### Group-Level Filters

| Filter | Line | What It Does | Who Passes |
|--------|------|-------------|-----------|
| `group.adminOnly && !ctx.isAdmin` | 144 | Hide group if not admin | Platform roles pass (leak) |
| `group.superAdminOnly && !ctx.isSuperAdmin` | 146 | Hide group if not super admin | institute_owner passes (leak from roleIdentity.js) |
| `group.employerOnly && ctx.role !== 'employer'` | 148 | Hide group if not employer | Only employer passes |
| `group.employerHidden && ctx.role === 'employer'` | 150 | Hide group if employer | Employer blocked |
| `group.platformOnly && !ctx.isPlatformLevel` | 152 | Hide group if not platform | Only platform roles pass |
| `group.platformSupportOnly && !ctx.isPlatformSupport` | 154 | Hide group if not platform_support | Only platform_support passes |
| `group.tenantScoped && ctx.isPlatformLevel && !ctx.hasTenantRole` | 156 | Hide tenant group from pure platform users | Platform roles without tenant role blocked |

### Item-Level Filters

| Filter | Line | What It Does |
|--------|------|-------------|
| `item.employerOnly && !isEmployer(ctx.role)` | 62 | Hide if not employer |
| `item.employerHidden && isEmployer(ctx.role)` | 64 | Hide if employer |
| `item.platformOnly && !ctx.isPlatformLevel` | 67 | Hide if not platform |
| `item.platformSupportOnly && !ctx.isPlatformSupport` | 69 | Hide if not platform_support |
| `item.tenantScoped && ctx.isPlatformLevel && !ctx.hasTenantRole` | 72 | Hide tenant item from pure platform users |
| `item.adminOnly` | 89 | Show if `ctx.isAdmin` (LEAK) |
| `item.superAdminOnly && !ctx.isSuperAdmin` | 91 | Hide if not super admin |

### Role-Exclusive Sidebars

| Role | Logic | Lines |
|------|-------|-------|
| `placement_officer` | Only sees groups in `PLACEMENT_ALLOWED_GROUPS` | 116-124 |
| `platform_support` | Only sees groups in `SUPPORT_ALLOWED_GROUPS` | 130-138 |

---

## Layer 5: Header (Header.js)

### Universal Items (all authenticated roles)

| Item | Route | Gating |
|------|-------|--------|
| Profile | `/profile` | None — all roles |
| Security | `/profile/security` | None — all roles |
| Notification Settings | `/settings/notifications` | None — all roles |
| Help | `/help` | None — all roles |
| Contact | `/contact` | None — all roles |
| Logout | — | None — all roles |
| Messages popover | `/messages` | None — all roles |
| Notifications bell | — | None — all roles |

### Role-Gated Items

| Item | Route | Gating | Who Sees |
|------|-------|--------|---------|
| Company Details | `/company` | `isEmployer(userRole)` | employer only |
| Quick Action: Post Job | `/jobs/post` | `role === 'employer'` | employer only |
| Quick Action: Invite | `/admin/invites` | `role === 'super_admin' \|\| 'admin'` | admin, super_admin (legacy alias) |
| Quick Action: New Drive | `/admin/placement-drives/new` | `role === 'placement_officer'` | placement_officer only |

### Header Issues

1. **Quick Action "Invite" uses legacy `super_admin` role** — `platform_owner` and `platform_admin` won't see it because the check is `quickActions[getEffectiveRole(userRole)]` and the effective role is `platform_owner`, not `super_admin`.

2. **Messages popover is shown to ALL roles** — including platform_owner, platform_admin, platform_support. Platform-level roles should NOT have tenant-scoped DM threads.

3. **Notifications bell is shown to ALL roles** — platform-level roles should get platform-level alerts, not tenant notifications.

---

## The Complete Gate Flow for platform_owner

```
1. User logs in as platform_owner
2. AuthContext calls get_app_context()
3. DB returns: permissions = ['platform.tenants.manage', 'platform.users.invite', ...]
4. AuthContext resolves:
   - role = 'platform_owner'
   - isAdmin = true (LEAK: platform.tenants.manage in ADMIN_CONSOLE_PERMISSIONS)
   - isSuperAdmin = true (correct: platform.tenants.manage in SUPER_ADMIN_PERMISSIONS)
   - isPlatformLevel = true (correct)
   - hasTenantRole = false (correct — no tenant membership)

5. Sidebar renders:
   - Home group: visible (platformOnly: true, isPlatformLevel: true → passes)
   - Platform Operations group: visible (platformOnly: true → passes)
   - People group: visible (adminOnly: true, isAdmin: true → passes LEAK)
   - Content & Approvals group: visible (adminOnly: true, isAdmin: true → passes LEAK)
   - Analytics group: visible (adminOnly: true, isAdmin: true → passes LEAK)
   - Data Tools group: visible (adminOnly: true, isAdmin: true → passes LEAK)
   - Platform Settings group: visible (adminOnly: true, isAdmin: true → passes LEAK)
   - Security & Support group: visible (adminOnly: true, isAdmin: true → passes LEAK)
   - Directory group: hidden (tenantScoped: true, isPlatformLevel: true, hasTenantRole: false → blocked)
   - Opportunities group: hidden (tenantScoped: true → blocked)
   - Mentorship group: hidden (tenantScoped: true → blocked)
   - Communities group: hidden (tenantScoped: true → blocked)

6. Routes:
   - /platform/* routes: accessible (requiredPermission: platform.tenants.manage → passes)
   - /admin/worklist: ProtectedRoute checks admin.console.access → BLOCKED → redirect to /access-denied
   - /admin/users: ProtectedRoute checks tenant.members.manage → BLOCKED → redirect to /access-denied
   - /admin/analytics: ProtectedRoute checks tenant.content.moderate → BLOCKED → redirect to /access-denied
   - /admin/settings: ProtectedRoute checks tenant.settings.manage → BLOCKED → redirect to /access-denied
   - /admin/invites: ProtectedRoute checks platform.users.invite → PASSES → AdminGate checks isAdmin → PASSES → accessible
   - /admin/support: ProtectedRoute checks admin.console.access → BLOCKED

7. Result:
   - Platform owner sees 7 admin sidebar groups (24 items)
   - Clicking most of them → "Access Denied" error
   - Clicking /admin/invites → works (has platform.users.invite)
   - Clicking /founder-cockpit → works (has platform.tenants.manage)
   - Confusing, broken UX
```

---

## The Complete Gate Flow for institute_owner

```
1. User logs in as institute_owner
2. AuthContext calls get_app_context()
3. DB returns: permissions = ['admin.console.access', 'tenant.members.manage', ...]
4. AuthContext resolves:
   - role = 'institute_owner'
   - isAdmin = true (correct: has admin.console.access)
   - isSuperAdmin = true (LEAK: roleIdentity.js hardcodes institute_owner into isSuperAdmin)
   - isPlatformLevel = false (correct: no platform.tenants.manage)
   - hasTenantRole = true (correct: has tenant membership)

5. Sidebar renders:
   - Home group: visible
   - Admin groups (6): visible (adminOnly: true, isAdmin: true → passes correctly)
   - Platform Operations group: visible (platformOnly: true, isPlatformLevel: false → BLOCKED)
     BUT: superAdminOnly items inside might show if any exist
   - Directory, Opportunities, Mentorship, Communities: visible (tenantScoped, hasTenantRole: true → passes)

6. Routes:
   - /admin/* routes: accessible (has admin.console.access + tenant.* permissions)
   - /platform/* routes: BLOCKED (no platform.tenants.manage)
   - /founder-cockpit: ProtectedRoute checks platform.tenants.manage → BLOCKED

7. Result:
   - institute_owner sees correct tenant admin tools
   - Does NOT see platform operations (correct)
   - Does NOT see founder cockpit (correct)
   - BUT: isSuperAdmin = true could leak superAdminOnly items if any exist in sidebar
   - Home dashboard is /super-admin-dashboard (WRONG — should be /admin-dashboard)
```

---

## Summary of Gate Issues

| Gate | Issue | Affected Roles | Severity |
|------|-------|---------------|----------|
| `isAdminLevelUser()` | `platform.tenants.manage` in `ADMIN_CONSOLE_PERMISSIONS` | 5 platform roles | P0 |
| `isSuperAdmin()` (roleIdentity.js) | `institute_owner` hardcoded as super admin | institute_owner | P1 |
| `getRoleHomePath()` | `institute_owner` → `/super-admin-dashboard` | institute_owner | P1 |
| Header quick action | Uses legacy `super_admin` key instead of canonical roles | platform_owner, platform_admin | P2 |
| Header messages | Shown to all roles including platform-level | 6 platform roles | P2 |
| Header notifications | Shown to all roles, not role-differentiated | All roles | P3 |
