# Pending User UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Pending User
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents authenticated but unapproved users only.

---

## 2. Safety Checks

| Check | Result |
|-------|--------|
| Branch checked | `test/aggressive-persona-page-audit-20260609` |
| Git status checked | Clean working tree |
| Dev server started | **NO** |
| Login attempted | **NO** |
| DB writes | **NONE** |
| Seed scripts executed | **NONE** |
| `.env` printed | **NO** |
| App code changed | **NO** |

---

## 3. Pending-State Detection

Source: `frontend/src/contexts/AuthContext.js` (`computeApprovalFlagsFromProfile`, `derivePermissions`)

| Flag | Detection Logic |
|------|-----------------|
| `approval_status` | Primary column checked on `profiles` row: `p.approval_status \|\| p.alumni_verification_status \|\| (p.is_approved ? 'approved' : 'pending')` |
| `is_fully_approved` | Computed as `approvalStatus === 'approved'`; also available via `get_current_user_flags` RPC as `is_fully_approved` |
| `isReadOnlyAccount` | `!!profile && (profile.is_deleted === true \|\| profile.is_active === false)` — **not** the same as pending; this is for blocked/deleted accounts |
| `isBlocked` | `!!profile && profile.is_active === false && !!profile.blocked_at` — distinct from pending |
| Redirect behavior | Rejected users are auto-redirected to `/rejection` (`AuthContext.js` effect). **No auto-redirect to `/pending-approval` exists for pending users in `App.js` or `AuthContext.js`.** |
| Permission derivation | `derivePermissions(role, approvalFlags, isReadOnlyAccount)` returns a restricted subset for pending non-admin roles |

**Key insight:** Pending users are **not** automatically corralled to `/pending-approval` after login. They land on `/dashboard` (post-login redirect in `App.js`) and operate with a reduced permission set until an admin approves them.

---

## 4. Expected Pending Behavior

### 4.1 Pending Student

| Capability | Expected Behavior |
|------------|-------------------|
| Landing page after login | `/dashboard` (post-login redirect in `App.js`) |
| Dashboard access | Allowed (`access:dashboard`) — renders `AlumniDashboard` |
| Profile access | Allowed (`access:profile_settings`) — `/profile`, `/profile/security`, `/settings/notifications` |
| Read-only access | Jobs (view only), Events (view only), Directory (view only) |
| Denied actions | Apply to jobs (`apply:jobs`), post jobs (`post:jobs`), create events (`events:create`), join/request mentorship (`request:mentorship`), join groups (`access:groups`), view news (`access:news`), send messages (`message:users`), manage company profile (`manage:company_profile`) |
| Admin denial | All `/admin/*` routes denied (`allowRoles` restricts to `admin`/`super_admin`) |

### 4.2 Pending Alumni

| Capability | Expected Behavior |
|------------|-------------------|
| Landing page after login | `/dashboard` |
| Dashboard access | Allowed (`access:dashboard`) — renders `AlumniDashboard` |
| Profile access | Allowed (`access:profile_settings`) |
| Read-only access | Jobs (view only), Events (view only), Directory (view only) |
| Denied actions | Same as Pending Student |
| Admin denial | All `/admin/*` routes denied |

### 4.3 Pending Employer

| Capability | Expected Behavior |
|------------|-------------------|
| Landing page after login | `/dashboard` |
| Dashboard access | Allowed (`access:dashboard`) — renders `AlumniDashboard` |
| Profile access | Allowed (`access:profile_settings`) |
| Read-only access | Jobs (view only), Events (view only) |
| Denied actions | Post jobs (`post:jobs`), view job applications (`view:job_applications`), manage company profile (`manage:company_profile`), access directory (`view:alumni_directory` is **omitted** from employer pending permissions), join groups (`access:groups`), view news (`access:news`), send messages (`message:users`) |
| Admin denial | All `/admin/*` routes denied |

**Employer-specific note:** The navigation sidebar in `Navigation.js` explicitly hides `/directory` and `/groups` for employers (`role === 'employer'`), regardless of pending/approved state.

---

## 5. Pending Route Matrix

| Route | Expected Pending Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | ------------------------- | -------------------- | ------ | -------- | -------- | --------------- |
| `/pending-approval` | Render `PendingApprovalPage` for pending users; redirect away if approved/rejected | No route guard; page self-checks status and redirects approved/rejected users. Pending users see the page. | **PASS** | — | `App.js:395`, `PendingApprovalPage.js:38-47` | — |
| `/dashboard` | Allowed (`access:dashboard`) | `ProtectedRoute requiredPermission="access:dashboard"`. Pending users have this permission. Renders `AlumniDashboard`. | **PASS_WITH_LIMITATIONS** | LOW | `App.js:231-234`, `AuthContext.js:151-159` | Consider adding a pending banner on dashboard to set expectations |
| `/profile` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. Pending users have this. | **PASS** | — | `App.js:236` | — |
| `/profile/security` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. Pending users have this. | **PASS** | — | `App.js:238` | — |
| `/settings/notifications` | Allowed (`access:profile_settings`) | `ProtectedRoute requiredPermission="access:profile_settings"`. Pending users have this. | **PASS** | — | `App.js:239` | — |
| `/directory` | Allowed for Student/Alumni pending (`view:alumni_directory`). Denied for Employer pending (permission missing + nav hides it). | `ProtectedRoute allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="view:alumni_directory"`. Pending students/alumni have the permission; pending employers do not. | **PASS_WITH_LIMITATIONS** | LOW | `App.js:282-289`, `AuthContext.js:151-159`, `Navigation.js:51` | — |
| `/events` | Allowed (`access:events`) | `ProtectedRoute requiredPermission="access:events"`. Pending users have this. | **PASS** | — | `App.js:244` | — |
| `/jobs` | Allowed (`view:jobs`) | `ProtectedRoute requiredPermission="view:jobs"`. Pending users have this. | **PASS** | — | `App.js:252` | — |
| `/news` | **Denied** (`access:news` not granted to pending users) | `ProtectedRoute requiredPermission="access:news"`. Pending users lack this permission. Redirects to `/access-denied`. | **PASS** | — | `App.js:389`, `AuthContext.js:151-169` | — |
| `/events/create` | **Denied** (`events:create` not granted) | `ProtectedRoute allowRoles=['alumni','admin','super_admin']` + `requiredPermission="events:create"`. Pending users lack permission. | **PASS** | — | `App.js:247` | — |
| `/jobs/post` | **Denied** (`post:jobs` not granted) | `ProtectedRoute allowRoles=['employer','alumni']` + `requiredPermission="post:jobs"`. Pending users lack permission. | **PASS** | — | `App.js:254` | — |
| `/jobs/applications` | **Denied** (`view:job_applications` not granted) | `ProtectedRoute allowRoles=['employer','admin','super_admin']` + `requiredPermission="view:job_applications"`. Pending users lack permission. | **PASS** | — | `App.js:259` | — |
| `/my-applications` | **Denied** (`apply:jobs` not granted) | `ProtectedRoute requiredPermission="apply:jobs"`. Pending users lack permission. | **PASS** | — | `App.js:271` | — |
| `/mentorship` | **Denied** (`request:mentorship` not granted) | `ProtectedRoute allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="request:mentorship"`. Pending users lack permission. Also, employers redirected to `/jobs`. | **PASS** | — | `App.js:307-317` | — |
| `/groups` | **Denied** (`access:groups` not granted) | `ProtectedRoute allowRoles=['student','alumni','admin','super_admin']` + `requiredPermission="access:groups"`. Pending users lack permission. Employers redirected to `/events`. | **PASS** | — | `App.js:346-356` | — |
| `/messages` | **Denied** (`message:users` not granted) | `ProtectedRoute requiredPermission="message:users"`. Pending users lack permission. | **PASS** | — | `App.js:371` | — |
| `/notifications` | Accessible (no permission guard) | Route has **no** `ProtectedRoute` wrapper; only sits inside authenticated branch. Pending users can navigate here, but data fetching may fail or return empty. | **PASS_WITH_RISKS** | MEDIUM | `App.js:303` | Add `requiredPermission` or `allowRoles` guard, or verify `NotificationsPage` handles pending users gracefully |
| `/company/edit` | **Denied** (`manage:company_profile` not granted) | `ProtectedRoute requiredPermission="manage:company_profile"`. Pending users lack permission. | **PASS** | — | `App.js:243` | — |
| `/admin/users` | **Denied** (admin only) | `ProtectedRoute allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. Pending users are not admin. | **PASS** | — | `App.js:374` | — |
| `/admin/feedback` | **Denied** (super_admin only) | `ProtectedRoute allowRoles=['super_admin']` + `requiredPermission="view:feedback_reports"`. Pending users are not admin. | **PASS** | — | `App.js:386` | — |

---

## 6. Pending User Variants

| Variant | Role | Required State | Live Account Available | Static Status | Live Status |
|---------|------|--------------|------------------------|---------------|-------------|
| Pending Student | `student` | `approval_status === 'pending'` or `alumni_verification_status === 'pending'` | UNKNOWN_NOT_TESTED | Static code verified | Not tested |
| Pending Alumni | `alumni` | `approval_status === 'pending'` or `alumni_verification_status === 'pending'` | UNKNOWN_NOT_TESTED | Static code verified | Not tested |
| Pending Employer | `employer` | `approval_status === 'pending'` or `alumni_verification_status === 'pending'` | UNKNOWN_NOT_TESTED | Static code verified | Not tested |

---

## 7. Findings

### BLOCKER
*None identified during static discovery.*

### HIGH
*None identified during static discovery.*

### MEDIUM
- **Notifications page lacks permission guard.** `/notifications` (`App.js:303`) sits inside the authenticated branch but has no `ProtectedRoute` wrapper. Pending users can navigate to it. If `NotificationsPage` assumes fully-approved permissions for certain actions (e.g., marking all as read via RPC), it may throw runtime errors. **Evidence:** `App.js:303`.

### LOW
- **No pending-state banner on dashboard.** Pending users land on `/dashboard` after login with no visual cue that they are restricted. The only pending UI is the standalone `/pending-approval` page, which users are not automatically redirected to. **Evidence:** `App.js:135-139` (post-login redirect is hardcoded to `/dashboard`), `AuthContext.js` (no pending redirect effect exists).
- **Read-only banner is conflated with blocked state.** `showReadOnlyBanner` in `App.js:176` shows for `isReadOnlyAccount` (`is_deleted === true \|\| is_active === false`), which is **not** the same as pending approval. Pending users never see a banner explaining their restricted state. **Evidence:** `App.js:176`, `AuthContext.js:860`.

### NICE_TO_HAVE
- **Auto-redirect pending users to `/pending-approval` on login** could improve UX and reduce confusion about why features are missing. Currently they land on `/dashboard` with a reduced nav menu.
- **Consider adding `access:news` to pending permissions** if news is intended to be public/read-only for pending users (currently denied).

---

## 8. Verdict

`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_PENDING_TEST_ACCOUNT`

---

## 9. Next Step

Live Pending User UAT requires explicit approval and test accounts with the following states:

- `approval_status = 'pending'` (or `alumni_verification_status = 'pending'`)
- `role = 'student'`, `'alumni'`, or `'employer'`

Proposed test accounts:

| Account | Email | Role | State |
|---------|-------|------|-------|
| Pending Student | `fc.test+pending.student@example.com` | `student` | `approval_status = 'pending'` |
| Pending Alumni | `fc.test+pending.alumni@example.com` | `alumni` | `approval_status = 'pending'` |
| Pending Employer | `fc.test+pending.employer@example.com` | `employer` | `approval_status = 'pending'` |

**Pre-live checklist:**
- [ ] Create 3 test accounts in Supabase Auth + `profiles` table
- [ ] Verify each account has `approval_status = 'pending'` (not `approved` or `rejected`)
- [ ] Verify `alumni_verification_status` is also `pending` (if column is used)
- [ ] Confirm navigation menu renders only permitted items for each pending variant
- [ ] Confirm `/notifications` page renders without runtime errors for pending users
- [ ] Attempt each route in the matrix above and compare against static predictions
- [ ] Document any deviations from the static route matrix

---

*End of Pending User UAT — Static Discovery Phase.*
