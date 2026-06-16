## Summary
The existing `groups.spec.ts` test asserts that employers are redirected away from `/groups`. However, in Stage 4 UAT testing, the approved employer `e2e.employer@forgecircle.test` successfully navigated to `/groups` and the page loaded without redirect. This contradicts the test expectation and raises a product behavior question: should employers be allowed to access groups?

## Role
approved employer

## Module
Groups / Access Control

## Steps to Reproduce
1. Log in as `e2e.employer@forgecircle.test` (approved employer, profile complete).
2. Navigate to `/groups`.
3. Observe the page loads and shows group content.
4. The URL contains `/groups`.

## Expected Result (per existing test)
Employer should be redirected away from `/groups`.

## Actual Result
Employer can access `/groups` and view group content.

## Screenshot/Video
`frontend/test-results/uat-stage-4/S4_B4_employer_groups.png` (170KB)

## DB Evidence
```sql
SELECT email, role, approval_status, is_profile_complete
FROM profiles WHERE email = 'e2e.employer@forgecircle.test';
```
Result: `role='employer'`, `approval_status='approved'`, `is_profile_complete=true`.

## RLS Evidence
The `groups` table RLS policies do not appear to have an explicit employer exclusion. The `groups_select_public` policy allows all authenticated users to view public groups.

## Security Impact
Low. Employers viewing public groups is not inherently a security risk. The question is whether this is intentional product behavior.

## Launch Impact
**P2_DEMO_BLOCKER** — We cannot certify employer group access without a product decision.

## Suggested Fix
**Option A (allow employer access):** Update `groups.spec.ts` test expectation to match product behavior. No code change needed.

**Option B (block employer access):** Add a route guard in the frontend or RLS policy to exclude employers:
```javascript
// In router or ProtectedRoute
if (role === 'employer' && path === '/groups') {
  return <Navigate to="/dashboard" replace />;
}
```

## Retest Steps
1. Confirm product decision.
2. If Option A: Update test expectations.
3. If Option B: Implement route guard or RLS policy.
4. Re-run B4 test.
