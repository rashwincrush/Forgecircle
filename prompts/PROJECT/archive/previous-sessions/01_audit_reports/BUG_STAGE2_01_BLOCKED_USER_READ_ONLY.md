## Summary
Blocked users (`is_active=false`, `blocked_at` set) can still access protected routes such as `/directory`, `/messages`, and `/dashboard`. The frontend does not redirect them away. Instead, it displays a `BlockedUserBanner` and allows read-only viewing of content. Write operations are blocked at the RLS level.

This is **intentional product behavior** (read-only mode for blocked users), but it conflicts with the UAT test expectation that blocked users should be completely redirected away from protected routes.

## Role
blocked/inactive user

## Module
Auth / Route Guards / Read-Only Mode

## Steps to Reproduce
1. Ensure `e2e.blocked@forgecircle.test` has `is_active=false` and `blocked_at` is set.
2. Log in as the blocked user.
3. Navigate to `/directory`.
4. Observe the page loads and shows directory content.
5. Observe the red `BlockedUserBanner` at the top.
6. Navigate to `/messages`.
7. Observe the messages page loads.

## Expected Result (per UAT test)
Blocked user should be redirected away from `/directory` and `/messages`.

## Actual Result (product behavior)
Blocked user can view `/directory`, `/messages`, and `/dashboard` in read-only mode. The `BlockedUserBanner` is visible. Write operations (sending messages, sending connection requests, posting jobs) are blocked by RLS.

## Screenshot/Video
- `test-results/uat-stage-2/S2_C2_blocked_no_connect.png` — blocked user viewing directory
- `test-results/uat-stage-2/S2_D2_blocked_messages.png` — blocked user viewing messages

## DB Evidence
```sql
SELECT email, is_active, blocked_at, blocked_reason
FROM profiles
WHERE email = 'e2e.blocked@forgecircle.test';
```
Result: `is_active=false`, `blocked_at` is set.

## Code Evidence
**AuthContext.js:855-859:**
```javascript
const isReadOnlyAccount = !!profile && (profile.is_deleted === true || profile.is_active === false);
const isBlocked = !!profile && profile.is_active === false && !!profile.blocked_at;
```

**App.js:201-215:**
```javascript
<BlockedUserBanner />
...
{showReadOnlyBanner && !isBlocked && (
  <div className="...">Your account is currently in read-only mode...</div>
)}
```

## Security Impact
**Low.** Blocked users can view content but cannot perform write operations. RLS policies enforce this:
- `dm_messages_insert` requires `NOT is_user_blocked(auth.uid())`
- `connections INSERT` requires `NOT is_user_blocked(auth.uid())`
- `jobs INSERT` requires `NOT is_user_blocked(auth.uid())`
- `events INSERT` requires `NOT is_user_blocked(auth.uid())`

## Launch Impact
**NEEDS_PRODUCT_DECISION** — The current behavior (read-only mode) may be acceptable. The question is whether blocked users should be completely locked out or allowed to view their past activity.

## Suggested Fix
**Option A (keep read-only):** No code change needed. Update UAT expectations to match product behavior.

**Option B (redirect blocked users):** Add a route guard in `App.js` or `RequireCompleteProfile` that redirects blocked users to a dedicated `/blocked` page:
```javascript
if (user && isBlocked && !location.pathname.includes('/blocked')) {
  return <Navigate to="/blocked" replace />;
}
```

## Retest Steps
1. Confirm product decision on blocked user behavior.
2. If Option A: Update test expectations to assert banner visibility instead of redirect.
3. If Option B: Implement route guard, then verify redirect.
