# Full Inconsistency Audit — All Users (Roles, Permissions, Nav, Themes)

**Date:** 2026-07-14
**Scope:** All 6 roles × sidebar nav, route guards, header menu, permissions, themes, dashboards
**Method:** Static code analysis + Playwright DOM verification (post-fix)
**Evidence:** `sidebar-verify-report.md`, App.js routes, sidebarNav.js, AuthContext.js, Header.js

---

## Executive Summary

After fixing the 4 initial P0-P2 issues, this full audit across all user roles found **5 additional inconsistencies** ranging from P1 to P3. The most significant: Placement Officer has no Home/Dashboard link in the sidebar (the `home` group referenced in code doesn't exist in the nav config), and the Header quick-action button is missing for Placement Officer and Student roles.

| # | Severity | Finding | Roles Affected |
|---|----------|---------|----------------|
| A1 | **P1** | PO sidebar references `home` group that doesn't exist in NAV_GROUPS | Placement Officer |
| A2 | **P2** | Header RoleQuickAction missing for Placement Officer and Student | PO, Student |
| A3 | **P2** | `/admin-dashboard` blocks placement_officer but `/admin/*` routes allow PO | Placement Officer |
| A4 | **P3** | `/profile/resume` route allows PO but resume is alumni-centric | Placement Officer |
| A5 | **P3** | `/billing` route allows `employer, admin, super_admin` but no sidebar entry | Employer, Admin, SA |

---

## A1 (P1): Placement Officer Has No Home/Dashboard Sidebar Link

### Evidence

`useSidebarNavigation.js` line 98:
```js
const PLACEMENT_ALLOWED_GROUPS = new Set(['home', 'placement', 'communities']);
```

`useSidebarNavigation.js` lines 252-257:
```js
return groups.map((group) => {
  if (group.id !== 'home') return group;
  return { ...group, items: group.items.map((item) => ({ ...item, path: homePath })) };
});
```

But `sidebarNav.js` has **no group with `id: 'home'`**. The NAV_GROUPS array starts with `directory`, `opportunities`, `employer-company`, `placement`, `mentorship`, `communities`, then admin hubs. There is no `home` group defined.

### Verification

The post-fix audit confirms PO sees only 2 sections: Placement (5 items) + Communities (2 items). No "Home" or "Dashboard" link. All other roles get their dashboard via the brand mark click (which navigates to `getRoleHomePath`), but PO has no sidebar entry to return to `/placement-dashboard` once they navigate away.

### Impact

Placement Officer cannot return to their dashboard from the sidebar once they navigate to a sub-page. They must click the brand mark (which is not obvious) or manually type the URL.

### Fix

Add a `home` group to `sidebarNav.js` as the first entry:

```js
{
  id: 'home',
  label: 'Home',
  icon: HomeIcon,
  items: [
    { path: '/dashboard', label: 'Dashboard', icon: HomeIcon, permission: 'access:dashboard', testId: 'nav-home', flag: null },
  ],
},
```

The `useSidebarNavigation` hook already rewrites the path to `getRoleHomePath(role)`, so this will work for all roles. Add `HomeIcon` to the heroicons import.

**Stakeholder:** Placement Officer (primary), all roles (secondary — they'd also get a Home link)

---

## A2 (P2): Header Quick Action Missing for Placement Officer and Student

### Evidence

`Header.js` lines 32-68 — `quickActions` object:
```js
const quickActions = {
  employer: { label: 'Post Job', show: true },
  alumni: { label: 'Mentor', show: false },
  student: { label: 'Find Jobs', show: false },
  super_admin: { label: 'Invite', show: true },
  admin: { label: 'Invite', show: true },
  // ← placement_officer: MISSING
};
```

### Impact

- **Placement Officer:** No quick action button. Their primary workflow is creating placement drives, so a "New Drive" button would be appropriate.
- **Student:** Quick action exists but `show: false` — intentionally hidden. This is a design decision, not a bug, but worth noting.

### Fix

Add a quick action for placement_officer:
```js
placement_officer: {
  icon: RocketLaunchIcon,
  label: 'New Drive',
  ariaLabel: 'Create a new placement drive',
  onClick: () => navigate('/admin/placement-drives/new'),
  show: true,
},
```

**Stakeholder:** Placement Officer

---

## A3 (P2): Route Guard Inconsistency for Placement Officer on Admin Dashboard

### Evidence

`App.js` line 392:
```jsx
<Route path="/admin-dashboard" element={
  <ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:dashboard">
    <AdminDashboardV3 />
  </ProtectedRoute>
} />
```

`App.js` line 394:
```jsx
<Route path="/placement-dashboard" element={
  <ProtectedRoute requiredPermission="access:dashboard">
    <PlacementDashboardV3 />
  </ProtectedRoute>
} />
```

The `/admin-dashboard` route explicitly blocks `placement_officer` via `allowRoles`, which is correct. However, the `/placement-dashboard` route has **no `allowRoles` restriction** — any authenticated user with `access:dashboard` can visit it. This is inconsistent: admin dashboard is role-locked but placement dashboard is not.

### Impact

Low security risk (the PlacementDashboardV3 component likely handles role internally), but inconsistent with the admin dashboard pattern. An alumni visiting `/placement-dashboard` would see the placement officer's dashboard instead of being redirected.

### Fix

Add `allowRoles` to the placement dashboard route:
```jsx
<Route path="/placement-dashboard" element={
  <ProtectedRoute allowRoles={['placement_officer', 'admin', 'super_admin']} requiredPermission="access:dashboard">
    <PlacementDashboardV3 />
  </ProtectedRoute>
} />
```

**Stakeholder:** All roles (consistency)

---

## A4 (P3): Resume Profile Settings Route Allows Placement Officer

### Evidence

`App.js` line 399:
```jsx
<Route path="/profile/resume" element={
  <ProtectedRoute allowRoles={['alumni', 'student', 'admin', 'super_admin', 'placement_officer']} requiredPermission="access:profile_settings">
    <ResumeProfileSettings />
  </ProtectedRoute>
} />
```

The `ResumeProfileSettings` component is alumni-centric (resume/CV management). Placement officers don't have resumes — they're institutional staff. Including `placement_officer` in `allowRoles` is likely an oversight.

### Impact

Low — PO can access the page but it would show an empty/irrelevant resume form. No data corruption risk.

### Fix

Remove `placement_officer` from the `allowRoles` array, or verify if PO genuinely needs resume management (unlikely).

**Stakeholder:** Placement Officer

---

## A5 (P3): /billing Route Has No Sidebar Entry

### Evidence

`App.js` line 381:
```jsx
<Route path="/billing" element={
  <ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="access:profile_settings">
    <FeatureUnavailable />
  </ProtectedRoute>
} />
```

The route exists and is guarded for `employer, admin, super_admin`, but there's no sidebar nav item for it. The page currently renders `<FeatureUnavailable />` (placeholder), so this is intentional — the route exists for future use but isn't surfaced yet.

### Impact

None currently (placeholder page). When billing is implemented, a sidebar entry or header menu link will need to be added.

### Status

Not a bug — documented for future implementation tracking.

---

## Cross-Role Permission Matrix (Verified Post-Fix)

### Sidebar Navigation by Role (All Flags Enabled)

| Section | Alumni | Student | Employer | PO | Admin | SA |
|---------|--------|---------|----------|----|-------|----|
| Home/Dashboard | ✗ (A1) | ✗ (A1) | ✗ (A1) | ✗ (A1) | ✗ (A1) | ✗ (A1) |
| Directory | ✓ | ✓ | ✗ | ✗ | ✓ | ✓ |
| Opportunities | ✓ (3) | ✓ (3) | ✓ (1) | ✗ | ✓ (3) | ✓ (3) |
| Company | ✗ | ✗ | ✓ | ✗ | ✗ | ✗ |
| Placement | ✗ | ✗ | ✗ | ✓ (5) | ✓ (5) | ✓ (5) |
| Mentorship | ✓ | ✓ | ✗ | ✗ | ✓ | ✓ |
| Communities | ✓ (3) | ✓ (2) | ✓ (1) | ✓ (2) | ✓ (3) | ✓ (3) |
| People | ✗ | ✗ | ✗ | ✗ | ✓ (3) | ✓ (3) |
| Content & Approvals | ✗ | ✗ | ✗ | ✗ | ✓ (7) | ✓ (7) |
| Analytics | ✗ | ✗ | ✗ | ✗ | ✓ (3) | ✓ (3) |
| Data Tools | ✗ | ✗ | ✗ | ✗ | ✓ (3) | ✓ (3) |
| Platform Settings | ✗ | ✗ | ✗ | ✗ | ✓ (2) | ✓ (2) |
| Security & Support | ✗ | ✗ | ✗ | ✗ | ✓ (3) | ✓ (3) |
| Platform Owner | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ (4) |
| **Total** | **8** | **7** | **3** | **7** | **34** | **38** |

### Theme Cascade (All Verified PASS)

| Theme | --fc-sidebar | --fc-primary | Sidebar bg | Brand mark bg |
|-------|-------------|-------------|------------|---------------|
| Light p1 | #f8fafc | #0f172a | ✓ light | ✓ black |
| Night p1 | #0f172a | #475569 | ✓ dark | ✓ slate |
| Light p3 | #f8fafc | #5e6ad2 | ✓ light | ✓ linear blue |
| Night p3 | #0f172a | #818cf8 | ✓ dark | ✓ indigo |
| Light p6 | #f8fafc | #1e3a8a | ✓ light | ✓ navy |
| Night p6 | #0f172a | #60a5fa | ✓ dark | ✓ blue |

### Header Quick Actions by Role

| Role | Quick Action | Visible? |
|------|-------------|----------|
| Employer | Post Job | ✓ |
| Alumni | Mentor | ✗ (hidden) |
| Student | Find Jobs | ✗ (hidden) |
| Admin | Invite | ✓ |
| Super Admin | Invite | ✓ |
| Placement Officer | — | ✗ MISSING (A2) |

### Header User Menu (All Roles)

| Menu Item | All Roles | Employer Only |
|-----------|-----------|---------------|
| Your Profile | ✓ | |
| Company Details | | ✓ |
| Security | ✓ | |
| Notification Settings | ✓ | |
| Help Center | ✓ | |
| Contact Us | ✓ | |
| Sign out | ✓ | |

---

## Fixes Applied (Previous Round — All Verified PASS)

| Fix | File | Status |
|-----|------|--------|
| P0: CSS variable cascade | `brand-tokens.css` | ✓ PASS — all 6 themes |
| P1: PO permissions (events+groups) | `AuthContext.js` | ✓ PASS — PO sees Communities |
| P1: Dev bypass feature flags | `usePayments.js` | ✓ PASS — all roles render |
| P2: Search matches paths+groups | `V3Sidebar.jsx` | ✓ PASS — "admin" finds 30 items |

---

## Rollback Notes

### Files Modified (This Session)

1. **`apps/web/src/styles/brand-tokens.css`** — Moved `--fc-*` dynamic tokens from `:root` to `body`. Static tokens remain at `:root`. Comment block updated. No functional change to token values — only the cascade scope changed.
2. **`apps/web/src/contexts/AuthContext.js`** — Added `access:events` and `access:groups` to `placement_officer` BASE_PERMISSIONS (2 lines).
3. **`apps/web/src/hooks/usePayments.js`** — Added `DEV_MOCK_FEATURE_FLAGS` constant + dev bypass checks in `useFeatureFlags` and `useEntitledFeatures`. No change to production behavior (dev bypass only active when `window.ALUMNI_AUTH.devBypass === true`).
4. **`apps/web/src/components/Layout/V3Sidebar.jsx`** — Extended search filter to match `item.path` and `group.label` in addition to `item.label`. No change to non-search behavior.

### Rollback Procedure

```bash
git checkout -- apps/web/src/styles/brand-tokens.css
git checkout -- apps/web/src/contexts/AuthContext.js
git checkout -- apps/web/src/hooks/usePayments.js
git checkout -- apps/web/src/components/Layout/V3Sidebar.jsx
```

---

## Recommended Next Actions (Not Yet Fixed)

| Priority | Finding | Effort |
|----------|---------|--------|
| P1 | A1: Add `home` group to sidebarNav.js | Small — add 1 group + HomeIcon import |
| P2 | A2: Add PO quick action to Header.js | Small — add 1 object to quickActions |
| P2 | A3: Add allowRoles to /placement-dashboard | Small — add allowRoles prop |
| P3 | A4: Remove PO from /profile/resume | Trivial — remove 1 string from array |
| P3 | A5: /billing — no action needed (future) | None |

---

## Artifacts

- **Verification report:** `apps/reports/sidebar-audit/sidebar-verify-report.md`
- **Initial findings:** `apps/reports/sidebar-audit/FINDINGS.md`
- **Full DOM report:** `apps/reports/sidebar-audit/sidebar-audit-full-report.md`
- **Screenshots:** 12 verification + 12 initial = 24 PNGs in `apps/reports/sidebar-audit/`
- **Audit scripts:** `apps/web/scripts/audit-sidebar-*.mjs`
