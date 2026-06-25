# P1 Fix Batch 1 Root Cause and Fix Plan

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Phase:** 1 — Root-Cause Plan Before Fixes

---

## P1.1 — Profile fetch `TypeError: Failed to fetch` for every authenticated role

### Observed symptom
- The UI flow/error harvest test logs one console error per authenticated flow:
  - `Error fetching profile: {message: TypeError: Failed to fetch, details: TypeError: Failed to fetch at ...}`
- The failing code is in `frontend/src/contexts/AuthContext.js` in the `fetchUserProfile` catch block at `logger.error('Error fetching profile:', error)`.
- Network interception shows that the actual `GET /rest/v1/profiles?select=*&id=eq.<uuid>` request returns HTTP 200.
- Adding `await page.waitForLoadState('networkidle')` after the login redirect in the test eliminates the error.

### Root cause
- The `fetchUserProfile` catch block logs all exceptions as errors, including **aborted fetch promises** caused by the test navigating away from the login page while the profile request is still in flight.
- A `TypeError: Failed to fetch` in the browser can be raised when an in-flight fetch is cancelled by a page unload/navigation, not only by a real network failure.
- Because the error is logged as `logger.error`, the harvest treats it as a critical runtime failure.

### Files/functions involved
- `frontend/src/contexts/AuthContext.js` — `fetchUserProfile` try/catch/finally block.
- `frontend/src/utils/logger.js` — logger used for the error output.

### MCP DB work needed
No.

### Frontend work needed
Yes.

### Exact minimal fix
1. In the `catch` block, detect network/abort errors and log them as `warn` instead of `error`.
2. Skip the seed-row fallback for these cases because the failure is transient (navigation abort) rather than a missing profile.
3. Keep real PostgREST errors (RLS, 400, 500, etc.) logged as errors so they remain visible.

### Rollback plan
- Revert the change to the `catch` block in `AuthContext.js`.

### Validation test
- Re-run `whole-app-ui-flow-and-error-harvest.spec.ts` alumni flow and confirm no `Error fetching profile` console error.
- Confirm the request still returns 200 and the dashboard/profile pages still load.

### Risk level
Low — only changes log classification and seed fallback behavior for transient network errors.

---

## P1.2 — Missing backend role enforcement for `mentorship_request_create`, `list_groups_for_current_user`, and `list_active_alumni_giving_items_with_stats`

### Observed symptom
- API black-box tests show that `mentorship_request_create` can be called by an authenticated `employer`.
- `list_groups_for_current_user` can be called by an authenticated `employer` and returns an empty array instead of an error.
- `list_active_alumni_giving_items_with_stats` can be called by `student` and `employer` and returns active items.

### Root cause
- The three functions do not inspect the caller's `role` from `public.profiles`.
- `mentorship_request_create` only checks eligibility and mentor availability.
- `list_groups_for_current_user` only joins `groups` and `group_members`.
- `list_active_alumni_giving_items_with_stats` only filters by date/status and ignores the `allow_students` / `allow_employers` columns and the caller's role.

### Files/functions/policies involved
- Supabase function `public.mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)`.
- Supabase function `public.list_groups_for_current_user()`.
- Supabase function `public.list_active_alumni_giving_items_with_stats()`.
- Helper `public.get_actor_role(p_user_id uuid)` exists and can be used.

### MCP DB work needed
Yes — apply a migration to add role checks inside these three functions.

### Frontend work needed
No.

### Exact minimal fix
1. `mentorship_request_create`: after authentication, reject if `public.get_actor_role(v_mentee_id) NOT IN ('alumni','student')` with a clear error message and `ERRCODE '42501'`.
2. `list_groups_for_current_user`: reject if `public.get_actor_role(auth.uid()) = 'employer'` with `ERRCODE '42501'`.
3. `list_active_alumni_giving_items_with_stats`: filter the result set by the caller's role:
   - `student` → only rows where `allow_students = true`.
   - `employer` → only rows where `allow_employers = true`.
   - `alumni` / `admin` / `super_admin` / `placement_officer` → all active rows.

### Rollback plan
- Apply an inverse migration that restores the original function bodies.

### Validation test
- Update `whole-app-api-black-box-validation.spec.ts` to assert:
  - employer calling `mentorship_request_create` receives an error (non-auth error should now be an auth/role error).
  - employer calling `list_groups_for_current_user` receives an error.
  - student/employer calling `list_active_alumni_giving_items_with_stats` receives only items they are allowed to see (or an empty list if no items allow them).

### Risk level
Low — the product UI already blocks these roles from these features via route guards; the backend fix aligns behavior with intent. No destructive schema changes.

---

## P1.3 — Employer dashboard `addNotification is not a function`

### Observed symptom
- The employer UI flow logs two `pageerror` events with the message `addNotification is not a function`.

### Root cause
- `frontend/src/components/Companies/EditCompanyProfile.js` destructures `addNotification` from `useNotification()`, but `useNotification` only exports `showSuccess`, `showError`, and `showInfo`.
- Because `addNotification` is `undefined`, calling it throws the page error.
- The component is rendered at `/company/edit`, which is part of the employer flow.

### Files/functions involved
- `frontend/src/components/Companies/EditCompanyProfile.js` (lines 21, 57, 79, 83, 125, 128).
- `frontend/src/hooks/useNotification.js`.

### MCP DB work needed
No.

### Frontend work needed
Yes.

### Exact minimal fix
Replace `addNotification(message, 'error')` with `showError(message)` and `addNotification(message, 'success')` with `showSuccess(message)` in `EditCompanyProfile.js`. Keep the same UX behavior (toast messages).

### Rollback plan
- Revert the destructuring and call replacements in `EditCompanyProfile.js`.

### Validation test
- Re-run employer UI flow and confirm no `addNotification` pageerror.
- The existing UI flow test already asserts this indirectly via `expectNoCriticalErrors`.

### Risk level
Low — pure function rename to match the existing hook API.

---

## P1.4 — Employer `profiles?select=company_id` returns HTTP 400

### Observed symptom
- Employer UI flow logs a network 400 for `GET /rest/v1/profiles?select=company_id&id=eq.<employer_id>`.

### Root cause
- `EditCompanyProfile.js` queries `profiles.company_id`, but the `public.profiles` table has no `company_id` column.
- The employer-to-company relationship is stored in `public.company_team_members` (columns `company_id`, `user_id`, `role`, etc.).

### Files/functions involved
- `frontend/src/components/Companies/EditCompanyProfile.js` (`fetchCompanyProfile`).
- `public.company_team_members` table.

### MCP DB work needed
No.

### Frontend work needed
Yes.

### Exact minimal fix
Replace the `profiles` query with the existing `ensure_employer_company()` SECURITY DEFINER RPC:

```js
const { data: companyId, error: ensureError } = await supabase.rpc('ensure_employer_company');
```

If the RPC returns a company id, fetch the company from `public.companies` using that id. If it returns null or an error, show a user-safe message (e.g., "No company associated with this account") and stop loading.

Note: an initial attempt queried `public.company_team_members`, but that table's RLS SELECT policy references itself recursively (`team_members_can_view_own_team`), which causes a 500 from the Supabase API. The existing `ensure_employer_company()` RPC bypasses that RLS recursion and is the intended app-facing mechanism for this flow.

### Rollback plan
- Revert the `fetchCompanyProfile` query back to the broken `profiles.company_id` query.

### Validation test
- Re-run employer UI flow and confirm no `profiles?select=company_id` 400 network error and no 500 from `company_team_members`.
- The test should pass even if the canonical employer had no prior company record (the RPC will create one from the profile email).

### Risk level
Low — uses the existing RPC that is already designed for this exact purpose.

---

## P1.5 — `fc_is_super_admin()` returns true for admin

### Observed symptom
- The API black-box test plan noted that `fc_is_super_admin()` is documented as a super-admin check, but the no-argument overload delegates to `is_site_admin()`, which returns true for both `admin` and `super_admin`.
- The two-argument overload `fc_is_super_admin(p_user_id uuid)` correctly calls `is_super_admin(p_user_id)` and is safe.

### Root cause
- The no-argument `fc_is_super_admin()` body is `SELECT public.is_site_admin();` instead of `SELECT public.is_super_admin();`.

### Files/functions involved
- Supabase function `public.fc_is_super_admin()` (no args).
- Helper `public.is_super_admin()` (no args) — already correct.
- Helper `public.is_site_admin()` — intended for admin+super_admin, should remain unchanged.

### MCP DB work needed
Yes — apply a migration to change the no-argument `fc_is_super_admin()` body to `SELECT public.is_super_admin();`.

### Frontend work needed
No.

### Exact minimal fix
Update `public.fc_is_super_admin()` (no args) to return `public.is_super_admin()`.

### Rollback plan
- Apply an inverse migration that restores `SELECT public.is_site_admin();`.

### Validation test
- Update `whole-app-api-black-box-validation.spec.ts` to call `fc_is_super_admin` for `admin` and `super_admin` and assert:
  - `admin` → `false`
  - `super_admin` → `true`
- Verify existing admin routes that rely on the combined admin/super-admin check still work (they likely use `fc_is_admin` or `is_site_admin`, not `fc_is_super_admin`).

### Risk level
Low — `is_super_admin()` already exists and is correct. No schema changes.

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

**Plan approved for implementation.** Proceed to Phase 2.
