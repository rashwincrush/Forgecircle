# Part 6: Cross-Cutting Features & Header Audit

**Schema:** `public` (V2 canonical)

---

## Cross-Cutting Features (All Authenticated Roles)

These features appear in the header or global layout and are visible to ALL authenticated roles, regardless of permissions.

### 1. Messages (DM Threads)

**Location:** Header popover + `/messages` route
**Gating:** None — visible to all authenticated roles
**Permission in DB:** `messaging.send`

| Role | Has `messaging.send`? | Sees Messages? | Should See? |
|------|----------------------|----------------|-------------|
| student | ✅ Yes | ✅ Yes | ✅ Yes |
| alumni | ✅ Yes | ✅ Yes | ✅ Yes |
| employer | ✅ Yes | ✅ Yes | ✅ Yes |
| placement_officer | ✅ Yes | ✅ Yes | ✅ Yes |
| admin | ✅ Yes | ✅ Yes | ✅ Yes |
| tenant_admin | ✅ Yes | ✅ Yes | ✅ Yes |
| institute_owner | ❌ No | ✅ Yes | ⚠️ No (no permission but UI shows it) |
| platform_owner | ❌ No | ✅ Yes | ❌ No (platform owner doesn't need DMs) |
| platform_admin | ❌ No | ✅ Yes | ❌ No |
| customer_success_manager | ❌ No | ✅ Yes | ❌ No |
| account_manager | ❌ No | ✅ Yes | ❌ No |
| implementation_officer | ❌ No | ✅ Yes | ❌ No |
| platform_support | ❌ No | ✅ Yes | ❌ No |

**Issue:** Messages UI is shown to ALL roles but only 6 roles have the `messaging.send` permission. 7 roles see the UI but would get errors when trying to send.

**Fix:** Gate the Messages popover behind `messaging.send` permission check in Header.js.

---

### 2. Notifications Bell

**Location:** Header bell icon
**Gating:** None — visible to all authenticated roles
**Permission in DB:** `notifications.access`

| Role | Has `notifications.access`? | Sees Bell? | Should See? |
|------|---------------------------|------------|-------------|
| student | ❌ No | ✅ Yes | ⚠️ Should have it |
| alumni | ❌ No | ✅ Yes | ⚠️ Should have it |
| employer | ❌ No | ✅ Yes | ⚠️ Should have it |
| placement_officer | ❌ No | ✅ Yes | ⚠️ Should have it |
| admin | ✅ Yes | ✅ Yes | ✅ Yes |
| tenant_admin | ✅ Yes | ✅ Yes | ✅ Yes |
| institute_owner | ❌ No | ✅ Yes | ⚠️ Should have it |
| platform_owner | ❌ No | ✅ Yes | ⚠️ Should get platform alerts |
| platform_admin | ❌ No | ✅ Yes | ⚠️ Should get platform alerts |
| customer_success_manager | ❌ No | ✅ Yes | ⚠️ |
| account_manager | ❌ No | ✅ Yes | ⚠️ |
| implementation_officer | ❌ No | ✅ Yes | ⚠️ |
| platform_support | ❌ No | ✅ Yes | ⚠️ |

**Issue:** Only `admin` and `tenant_admin` have `notifications.access` in the DB, but the bell is shown to everyone. Either:
- The permission should be granted to more roles, OR
- The bell should be gated behind the permission

**Fix:** Either grant `notifications.access` to all roles in the DB, or gate the bell behind the permission in Header.js.

---

### 3. Profile / Security / Notification Settings / Help / Contact / Logout

**Location:** Header user dropdown menu
**Gating:** None — visible to all authenticated roles
**Permission in DB:** `profile.settings.access`

| Role | Has `profile.settings.access`? | Sees Profile? | Should See? |
|------|-------------------------------|----------------|-------------|
| student | ✅ Yes | ✅ Yes | ✅ Yes |
| alumni | ✅ Yes | ✅ Yes | ✅ Yes |
| employer | ✅ Yes | ✅ Yes | ✅ Yes |
| placement_officer | ✅ Yes | ✅ Yes | ✅ Yes |
| admin | ✅ Yes | ✅ Yes | ✅ Yes |
| tenant_admin | ✅ Yes | ✅ Yes | ✅ Yes |
| institute_owner | ❌ No | ✅ Yes | ✅ Yes (should have it) |
| platform_owner | ❌ No | ✅ Yes | ✅ Yes (should have it) |
| platform_admin | ❌ No | ✅ Yes | ✅ Yes (should have it) |
| customer_success_manager | ❌ No | ✅ Yes | ✅ Yes |
| account_manager | ❌ No | ✅ Yes | ✅ Yes |
| implementation_officer | ❌ No | ✅ Yes | ✅ Yes |
| platform_support | ❌ No | ✅ Yes | ✅ Yes |

**Issue:** 7 roles don't have `profile.settings.access` in the DB but see the Profile menu. The UI is correct (everyone should see their own profile), but the DB permission is missing.

**Fix:** Grant `profile.settings.access` to all 13 roles in the DB (it's a universal self-service permission).

---

### 4. Company Link (Header Dropdown)

**Location:** Header user dropdown
**Gating:** `isEmployer(userRole)` — employer only
**Route:** `/company`

| Role | Sees Company Link? | Should See? |
|------|-------------------|-------------|
| employer | ✅ Yes | ✅ Yes |
| All others | ❌ No | ✅ Correct |

**Verdict:** ✅ Clean

---

### 5. Quick Action Button

**Location:** Header (right side)
**Gating:** Role-specific from `quickActions` map

| Role | Quick Action | Route | Show? | Correct? |
|------|-------------|-------|-------|----------|
| employer | "Post Job" | `/jobs/post` | ✅ Yes | ✅ Yes |
| admin | "Invite" | `/admin/invites` | ✅ Yes | ✅ Yes |
| super_admin (legacy) | "Invite" | `/admin/invites` | ✅ Yes | ⚠️ Uses legacy alias |
| placement_officer | "New Drive" | `/admin/placement-drives/new` | ✅ Yes | ✅ Yes |
| student | "Find Jobs" | `/jobs` | ❌ Hidden | ✅ Correct (hidden) |
| alumni | "Mentor" | `/mentorship` | ❌ Hidden | ✅ Correct (hidden) |
| platform_owner | None | — | ❌ None | ⚠️ Should have "Create Tenant"? |
| platform_admin | None | — | ❌ None | ⚠️ |
| customer_success_manager | None | — | ❌ None | ⚠️ |
| account_manager | None | — | ❌ None | ⚠️ |
| implementation_officer | None | — | ❌ None | ⚠️ Should have "Create Tenant"? |
| platform_support | None | — | ❌ None | ✅ Correct |
| institute_owner | None | — | ❌ None | ⚠️ Should have "Invite"? |

**Issues:**
1. `super_admin` is a legacy alias — `platform_owner` and `platform_admin` don't match it, so they get no quick action
2. `institute_owner` gets no quick action despite being an admin
3. `implementation_officer` should probably have "Create Tenant" quick action

**Fix:** Update the `quickActions` map to use canonical role names.

---

### 6. Founder QA Cockpit

**Location:** Route `/founder-cockpit` (not in sidebar, accessible by URL)
**Gating:** `ProtectedRoute requiredPermission="platform.tenants.manage"`

| Role | Has `platform.tenants.manage`? | Can Access? | Should Access? |
|------|-------------------------------|-------------|----------------|
| platform_owner | ✅ Yes | ✅ Yes | ❌ No (dev tool in prod) |
| platform_admin | ✅ Yes | ✅ Yes | ❌ No |
| customer_success_manager | ✅ Yes | ✅ Yes | ❌ No |
| account_manager | ✅ Yes | ✅ Yes | ❌ No |
| implementation_officer | ✅ Yes | ✅ Yes | ❌ No |
| All others | ❌ No | ❌ No | ✅ Correct |

**Issue:** 5 platform roles can access a dev tool that says "Do not expose to end users". The personas list is empty (test accounts deleted).

**Fix:** Gate behind `NODE_ENV === 'development'` OR require `platform.roleplay.swap` (only platform_owner has it) instead of `platform.tenants.manage`.

---

### 7. Onboarding Wizard

**Location:** Route `/onboarding`
**Gating:** `ProtectedRoute` with approval/onboarding checks

| Check | Logic | Who Bypasses? |
|-------|-------|---------------|
| Approval check | `isAdminLikeUser` bypasses | All roles with admin.console.access OR platform.tenants.manage OR tenant.members.manage OR tenant.owner.assign |
| Onboarding check | `isAdminLikeUser` bypasses | Same |

**Issue:** Platform roles (platform_owner, platform_admin, CSM, AM, IO) bypass onboarding because `platform.tenants.manage` is in `adminLikePermissions` in ProtectedRoute.js line 78-83. This is correct behavior (platform users don't need student onboarding) but the check is using the same leaky permission list.

---

### 8. Cookie Consent Banner

**Location:** Global layout
**Gating:** None — visible to all users (authenticated or not)

**Verdict:** ✅ Clean (GDPR requirement, universal)

---

### 9. Support Widget (Floating Button)

**Location:** Bottom-right floating button
**Gating:** None — visible to all authenticated roles

**Verdict:** ✅ Clean (all users should be able to create support tickets)

---

## Cross-Cutting Summary

| Feature | Gating | Issue | Affected Roles | Severity |
|---------|--------|-------|---------------|----------|
| Messages | None | Shown to roles without `messaging.send` | 7 roles | P2 |
| Notifications bell | None | Shown to roles without `notifications.access` | 11 roles | P2 |
| Profile menu | None | Shown to roles without `profile.settings.access` | 7 roles | P3 (UI is correct, DB is missing) |
| Quick Action | Role map | Uses legacy `super_admin` alias | platform_owner, platform_admin | P2 |
| Founder Cockpit | `platform.tenants.manage` | Dev tool accessible in prod | 5 platform roles | P1 |
| Onboarding bypass | `adminLikePermissions` | Uses leaky permission list | Same 5 platform roles | P3 (behavior is correct, check is leaky) |
| Company link | `isEmployer` | ✅ Clean | — | ✅ |
| Cookie consent | None | ✅ Clean | — | ✅ |
| Support widget | None | ✅ Clean | — | ✅ |
