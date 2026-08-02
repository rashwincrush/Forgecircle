# ForgeCircle — Tenant Admin Live Demo UI/UX Audit Report

**Run date:** 2026-07-31
**Role:** Tenant Admin (`acme.admin@forgecircle.test`)
**Screens captured:** 10
**Demo duration:** 3.3 minutes (headed Chromium, slowMo 400ms)
**Personas applied:** 15 (DB-queried from `founder_operating_system_library_v1.personas`)
**Evidence:** `apps/web/reports/demo-ui-audit/tenant-admin.json` + screenshots in `test-results/demo/tenant-admin-uiux/`

---

## Executive Summary

The live demo walked the Tenant Admin through 7 admin modules + dashboard + sidebar. **3 out of 8 content screens had data loading failures or access denial.** The dashboard shows all-zero stats with an error banner, the worklist contradicts the dashboard, activity logs fail to load entirely, and settings is access-denied. The sidebar has 30 items — potential cognitive overload. Several accessibility issues were found across all screens.

| Severity | Count | Description |
|----------|-------|-------------|
| P0 — Critical | 3 | Data loading failures, RBAC gap, data contradiction |
| P1 — High | 4 | Missing page titles, a11y issues, error recovery, feature leakage |
| P2 — Medium | 5 | IA overload, empty state inconsistency, search a11y, missing retry |
| P3 — Low | 3 | Avatar alt text, button text concatenation, table header gap |

---

## Screen-by-Screen Findings

### Screen 1-2, 10: Admin Dashboard (`/admin-dashboard`)

**What the audience sees:** "Welcome back, Sneha" + stat cards all showing "0" + "No pending items" + an error banner.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **Dashboard data fails to load** — error text: "Some dashboard data could not load. Please refresh." All stat cards show 0 (Total Users: 0, Pending Approvals: 0, Open Jobs: 0). | P0 | `ErrorStateAuditor` | `errorTexts[0]`, `cards[]` all show "0" |
| **Dashboard says "No pending items" but Worklist has 34 rows** — the dashboard empty state contradicts the actual worklist data. | P0 | `DashboardIntelligence` | `emptyStateTexts`: "No pending items" vs screen 3 `tables[0].rows=34` |
| **No retry button on error** — the error message says "Please refresh" but there's no retry button. User must manually refresh the page. | P1 | `ErrorStateAuditor` | No button with "retry" or "refresh" text in `buttons[]` |
| **Page title is "Forgecircle"** — not "Admin Dashboard | Forgecircle". Browser tabs and history are useless for navigation. | P1 | `NavigationMemoryAuditor` | `title: "Forgecircle"` on all 10 screens |
| **Button text "Sneha Acme AdminAdministrator"** — concatenated user name + role, looks like a layout/text wrapping issue. | P3 | `CopyClarityAuditor` | `buttons[21].text` |
| **Avatar image has no alt text** | P3 | `AccessibilityBaselineAuditor` | `a11y.imgWithoutAlt=1` |

### Screen 3: Worklist (`/admin/worklist`)

**What the audience sees:** A table with 34 rows of pending approvals, search, category filter, select-all checkbox, Accept All / Decline buttons.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **34 pending items but dashboard said "No pending items"** — the dashboard worklist widget is broken or disconnected from the actual worklist data. | P0 | `DashboardIntelligence` | `tables[0].rows=34` vs dashboard `emptyStateTexts` |
| **First table column has no header** — headers are `['', 'Item', 'Category', 'Submitted', 'Action']`. The checkbox column needs a label like "Select" or an aria-label. | P2 | `DataTableListUX` | `tables[0].headers[0]=""` |
| **Good:** Has search, category filter, select-all, bulk actions (Accept All / Decline) | — | `FormFrictionAuditor` | `formFields` includes search + filter + checkboxes |

### Screen 4: Users (`/admin/users`)

**What the audience sees:** "User Management" heading, stat cards all showing 0, search + 3 filter dropdowns, 1 loading indicator still spinning.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **All stat cards show 0** — same data loading issue as dashboard. Pending Approval: 0, Approved: 0, Rejected: 0, Deleted: 0. | P0 | `DashboardIntelligence` | `cards[]` all show "0" |
| **Loading indicator still present** — the page loaded but something is still spinning, suggesting a hung API call. | P1 | `LoadingStateAuditor` | `loadingIndicators.length=1` |
| **Search input has no aria-label** — only placeholder "Search by name, email, or role…" | P2 | `AccessibilityBaselineAuditor` | `formFields[1].ariaLabel=""` |
| **Good:** Has role filter, status filter, mentor status filter — rich filtering | — | `DataTableListUX` | 3 select filters present |

### Screen 5: Groups (`/admin/groups`)

**What the audience sees:** "Groups/Chapters Administration" heading, table with only 2 rows, search + status/privacy filters.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **Only 2 groups in the table** — sparse data. No empty state guidance for how to create more groups. | P2 | `EmptyStateAuditor` | `tables[0].rows=2`, no empty state text |
| **Good:** Has search, status filter, privacy filter | — | `FormFrictionAuditor` | `formFields` includes 2 selects |

### Screen 6: News (`/admin/news`)

**What the audience sees:** "News Management" heading, "No news items" empty state with a "Create News" CTA.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **GOOD empty state** — "No news items. Create your first news article to share with your alumni community. Create News" — has explanation + CTA. This is the best empty state in the entire demo. | — | `EmptyStateAuditor` | `emptyStateTexts[0]` |
| **Search input has no aria-label** — only placeholder "Search news..." | P2 | `AccessibilityBaselineAuditor` | `formFields[1].ariaLabel=""` |
| **Filter dropdown has no aria-label** | P2 | `AccessibilityBaselineAuditor` | `formFields[2].ariaLabel=""` |

### Screen 7: Alumni Giving (`/admin/alumni-giving`)

**What the audience sees:** "Giving & Contributions — Admin" heading, plus "Enterprise Audit Export" and "Enterprise Analytics Export" sub-headings. No tables, no cards, no data.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **"Enterprise" headings visible to tenant admin** — "Enterprise Audit Export" and "Enterprise Analytics Export" appear as h3 headings. These sound like platform-level features that shouldn't be visible to a tenant admin. Possible feature leakage. | P1 | `TrustSafetyUX` | `headings[2].text="Enterprise Audit Export"`, `headings[3].text="Enterprise Analytics Export"` |
| **No content loaded** — no tables, no cards, no data visible. The page appears empty besides headings. | P1 | `EmptyStateAuditor` | `tables=[]`, `cards=[]`, `emptyStateTexts=[]` |

### Screen 8: Activity Logs (`/admin/activity-logs`)

**What the audience sees:** "Activity Logs" heading + "Failed to load activity logs" error heading. No table, no data, no retry button.

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **Activity logs fail to load entirely** — heading says "Failed to load activity logs". No data, no table, no retry. | P0 | `ErrorStateAuditor` | `headings[1].text="Failed to load activity logs"`, `tables=[]` |
| **No retry button** — user is stuck on a dead page with no way to recover except manual refresh. | P1 | `ErrorStateAuditor` | No retry/refresh button in `buttons[]` |
| **No error explanation** — doesn't tell the user WHY it failed or what to do. | P2 | `ContentUX` | No actionable error text |

### Screen 9: Settings (`/admin/settings` → `/access-denied`)

**What the audience sees:** "Access Denied" heading + "Sorry, you don't have permission to access this page. Contact your administrator for more information."

| Finding | Severity | Persona | Evidence |
|---------|----------|---------|----------|
| **Tenant Admin denied access to Settings** — the route requires `tenant.settings.manage` which the tenant admin doesn't have. But the sidebar shows "Platform Settings" with a count, suggesting it should be accessible. | P0 | `TrustSafetyUX` | `url=/access-denied`, `accessDenied[]` contains full denial text |
| **"Contact your administrator" is confusing** — the tenant admin IS the administrator. Who do they contact? | P1 | `CopyClarityAuditor` | `accessDenied[1]` contains "Contact your administrator" |
| **Sidebar shows settings but route is blocked** — the nav item shouldn't be visible if the user can't access it (or the permission should be granted). | P1 | `NavigationMemoryAuditor` | Sidebar has "Platform Settings" but route redirects to access-denied |

---

## Cross-Cutting Issues (All Screens)

### 1. Information Architecture Overload (`InformationArchitecture`, `NavigationMemoryAuditor`)
- **30 sidebar items** for a single role. That's a lot of navigation options.
- Items span: Dashboard, Directory, Opportunities (5 sub-items), Placement (4 items), Events, Groups, Contributions, Users, Invite, Activity Logs, Worklist, Mentor Approvals, Group Moderation, News, Event Moderation, Campaigns, Contribution Reports, Analytics, Notification Analytics, Insights, Data Verification, Data Tools, CSV Import/Export.
- **Recommendation:** Group into fewer top-level categories with expandable sub-menus. Consider hiding items the user doesn't have permission for (like Settings).

### 2. Page Titles Never Change (`NavigationMemoryAuditor`)
- Every single screen has `title: "Forgecircle"`.
- Browser tabs, history, and bookmarks are useless for navigation.
- **Recommendation:** Set page-specific titles (e.g., "Worklist | Forgecircle", "Users | Forgecircle").

### 3. Accessibility: Avatar Image Missing Alt Text (`AccessibilityBaselineAuditor`)
- 1 image without alt text on every screen (the user avatar).
- **Recommendation:** Add `alt="Sneha's avatar"` or `alt=""` for decorative images.

### 4. Accessibility: Search Inputs Missing Aria-Labels (`AccessibilityBaselineAuditor`)
- Several search inputs have placeholder text but no `aria-label`.
- Screen readers may not announce them properly.
- **Recommendation:** Add `aria-label` to all search/filter inputs that only use placeholders.

### 5. Data Loading Reliability (`LoadingStateAuditor`, `ErrorStateAuditor`)
- 3 out of 8 content screens had data loading failures (dashboard, activity logs, users stats).
- No retry buttons anywhere — user must manually refresh.
- **Recommendation:** Add retry buttons to all error states. Investigate why the local Supabase is returning errors for these endpoints.

---

## Persona-Verdict Summary

| Persona | Verdict |
|---------|---------|
| `UIUXAudit` | **Needs work.** 3/8 screens broken, IA overloaded, inconsistent empty states. |
| `FirstGlanceClarityAuditor` | **Confusing.** Dashboard shows 0 + error + "no pending items" simultaneously. A new admin would not know if the system is broken or just empty. |
| `EmptyStateAuditor` | **Inconsistent.** News has an excellent empty state (message + CTA). Groups has 2 rows and no guidance. Dashboard says "no pending items" when there are 34. |
| `NavigationMemoryAuditor` | **Overloaded.** 30 sidebar items, no page titles, settings visible but blocked. Users can't remember where they are. |
| `VisualHierarchyAuditor` | **Adequate.** Dashboard cards are clear but show 0. Worklist table is well-structured. |
| `CopyClarityAuditor` | **Issues.** "Contact your administrator" to an administrator. "Sneha Acme AdminAdministrator" concatenated button text. |
| `FormFrictionAuditor` | **Good.** Worklist has search + filter + bulk actions. Users has 3 filters. Forms are not excessive. |
| `LoadingStateAuditor` | **1 hung spinner** on Users page. No skeleton loaders on other pages. |
| `ErrorStateAuditor` | **Poor.** 3 error states, 0 retry buttons. Activity logs page is a dead end. |
| `DashboardIntelligence` | **Broken.** All stats show 0. Dashboard contradicts worklist (34 items). Data APIs are failing. |
| `DataTableListUX` | **Adequate.** Worklist table is good (34 rows, headers, actions). Groups table is sparse. Missing header on checkbox column. |
| `InformationArchitecture` | **Overloaded.** 30 items in sidebar needs grouping and collapsing. Settings should be hidden if inaccessible. |
| `DesignSystemConsistency` | **Consistent.** Same layout (260px sidebar, 1008px main), same body styles, same font across all screens. |
| `UXComplaintBox` | "I logged in as the admin and everything says 0. The dashboard says no pending items but there are 34 things in my worklist. Activity logs just say 'failed'. Settings says I don't have permission — I'm the admin! Who do I contact?" |
| `DemoToRealitySkeptic` | "If the demo shows 0 users, 0 jobs, broken activity logs, and access denied on settings, what happens when I actually buy this? Is the data going to load?" |

---

## Prioritized Recommendations

### P0 — Fix Before Next Demo
1. **Fix dashboard data loading** — investigate why stat APIs return 0/error on local Supabase. The error "Some dashboard data could not load" is the first thing the audience sees.
2. **Fix dashboard/worklist contradiction** — dashboard says "No pending items" but worklist has 34 rows. Either the dashboard widget is broken or it's querying a different data source.
3. **Fix activity logs loading failure** — "Failed to load activity logs" with no retry is a dead-end page.
4. **Fix or hide Settings for tenant admin** — either grant `tenant.settings.manage` to tenant admins or remove it from the sidebar.

### P1 — Fix Before College Demo
5. **Add page-specific titles** — "Worklist | Forgecircle", "Users | Forgecircle", etc.
6. **Add retry buttons to all error states** — don't make the user manually refresh.
7. **Remove "Enterprise" headings from tenant admin view** — or gate them behind platform-level permissions.
8. **Fix "Contact your administrator" copy** — for an admin user, say "Contact the platform owner" or "Contact ForgeCircle support".

### P2 — Improve UX Quality
9. **Reduce sidebar items** — group 30 items into 5-6 expandable categories.
10. **Add empty state to Groups page** — when only 2 rows, show guidance like the News page does.
11. **Add aria-labels to all search/filter inputs** — don't rely on placeholder text alone.
12. **Add table header for checkbox column** — "Select" or aria-label.

### P3 — Polish
13. **Add alt text to avatar images** — `alt="User avatar"` or `alt=""`.
14. **Fix concatenated button text** — "Sneha Acme AdminAdministrator" should be properly separated.
15. **Add skeleton loaders** — instead of blank pages while data loads.

---

## Evidence Files

| File | Description |
|------|-------------|
| `apps/web/reports/demo-ui-audit/tenant-admin.json` | Full structured UI/UX metadata for all 10 screens |
| `apps/web/test-results/demo/tenant-admin-uiux/manifest.txt` | Step-by-step run manifest |
| `apps/web/test-results/demo/tenant-admin-uiux/*.png` | 11 screenshots (one per step) |
| `apps/web/test-results/tenant-admin-uiux-demo-*/video.webm` | Full video recording of the live demo |
| `apps/web/test-results/tenant-admin-uiux-demo-*/trace.zip` | Playwright trace for step-by-step replay |

---

*Generated by forge-router routed personas: UIUXAudit, FirstGlanceClarityAuditor, EmptyStateAuditor, NavigationMemoryAuditor, VisualHierarchyAuditor, CopyClarityAuditor, FormFrictionAuditor, LoadingStateAuditor, ErrorStateAuditor, DashboardIntelligence, DataTableListUX, InformationArchitecture, DesignSystemConsistency, UXComplaintBox, DemoToRealitySkeptic — all selected from `founder_operating_system_library_v1.personas` via DB query.*
