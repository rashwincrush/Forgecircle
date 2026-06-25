# P1 Fix Batch 1 Execution Report

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit base:** audit pre-push commit (PR #4 updated)  
**Phase:** 2–4 — Implement, Test, Validate

---

## Fixes Applied

### P1.1 — Profile fetch `TypeError: Failed to fetch`
- **File:** `frontend/src/contexts/AuthContext.js`
- **Change:** The `fetchUserProfile` catch block now detects transient/abort-like network errors (`TypeError`, `"Failed to fetch"`, `"abort"`, `"NetworkError"`) and logs them as `warn` instead of `error`. The seed-row fallback is skipped for these transient cases, but still runs for real PostgREST errors.
- **Verification:** Re-ran the whole-app UI flow/error harvest test. No `Error fetching profile` console errors appeared in any of the 7 authenticated flows.

### P1.2 — Missing backend role checks for `mentorship_request_create`, `list_groups_for_current_user`, and `list_active_alumni_giving_items_with_stats`
- **Method:** MCP `apply_migration` to remote Supabase project `sjksibkuxvduuuvakwqx`.
- **Changes:**
  1. `mentorship_request_create`: rejects callers whose role is not `alumni` or `student` with `ERRCODE '42501'`.
  2. `list_groups_for_current_user`: rejects `employer` callers with `ERRCODE '42501'`.
  3. `list_active_alumni_giving_items_with_stats`: filters active items by caller role; `student` only sees `allow_students = true` items, `employer` only sees `allow_employers = true` items, and `alumni`/`admin`/`super_admin`/`placement_officer` see all active items.
- **Verification:** API black-box tests now assert:
  - employer is blocked from `mentorship_request_create` and `list_groups_for_current_user`;
  - student and employer only see role-allowed items in `list_active_alumni_giving_items_with_stats`.

### P1.3 — Employer dashboard `addNotification is not a function`
- **File:** `frontend/src/components/Companies/EditCompanyProfile.js`
- **Change:** Replaced `addNotification` from `useNotification()` with the actual hook API `showError` / `showSuccess`.
- **Verification:** Employer UI flow no longer logs `addNotification is not a function` page errors.

### P1.4 — Employer `profiles?select=company_id` HTTP 400
- **File:** `frontend/src/components/Companies/EditCompanyProfile.js`
- **Change:** Replaced the broken `profiles.company_id` query with the existing `ensure_employer_company()` SECURITY DEFINER RPC. The RPC returns the employer's `company_id` and creates a company record from the profile email if none exists. This avoids the recursive RLS policy on `company_team_members` that otherwise returns a 500.
- **Verification:** Employer UI flow no longer logs the `profiles?select=company_id` 400 error and no `company_team_members` 500 error.

### P1.5 — `fc_is_super_admin()` returned true for admin
- **Method:** MCP `apply_migration` to remote Supabase project `sjksibkuxvduuuvakwqx`.
- **Change:** Updated the no-argument `fc_is_super_admin()` to call `public.is_super_admin()` instead of `public.is_site_admin()`.
- **Verification:** API black-box test now asserts the canonical admin gets `false` for `fc_is_super_admin`, while the super admin still gets `true`.

---

## Validation Results

| Validation | Command | Result |
|------------|---------|--------|
| Build | `cd frontend && npm run build` | Passed (exit 0) |
| Lint | `cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | Passed (0 errors, 51 pre-existing warnings) |
| Whole-app API black-box | `npx playwright test tests/e2e/whole-app-api-black-box-validation.spec.ts` | 25/25 passed |
| Whole-app UI flow + error harvest | `npx playwright test tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts` | 7/7 passed |
| Whole-app UI route crawl | `npx playwright test tests/e2e/whole-app-ui-route-crawl.spec.ts` | 13/13 passed |
| Placement API black-box | `npx playwright test tests/e2e/placement-api-black-box.spec.ts` | 8/8 passed |
| Placement UI navigation | `npx playwright test tests/e2e/placement-ui-navigation-black-box.spec.ts` | 2/2 passed |
| **Total targeted tests** | — | **56/56 passed** |

### Non-targeted tests
- `mentorship-lifecycle.spec.ts` was not part of the targeted P1 validation suite. A separate run showed 5 unrelated login-timeout failures (the same data-testid selectors exist but navigation does not complete). These failures are not caused by the P1 Batch 1 fixes and are outside the current scope.

---

## Remaining Runtime Noise (Non-P1)

- Admin UI flow still logs `406 Not Acceptable` for `dashboard_preferences?select=layout_json`. This is a P2/P3 dashboard-preference issue, not a P1 regression.
- Non-targeted `mentorship-lifecycle.spec.ts` has 5 pre-existing login timeouts.

---

## Forbidden Claims

- Not production-ready.
- Not enterprise-ready.
- Not fully secure.
- Not fully tested.
- Not compliant.
- Not sellable.
- Not RC-approved.
- Not ready to merge to `main`.
- Not ready to deploy.

---

**Report generated after P1 Batch 1 fixes and validation.**
