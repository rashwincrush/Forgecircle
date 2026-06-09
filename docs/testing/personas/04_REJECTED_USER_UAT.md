# Rejected User UAT

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Persona:** Rejected User
**Mode:** Static Discovery Only — no login, no dev server, no DB writes.

---

## 1. Scope

This pass documents authenticated but rejected users only.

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

## 3. Rejected-State Detection

Source: `frontend/src/contexts/AuthContext.js`

| Flag / Field | Detection Logic |
|--------------|-----------------|
| `alumni_verification_status` | `fetchUserProfile` checks `profileData.alumni_verification_status === 'rejected'`. If true, sets `rejectionStatus.isRejected = true` and `profile = null`. |
| `approval_status` | `computeApprovalFlagsFromProfile` derives `approvalStatus = p.approval_status \|\| p.alumni_verification_status`. A separate `useEffect` at line 728 redirects to `/rejection` if `approvalFlags?.approvalStatus === 'rejected'`. |
| `isRejected` | Exported from `AuthContext` as `isRejectedFlag = approvalStatus === 'rejected' \|\| !!rejectionStatus.isRejected`. |
| `is_fully_approved` | `isFullyApproved` is `false` for rejected users because `approvalStatus !== 'approved'`. |
| Redirect behavior | **Primary:** `App.js` early return (`user && isRejected`) renders a captive router that redirects `*` → `/rejection`. **Secondary:** `AuthContext.js` effect hard-redirects `window.location.href = '/rejection'` if `approvalFlags?.approvalStatus === 'rejected'` but the early return was not triggered. |
| Permission derivation | `derivePermissions` returns `[]` (empty array) when `approvalStatus === 'rejected'`. |
| Sign-out behavior | `RejectionPage.js` offers a "Sign Out" button calling `supabase.auth.signOut()` then `navigate('/login')`. |
| Blocked-state behavior | Rejected users are distinct from `isReadOnlyAccount` / `isBlocked`. Rejected state uses `approval_status`/`alumni_verification_status`; blocked state uses `is_active === false && blocked_at != null`. |

**Critical inconsistency:** `fetchUserProfile` only checks `alumni_verification_status === 'rejected'` to set `rejectionStatus.isRejected`. It does **not** check `approval_status === 'rejected'`. If `approval_status` is `rejected` but `alumni_verification_status` is not, `App.js` early return is **not** triggered, and the full authenticated layout flashes before the secondary `useEffect` hard-redirects. See Finding MEDIUM-1 below.

---

## 4. Expected Rejected Behavior

### 4.1 Rejected Student

| Capability | Expected Behavior |
|------------|-------------------|
| Post-login landing | Redirected to `/rejection` |
| `/rejection` page | Displays rejection reason; offers Sign Out |
| Dashboard access | **Denied** — no Navigation, Header, or main layout rendered |
| Profile access | **Denied** — rejected branch has no `/profile` route |
| Product routes | **Denied** — all routes redirect to `/rejection` |
| Admin routes | **Denied** — captive router prevents all navigation |
| Logout behavior | Clean sign-out to `/login` via `supabase.auth.signOut()` |

### 4.2 Rejected Alumni

| Capability | Expected Behavior |
|------------|-------------------|
| Post-login landing | Redirected to `/rejection` |
| `/rejection` page | Displays rejection reason; offers Sign Out |
| Dashboard access | **Denied** |
| Profile access | **Denied** |
| Product routes | **Denied** |
| Admin routes | **Denied** |
| Logout behavior | Clean sign-out to `/login` |

### 4.3 Rejected Employer

| Capability | Expected Behavior |
|------------|-------------------|
| Post-login landing | Redirected to `/rejection` |
| `/rejection` page | Displays rejection reason; offers Sign Out |
| Dashboard access | **Denied** |
| Profile access | **Denied** |
| Product routes | **Denied** |
| Admin routes | **Denied** |
| Logout behavior | Clean sign-out to `/login` |

---

## 5. Rejected Route Matrix

| Route | Expected Rejected Behavior | Actual Code Behavior | Status | Severity | Evidence | Recommended Fix |
| ----- | -------------------------- | -------------------- | ------ | -------- | -------- | --------------- |
| `/rejection` | Allowed; renders `RejectionPage` with logout button | `App.js` renders `RejectionPage` at `/rejection` inside the captive rejection-only router. | **PASS** | — | `App.js:183` | — |
| `/pending-approval` | Redirect to `/rejection` | Captive router `*` → `Navigate to="/rejection"`. | **PASS** | — | `App.js:182` | — |
| `/dashboard` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/profile` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/profile/security` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/settings/notifications` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/directory` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/events` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/jobs` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/news` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/events/create` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/jobs/post` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/jobs/applications` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/my-applications` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/mentorship` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/groups` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/messages` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/notifications` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/company/edit` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/admin/users` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |
| `/admin/feedback` | Redirect to `/rejection` | Captive router `*` → `/rejection`. | **PASS** | — | `App.js:182` | — |

**Note on edge case:** The above matrix assumes `alumni_verification_status === 'rejected'` (primary detection). If only `approval_status === 'rejected'` is set, the captive router is **not** triggered; instead, the secondary `useEffect` performs a hard redirect. The end result is the same (`/rejection`), but the UX path differs. See Finding MEDIUM-1.

---

## 6. Rejected User Variants

| Variant | Role | Required State | Live Account Available | Static Status | Live Status |
|---------|------|--------------|------------------------|---------------|-------------|
| Rejected Student | `student` | `alumni_verification_status = 'rejected'` OR `approval_status = 'rejected'` | UNKNOWN_NOT_TESTED | Static code verified | Not tested |
| Rejected Alumni | `alumni` | `alumni_verification_status = 'rejected'` OR `approval_status = 'rejected'` | UNKNOWN_NOT_TESTED | Static code verified | Not tested |
| Rejected Employer | `employer` | `alumni_verification_status = 'rejected'` OR `approval_status = 'rejected'` | UNKNOWN_NOT_TESTED | Static code verified | Not tested |

**Expected test accounts for later live UAT:**
- `fc.test+rejected.student@example.com`
- `fc.test+rejected.alumni@example.com`
- `fc.test+rejected.employer@example.com`

---

## 7. Navigation Visibility

| Element | Expected Visibility | Code Confirmation | Notes |
|---------|--------------------|--------------------|-------|
| Sidebar / Navigation | **Hidden** | `App.js:179-186` returns early with no `<Navigation />` when `isRejected` is true. | Confirmed. |
| Dashboard menu | **Hidden** | No dashboard route exists in the rejection-only router. | Confirmed. |
| Profile / Settings links | **Hidden** | No profile route exists in the rejection-only router. | Confirmed. |
| Notifications bell / page | **Hidden** | No notifications route exists in the rejection-only router. | Confirmed. |
| Admin menu | **Hidden** | No admin route exists in the rejection-only router. | Confirmed. |
| Logout option | **Visible** | `RejectionPage.js:45-48` provides a "Sign Out" button. | Confirmed. |

**Edge case (MEDIUM-1):** If `approval_status === 'rejected'` but `alumni_verification_status !== 'rejected'`, `App.js` early return is skipped. In that transient state, `Navigation.js` would render (because `user` exists), but `hasPermission` would return `false` for all items due to empty permissions. The sidebar frame and header would flash before the hard redirect. **Status:** `VERIFY_LIVE` for this specific edge case.

---

## 8. DB/RLS Boundary Expectations

Frontend guards are **not** the security source of truth. Rejected users still hold a valid Supabase Auth session token. Backend Row-Level Security (RLS) must be the final enforcement layer.

| Expectation | Rationale |
|-------------|-----------|
| Rejected users should not mutate approved-user content | A rejected user with a session token could bypass the UI and call Supabase REST/GraphQL directly. RLS must deny `insert`, `update`, `delete` on tables such as `profiles`, `jobs`, `events`, `groups`, `messages`, `applications`, `mentorship_requests`. |
| Rejected users should not access private/admin data | RLS `select` policies must filter out rows that require approved status (e.g., private profiles, admin dashboards, sensitive feedback). |
| Rejected users should not post jobs/events/groups/messages | `insert` policies must check the caller's `approval_status` or `alumni_verification_status` (or use `fc_is_fully_approved()`). |
| Frontend guards are UX only | `ProtectedRoute`, `AdminGate`, and `derivePermissions` improve UX but are bypassable. They do not replace RLS. |
| Backend RLS must remain final enforcement | Any Supabase client with a valid JWT can query tables. RLS policies must explicitly reject users where `profiles.approval_status = 'rejected'` or `profiles.alumni_verification_status = 'rejected'`. |

**Static audit cannot verify RLS policies** without inspecting Supabase migration files or running live queries. A live RLS regression test is recommended during Step 11 (Cross-Role RLS / Security Regression).

---

## 9. Findings

### BLOCKER
*None identified during static discovery.*

### HIGH
*None identified during static discovery.*

### MEDIUM
- **MEDIUM-1: Inconsistent rejection detection between `alumni_verification_status` and `approval_status`.** `fetchUserProfile` (AuthContext.js:262) only checks `alumni_verification_status === 'rejected'` to set `rejectionStatus.isRejected`. It does **not** check `approval_status === 'rejected'`. If `approval_status` is `rejected` but `alumni_verification_status` is not, `App.js` early return is skipped, and the full authenticated layout (Navigation, Header, main content area) renders for at least one React frame before the secondary `useEffect` (AuthContext.js:732) performs a hard `window.location.href = '/rejection'` redirect. While `derivePermissions` returns `[]` for rejected users (preventing data exposure), the UI flash leaks app layout and branding. **Evidence:** `AuthContext.js:262`, `AuthContext.js:728-734`, `App.js:175-186`. **Fix:** Update `fetchUserProfile` to check both `alumni_verification_status === 'rejected'` AND `approval_status === 'rejected'` before setting `rejectionStatus.isRejected = true`.

### LOW
- **LOW-1: `/rejection` page lacks self-guard for non-rejected users.** `RejectionPage.js` fetches `rejection_reason` but does not redirect away if the user is actually approved. A manually navigated approved user would see an empty or generic rejection message. Contrast with `PendingApprovalPage.js` which actively checks status and redirects approved/rejected users. **Evidence:** `RejectionPage.js:14-43` vs `PendingApprovalPage.js:37-47`. **Fix:** Add a status check in `RejectionPage` useEffect: if `approval_status === 'approved'`, redirect to `/dashboard`.

### NICE_TO_HAVE
- **NICE-1: Rejection page could display `rejection_reason` with richer formatting or admin contact CTA.** Currently shows plain text + generic support email. Not a functional issue.
- **NICE-2: Rejected user route matrix could be enforced via a `<RejectedRoute>` wrapper for DRY consistency, rather than an early return in `App.js`.

---

## 10. Verdict

`STATIC_DISCOVERY_COMPLETE_LIVE_UAT_BLOCKED_REJECTED_TEST_ACCOUNT`

---

## 11. Next Step

Live Rejected User UAT requires explicit approval and test accounts:

- `fc.test+rejected.student@example.com`
- `fc.test+rejected.alumni@example.com`
- `fc.test+rejected.employer@example.com`

**Pre-live checklist:**
- [ ] Create 3 test accounts in Supabase Auth + `profiles` table
- [ ] Set `alumni_verification_status = 'rejected'` **and** `approval_status = 'rejected'` for each
- [ ] Populate `rejection_reason` column with a test reason
- [ ] Log in as each rejected variant and confirm immediate redirect to `/rejection`
- [ ] Confirm no Navigation, Header, or sidebar is rendered
- [ ] Confirm all protected routes (`/dashboard`, `/profile`, `/jobs`, `/events`, `/messages`, `/admin/*`) redirect to `/rejection`
- [ ] Confirm the Sign Out button on `/rejection` clears the session and returns to `/login`
- [ ] Verify live RLS: attempt a direct Supabase `insert` or `select` call from a rejected session token and confirm 403 / empty result
- [ ] Specifically test the edge case where `approval_status = 'rejected'` but `alumni_verification_status` is not `rejected` (to validate MEDIUM-1 fix)

**Ready for Prompt 4: Student UAT static discovery?** YES — pending commit of this file.

---

*End of Rejected User UAT — Static Discovery Phase.*
