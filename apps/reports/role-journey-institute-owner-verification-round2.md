# 4-Step Verification — Round 2 (After Forensic Fixes)

**Fixes Applied:**
1. 8 dead help links fixed (admin, employer, alumni, student roles)
2. Loading state added to HelpCenter
3. ErrorBoundary added around HelpCenter in V3DashboardShell

**Date:** 2026-08-04

---

## Step 1: Lint + Build

| Check | Result |
|-------|--------|
| ESLint on HelpCenter.jsx | 0 errors, 0 warnings |
| ESLint on V3DashboardShell.jsx | 0 errors, 1 pre-existing warning (`tenantLoading` unused — not from our change) |
| Vite build | PASS — 17,136 modules transformed in 1m 36s |

---

## Step 2: Logic + Permission Audit (All 13 Roles)

### Dead Link Fix Verification — Route + Permission Trace

#### Admin Role (4 links)

| Help Link | Route | Route Exists? | Required Permission | Admin Has It? | Accessible? |
|-----------|-------|---------------|-------------------|---------------|-------------|
| How to moderate content | `/admin/worklist` | YES (AdminRoutes:188) | `admin.console.access` | YES | YES |
| How to invite users | `/admin/users` | YES (AdminRoutes:190) | `tenant.members.manage` | YES | YES |
| How to manage groups | `/admin/groups` | YES (AdminRoutes:200) | `admin.console.access` | YES | YES |
| How to view analytics | `/admin/analytics` | YES (AdminRoutes:189) | `tenant.content.moderate` | YES | YES |

**Admin: 4/4 links accessible. 0 dead links (was 1).**

#### Employer Role (4 links)

| Help Link | Route | Route Exists? | Required Permission | Employer Has It? | Accessible? |
|-----------|-------|---------------|-------------------|------------------|-------------|
| How to post a job | `/jobs/post/select` | YES (JobsRoutes:57) | `post:jobs` | YES | YES |
| How to manage applicants | `/jobs/applicants` | YES (JobsRoutes:66) | `view:job_applications` | YES | YES |
| How to manage job postings | `/jobs/manage` | YES (JobsRoutes:64) | `post:jobs` | YES | YES |
| How to edit company profile | `/company` | YES (ProfileRoutes:41) | `manage:company_profile` | YES | YES |

**Employer: 4/4 links accessible. 0 dead links (was 4).**

#### Alumni Role (4 links)

| Help Link | Route | Route Exists? | Required Permission | Alumni Has It? | Accessible? |
|-----------|-------|---------------|-------------------|----------------|-------------|
| How to give back | `/mentorship` | YES (AlumniRoutes:63) | `request:mentorship` | YES | YES |
| How to become a mentor | `/mentorship/become-mentor` | YES (AlumniRoutes:90) | `request:mentorship` (redirects to `/mentorship?tab=profile&mode=mentor`) | YES | YES |
| How to post a referral | `/jobs?source=alumni` | YES (JobsRoutes:53) | `view:jobs` | YES | YES |
| How to update your profile | `/profile` | YES (ProfileRoutes:29) | `access:profile_settings` | YES | YES |

**Alumni: 4/4 links accessible. 0 dead links (was 2).**

#### Student Role (4 links)

| Help Link | Route | Route Exists? | Required Permission | Student Has It? | Accessible? |
|-----------|-------|---------------|-------------------|-----------------|-------------|
| How to apply for jobs | `/jobs` | YES (JobsRoutes:53) | `view:jobs` | YES | YES |
| How to find a mentor | `/mentorship` | YES (AlumniRoutes:63) | `request:mentorship` | YES | YES |
| How to complete your profile | `/profile` | YES (ProfileRoutes:29) | `access:profile_settings` | YES | YES |
| How to update placement details | `/profile` | YES (ProfileRoutes:29) | `access:profile_settings` | YES | YES |

**Student: 4/4 links accessible. 0 dead links (was 1).** Note: "How to update placement details" now points to `/profile` (the profile page has a placement section) instead of the non-existent `/profile/placement`.

#### Institute Owner (6 links) — Unchanged from Round 1

**Institute Owner: 6/6 links accessible. 0 dead links.**

#### Tenant Admin (5 links) — Unchanged from Round 1

**Tenant Admin: 5/5 links accessible. 0 dead links.**

#### Placement Officer (3 links) — Unchanged

| Help Link | Route | Route Exists? | Required Permission | PO Has It? | Accessible? |
|-----------|-------|---------------|-------------------|------------|-------------|
| How to manage placement drives | `/placement-staff/drives` | YES (PlacementRoutes:82) | `manage:placement_drives` | YES | YES |
| How to invite users | `/admin/users` | YES (AdminRoutes:190) | `tenant.members.manage` | YES | YES |
| How to view reports | `/admin/reports` | YES (AdminRoutes:222) | `tenant.content.moderate` | YES | YES |

**Placement Officer: 3/3 links accessible. 0 dead links.**

#### Platform Roles (4 links) — Unchanged

**All 6 platform roles: 4/4 links accessible. 0 dead links.**

### Loading State Verification

```javascript
const { userRole, hasPermission, isAdmin, loading } = useAuth();
// ...
if (loading) {
  return (
    <button aria-label="Help & Support" className="fixed bottom-6 right-6 ...">
      <QuestionMarkCircleIcon />
    </button>
  );
}
```

| State | Behavior | Correct? |
|-------|----------|----------|
| `loading = true` | Renders only floating button, no popover | YES — prevents flash of wrong content |
| `loading = false` | Renders full HelpCenter with popover | YES — normal behavior |
| `loading = undefined` | Falsy → renders full HelpCenter | YES — safe default |

### ErrorBoundary Verification

```jsx
<ErrorBoundary><HelpCenter /></ErrorBoundary>
```

| Scenario | Behavior | Correct? |
|----------|----------|----------|
| HelpCenter throws | ErrorBoundary catches, renders fallback | YES |
| HelpCenter renders normally | ErrorBoundary passes through | YES |

### Summary: All 13 Roles

| Role | Links | Dead Links (Before) | Dead Links (After) | Status |
|------|-------|---------------------|--------------------|--------|
| student | 4 | 1 | 0 | FIXED |
| alumni | 4 | 2 | 0 | FIXED |
| employer | 4 | 4 | 0 | FIXED |
| admin | 4 | 1 | 0 | FIXED |
| institute_owner | 6 | 0 | 0 | CLEAN |
| tenant_admin | 5 | 0 | 0 | CLEAN |
| placement_officer | 3 | 0 | 0 | CLEAN |
| platform_owner | 4 | 0 | 0 | CLEAN |
| platform_admin | 4 | 0 | 0 | CLEAN |
| customer_success_manager | 4 | 0 | 0 | CLEAN |
| account_manager | 4 | 0 | 0 | CLEAN |
| implementation_officer | 4 | 0 | 0 | CLEAN |
| platform_support | 4 | 0 | 0 | CLEAN |
| **TOTAL** | **56** | **8** | **0** | **ALL FIXED** |

**Step 2: PASS — 0 dead links across all 13 roles. Loading state and ErrorBoundary verified.**

---

## Step 3: Cross-Role Blast Radius

### Changes That Could Affect Other Roles

| Change | Roles Affected | Impact |
|--------|---------------|--------|
| admin: `/admin/moderation` → `/admin/worklist` | admin only | Link now works (was dead) |
| employer: 4 links replaced | employer only | All 4 links now work (were dead) |
| alumni: 2 links replaced | alumni only | Both links now work (were dead) |
| student: 1 link replaced | student only | Link now works (was dead) |
| Loading state added | ALL roles | During loading, only button shows (no wrong links) |
| ErrorBoundary added | ALL roles | If HelpCenter crashes, ErrorBoundary catches |

### Regression Check

| Role | Before Fix | After Fix | Changed? | Regression? |
|------|-----------|-----------|----------|-------------|
| student | 4 links (1 dead) | 4 links (0 dead) | YES (1 link path changed) | NO — improvement |
| alumni | 4 links (2 dead) | 4 links (0 dead) | YES (2 link paths changed) | NO — improvement |
| employer | 4 links (4 dead) | 4 links (0 dead) | YES (4 link paths changed) | NO — improvement |
| admin | 4 links (1 dead) | 4 links (0 dead) | YES (1 link path changed) | NO — improvement |
| institute_owner | 6 links (0 dead) | 6 links (0 dead) | NO | NO |
| tenant_admin | 5 links (0 dead) | 5 links (0 dead) | NO | NO |
| placement_officer | 3 links (0 dead) | 3 links (0 dead) | NO | NO |
| All platform roles | 4 links (0 dead) | 4 links (0 dead) | NO | NO |

### Loading State Blast Radius

| Role | Before (loading) | After (loading) | Regression? |
|------|-----------------|-----------------|-------------|
| All 13 roles | Full popover with wrong (alumni) links | Just floating button, no popover | NO — improvement |

### ErrorBoundary Blast Radius

| Role | Before (crash) | After (crash) | Regression? |
|------|----------------|---------------|-------------|
| All 13 roles | White screen / app crash | ErrorBoundary fallback UI | NO — improvement |

**Step 3: PASS — 4 roles improved, 9 roles unchanged, 0 regressions.**

---

## Step 4: School + College Institution Type Audit

### Discipline Independence Confirmed

The dead link fixes are role-based (`linksByRole[userRole]`), not discipline-based. The route replacements (`/admin/worklist`, `/jobs/post/select`, `/jobs/applicants`, `/jobs/manage`, `/company`, `/mentorship/become-mentor`, `/jobs?source=alumni`, `/profile`) are all discipline-agnostic routes.

| Discipline | Institution Type | All Links Work? |
|------------|-----------------|------------------|
| engineering | Engineering College | YES |
| management | Business School | YES |
| medical | Medical College | YES |
| law | Law School | YES |
| arts | Arts & Science College | YES |
| marine | Maritime Academy | YES |
| generic | Generic Institution | YES |

### Loading State Across Disciplines

The loading state is discipline-agnostic — it depends on `useAuth().loading`, not on tenant settings or discipline.

### ErrorBoundary Across Disciplines

The ErrorBoundary is discipline-agnostic — it catches any JavaScript error regardless of institution type.

**Step 4: PASS — All fixes work correctly for all 7 discipline types.**
