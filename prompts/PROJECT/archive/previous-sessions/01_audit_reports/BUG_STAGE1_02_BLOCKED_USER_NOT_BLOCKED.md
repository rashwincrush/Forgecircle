## Summary
The test user `e2e.blocked@forgecircle.test` is intended to verify blocked-user behavior but its database state is incorrect. `blocked_at` is set to a timestamp, but `is_active` remains `true`. The frontend `isBlocked` computation (`AuthContext.js:858`) requires `is_active === false` AND `blocked_at` is set. The backend `is_user_blocked()` function also checks `NOT is_active`. Consequently, this user behaves exactly like a normal approved student and the UAT tests for blocked users produce false passes.

## Role
blocked/inactive user

## Module
Auth / User Blocking

## Steps to Reproduce
1. Query database:
   ```sql
   SELECT email, is_active, blocked_at, blocked_reason
   FROM profiles WHERE email = 'e2e.blocked@forgecircle.test';
   ```
2. Observe `is_active = true` despite `blocked_at` being set.
3. Log in as `e2e.blocked@forgecircle.test`.
4. Observe user reaches `/complete-profile` (same as any approved student) instead of being blocked.
5. The `BlockedUserBanner` component (`BlockedUserBanner.js:12`) returns `null` because `isBlocked = false`.

## Expected Result
Blocked user should have `is_active = false` and should see the `BlockedUserBanner` with the blocked reason upon login.

## Actual Result
User is NOT blocked. `isBlocked = false` in frontend. User logs in and behaves like a normal approved student.

## Screenshot/Video
`frontend/test-results/uat-batch-a/A4_03_blocked_behavior.png` (302KB) — visually identical to `/complete-profile` pages, NOT a blocked page.

## DB Evidence
```sql
SELECT id, email, is_active, blocked_at, blocked_reason
FROM profiles
WHERE email = 'e2e.blocked@forgecircle.test';
```
Result:
- `is_active`: `true`
- `blocked_at`: `"2026-06-07 17:50:24.952258+00"`
- `blocked_reason`: `"UAT blocked user test account."`

## Security Impact
If this test data issue reflects how admins actually block users (setting `blocked_at` without `is_active = false`), then blocked users can continue using the platform. However, the `admin_block_user` function **does** correctly set `is_active = false`, so this appears to be a test-data setup error rather than a product bug.

## Launch Impact
**P1_LAUNCH_BLOCKER** — We cannot certify that blocked users are properly restricted without fixing the test data and re-running the UAT tests with stronger assertions.

## Suggested Fix
1. Fix test data: `UPDATE profiles SET is_active = false WHERE email = 'e2e.blocked@forgecircle.test';`
2. Strengthen the UAT test assertion to verify the `BlockedUserBanner` is visible or that `isBlocked = true`.

## Retest Steps
1. Fix test data.
2. Re-run blocked user tests (E1–E4).
3. Verify screenshot shows blocked banner or blocked-specific page.
4. Verify `isBlocked = true` in the frontend context.
