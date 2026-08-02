# Part 7: Root Causes & Fix Plan

**Schema:** `public` (V2 canonical)
**Mode:** Discovery → Fix Plan (no implementation yet)

---

## Root Causes (Ranked by Severity)

### RC-1: `platform.tenants.manage` in `ADMIN_CONSOLE_PERMISSIONS` (P0)

**File:** `apps/web/src/utils/capabilityAdapter.js` line 28-32
**Impact:** 5 platform roles (platform_owner, platform_admin, CSM, AM, IO) see 24 leaked admin sidebar items and pass AdminGate incorrectly.
**Evidence:**
- `ADMIN_CONSOLE_PERMISSIONS = ['admin.console.access', 'platform.tenants.manage', 'tenant.members.manage']`
- `isAdminLevelUser()` checks `[...ADMIN_CONSOLE_PERMISSIONS, ...SUPER_ADMIN_PERMISSIONS]`
- `AuthContext.js` line 1102: `isAdmin = isAdminLevelUser(canonicalPermissions)`
- `AdminGate.js`: `if (isAdmin) return children`
- `useSidebarNavigation.js` line 89: `if (item.adminOnly) { if (ctx.isAdmin) → show }`

**Why it's wrong:** `platform.tenants.manage` is a platform-level permission. It should NOT grant tenant admin console access. A platform owner manages tenants, not tenant admin tools.

**Fix:** Remove `platform.tenants.manage` from `ADMIN_CONSOLE_PERMISSIONS`. Create a separate `PLATFORM_ADMIN_PERMISSIONS` array if needed for platform-level admin checks.

```javascript
// BEFORE (leaky):
const ADMIN_CONSOLE_PERMISSIONS = [
  'admin.console.access',
  'platform.tenants.manage',     // ← REMOVE THIS
  'tenant.members.manage',
];

// AFTER (clean):
const ADMIN_CONSOLE_PERMISSIONS = [
  'admin.console.access',
  'tenant.members.manage',
];
```

**Risk:** None — platform roles don't need admin console access. They have their own `/platform/*` routes.

---

### RC-2: `institute_owner` hardcoded in `isSuperAdmin()` (P1)

**File:** `apps/web/src/utils/roleIdentity.js` line 111-114
**Impact:** `institute_owner` is treated as a super admin in the UI, which could leak `superAdminOnly` items.
**Evidence:**
```javascript
export const isSuperAdmin = (roleOrContext) => {
  const role = toRole(roleOrContext);
  return role === 'platform_owner' || role === 'platform_admin' || role === 'institute_owner';
};
```

**Why it's wrong:** `institute_owner` is a TENANT role (priority 70, layer 'tenant' in role_catalog). He should NOT be treated as a platform super admin. He doesn't have `platform.tenants.manage` in the DB.

**Fix:** Remove `institute_owner` from `isSuperAdmin()`.

```javascript
// BEFORE:
return role === 'platform_owner' || role === 'platform_admin' || role === 'institute_owner';

// AFTER:
return role === 'platform_owner' || role === 'platform_admin';
```

**Risk:** Low — `superAdminOnly` items are rare. If institute_owner needs specific super-admin capabilities, they should be granted via permissions, not hardcoded identity.

---

### RC-3: `institute_owner` home dashboard is `/super-admin-dashboard` (P1)

**File:** `apps/web/src/utils/roleRouting.js` line 87-90
**Impact:** Institute owner lands on the platform owner's dashboard instead of the tenant admin dashboard.
**Evidence:**
```javascript
case 'platform_owner':
case 'platform_admin':
case 'institute_owner':           // ← WRONG
  return '/super-admin-dashboard';
```

**Why it's wrong:** Institute owner is a tenant role. He should see `/admin-dashboard` like other tenant admins.

**Fix:** Move `institute_owner` to the tenant admin dashboard case.

```javascript
// BEFORE:
case 'platform_owner':
case 'platform_admin':
case 'institute_owner':
  return '/super-admin-dashboard';

// AFTER:
case 'platform_owner':
case 'platform_admin':
  return '/super-admin-dashboard';
// ...
case 'institute_owner':           // ← Move here
case 'tenant_admin':
case 'admin':
  return '/admin-dashboard';
```

---

### RC-4: Platform Support can't access own home dashboard (P0)

**File:** `apps/web/src/routes/AdminRoutes.jsx` line 163
**Impact:** Platform Support's home is `/admin/support` but the route requires `admin.console.access` which platform_support doesn't have.
**Evidence:**
```javascript
// Route definition:
<Route path="/admin/support" element={
  <ProtectedRoute requiredPermission="admin.console.access">  // ← WRONG
    <AdminGate>
      <AdminSupportQueue />
    </AdminGate>
  </ProtectedRoute>
} />

// Platform Support permissions:
// platform.support.access, platform.impersonation.start
// Does NOT have admin.console.access
```

**Fix:** Change the required permission to `platform.support.access`.

```javascript
// BEFORE:
<ProtectedRoute requiredPermission="admin.console.access">

// AFTER:
<ProtectedRoute requiredPermission="platform.support.access">
```

Also remove `AdminGate` wrapper (platform_support is not admin-level):
```javascript
// BEFORE:
<ProtectedRoute requiredPermission="platform.support.access">
  <AdminGate>
    <AdminSupportQueue />
  </AdminGate>
</ProtectedRoute>

// AFTER:
<ProtectedRoute requiredPermission="platform.support.access">
  <AdminSupportQueue />
</ProtectedRoute>
```

---

### RC-5: Institute Owner has fewer permissions than Tenant Admin (P2)

**File:** `supabase/seed.sql` — role_permissions for institute_owner
**Impact:** Institute owner (P70) has only 9 permissions while tenant_admin (P60) has 22. Institute owner can't see Directory, Jobs, Mentorship, or Communities.
**Evidence:**
```
institute_owner (P70): 9 permissions — admin.console.access, tenant.content.moderate, tenant.members.*, tenant.owner.*, tenant.placement.manage, tenant.settings.manage
tenant_admin (P60): 22 permissions — all of the above + directory, events, groups, jobs, mentorship, messaging, news, notifications, etc.
```

**Why it's wrong:** Institute owner is the HIGHEST priority tenant role but has FEWER permissions than tenant_admin. He should have AT LEAST as many permissions.

**Fix:** Grant institute_owner all permissions that tenant_admin has, PLUS `tenant.owner.assign` and `tenant.owner.transfer` (which only institute_owner has).

**This is a DB migration, not a frontend fix.**

---

### RC-6: CSM / AM / IO have no dedicated UI (P2)

**File:** No role-specific sidebar groups, dashboards, or routes exist
**Impact:** 3 platform roles land on `/admin-dashboard` (tenant admin dashboard) with no role-specific experience.
**Evidence:**
- `getRoleHomePath()`: CSM, AM, IO all return `/admin-dashboard`
- `sidebarNav.js`: No CSM/AM/IO-specific groups
- `Header.js`: No CSM/AM/IO quick actions

**Fix Options:**
- **Option A:** Build dedicated dashboards and sidebar groups for each role
- **Option B:** Collapse CSM → platform_support, AM → platform_admin, IO → platform_admin
- **Option C:** Create a shared "Platform Staff" sidebar group with permission-gated items

**Recommendation:** Option C — shared group with permission-gated items. Fastest to implement, least scope creep.

---

### RC-7: Founder QA Cockpit accessible in production (P1)

**File:** `apps/web/src/routes/AdminRoutes.jsx` line 328-339
**Impact:** 5 platform roles can access a dev tool that says "Do not expose to end users".
**Evidence:**
```javascript
<Route path="/founder-cockpit" element={
  <ProtectedRoute requiredPermission="platform.tenants.manage">
    <FounderCockpit />
  </ProtectedRoute>
} />
```

**Fix:** Change required permission to `platform.roleplay.swap` (only platform_owner has it) OR gate behind `NODE_ENV === 'development'`.

```javascript
// Option A: Restrict to roleplay swap permission (only platform_owner)
<ProtectedRoute requiredPermission="platform.roleplay.swap">

// Option B: Dev-only
{import.meta.env.DEV && (
  <Route path="/founder-cockpit" element={...} />
)}
```

---

### RC-8: Messages shown to roles without `messaging.send` (P2)

**File:** `apps/web/src/components/Layout/Header.js`
**Impact:** 7 roles see the Messages popover but can't send messages.
**Fix:** Gate the Messages popover behind `hasPermission('messaging.send')` in Header.js.

---

### RC-9: Notifications bell shown to roles without `notifications.access` (P2)

**File:** `apps/web/src/components/Layout/Header.js`
**Impact:** 11 roles see the bell but may not have notification permissions.
**Fix:** Either grant `notifications.access` to all roles in DB, OR gate the bell behind the permission.

---

### RC-10: Quick Action uses legacy `super_admin` alias (P2)

**File:** `apps/web/src/components/Layout/Header.js` line 60-66
**Impact:** `platform_owner` and `platform_admin` don't get a quick action button.
**Fix:** Update the `quickActions` map to use canonical role names.

```javascript
// BEFORE:
super_admin: { ... },
admin: { ... },

// AFTER:
platform_owner: { label: 'Create Tenant', onClick: () => navigate('/platform/tenants/new'), show: true },
platform_admin: { label: 'Create Tenant', onClick: () => navigate('/platform/tenants/new'), show: true },
institute_owner: { label: 'Invite', onClick: () => navigate('/admin/invites'), show: true },
admin: { label: 'Invite', onClick: () => navigate('/admin/invites'), show: true },
```

---

## Fix Plan (Prioritized)

### Phase 1: Critical Fixes (P0) — Do First

| # | Fix | File(s) | Effort | Risk |
|---|-----|---------|--------|------|
| 1 | Remove `platform.tenants.manage` from `ADMIN_CONSOLE_PERMISSIONS` | `capabilityAdapter.js` | 1 line | None |
| 2 | Change `/admin/support` required permission to `platform.support.access` | `AdminRoutes.jsx` | 2 lines | None |
| 3 | Remove `AdminGate` wrapper from `/admin/support` routes | `AdminRoutes.jsx` | 4 lines | None |

**Impact:** Fixes 5 platform role sidebar leaks + fixes platform_support home access.

### Phase 2: High Priority Fixes (P1) — Do Second

| # | Fix | File(s) | Effort | Risk |
|---|-----|---------|--------|------|
| 4 | Remove `institute_owner` from `isSuperAdmin()` | `roleIdentity.js` | 1 line | Low |
| 5 | Move `institute_owner` home to `/admin-dashboard` | `roleRouting.js` | 2 lines | Low |
| 6 | Change Founder Cockpit permission to `platform.roleplay.swap` | `AdminRoutes.jsx` | 1 line | None |

**Impact:** Fixes institute_owner identity confusion + locks down Founder Cockpit.

### Phase 3: Medium Priority Fixes (P2) — Do Third

| # | Fix | File(s) | Effort | Risk |
|---|-----|---------|--------|------|
| 7 | Grant institute_owner all tenant_admin permissions | DB migration | Medium | Low |
| 8 | Gate Messages behind `messaging.send` | `Header.js` | 3 lines | Low |
| 9 | Grant `notifications.access` to all roles | DB migration | Small | None |
| 10 | Grant `profile.settings.access` to all roles | DB migration | Small | None |
| 11 | Update Quick Action map to canonical roles | `Header.js` | 10 lines | Low |
| 12 | Define CSM/AM/IO sidebar group | `sidebarNav.js` + `useSidebarNavigation.js` | Medium | Medium |

### Phase 4: Low Priority Fixes (P3) — Do Last

| # | Fix | File(s) | Effort | Risk |
|---|-----|---------|--------|------|
| 13 | Differentiate notifications (platform vs tenant) | `Header.js` + backend | Large | Medium |
| 14 | Clean up deprecated roles (moderator, staff, faculty, recruiter, mentor, viewer) | DB migration | Small | Low |

---

## Expected Outcomes After All Fixes

### Platform Owner (after Phase 1+2)
```
Sidebar: Home + Platform Operations (10 items) = 11 items ✅
Routes: /platform/* accessible, /admin/* blocked ✅
Founder Cockpit: blocked (no roleplay.swap) ✅
Home: /super-admin-dashboard ✅
```

### Platform Admin (after Phase 1+2)
```
Sidebar: Home + Platform Operations (10 items) = 11 items ✅
Routes: /platform/* accessible, /admin/* blocked ✅
Founder Cockpit: blocked ✅
Home: /super-admin-dashboard ✅
```

### Customer Success Manager (after Phase 1+3)
```
Sidebar: Home + Platform Staff group (permission-gated items) ✅
Routes: /platform/tenants (view), /admin/support ✅
Home: /csm-dashboard or /platform (needs new dashboard) ⚠️
```

### Account Manager (after Phase 1+3)
```
Sidebar: Home + Platform Staff group ✅
Routes: /platform/tenants, /platform/packages ✅
Home: /am-dashboard or /platform (needs new dashboard) ⚠️
```

### Implementation Officer (after Phase 1+3)
```
Sidebar: Home + Platform Staff group ✅
Routes: /platform/tenants/new, /platform/tenants/:id ✅
Home: /io-dashboard or /platform (needs new dashboard) ⚠️
```

### Platform Support (after Phase 1)
```
Sidebar: Home + Support Console (2 items) = 3 items ✅
Routes: /admin/support accessible ✅, /admin/support/view-as accessible ✅
Home: /admin/support ✅
```

### Institute Owner (after Phase 2+3)
```
Sidebar: Home + Admin console (6 hubs, 24 items) + Student modules ✅
Routes: /admin/* accessible ✅, /platform/* blocked ✅
Home: /admin-dashboard ✅
isSuperAdmin: false ✅
```

### Student / Alumni / Employer / Placement Officer / Admin / Tenant Admin
```
No changes — already clean ✅
```

---

## Claim Safety

```
What is proven:
  - 5 platform roles see 24 leaked sidebar items (code trace + DB seed)
  - platform_support can't access own home (route permission mismatch)
  - institute_owner has wrong home dashboard (roleRouting.js)
  - institute_owner is hardcoded as superAdmin (roleIdentity.js)
  - institute_owner has fewer DB permissions than tenant_admin (seed.sql)
  - 7 roles see Messages without messaging.send permission
  - 11 roles see Notifications bell without notifications.access permission
  - Founder Cockpit is accessible to 5 platform roles in production
  - Quick Action uses legacy super_admin alias
  - 5 tenant roles are clean (student, alumni, employer, placement_officer, admin, tenant_admin)
  - platform_support sidebar is clean (role-exclusive filtering)

What is assumed:
  - CSM/AM/IO need dedicated UI (could be collapsed into other roles)
  - Institute owner should have same permissions as tenant_admin (product decision)

What is unknown:
  - Whether any superAdminOnly sidebar items exist (none found in sidebarNav.js)
  - Whether platform roles actually use the leaked admin items in practice

What is contradicted:
  - Nothing

What is not tested:
  - E2E test for platform_support accessing /admin/support after fix
  - E2E test for platform_owner sidebar after ADMIN_CONSOLE_PERMISSIONS fix

What is blocked:
  - Nothing (all fixes are frontend-only or simple DB grants)

Allowed claim:
  "5 platform roles have 24 leaked sidebar items due to platform.tenants.manage
  in ADMIN_CONSOLE_PERMISSIONS. Platform_support cannot access its own home
  dashboard due to a route permission mismatch. Institute_owner has identity
  confusion (wrong dashboard, wrong superAdmin flag, fewer permissions than
  tenant_admin). 6 tenant roles are clean. 3 platform roles (CSM/AM/IO) have
  no dedicated UI. All fixes are frontend-only or simple DB grants."

Forbidden claim:
  "All roles are broken" (6 roles are clean, 7 have issues)

Gate tag: STAGE-SAFE
```

---

## Decisions Needed

| # | Decision | Options | Recommendation |
|---|---------|---------|----------------|
| 1 | Fix the platform owner leak | Remove `platform.tenants.manage` from `ADMIN_CONSOLE_PERMISSIONS` | ✅ Yes |
| 2 | Fix institute_owner identity | Remove from `isSuperAdmin()`, change home to `/admin-dashboard` | ✅ Yes |
| 3 | Fix platform_support home access | Change route permission to `platform.support.access` | ✅ Yes |
| 4 | Fix institute_owner permissions | Grant all tenant_admin permissions + owner-specific | ✅ Yes |
| 5 | Founder Cockpit | Restrict to `platform.roleplay.swap` or dev-only | ✅ Dev-only |
| 6 | CSM/AM/IO UI | Build dedicated / Collapse into other roles / Shared group | Shared group |
| 7 | Messages gating | Gate behind `messaging.send` | ✅ Yes |
| 8 | Notifications permission | Grant to all roles OR gate the bell | Grant to all |
| 9 | Profile permission | Grant `profile.settings.access` to all roles | ✅ Yes |
| 10 | Quick Action map | Update to canonical roles | ✅ Yes |
| 11 | Deprecated roles | Remove moderator, staff, faculty, recruiter, mentor, viewer | ✅ Yes (separate migration) |

---

**Awaiting your approval to proceed to Fix Mode.**
