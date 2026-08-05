# Step 2: Logic + Permission Audit (Reverse Engineering)

**Fix:** IO-BUG-01 — Added `institute_owner` and `tenant_admin` keys to HelpCenter.jsx `linksByRole` map
**File:** `src/components/common/HelpCenter.jsx`
**Date:** 2026-08-04

---

## Reverse Engineering the HelpCenter.jsx Logic Flow

### The Code Path

```javascript
// Line 30: Get role + permissions from AuthContext
const { userRole, hasPermission, isAdmin } = useAuth();

// Line 32: Check if role is in PLATFORM_ROLES array
const isPlatformRole = PLATFORM_ROLES.includes(userRole);

// Line 37-83: Build linksByRole map (NOW includes institute_owner + tenant_admin)

// Line 86-93: EARLY RETURN for platform roles
if (isPlatformRole) {
  return [/* platform-specific help links */];
}

// Line 95: FALLBACK for non-platform roles
return linksByRole[userRole] || linksByRole.alumni;
```

### `userRole` Source (AuthContext.js line 995-1004)

```javascript
const getUserRole = useCallback(() => {
  if (appContext) {
    const role = getEffectiveRole(appContext, appContext.active_tenant_id);
    if (role) return role;
  }
  return 'alumni'; // fail-closed default
}, [appContext]);
```

`getEffectiveRole()` (roleRouting.js line 53-67) returns the canonical role string:
- Platform roles take precedence over tenant roles
- Returns one of: `platform_owner`, `platform_admin`, `customer_success_manager`, `account_manager`, `implementation_officer`, `platform_support`, `institute_owner`, `tenant_admin`, `admin`, `placement_officer`, `employer`, `student`, `alumni`

### `PLATFORM_ROLES` Array (roleLabels.js line 22-29)

```javascript
export const PLATFORM_ROLES = [
  'platform_owner',
  'platform_admin',
  'customer_success_manager',
  'account_manager',
  'implementation_officer',
  'platform_support',
];
```

---

## All 13 Roles Traced Through the Fixed Code

| # | Role | `isPlatformRole` | Code Path | `linksByRole[role]` | Help Links Shown | Correct? |
|---|------|------------------|-----------|---------------------|------------------|----------|
| 1 | `student` | false | fallback | `linksByRole.student` | Apply for jobs, find mentor, complete profile, placement details | YES |
| 2 | `alumni` | false | fallback | `linksByRole.alumni` | Give back, become mentor, post referral, update profile | YES |
| 3 | `employer` | false | fallback | `linksByRole.employer` | Post job, manage applicants, AI assistant, company profile | YES |
| 4 | `placement_officer` | false | fallback | `linksByRole.placement_officer` | Manage drives, invite users, view reports | YES |
| 5 | `admin` | false | fallback | `linksByRole.admin` | Moderate content, invite users, manage groups, view analytics | YES |
| 6 | **`institute_owner`** | false | fallback | **`linksByRole.institute_owner`** (NEW) | **Moderate content, invite users, manage drives, manage companies, view analytics, manage settings** | **YES (FIXED)** |
| 7 | **`tenant_admin`** | false | fallback | **`linksByRole.tenant_admin`** (NEW) | **Moderate content, invite users, manage groups, view analytics, manage settings** | **YES (FIXED)** |
| 8 | `platform_owner` | **true** | early return | N/A | Manage institutions, Template Studio, packages, platform health | YES |
| 9 | `platform_admin` | **true** | early return | N/A | Manage institutions, Template Studio, packages, platform health | YES |
| 10 | `customer_success_manager` | **true** | early return | N/A | Manage institutions, Template Studio, packages, platform health | YES |
| 11 | `account_manager` | **true** | early return | N/A | Manage institutions, Template Studio, packages, platform health | YES |
| 12 | `implementation_officer` | **true** | early return | N/A | Manage institutions, Template Studio, packages, platform health | YES |
| 13 | `platform_support` | **true** | early return | N/A | Manage institutions, Template Studio, packages, platform health | YES |

### Edge Case: `userRole = null` or `undefined`

If `appContext` is null or `getEffectiveRole` returns null, `getUserRole()` returns `'alumni'` (fail-closed default). In this case:
- `isPlatformRole = PLATFORM_ROLES.includes('alumni')` → `false`
- `linksByRole['alumni']` → alumni help links
- **Result:** Alumni help links shown — SAFE (least-privilege default)

### Edge Case: Unknown role string

If a future role is added (e.g., `faculty`) that's not in `linksByRole` and not in `PLATFORM_ROLES`:
- `isPlatformRole = false`
- `linksByRole['faculty']` → `undefined`
- `undefined || linksByRole.alumni` → alumni help links
- **Result:** Alumni help links shown — SAFE (graceful fallback)

---

## Permission Audit: Help Links Route Accessibility

Each help link must point to a route the role can actually access. If a link points to a blocked route, the user clicks it and gets redirected to `/access-denied`.

### Institute Owner Help Links — Route Access Verification

| Help Link | Route | Required Permission | IO Has It? | Accessible? |
|-----------|-------|-------------------|------------|-------------|
| How to moderate content | `/admin/worklist` | `admin.console.access` | YES | YES |
| How to invite users | `/admin/invites` | `tenant.members.manage` OR `platform.users.invite` | YES (`tenant.members.manage`) | YES |
| How to manage placement drives | `/placement-staff/drives` | `manage:placement_drives` → `placement_drives.manage` | YES | YES |
| How to manage companies | `/placement-staff/companies` | `manage:company_crm` → `company.crm.manage` | YES | YES |
| How to view analytics | `/admin/analytics` | `tenant.content.moderate` | YES | YES |
| How to manage institution settings | `/admin/settings` | `tenant.settings.manage` | YES | YES |

**All 6 institute_owner help links point to accessible routes.** No dead links.

### Tenant Admin Help Links — Route Access Verification

| Help Link | Route | Required Permission | TA Has It? | Accessible? |
|-----------|-------|-------------------|------------|-------------|
| How to moderate content | `/admin/worklist` | `admin.console.access` | YES | YES |
| How to invite users | `/admin/invites` | `tenant.members.manage` | YES | YES |
| How to manage groups | `/admin/groups` | `admin.console.access` | YES | YES |
| How to view analytics | `/admin/analytics` | `tenant.content.moderate` | YES | YES |
| How to manage institution settings | `/admin/settings` | `tenant.settings.manage` | YES | YES |

**All 5 tenant_admin help links point to accessible routes.** No dead links.

**Note:** Tenant admin does NOT have `placement_drives.manage` or `company.crm.manage` permissions, so placement-related help links are correctly excluded from the `tenant_admin` help links array.

---

## `canAccessSupport` and `canAccessReports` Audit

```javascript
const canAccessSupport = hasPermission?.('platform.support.access');
const canAccessReports = isAdmin || isPlatformRole;
```

| Role | `canAccessSupport` | `canAccessReports` | Support Link | Bug Report Link |
|------|-------------------|-------------------|--------------|-----------------|
| institute_owner | false (no `platform.support.access`) | true (`isAdmin` = true via `admin.console.access`) | mailto link | `/admin/reports` link |
| tenant_admin | false (no `platform.support.access`) | true (`isAdmin` = true via `admin.console.access`) | mailto link | `/admin/reports` link |

**Both roles:** Contact Support shows mailto link (correct — they don't have support console access). Bug Report shows `/admin/reports` link (correct — they have `tenant.content.moderate`).

---

## Step 2 Result

| Check | Result |
|-------|--------|
| All 13 roles traced through fixed code | PASS — no regressions |
| Edge case: null/undefined userRole | PASS — fails closed to alumni |
| Edge case: unknown role | PASS — falls back to alumni |
| Institute owner help links route access | PASS — all 6 links accessible |
| Tenant admin help links route access | PASS — all 5 links accessible |
| canAccessSupport for IO/TA | PASS — mailto link (correct) |
| canAccessReports for IO/TA | PASS — `/admin/reports` link (correct) |
| Permission separation maintained | PASS — IO gets placement links, TA doesn't (correct) |

**Step 2: PASS — No logic or permission issues found.**
