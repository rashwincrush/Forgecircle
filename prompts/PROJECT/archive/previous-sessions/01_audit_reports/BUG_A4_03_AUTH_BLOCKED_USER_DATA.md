## Summary
The test user `e2e.blocked@forgecircle.test` is intended to verify blocked-user behavior, but its database state is incorrect. `blocked_at` is set but `is_active` remains `true`. Both the frontend (`AuthContext.js` line 858) and the backend (`is_user_blocked()` function) require `is_active = false` to treat a user as blocked. As a result, this user behaves exactly like a normal approved student, and the UAT test for blocked users produces a false pass.

## Role
blocked/inactive user

## Module
Auth / User Blocking

## Steps to Reproduce
1. Query the database: `SELECT is_active, blocked_at FROM profiles WHERE email = 'e2e.blocked@forgecircle.test';`
2. Observe that `is_active = true` and `blocked_at` is set.
3. Log in as `e2e.blocked@forgecircle.test` in the frontend.
4. Observe that the user reaches `/complete-profile` (same as any approved student) instead of being shown the `BlockedUserBanner` or a blocked page.
5. The UAT test A4.03 passes because its assertion (`url.includes('blocked') || url.includes('login') || body.includes('blocked') || body.includes('inactive') || body.includes('suspended')`) happens to match the login page or some other text, but the user is **not actually blocked**.

## Expected Result
Blocked user should have `is_active = false` and should see the `BlockedUserBanner` with the blocked reason upon login. The UAT test should assert that the banner is visible or that `isBlocked` is true.

## Actual Result
User has `is_active = true`, so `isBlocked = false` in `AuthContext.js`. The user logs in successfully, is redirected to `/complete-profile` (because profile is incomplete), and behaves like any normal student.

## Screenshot/Video
`frontend/test-results/uat-batch-a/A4_03_blocked_behavior.png` (302KB) — visually similar to dashboard/complete-profile pages, NOT a blocked page.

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
**P1 Launch Blocker** — We cannot certify that blocked users are properly restricted without fixing the test data and re-running the UAT test with a stronger assertion.

## Suggested Fix
1. Properly block the test user by executing the `admin_block_user` function (or directly setting `is_active = false`).
2. Strengthen the UAT test assertion to verify the `BlockedUserBanner` is visible or that the URL contains a blocked-specific page.

## Retest Steps
1. Fix test data: `UPDATE profiles SET is_active = false WHERE email = 'e2e.blocked@forgecircle.test';`
2. Re-run A4.03 test.
3. Verify the screenshot shows the blocked banner or a blocked-specific page.
4. Verify `isBlocked = true` in the frontend context.
