# Step 3: Cross-Role Blast Radius Audit

**Fix:** IO-BUG-01 — Added `institute_owner` and `tenant_admin` keys to HelpCenter.jsx `linksByRole` map
**Date:** 2026-08-04

---

## Consumer Analysis

### Who renders HelpCenter.jsx?

**Only consumer:** `src/components/Layout/V3DashboardShell.jsx` line 6, 132

```jsx
import HelpCenter from '../common/HelpCenter';
// ...
<HelpCenter />  // line 132 — renders on ALL authenticated pages
```

V3DashboardShell is the universal layout wrapper for all V3 dashboards. This means `<HelpCenter />` renders for ALL 13 roles on every authenticated page.

### Note: Two different HelpCenter files

| File | Type | Consumer |
|------|------|----------|
| `src/components/common/HelpCenter.jsx` | Floating widget (Radix Popover) | V3DashboardShell.jsx (this fix) |
| `src/pages/HelpCenter.js` | Full page at `/help` route | App.js line 124, PublicRoutes.jsx line 42 |

The full-page `HelpCenter.js` is a SEPARATE component and was NOT modified. This fix only affects the floating widget.

### `linksByRole` Map Scope

The `linksByRole` map is defined locally inside the `useMemo` callback (line 38). It is NOT exported, NOT shared, and NOT consumed by any other component. The fix is fully isolated to this one component.

---

## Blast Radius Matrix: All 13 Roles

For each role, I verified:
1. **Before fix:** What help links were shown?
2. **After fix:** What help links are shown?
3. **Changed?** Did the fix change anything for this role?
4. **Regression?** Did the fix break anything for this role?

| # | Role | Before Fix | After Fix | Changed? | Regression? |
|---|------|-----------|-----------|----------|-------------|
| 1 | `student` | `linksByRole.student` (4 links) | `linksByRole.student` (4 links) | NO | NO |
| 2 | `alumni` | `linksByRole.alumni` (4 links) | `linksByRole.alumni` (4 links) | NO | NO |
| 3 | `employer` | `linksByRole.employer` (4 links) | `linksByRole.employer` (4 links) | NO | NO |
| 4 | `placement_officer` | `linksByRole.placement_officer` (3 links) | `linksByRole.placement_officer` (3 links) | NO | NO |
| 5 | `admin` | `linksByRole.admin` (4 links) | `linksByRole.admin` (4 links) | NO | NO |
| 6 | **`institute_owner`** | **`linksByRole.alumni` (4 links — WRONG)** | **`linksByRole.institute_owner` (6 links — CORRECT)** | **YES** | **NO (fix)** |
| 7 | **`tenant_admin`** | **`linksByRole.alumni` (4 links — WRONG)** | **`linksByRole.tenant_admin` (5 links — CORRECT)** | **YES** | **NO (fix)** |
| 8 | `platform_owner` | Platform links (4 links) | Platform links (4 links) | NO | NO |
| 9 | `platform_admin` | Platform links (4 links) | Platform links (4 links) | NO | NO |
| 10 | `customer_success_manager` | Platform links (4 links) | Platform links (4 links) | NO | NO |
| 11 | `account_manager` | Platform links (4 links) | Platform links (4 links) | NO | NO |
| 12 | `implementation_officer` | Platform links (4 links) | Platform links (4 links) | NO | NO |
| 13 | `platform_support` | Platform links (4 links) | Platform links (4 links) | NO | NO |

### Summary

- **2 roles changed:** `institute_owner` and `tenant_admin` (both were showing alumni help links incorrectly)
- **11 roles unchanged:** All other roles see exactly the same help links as before
- **0 regressions:** No role lost any help links or saw their help links change unexpectedly

---

## Fallback Behavior Audit

### Before Fix

```javascript
return linksByRole[userRole] || linksByRole.alumni;
```

For `institute_owner`: `linksByRole['institute_owner']` → `undefined` → falls back to `linksByRole.alumni`
For `tenant_admin`: `linksByRole['tenant_admin']` → `undefined` → falls back to `linksByRole.alumni`

### After Fix

```javascript
return linksByRole[userRole] || linksByRole.alumni;
```

For `institute_owner`: `linksByRole['institute_owner']` → **6 admin help links** (no fallback)
For `tenant_admin`: `linksByRole['tenant_admin']` → **5 admin help links** (no fallback)

### Fallback Still Works For

- `null` / `undefined` userRole → `linksByRole.alumni` (fail-closed default)
- Unknown future roles → `linksByRole.alumni` (graceful fallback)

The fallback to `linksByRole.alumni` is still the last resort. The fix only adds explicit entries for `institute_owner` and `tenant_admin` so they no longer fall through.

---

## `canAccessSupport` and `canAccessReports` Blast Radius

These values are NOT affected by the fix. They depend on `hasPermission` and `isAdmin` from `useAuth()`, not on the `linksByRole` map.

| Role | `canAccessSupport` | `canAccessReports` | Changed? |
|------|-------------------|-------------------|----------|
| All 13 roles | Same as before | Same as before | NO |

---

## Step 3 Result

| Check | Result |
|-------|--------|
| Consumer analysis | PASS — only V3DashboardShell renders HelpCenter.jsx |
| `linksByRole` map scope | PASS — local to component, not shared |
| All 13 roles traced | PASS — 2 roles fixed, 11 unchanged |
| Fallback behavior | PASS — still works for null/unknown roles |
| `canAccessSupport` / `canAccessReports` | PASS — not affected by fix |
| Regressions | 0 |

**Step 3: PASS — No cross-role blast radius issues. The fix is isolated to `institute_owner` and `tenant_admin` only.**
