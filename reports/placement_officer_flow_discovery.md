# Placement Officer Role — Logic Flow, Workflow & Dead-End Discovery

**Status:** Discovery complete (read-only audit, no edits)  
**Date:** 2026-07-14  
**Scope:** All pages, components, API calls and internal links reachable by the `placement_officer` role in ForgeCircle.

---

## 1. Scope Freeze

| Field | Value |
|-------|-------|
| User request | "Check for all the logic flows, workflows and cross functional flows of this user account in all these pages, check for inconsistencies and Dead ends — Deep discovery mode" |
| Role audited | `placement_officer` |
| In-scope files | `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx`, `apps/web/src/components/Admin/placement/*`, `apps/web/src/components/Admin/OutcomeEvidenceCenterPage.jsx`, `apps/web/src/components/Placement/*`, `apps/web/src/pages/EventsPage.js`, `apps/web/src/pages/GroupsPage.js`, `apps/web/src/components/Messages/ChatWindow.js`, `apps/web/src/navigation/sidebarNav.js`, `apps/web/src/hooks/useSidebarNavigation.js`, `apps/web/src/App.js`, `apps/web/src/contexts/AuthContext.js`, `apps/web/src/api/placementApi.js` |
| Out-of-scope | Other roles, DB/RLS policy changes, build/runtime tests, deployment |
| Allowed actions | Read, grep, report |
| Forbidden actions | Edit code, run migrations, push, deploy |
| Personas | `@DebugDeep` + `@DatabaseRLS` + `@SecurityAudit` + `@QAEngineer` + `@UXFrictionHunter` + `@ProductManager` + `@ClaimSafety` |

---

## 2. Role Baseline

### 2.1 Permissions (from `BASE_PERMISSIONS`)

`placement_officer` has:

- `access:dashboard`
- `access:placement`
- `manage:company_crm`
- `manage:placement_drives`
- `view:placement_reports`
- `view:jobs`
- `access:events`
- `access:groups`
- `message:users`
- `access:profile_settings`

**Notable missing permissions:** `events:create`, `view:alumni_directory`, `request:mentorship`, `access:news`, `post:jobs`, `manage:company_profile`, `apply:jobs`.

### 2.2 Routes reachable by `placement_officer`

| Route(s) | Why reachable |
|----------|---------------|
| `/dashboard` → `/placement-dashboard` | `access:dashboard` + explicit `allowRoles` |
| `/admin/companies`, `/admin/companies/new`, `/admin/companies/:id`, `/admin/companies/:id/edit` | `manage:company_crm` + `allowRoles` includes PO |
| `/admin/placement-drives`, `/admin/placement-drives/new`, `/:id`, `/:id/edit`, `/:id/jobs/new`, `/:id/link-jobs` | `manage:placement_drives` + `allowRoles` includes PO |
| `/admin/outcomes`, `/admin/placement-referrals`, `/admin/placement-audit-trail` | `view:placement_reports` / `manage:placement_drives` + `allowRoles` |
| `/events/*` (list, detail, my-registrations) | `access:events` |
| `/groups/*` | `access:groups` |
| `/messages` | `message:users` |
| `/notifications`, `/profile`, `/profile/security`, `/settings/notifications`, `/update-password` | `access:profile_settings` |
| `/jobs`, `/jobs/alerts`, `/jobs/saved`, `/jobs/:id` | `view:jobs` |

**Blocked routes** (no sidebar/permission access): `/directory`, `/mentorship`, `/news`, `/alumni-giving`, `/company`, `/jobs/post`, `/jobs/manage`, `/my-applications`, `/events/create`, `/events/hosted`, `/admin/events/moderation`, all `/admin/*` console pages, `/super-admin-dashboard`, `/admin-dashboard`.

---

## 3. Sidebar-Visible Pages

The sidebar hard-limits PO to groups `home`, `placement`, and `communities`.

| # | Group | Page label | Route |
|---|-------|------------|-------|
| 1 | Home | Dashboard | `/placement-dashboard` (rewritten from `/dashboard`) |
| 2 | Placement | Companies | `/admin/companies` |
| 3 | Placement | Drives | `/admin/placement-drives` |
| 4 | Placement | Outcome Evidence | `/admin/outcomes` |
| 5 | Placement | Referral Impact | `/admin/placement-referrals` |
| 6 | Placement | Audit Trail | `/admin/placement-audit-trail` |
| 7 | Communities | Events | `/events` |
| 8 | Communities | Groups | `/groups` |

---

## 4. Module-by-Module Findings

### 4.1 Dashboard (`PlacementDashboard-V3.jsx`)

**Flow:**
- Fetches `get_dashboard_summary_for_user({ p_user_id: user.id })` with an 8 s timeout.
- Shows 3 stat cards (Companies, Active Drives, Outcomes).
- Renders a "Placement Pipeline" section that is **hard-coded to the empty state** regardless of summary data.

**Inconsistency / dead end:**
- The empty-state text says "Create a drive to start the placement cycle" but there is **no button or link** to `/admin/placement-drives/new`. The only action is via the sidebar.
- No quick-action cards to Companies, Drives, Outcomes, or Referrals.

### 4.2 Companies CRM

**Pages:** `AdminCompaniesPage`, `AdminCompanyCreatePage`, `AdminCompanyDetailPage`, `AdminCompanyEditPage`.

**Flow:**
- List → Create/View/Edit.
- Detail page has tabs: Overview, Drives, Jobs, Team, Notes, Activity.
- Drives tab links to `/admin/placement-drives/:id` (allowed).
- Jobs tab and Team tab are **display-only**; jobs are not clickable and team members are not linked.
- Activity tab mixes `activity_events` (via `fetchPlacementAuditTrail`) and a **direct Supabase query** to `user_activity_logs`.

**Findings:**
- All internal links are reachable.
- No dead ends.
- Direct Supabase query in `AdminCompanyDetailPage` bypasses the API wrapper (minor maintainability issue, not a permission issue).

### 4.3 Placement Drives Workspace

**Pages:** `AdminPlacementDrivesPage`, `AdminPlacementDriveCreatePage`, `AdminPlacementDriveDetailPage`, `AdminPlacementDriveEditPage`, `AdminPlacementDriveCreateJobPage`, `AdminPlacementDriveLinkJobsPage`, plus embedded tabs `AdminDriveEligibilityPage`, `AdminDriveApplicantsPage`, `AdminDriveInterviewsPage`, `AdminDriveOffersPage`, `AdminPlacementReportsPage`.

**Flow:**
```
Drives list
  → Create / Clone / Edit / View
    → Drive detail with tabs: Overview | Eligibility | Applicants | Interviews | Offers | Reports
      → Overview: Create Job, Link Jobs, Publish/Cancel/Unlink
      → Applicants: status changes, schedule interviews, record feedback, eligibility override, bulk override, Make Offer
      → Offers: create offer (with file upload), withdraw, view offer letter
      → Reports: overview funnel, department/batch/company/offers/unplaced/referrals tables, CSV export
```

**Critical finding:**
- `AdminDriveInterviewsPage` contains a link to `/admin/placement-drives/all-interviews` (line 274) which **does not exist** in `App.js`. This is a 404/dead end.

**Other findings:**
- `AdminDriveEligibilityPage` queries `placement_eligibility_overrides` directly via `supabase.from()` instead of using `placementApi.js`.
- `AdminPlacementDriveLinkJobsPage` does not redirect after a successful link; it stays on the page and clears selection. Not a dead end, but the flow feels incomplete.
- The reports tab is gated only by the parent `/admin/placement-drives/:id` route (`manage:placement_drives`), not by `view:placement_reports`. PO has both permissions, so it works, but the permission model is slightly inconsistent.
- Legacy tab routes (`/admin/placement-drives/:id/eligibility`, `/applicants`, `/interviews`, `/offers`, `/reports`) correctly redirect to `?tab=...`.

### 4.4 Outcome Evidence / Referrals / Audit Trail

**Pages:** `OutcomeEvidenceCenterPage`, `AdminReferralImpactPage`, `AdminPlacementAuditTrailPage`, `PlacementOutcomesTab`.

**Flow:**
- `OutcomeEvidenceCenterPage` shows two tabs for admin/super_admin: Leadership Summary and Placement Outcomes. For PO, only **Placement Outcomes** is visible; the tab bar itself is hidden.
- `PlacementOutcomesTab` fetches `get_placement_outcome_summary` and renders funnel cards + department/batch/company/unplaced tables with CSV export.
- `AdminReferralImpactPage` shows a referral funnel and alumni/company aggregation tables.
- `AdminPlacementAuditTrailPage` lists placement action events with a filter dropdown.

**Findings:**
- All three pages are read-only dashboards with no drill-down links.
- `AdminPlacementAuditTrailPage` does **not handle fetch errors** (destructures only `data` and ignores `error`).
- No links from report rows to students, jobs, companies, or drives.
- The Leadership Summary tab is correctly hidden from PO; the remaining UI is clear.

### 4.5 Cross-Module Pages (Events, Groups, Messages, Jobs)

**Events (`/events/*`):**
- `EventsPage` gates `/events/new` and `/:id/edit` with `hasPermission('events:create')`. PO lacks this permission, so the routes redirect back to `/events`.
- `EventsList` hides the "Create Event" button for PO because `canCreate` is false.
- `EventDetail` receives `isAdmin={false}`; create/edit controls should be hidden.
- **Potential issue:** `EmployerHostedEvents.jsx` has hard-coded "Create Event" buttons without permission checks, but the route itself is restricted to `employer`, so PO cannot reach the page.

**Groups (`/groups/*`):**
- `GroupsPage` gates group creation with `can('groups:create', userRole)`. The permission map in `utils/permissions.js` does not include `placement_officer`, so PO cannot create groups.
- `GroupDetail` shows a "Manage Group" link when the user is a group admin/moderator, but `/groups/:id/manage` is restricted to `alumni/admin/super_admin`. If PO is ever made a group admin, this link becomes a dead end.
- `GroupCampaignsTab` shows "Contribute via Contributions" when `hubEnabled` and a hub item exists; it navigates to `/alumni-giving/:itemId`, which PO cannot access.

**Messages (`/messages`):**
- `ChatWindow` shows "View Profile" for non-employer peers. The target `/profile/:userId` requires `view:alumni_directory`, which PO lacks. Clicking it leads to access-denied.

**Jobs (`/jobs`, `/jobs/:id`):**
- PO can view jobs but cannot post/manage.
- `JobListingsPage` hides `/my-applications` and `/placement/drives` links because those require `student`/`alumni`.
- `JobDetails` shows admin meta because `isPlacementStaff` returns true for PO; this is intentional and useful.

---

## 5. Dead Ends & Inconsistencies Summary

| # | Severity | Source file / line | Issue | Why it's a dead end / inconsistency |
|---|----------|---------------------|-------|--------------------------------------|
| 1 | **Critical** | `AdminDriveInterviewsPage.jsx:274` | Link to `/admin/placement-drives/all-interviews` | Route does not exist in `App.js`. Results in 404 or redirect loop. |
| 2 | High | `PlacementDashboard-V3.jsx:95-99` | Empty-state text "Create a drive to start the placement cycle" with no button/link | PO has `manage:placement_drives` and `/admin/placement-drives/new` is reachable, but dashboard gives no action. |
| 3 | High | `ChatWindow.js:700` | "View Profile" → `/profile/:userId` | PO lacks `view:alumni_directory`; `/profile/:userId` denies access. |
| 4 | High | `GroupCampaignsTab.jsx:343` | "Contribute via Contributions" → `/alumni-giving/:itemId` | PO cannot access `/alumni-giving/*` (restricted to alumni/admin/super_admin). |
| 5 | Medium | `GroupDetail.js:1505` | "Manage Group" → `/groups/:id/manage` | Route restricted to alumni/admin/super_admin; if PO is a group admin, link fails. |
| 6 | Medium | `AdminPlacementAuditTrailPage.jsx:47` | API error ignored | `const { data } = await fetchPlacementAuditTrail(...)` ignores `error`; silent failure. |
| 7 | Medium | `AdminDriveEligibilityPage.jsx:206-213` | Direct `supabase.from('placement_eligibility_overrides')` query | Bypasses API wrapper, centralized logging, retry and validation. |
| 8 | Medium | `AdminCompanyDetailPage.jsx:192-197` | Direct `supabase.from('user_activity_logs')` query | Same as above; also depends on RLS select permissions for PO. |
| 9 | Low | `AdminPlacementDriveLinkJobsPage.jsx:52` | After linking jobs, page stays on form | User sees success toast but must manually go back; flow is incomplete. |
| 10 | Low | `OutcomeEvidenceCenterPage` + `AdminReferralImpactPage` | Report rows are not clickable | No drill-down from aggregate numbers to source records. |
| 11 | Low | `PlacementDashboard-V3.jsx` | Pipeline section ignores summary data | Hard-coded empty state always shown. |

*Note:* The student-facing placement components (`StudentPlacementDrivesSection`, `StudentPlacementDriveDetail`) link to `/placement/*` routes that are restricted to `student`/`alumni`. PO never renders those components in the current routing, so they are not active dead ends for PO.

---

## 6. Cross-Functional Flow Map

```
┌─────────────────┐     ┌─────────────────┐     ┌───────────────────────┐
│  Companies CRM  │────▶│  Placement Drive│────▶│  Drive Jobs (create/  │
│  (create/edit/  │     │  (publish/close/  │     │  link/unlink)         │
│   view tabs)    │     │   cancel/status)  │     │                       │
└─────────────────┘     └─────────────────┘     └───────────────────────┘
          │                       │
          │                       ▼
          │              ┌─────────────────┐
          │              │ Eligibility     │
          │              │ Applicants      │
          │              │ Interviews      │
          │              │ Offers          │
          │              │ Reports         │
          │              └─────────────────┘
          │                       │
          ▼                       ▼
┌─────────────────┐     ┌─────────────────┐     ┌───────────────────────┐
│  Audit Trail    │◀────│  Pipeline actions│────▶│  Outcome Evidence /   │
│  (read-only)    │     │ (status/schedule/ │     │  Referral Impact      │
│                 │     │  feedback/offer)  │     │  (read-only reports)  │
└─────────────────┘     └─────────────────┘     └───────────────────────┘
```

**Observations:**
- Flow from company → drive → job → applicant → interview → offer → report is well-connected through the drive detail tabs.
- Reports/Outcomes are **end-of-funnel only**; there is no reverse navigation from a report row back to the drive, company, or applicant.
- Referral Impact and Audit Trail are isolated dashboards with no cross-links.

---

## 7. Recommendations

### P0 — Fix before any release
1. **Remove or implement `/admin/placement-drives/all-interviews`**. Either add the route or delete the link in `AdminDriveInterviewsPage.jsx`.
2. **Add a "Create Drive" CTA** on the placement dashboard linking to `/admin/placement-drives/new`.
3. **Guard or hide the Messages "View Profile" button** for PO when the peer is not an employer.
4. **Hide or disable the GroupCampaignsTab "Contribute" button** for PO (or any non-alumni/admin user).

### P1 — Should fix soon
5. Add error handling to `AdminPlacementAuditTrailPage.jsx`.
6. Move direct Supabase queries in `AdminDriveEligibilityPage.jsx` and `AdminCompanyDetailPage.jsx` into `placementApi.js`.
7. Add defensive rendering in `GroupDetail.js` so the "Manage Group" button is not shown when the current user's role cannot access `/groups/:id/manage`.
8. After successful job linking in `AdminPlacementDriveLinkJobsPage.jsx`, redirect back to the drive detail page or show a persistent success message with a back link.

### P2 — UX improvements
9. Add drill-down links from report tables to the relevant drive/company/applicant detail pages.
10. Make the dashboard "Placement Pipeline" section use real summary data instead of a hard-coded empty state.
11. Standardize the parent route permission for drive reports tab to `view:placement_reports` for clarity.

---

## 8. Evidence & Source Files

| File | Relevance |
|------|-----------|
| `apps/web/src/contexts/AuthContext.js` | `BASE_PERMISSIONS` for `placement_officer` |
| `apps/web/src/App.js` | Route guards and `allowRoles` |
| `apps/web/src/navigation/sidebarNav.js` | Sidebar groups/items |
| `apps/web/src/hooks/useSidebarNavigation.js` | Filtering logic for PO sidebar |
| `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` | Dashboard findings |
| `apps/web/src/components/Admin/placement/AdminDriveInterviewsPage.jsx` | Dead-end link |
| `apps/web/src/components/Admin/placement/AdminDriveEligibilityPage.jsx` | Direct Supabase query |
| `apps/web/src/components/Admin/placement/AdminCompanyDetailPage.jsx` | Direct Supabase query, cross-links |
| `apps/web/src/components/Admin/placement/AdminPlacementAuditTrailPage.jsx` | Missing error handling |
| `apps/web/src/components/Admin/placement/AdminPlacementDriveLinkJobsPage.jsx` | Incomplete post-submit flow |
| `apps/web/src/components/Admin/OutcomeEvidenceCenterPage.jsx` | Tab gating for PO |
| `apps/web/src/components/Messages/ChatWindow.js` | "View Profile" dead end |
| `apps/web/src/components/Groups/GroupDetail.js` | "Manage Group" dead end |
| `apps/web/src/components/Groups/GroupCampaignsTab.jsx` | Alumni-giving dead end |
| `apps/web/src/utils/permissions.js` | `can('groups:create', ...)` map |
| `apps/web/src/api/placementApi.js` | Centralized placement API wrappers |

---

## 9. Claim Safety

| Claim | Status |
|-------|--------|
| PO has 8 sidebar-visible pages. | ✅ Proven by code review |
| PO can reach all placement-admin and placement-report routes shown in the sidebar. | ✅ Proven by `App.js` route guards |
| There is a 404 dead-end link in the Interviews tab. | ✅ Proven by code review |
| The dashboard "Create a drive" prompt has no actionable link. | ✅ Proven by code review |
| Messages "View Profile" leads to a forbidden route for PO. | ✅ Proven by code review |
| Group campaign "Contribute" and "Manage Group" links lead to forbidden routes for PO. | ✅ Proven by code review |
| All placement drive data flows have loading/error/empty states. | ✅ Proven by code review (except Audit Trail error handling) |
| No runtime tests or API calls were executed for this discovery. | ✅ Proven by methodology |

**Next action:** Move to Fix Mode with the P0/P1 list above, prioritizing the 404 link and dashboard CTA.
