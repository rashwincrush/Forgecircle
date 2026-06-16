## Summary
No pending employer test user exists in the database. All three employer accounts (`e2e.employer`, `e2e.employer1`, `e2e.employer2`) have `approval_status='approved'`. This prevents testing the pending employer approval workflow, which is a distinct path from student/alumni approval because employers require company verification.

## Role
pending employer

## Module
Auth / Registration / Employer Approval

## Steps to Reproduce
1. Query database: `SELECT email, role, approval_status FROM profiles WHERE role = 'employer';`
2. Observe all employer accounts have `approval_status='approved'`.
3. No account exists with `role='employer'` AND `approval_status='pending'`.

## Expected Result
A pending employer test account should exist for UAT.

## Actual Result
No pending employer exists.

## DB Evidence
```sql
SELECT email, role, approval_status, email_verified
FROM profiles
WHERE role = 'employer';
```
Result: all 3 rows have `approval_status='approved'`.

## Security Impact
None. Test data issue.

## Launch Impact
**P3_NON_BLOCKING** — Cannot test employer approval flow, but the flow is tested by the `UserApprovalDashboard` component (which handles pending employers).

## Suggested Fix
Option A: Register a new employer account via the UI and leave it unapproved.
Option B: Change `e2e.employer2@forgecircle.test` to `approval_status='pending'`.

## Retest Steps
1. Create or repurpose a pending employer.
2. Log in as the pending employer.
3. Verify the user sees a pending approval state (company verification pending).
4. As admin, approve the employer via `UserApprovalDashboard`.
5. Verify the employer can then post jobs.
