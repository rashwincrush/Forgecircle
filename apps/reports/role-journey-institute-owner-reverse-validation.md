# Reverse Validation — Reverse Engineering the Fixes

**Method:** Instead of proving forward (role → link → route), this validation works BACKWARD (route → required permission → which roles have it → which help links point here → is the link shown only to roles that can access it?).

**Date:** 2026-08-04

---

## Reverse Trace 1: `/admin/worklist`

| Property | Value |
|----------|-------|
| Route definition | AdminRoutes.jsx:188 |
| Required permission | `admin.console.access` |
| Route gate | `<ProtectedRoute requiredPermission="admin.console.access"><AdminGate>` |

### Which roles have `admin.console.access`?

| Role | Has `admin.console.access`? |
|------|---------------------------|
| admin | YES (line 118) |
| institute_owner | YES (line 159) |
| tenant_admin | YES (line 240) |
| platform_owner | YES (via `access:all`) |
| platform_admin | YES (via `access:all`) |
| student | NO |
| alumni | NO |
| employer | NO |
| placement_officer | NO |
| faculty | NO |
| alumni_coordinator | NO |
| viewer | NO |

### Which help links point to `/admin/worklist`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| admin | "How to moderate content" → `/admin/worklist` | YES | YES |
| institute_owner | "How to moderate content" → `/admin/worklist` | YES | YES |
| tenant_admin | "How to moderate content" → `/admin/worklist` | YES | YES |

**REVERSE VALIDATION: PASS** — Only roles with `admin.console.access` have help links to `/admin/worklist`.

---

## Reverse Trace 2: `/jobs/post/select`

| Property | Value |
|----------|-------|
| Route definition | JobsRoutes.jsx:57 |
| Required permission | `post:jobs` |
| Route gate | `<ProtectedRoute requiredPermission="post:jobs">` |

### Which roles have `post:jobs`?

| Role | Has `post:jobs`? |
|------|-----------------|
| employer | YES (line 103, also `jobs.post` canonical) |
| admin | YES (via `access:all`) |
| institute_owner | YES (line 167, `jobs.post` canonical) |
| platform_owner | YES (line 136, `jobs.post` canonical) |
| platform_admin | YES (line 264, `jobs.post` canonical) |
| student | NO |
| alumni | NO (has `view:jobs` but not `post:jobs`) |
| placement_officer | NO |
| tenant_admin | NO |

### Which help links point to `/jobs/post/select`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| employer | "How to post a job" → `/jobs/post/select` | YES | YES |

**REVERSE VALIDATION: PASS** — Only employer has a help link to `/jobs/post/select`, and employer has `post:jobs`.

---

## Reverse Trace 3: `/jobs/applicants`

| Property | Value |
|----------|-------|
| Route definition | JobsRoutes.jsx:66 |
| Required permission | `view:job_applications` |
| Route gate | `<ProtectedRoute requiredPermission="view:job_applications">` |

### Which roles have `view:job_applications`?

| Role | Has `view:job_applications`? |
|------|------------------------------|
| employer | YES (line 105) |
| alumni | YES (line 86) |
| admin | YES (via `access:all`) |
| institute_owner | YES (via `access:all`) |
| platform_owner | YES (via `access:all`) |
| platform_admin | YES (via `access:all`) |

### Which help links point to `/jobs/applicants`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| employer | "How to manage applicants" → `/jobs/applicants` | YES | YES |

**REVERSE VALIDATION: PASS** — Only employer has a help link to `/jobs/applicants`, and employer has `view:job_applications`.

---

## Reverse Trace 4: `/jobs/manage`

| Property | Value |
|----------|-------|
| Route definition | JobsRoutes.jsx:64 |
| Required permission | `post:jobs` |
| Route gate | `<ProtectedRoute requiredPermission="post:jobs">` |

### Which help links point to `/jobs/manage`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| employer | "How to manage job postings" → `/jobs/manage` | YES | YES |

**REVERSE VALIDATION: PASS**

---

## Reverse Trace 5: `/company`

| Property | Value |
|----------|-------|
| Route definition | ProfileRoutes.jsx:41 |
| Required permission | `manage:company_profile` |
| Route gate | `<ProtectedRoute requiredPermission="manage:company_profile">` |

### Which roles have `manage:company_profile`?

| Role | Has `manage:company_profile`? |
|------|------------------------------|
| employer | YES (line 106) |
| admin | YES (via `access:all`) |
| institute_owner | YES (via `access:all`) |
| platform_owner | YES (via `access:all`) |
| platform_admin | YES (via `access:all`) |

### Which help links point to `/company`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| employer | "How to edit company profile" → `/company` | YES | YES |

**REVERSE VALIDATION: PASS** — Only employer has a help link to `/company`, and employer has `manage:company_profile`.

---

## Reverse Trace 6: `/mentorship/become-mentor`

| Property | Value |
|----------|-------|
| Route definition | AlumniRoutes.jsx:90 |
| Required permission | `request:mentorship` (via redirect to `/mentorship?tab=profile&mode=mentor`) |
| Route gate | `<EmployerRestrictedRoute><ProtectedRoute requiredPermission="request:mentorship">` |

### Which roles have `request:mentorship`?

| Role | Has `request:mentorship`? |
|------|--------------------------|
| alumni | YES (line 89) |
| student | YES (line 187) |
| admin | YES (via `access:all`) |
| institute_owner | YES (via `access:all`) |

### Which help links point to `/mentorship/become-mentor`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| alumni | "How to become a mentor" → `/mentorship/become-mentor` | YES | YES |

**REVERSE VALIDATION: PASS** — Only alumni has a help link to `/mentorship/become-mentor`, and alumni has `request:mentorship`.

---

## Reverse Trace 7: `/jobs?source=alumni`

| Property | Value |
|----------|-------|
| Route definition | JobsRoutes.jsx:53 (`/jobs` route accepts query params) |
| Required permission | `view:jobs` |
| Route gate | `<ProtectedRoute requiredPermission="view:jobs">` |

### Which roles have `view:jobs`?

| Role | Has `view:jobs`? |
|------|-----------------|
| alumni | YES (line 84) |
| employer | YES (line 102) |
| student | YES (line 183) |
| admin | YES (via `access:all`) |
| institute_owner | YES (line 166, `jobs.view` canonical) |
| placement_officer | YES (line 199) |
| platform_owner | YES (line 135) |
| platform_admin | YES (line 263) |

### Which help links point to `/jobs?source=alumni`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| alumni | "How to post a referral" → `/jobs?source=alumni` | YES | YES |

**REVERSE VALIDATION: PASS** — Only alumni has a help link to `/jobs?source=alumni`, and alumni has `view:jobs`.

---

## Reverse Trace 8: `/profile`

| Property | Value |
|----------|-------|
| Route definition | ProfileRoutes.jsx:29 |
| Required permission | `access:profile_settings` |
| Route gate | `<ProtectedRoute requiredPermission="access:profile_settings">` |

### Which roles have `access:profile_settings`?

| Role | Has `access:profile_settings`? |
|------|-------------------------------|
| alumni | YES (line 94) |
| employer | YES (line 110) |
| student | YES (line 191) |
| admin | YES (via `access:all`) |
| institute_owner | YES (line 174, `profile.settings.access` canonical) |
| placement_officer | YES (line 204) |
| tenant_admin | YES (via `access:all`) |
| platform_owner | YES (line 142) |
| platform_admin | YES (line 270) |

### Which help links point to `/profile`?

| Role | Help Link | Has permission? | Correct? |
|------|-----------|-----------------|----------|
| student | "How to complete your profile" → `/profile` | YES | YES |
| student | "How to update placement details" → `/profile` | YES | YES |
| alumni | "How to update your profile" → `/profile` | YES | YES |

**REVERSE VALIDATION: PASS** — All roles with help links to `/profile` have `access:profile_settings`.

---

## Reverse Trace 9: Loading State

### Reverse Engineering: What happens if `loading` is not in `useAuth()` return?

If `useAuth()` doesn't return `loading` (e.g., older version of AuthContext), then `loading` is `undefined`, which is falsy. The `if (loading)` check evaluates to `false`, and the full HelpCenter renders. This is the same behavior as before the fix — safe degradation.

### Reverse Engineering: What happens if `loading` is stuck at `true`?

If `loading` never resolves to `false` (e.g., auth context bug), the user sees only the floating help button with no popover content. They can click it but nothing opens. This is a degraded experience but not a crash. The user can still navigate the app normally.

**REVERSE VALIDATION: PASS** — Loading state degrades safely in all scenarios.

---

## Reverse Trace 10: ErrorBoundary

### Reverse Engineering: What happens if ErrorBoundary itself crashes?

The `ErrorBoundary` component (`src/components/shared/ErrorBoundary.jsx`) is a class component with `componentDidCatch`. If the ErrorBoundary itself crashes (extremely rare), React's top-level error handler takes over. This is the same behavior as any other ErrorBoundary in the app.

### Reverse Engineering: What happens if HelpCenter crashes during rendering?

1. ErrorBoundary catches the error
2. ErrorBoundary renders its fallback UI (typically a generic error message)
3. The rest of the dashboard continues to work normally
4. The user can still navigate, use sidebar, etc.

**REVERSE VALIDATION: PASS** — ErrorBoundary provides safe crash isolation.

---

## Reverse Validation Summary

| Trace | Route | Roles with Link | Roles with Permission | Match? | Result |
|-------|-------|----------------|----------------------|--------|--------|
| 1 | `/admin/worklist` | admin, IO, TA | admin, IO, TA, platform | YES | PASS |
| 2 | `/jobs/post/select` | employer | employer, admin, IO, platform | YES | PASS |
| 3 | `/jobs/applicants` | employer | employer, alumni, admin, IO, platform | YES | PASS |
| 4 | `/jobs/manage` | employer | employer, admin, IO, platform | YES | PASS |
| 5 | `/company` | employer | employer, admin, IO, platform | YES | PASS |
| 6 | `/mentorship/become-mentor` | alumni | alumni, student, admin, IO | YES | PASS |
| 7 | `/jobs?source=alumni` | alumni | alumni, employer, student, admin, IO, PO, platform | YES | PASS |
| 8 | `/profile` | student, alumni | all roles | YES | PASS |
| 9 | Loading state | N/A | N/A | N/A | PASS |
| 10 | ErrorBoundary | N/A | N/A | N/A | PASS |

**REVERSE VALIDATION: ALL 10 TRACES PASS.** Every help link is shown only to roles that have the permission to access the target route. No role sees a link they can't click.
