# V3 Sidebar Visual UI/UX Audit — Findings Report

**Date:** 2026-07-14
**Auditor:** UIUXAudit + VisualBrandConsistency + NavigationMemoryAuditor
**Scope:** V3Sidebar component, all 6 roles, all theme variants
**Method:** Playwright DOM extraction + computed style analysis (dev bypass mode, feature flags mocked as enabled)
**Evidence:** `apps/reports/sidebar-audit/sidebar-audit-full-report.md` + 12 screenshots

---

## Executive Summary

The sidebar's **structural design is solid** — 260px floating width, Plus Jakarta Sans, 24px radius, proper role-based filtering, search, active states, danger items, shield icons. The IA is well-organized with hub groups for admin.

However, there are **3 significant bugs** that break core functionality:

| # | Severity | Finding | Impact |
|---|----------|---------|--------|
| 1 | **P0** | Night mode + accent picker CSS variable cascade broken | Theme switching doesn't work |
| 2 | **P1** | Placement Officer missing Communities (Events/Groups) | Nav incomplete for PO role |
| 3 | **P1** | Dev bypass doesn't seed feature flags | Sidebar empty in dev mode |

---

## P0: Night Mode + Accent Picker CSS Variable Cascade Broken

### Evidence

| Theme | `--sb-bg` (sidebar element) | `--fc-sidebar` (sidebar element) | Sidebar actual bg |
|-------|---------------------------|--------------------------------|-------------------|
| Light p1 | `#f8fafc` | `#f8fafc` | `rgb(248,250,252)` ✓ |
| Night p1 | `#0f172a` ✓ | `#f8fafc` ✗ | `rgb(248,250,252)` ✗ |
| Light p3 | `#5e6ad2` (accent) | `#0f172a` ✗ | Brand mark stays `#0f172a` ✗ |
| Light p6 | `#1e3a8a` (accent) | `#0f172a` ✗ | Brand mark stays `#0f172a` ✗ |
| Night p3 | `#0f172a` / `#818cf8` | `#f8fafc` / `#0f172a` ✗ | Sidebar stays light ✗ |

### Root Cause

In `brand-tokens.css`, the `--fc-*` tokens are defined at `:root` referencing `--sb-*` variables:

```css
:root {
  --fc-sidebar: var(--sb-bg);        /* ← computed at :root scope */
  --fc-primary: var(--sb-accent);    /* ← computed at :root scope */
  --fc-sidebar-text: var(--sb-text); /* ← computed at :root scope */
  /* ... 12+ more tokens referencing --sb-* or --app-* */
}

body.night {
  --sb-bg: #0f172a;     /* ← override at body scope */
  --sb-accent: #475569; /* ← override at body scope */
}
```

CSS custom property `var()` substitution happens at the **defining element's scope**, not the using element's scope. `--fc-sidebar: var(--sb-bg)` at `:root` resolves `--sb-bg` at `:root` scope (`#f8fafc`) and stores the computed value. The `body.night` override of `--sb-bg` never propagates to `--fc-sidebar` because it was already computed at `:root`.

### Impact

- **Night mode completely broken** for sidebar bg, text, hover, divider, primary color, app bg, surface, border, shadows
- **Accent picker completely broken** — brand mark, active items, and primary buttons stay Pure Black regardless of selected accent
- Only `--fc-*` tokens directly overridden in `body.night` work (text-muted, text-light, text-on-primary, border-soft, border-strong, status colors)
- 50+ component files using `--fc-*` tokens are all affected

### Fix

Move `--fc-*` token definitions from `:root` to `body` so they compute in the scope where `--sb-*` overrides exist:

```css
:root {
  /* Keep --sb-* and --app-* defaults here */
  --sb-bg: #f8fafc;
  --app-bg: #f0f4f8;
  /* ... */
}

body {
  /* Move --fc-* here so body.night overrides cascade */
  --fc-sidebar: var(--sb-bg);
  --fc-primary: var(--sb-accent);
  --fc-sidebar-text: var(--sb-text);
  /* ... all other --fc-* tokens */
}

body.night {
  --sb-bg: #0f172a;
  /* --fc-sidebar will now resolve var(--sb-bg) at body scope → #0f172a */
}
```

**Stakeholder:** All users who switch to night mode or change accent color
**Evidence:** `sidebar-audit-full-report.md` lines 534-616 (Night Mode + Accent sections)

---

## P1: Placement Officer Missing Communities Section

### Evidence

| Role | Sections | Items | Communities visible? |
|------|----------|-------|---------------------|
| Alumni | 4 | 8 | ✓ (Events, Groups, Contributions) |
| Student | 4 | 7 | ✓ (Events, Groups) |
| Employer | 3 | 3 | ✓ (Events) |
| **Placement Officer** | **1** | **5** | **✗ MISSING** |
| Admin | 11 | 34 | ✓ |
| Super Admin | 12 | 38 | ✓ |

### Root Cause

`sidebarNav.js` comment (line 93-96) claims:
> "FC-UI-12: Placement Officer now sees Events and Groups under Communities"

But `BASE_PERMISSIONS.placement_officer` in `AuthContext.js` (lines 108-117) does NOT include `access:events` or `access:groups`:

```js
placement_officer: [
  'access:dashboard',
  'access:placement',
  'manage:company_crm',
  'manage:placement_drives',
  'view:placement_reports',
  'view:jobs',
  'message:users',
  'access:profile_settings',
  // ← MISSING: 'access:events', 'access:groups'
],
```

The `filterNavItem` function checks `hasPermission(item.permission)`, and since placement_officer lacks `access:events` and `access:groups`, the Events and Groups items are filtered out. The Communities group then has 0 visible items and is removed entirely.

### Impact

Placement Officers can't access Events or Groups from the sidebar, despite the code comment saying they should. They only see the Placement section (5 items).

### Fix

Add `'access:events'` and `'access:groups'` to `BASE_PERMISSIONS.placement_officer` in `AuthContext.js`.

**Stakeholder:** Placement Officers
**Evidence:** `sidebar-audit-full-report.md` lines 235-250 (Placement Officer section)

---

## P1: Dev Bypass Doesn't Seed Feature Flags

### Evidence

Without mocked flags, the sidebar is **completely empty** for all roles except Employer (which shows 1 item with `flag: null`):

| Role | Sections (no mock) | Sections (mocked) |
|------|-------------------|-------------------|
| Alumni | 0 | 4 |
| Student | 0 | 4 |
| Employer | 1 | 3 |
| Placement Officer | 0 | 1 |
| Admin | 0 | 11 |
| Super Admin | 0 | 12 |

### Root Cause

`useFeatureFlags()` calls `supabase.rpc('get_feature_flags')`. In dev bypass mode, the mock user has no real Supabase session, so the RPC fails with an auth error and returns `{}`. The `filterNavItem` function then checks `ctx.featureFlags?.[item.flag]` which is `undefined` (falsy), hiding all flagged items.

### Impact

Developers can't visually test the sidebar in dev mode — it renders with only branding, search, and logout, no navigation. This makes UI/UX iteration impossible without mocking Supabase.

### Fix

In `AuthContext.js` dev bypass initialization, seed mock feature flags:

```js
if (isDevBypassActive()) {
  // ... existing mock user/profile setup ...
  // Seed all feature flags as enabled for dev testing
  window.__DEV_MOCK_FEATURE_FLAGS__ = {
    directory_enabled: true,
    jobs_enabled: true,
    placements_enabled: true,
    mentorship_enabled: true,
    events_enabled: true,
    groups_enabled: true,
    alumni_giving_enabled: true,
    admin_console_enabled: true,
    content_reports_enabled: true,
    support_assistant_enabled: true,
  };
}
```

Then in `useFeatureFlags()`, check for dev bypass and return mock flags.

**Stakeholder:** Developers
**Evidence:** `sidebar-audit-report.md` (first audit, all roles 0 sections)

---

## P2: Search Doesn't Match Paths or Group Labels

### Evidence

| Query | Results | Expected |
|-------|---------|----------|
| "users" | 1 section, 2 items (People: Users, Invite Users) | ✓ |
| "admin" | 0 results | ✗ — should match `/admin/*` paths |
| "placement" | 1 item (Opportunities: Campus Placement) | Partial — misses Placement section items |
| "events" | 1 item (Communities: Events) | ✓ |
| "xyz" | 0 results | ✓ |

### Root Cause

`V3Sidebar.jsx` search (lines 39-48) only filters by `item.label.toLowerCase().includes(q)` — it doesn't match against paths or group labels. Searching "admin" doesn't find items like "Users" (`/admin/users`) or "Analytics" (`/admin/analytics`).

### Fix

Extend search to match paths and group labels:

```js
return visibleGroups
  .map((group) => ({
    ...group,
    items: group.items.filter((item) =>
      item.label.toLowerCase().includes(q) ||
      item.path.toLowerCase().includes(q) ||
      group.label.toLowerCase().includes(q)
    ),
  }))
  .filter((group) => group.items.length > 0);
```

**Stakeholder:** All users (especially admins searching for modules)
**Evidence:** `sidebar-audit-full-report.md` lines 620-633

---

## P3: Visual Consistency Observations (All Passing)

These were checked and are **correct/consistent** across all roles and themes:

| Check | Status | Evidence |
|-------|--------|----------|
| Sidebar width | 260px (locked) | All roles |
| Sidebar radius | 0px 24px 24px 0px (floating) | All roles |
| Font family | Plus Jakarta Sans | All roles |
| Brand mark size | 40x40px, 10px radius | All roles |
| Brand mark font | 16px / 800 weight | All roles |
| Search height | 40px, 12px radius | All roles |
| Nav item font | 13px / 500 weight | All roles |
| Nav item padding | 8px 10px | All roles |
| Nav item radius | 10px | All roles |
| Section label | 11px / 700, uppercase, 0.6px tracking | All roles |
| Section count | Pill badge with item count | All roles |
| Active item | bg: rgba(15,23,42,0.08), color: #0f172a, weight: 600 | Super Admin test |
| Active indicator | 3px left bar, primary color | CSS confirmed |
| Danger items | Left border 2px error color | Breach Report, Access Control, Packages |
| Shield icons | Super-admin-only items + Platform Owner group | Super Admin |
| Logout | Footer with border-top divider | All roles |
| Scroll behavior | Thin 4px scrollbar, only when needed | Admin (scrollable), others (not) |
| Brand subtitle | Role-aware (Alumni, Student, Employer, etc.) | All roles |
| Focus-visible | 2px primary box-shadow | CSS confirmed |
| Reduced motion | Transitions disabled | CSS confirmed |
| Responsive | 100% width at 768px | CSS confirmed |

---

## Navigation Structure Summary (With Mocked Flags)

| Role | Sections | Items | Key Modules |
|------|----------|-------|-------------|
| Alumni | 4 | 8 | Directory, Opportunities (3), Mentorship, Communities (3) |
| Student | 4 | 7 | Directory, Opportunities (3), Mentorship, Communities (2) |
| Employer | 3 | 3 | Opportunities (1), Company (1), Communities (1) |
| Placement Officer | 1 | 5 | Placement only (5) ← **missing Communities** |
| Admin | 11 | 34 | All user modules + 6 admin hubs (26 admin items) |
| Super Admin | 12 | 38 | All admin + Platform Owner hub (4 super-admin items) |

---

## Rollback Notes

No files were modified. This is a Discovery Mode audit only.

## Artifacts

- **Full DOM report:** `apps/reports/sidebar-audit/sidebar-audit-full-report.md`
- **Initial report (no flags):** `apps/reports/sidebar-audit/sidebar-audit-report.md`
- **Screenshots (12):** `apps/reports/sidebar-audit/full-*.png`
- **Audit scripts:** `apps/web/scripts/audit-sidebar-*.mjs`
