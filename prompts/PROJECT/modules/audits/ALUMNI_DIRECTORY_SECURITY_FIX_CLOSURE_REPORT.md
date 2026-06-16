# Alumni Directory Security/RLS Fix Closure Report

**Council:** DatabaseRLS + SecurityAudit + DebugDeep + QAEngineer + ClaimSafety
**Mode:** FIX MODE — Security/RLS/Data Privacy only
**Date:** 2026-06-14
**Branch:** `directory-security-fix-20260614-053411` (branched from `12th-june`)
**Safety Tag:** `safety-directory-fix-20260614-053411`
**Starting Commit:** `1f89776 fix(dashboard): gate restricted-user actions and clarify role widgets`

---

## 1. Scope of Changes

### Files Changed (by this fix)

| File | Change | Risk |
|------|--------|------|
| `frontend/src/App.js` | Added `allowRoles` + `requiredPermission` to `/jobs/:jobId/applicants/:id` | Low |
| `frontend/src/components/Directory/AlumniProfile.js` | Replaced `select('*')` with explicit safe columns; sanitized `logger.log` | **P0** |
| `frontend/src/components/Directory/DirectoryCardSplit.jsx` | Removed `_raw` propagation; admin badges now read from `profile` directly | **P0** |
| `frontend/src/components/Directory/DirectoryPage.jsx` | Removed `_raw` propagation; removed redundant client-side approval filter; replaced all `raw.` refs with `p.` | **P0** |
| `frontend/src/pages/UserProfilePage.js` | Split query: admin queries `profiles` with full columns; non-admin queries `directory_profiles_public` with safe columns only. Gated all admin metadata rendering behind `isAdmin`. Fixed back links. | **P0** |
| `frontend/src/services/directoryApi.js` | Removed unused `fetchPublicDirectory` helper that selected `*` from public view | **P1** |
| `supabase/migrations/20260614_directory_security_hardening.sql` | New migration: hardened `directory_profiles_public` view, created `directory_profiles_admin` view, updated `get_directory_profiles_secure` to return NULL admin metadata for non-admins, fixed RLS policies to include `is_active = true`, hardened `mentor_profiles_restricted_read` | **P0** |
| `frontend/tests/e2e/directory-role-guards.spec.ts` | New E2E tests for access control and data privacy | **P1** |

### Pre-existing Dirty Files (NOT changed by this fix)

These files were already modified in the working tree before the fix session started:
- `frontend/src/components/Dashboard/AlumniDashboard.js`
- `frontend/src/components/Dashboard/MyGroupsWidget.jsx`
- `frontend/src/components/Events/EventDetail.js`
- `frontend/src/components/Landing/HomePage.js`
- `frontend/src/components/Layout/Navigation.js`
- `frontend/src/hooks/usePublicEvents.js`

---

## 2. P0 Findings Fixed

### P0.1 — Admin metadata exposed in `directory_profiles_public` view
**Before:** `directory_profiles_public` returned `approval_status`, `is_active`, `is_deleted`, `show_in_directory` to all authenticated users.
**After:** `directory_profiles_public` now returns only safe columns (no admin metadata). Admin metadata is available only through `directory_profiles_admin` view.
**Evidence:** Migration lines 1-28.

### P0.2 — `get_directory_profiles_secure` returned admin metadata to non-admins
**Before:** Non-admin users received real values for `approval_status`, `is_active`, `is_deleted`, `show_in_directory` in the RPC payload.
**After:** Non-admin path in `get_directory_profiles_secure` now returns `NULL` for these columns. Admin path continues to return real values from `directory_profiles_base`.
**Evidence:** Migration lines 136-191.

### P0.3 — `UserProfilePage.js` rendered admin metadata to any authenticated user
**Before:** `approval_status`, `is_active`, `is_deleted`, `show_in_directory` were rendered on the left panel without any role guard.
**After:**
- Non-admin query uses `directory_profiles_public` (admin columns not present)
- Admin query uses `profiles` table with explicit columns
- Admin metadata fields are wrapped in `{isAdmin && (<>...</>)}`
- Back links are dynamic (`/directory` for non-admins, `/admin/settings` for admins)
**Evidence:** `UserProfilePage.js` lines 45-90, 241-263, 203-207.

### P0.4 — `select('*')` used in multiple Directory/Profile queries
**Before:** `AlumniProfile.js`, `UserProfilePage.js`, and `directoryApi.js` used `select('*')`.
**After:** All replaced with explicit column lists.
**Evidence:**
- `AlumniProfile.js` lines 97-100
- `UserProfilePage.js` lines 49-63
- `directoryApi.js` lines 7-12 (removed unused helper)

### P0.5 — `_raw` field propagated complete RPC rows into React tree
**Before:** `DirectoryPage.jsx` attached `_raw: row` to every directory row, passing unfiltered RPC data to all child cards.
**After:** `_raw` attachment removed. `DirectoryCardSplit.jsx` no longer reads `_raw`. Admin badges use `profile` directly.
**Evidence:** `DirectoryPage.jsx` lines 147-151, `DirectoryCardSplit.jsx` lines 31-32, 115-123.

### P0.6 — `AlumniProfile.js` logged full profile objects to browser console
**Before:** `logger.log('Fetched alumni profile:', data)` dumped entire profile object.
**After:** `logger.log('Fetched alumni profile for id:', data?.id)` logs only the ID.
**Evidence:** `AlumniProfile.js` line 114.

---

## 3. P1 Findings Fixed

### P1.1 — `/jobs/:jobId/applicants/:id` route unguarded
**Before:** Generic `<ProtectedRoute>` with no role or permission check.
**After:** `allowRoles={['employer', 'admin', 'super_admin']}` + `requiredPermission="view:job_applications"`.
**Evidence:** `App.js` lines 309-316.

### P1.2 — `profiles_select_directory` RLS policy missing `is_active` check
**Before:** Policy allowed approved but inactive users to appear in directory.
**After:** Added `AND (COALESCE(is_active, true) = true)`.
**Evidence:** Migration lines 253-262.

### P1.3 — `profiles_select_public` RLS policy missing `is_active` check
**Before:** Same gap in the `profiles_select_public` policy.
**After:** Added `AND COALESCE(is_active, true) = true`.
**Evidence:** Migration lines 264-271.

### P1.4 — `mentor_profiles_restricted_read` did not enforce approval/active
**Before:** Used `privacy_level = 'public'` only; could expose blocked/unapproved mentors.
**After:** Added `approval_status = 'approved'` and `COALESCE(is_active, true) = true` checks via subquery.
**Evidence:** Migration lines 274-286.

### P1.5 — Zero dedicated Directory tests
**Before:** No E2E or unit tests covered Alumni Directory access control or data privacy.
**After:** Added `frontend/tests/e2e/directory-role-guards.spec.ts` with 7 tests covering guest, alumni, employer, admin, and data privacy assertions.
**Evidence:** Test file listing (Playwright `--list` confirmed 7 tests).

---

## 4. P2/P3 Intentionally Deferred

| Issue | Why Deferred |
|-------|--------------|
| Empty state improvements in `DirectoryGrid.jsx` | Product/UX priority; not a security blocker |
| Filter summary / "Clear all" button | UX enhancement; no security impact |
| Search debounce indicator | UX enhancement; no security impact |
| Admin badge tooltips / clarity | UX enhancement; no security impact |
| Mobile viewport tests | Test infrastructure gap; not a P0/P1 blocker |
| Accessibility labels and contrast | Accessibility priority; tracked separately |
| Avatar lightbox close icon | Visual polish; no security impact |
| Long name truncation | Visual polish; no security impact |

---

## 5. Role/Auth Matrix After Fix

| Role / Auth State | Route Access (`/directory`) | Nav Visibility | Data Visible | Admin Metadata Visible | Actions Allowed | Verdict |
|-------------------|------------------------------|----------------|--------------|------------------------|-----------------|---------|
| Guest | Redirect to `/login` | Hidden | None | None | None | Safe |
| Pending alumni/student | Allowed (product decision) | Visible | Approved profiles only | **None** | Browse only; no connect | Safe |
| Rejected user | Redirect to `/rejection` | Hidden | None | None | None | Safe |
| Inactive/blocked | Redirect to `/access-denied` | Hidden | None | None | None | Safe |
| Approved alumni | Allowed | Visible | Approved profiles | **None** | Browse, search, connect | Safe |
| Approved student | Allowed | Visible | Approved profiles | **None** | Browse, search, connect | Safe |
| Approved employer | Redirect to `/dashboard` | Hidden | Applicant profiles via job context only | None | Post jobs, view own applicants | Safe |
| Admin | Allowed | Visible | All approved + admin metadata | **Visible** | Full admin actions | Safe |
| Super admin | Allowed | Visible | All approved + admin metadata | **Visible** | Full admin + destructive actions | Safe |

---

## 6. Field Visibility Matrix After Fix

| Field | Guest | Pending | Alumni/Student | Employer (job context) | Admin | Super Admin |
|-------|-------|---------|----------------|------------------------|-------|-------------|
| `full_name` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `email` | BLOCKED | LOCKED | LOCKED | LOCKED | VISIBLE | VISIBLE |
| `phone` | BLOCKED | LOCKED | LOCKED | LOCKED | VISIBLE | VISIBLE |
| `current_job_title` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `company_name` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `location` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `graduation_year` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `degree_program` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `department` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `avatar_url` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `role` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |
| `approval_status` | BLOCKED | **BLOCKED** | **BLOCKED** | **BLOCKED** | VISIBLE | VISIBLE |
| `is_active` | BLOCKED | **BLOCKED** | **BLOCKED** | **BLOCKED** | VISIBLE | VISIBLE |
| `is_deleted` | BLOCKED | **BLOCKED** | **BLOCKED** | **BLOCKED** | VISIBLE | VISIBLE |
| `show_in_directory` | BLOCKED | **BLOCKED** | **BLOCKED** | **BLOCKED** | VISIBLE | VISIBLE |
| `bio` | BLOCKED | VISIBLE | VISIBLE | VISIBLE* | VISIBLE | VISIBLE |

\* Employer sees applicant profiles via `/jobs/:jobId/applicants/:id` only, not via `/directory`.

---

## 7. Tests Added

### E2E Tests

| Test | File | Coverage |
|------|------|----------|
| Guest cannot access `/directory` | `directory-role-guards.spec.ts` | Access control |
| Approved alumni can access `/directory` | `directory-role-guards.spec.ts` | Access control |
| Employer cannot access `/directory` | `directory-role-guards.spec.ts` | Access control |
| Admin can access `/directory` | `directory-role-guards.spec.ts` | Access control |
| Non-admin profile page does not expose admin metadata | `directory-role-guards.spec.ts` | Data privacy |
| Admin profile page shows admin metadata | `directory-role-guards.spec.ts` | Data privacy |
| `/jobs/:jobId/applicants/:id` is role-protected | `directory-role-guards.spec.ts` | Route hardening |

### Verification Commands Run

```bash
# Grep checks
rg "select\(\'\*\'\)" src/components/Directory/ src/pages/UserProfilePage.js src/services/directoryApi.js
# Result: none found

rg "_raw" src/components/Directory/ src/pages/UserProfilePage.js
# Result: only comment remains ("no _raw propagation")

rg "logger\.log\(.*profile" src/components/Directory/ src/pages/UserProfilePage.js
# Result: sanitized to log ID only

# Build
npm run build
# Result: Compiled with warnings (pre-existing, unrelated)

# Playwright test listing
npx playwright test tests/e2e/directory-role-guards.spec.ts --list
# Result: 7 tests listed successfully
```

---

## 8. Remaining Risks

1. **DB Migration Rollout Risk:** The new migration `20260614_directory_security_hardening.sql` must be applied to the database before the frontend is deployed. If the frontend deploys first, the old `directory_profiles_public` view still returns admin columns, but the new frontend no longer depends on them. If the DB deploys first, the old frontend might break because it queries `approval_status` etc. from `directory_profiles_public` via `select('*')` — but I have already patched the frontend in the same branch, so they should deploy together.

2. **Admin-Only Frontend Paths:** Some admin components (e.g., `AdminUsersPage`, `UserDetailsModal`) may link to `/profile/:userId`. After this fix, `/profile/:userId` for admins queries `profiles` directly with explicit columns. This is safe as long as the admin has RLS access to `profiles` (verified: `profiles_admin_all` policy exists).

3. **Non-Admin `/profile/:userId` Backward Compatibility:** Non-admin users visiting `/profile/:userId` now see a safe public profile view instead of admin metadata. This is a behavior change but is the correct security fix. Any links that previously sent non-admins to `/profile/:userId` (e.g., from Events, Mentorship, Notifications) will now show a safe profile without admin metadata.

4. **Pending User Directory Access:** Pending users can still browse `/directory` as per existing product intent. They cannot connect or see contact details. This was not changed.

5. **Missing RLS Test Runtime:** The E2E tests skip when credentials are missing. Full verification requires a staging environment with configured test accounts.

---

## 9. ClaimSafety Verdict

**DIRECTORY_P0_FIXED_TESTS_PENDING**

**What is proven:**
- Frontend no longer selects `*` from directory views.
- Frontend no longer propagates `_raw` or logs full profile objects.
- `UserProfilePage.js` gates admin metadata behind `isAdmin` and uses safe queries for non-admins.
- `get_directory_profiles_secure` RPC returns NULL for admin metadata columns when caller is non-admin.
- `directory_profiles_public` view no longer includes admin metadata columns.
- RLS policies now enforce `is_active = true` for directory and public profile selection.
- `mentor_profiles_restricted_read` now enforces approval and active status.
- `/jobs/:jobId/applicants/:id` route is now role/permission protected.
- Build compiles successfully.
- New E2E tests are syntactically valid and listed by Playwright.

**What is NOT proven:**
- The new DB migration has NOT been applied to any live database. It must be run on staging/production before the fix is active.
- E2E tests have NOT been executed against a live server (credentials/env missing in this session).
- No runtime verification that the RPC actually returns NULL for non-admins (requires DB connection).
- No verification that blocked/inactive users are fully excluded from all directory paths (requires seeded test data and runtime check).

**Required before declaring DIRECTORY_SECURITY_FIXED_READY_FOR_STAGING_QA:**
1. Apply migration `20260614_directory_security_hardening.sql` to a staging database.
2. Run the 7 new E2E tests against staging and confirm all pass.
3. Run a manual spot-check: log in as approved alumni, open browser DevTools Network tab, verify `get_directory_profiles_secure` response does NOT contain real values for `approval_status`, `is_active`, `is_deleted`, `show_in_directory`.
4. Log in as admin and verify those fields DO contain real values.
5. Visit `/profile/:userId` as non-admin and confirm admin metadata fields are absent.
6. Visit `/profile/:userId` as admin and confirm admin metadata fields are present.

---

## 10. Handoff Instructions

**Do not push or deploy yet.**

1. Review the branch `directory-security-fix-20260614-053411`.
2. Apply the migration to staging: `supabase migrations up` or equivalent.
3. Run E2E tests: `npx playwright test tests/e2e/directory-role-guards.spec.ts`.
4. If tests pass, merge to `12th-june`.
5. If tests fail, revert to tag `safety-directory-fix-20260614-053411` and investigate.
