## Summary
Tests A8.01–A8.03 are intended to verify that non-admin roles (student, alumni, employer) cannot access `/admin/users`. However, because all non-admin test users have incomplete profiles, `RequireCompleteProfile` redirects them to `/complete-profile` **before** the `ProtectedRoute` role check is even evaluated. The tests pass because the URL no longer contains `/admin/users`, but the redirect is caused by profile incompleteness, not by RBAC enforcement. This means the RBAC layer is not actually tested.

## Role
student, alumni, employer

## Module
Auth / Role-Based Access Control (RBAC)

## Steps to Reproduce
1. Log in as `e2e.student@forgecircle.test`.
2. Navigate directly to `/admin/users`.
3. Observe the URL changes to `/complete-profile` (not `/access-denied`).
4. Compare screenshot `A8_01_student_admin_block.png` with `A3_01_student_dashboard.png` — they are pixel-identical.

## Expected Result
Non-admin users attempting to access admin routes should be redirected to `/access-denied` (or `/dashboard`) by `ProtectedRoute`, NOT to `/complete-profile`.

## Actual Result
User is redirected to `/complete-profile` because `RequireCompleteProfile` wraps the admin routes and checks `isFullyApproved` before `ProtectedRoute` checks permissions.

## Screenshot/Video
- `frontend/test-results/uat-batch-a/A8_01_student_admin_block.png` (323,362 bytes)
- `frontend/test-results/uat-batch-a/A3_01_student_dashboard.png` (323,362 bytes)
- **Identical MD5 hash:** `1ad12f2ae55613a28179635da045722b`

## DB Evidence
Same as BUG_A3_01 — `is_profile_complete = false` for all non-admin test users.

## Security Impact
**Medium concern.** The `ProtectedRoute` component does enforce role checks (`requireAdmin`, `allowRoles`), but the `RequireCompleteProfile` wrapper intercepts the request first. If a user with a complete profile but without admin role attempts to access `/admin/users`, they would hit `ProtectedRoute` and be properly blocked. However, this has not been verified in UAT because the test data prevents it.

## Launch Impact
**P2 Demo Blocker** — RBAC negative tests are not valid. We cannot certify that non-admin users are blocked from admin routes based on these test results.

## Suggested Fix
Option A: Complete the test user profiles so `RequireCompleteProfile` does not intercept, allowing `ProtectedRoute` to be tested.
Option B: Temporarily bypass `RequireCompleteProfile` for admin routes in the test setup (not recommended for production testing).

## Retest Steps
1. Complete test user profiles (see BUG_A3_01 retest steps).
2. Re-run A8.01–A8.03.
3. Verify URL is `/access-denied` or `/dashboard` (NOT `/complete-profile`).
4. Verify screenshots show the access-denied page, not the complete-profile page.
