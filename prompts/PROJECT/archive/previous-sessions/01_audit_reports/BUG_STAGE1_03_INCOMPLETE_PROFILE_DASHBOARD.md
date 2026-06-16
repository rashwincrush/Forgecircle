## Summary
All non-admin approved test users (student, alumni, employer) have `is_profile_complete = false` because they lack required academic/company fields. When these users log in, the `RequireCompleteProfile` component redirects them to `/complete-profile`. The UAT tests F1–F3 claim to verify "reaches dashboard" but the assertion (`/dashboard|complete-profile/`) passes regardless. Screenshot hash analysis proves A3.01, A5.01, A7.02, and A8.01 are pixel-identical — all showing `/complete-profile`, not the dashboard.

## Role
approved student, alumni, employer

## Module
Auth / Dashboard Access / Profile Completion

## Steps to Reproduce
1. Log in as `e2e.student@forgecircle.test`.
2. After login, observe URL contains `/complete-profile`.
3. Run `md5` on `test-results/uat-batch-a/A3_01_student_dashboard.png` and `A5_01_profile_completion_redirect.png`.
4. Observe the hashes are identical (`1ad12f2ae55613a28179635da045722b`).
5. Query database to confirm `is_profile_complete = false` and all academic fields are NULL.

## Expected Result
UAT tests for "reaches dashboard" should verify the actual dashboard is rendered, not accept `/complete-profile` as a pass.

## Actual Result
User lands on `/complete-profile`. The test assertion `expect(url).toMatch(/dashboard|complete-profile/)` passes, producing a false pass.

## Screenshot/Video
- `frontend/test-results/uat-batch-a/A3_01_student_dashboard.png` (323,362 bytes)
- `frontend/test-results/uat-batch-a/A5_01_profile_completion_redirect.png` (323,362 bytes)
- **Identical MD5 hash:** `1ad12f2ae55613a28179635da045722b`

## DB Evidence
```sql
SELECT email, role, is_profile_complete, degree_code, department_id, expected_graduation_year, company_name
FROM profiles
WHERE email IN ('e2e.student@forgecircle.test', 'e2e.alumni@forgecircle.test', 'e2e.employer@forgecircle.test');
```
Result: all have `is_profile_complete = false` and all academic/company fields are NULL.

## Security Impact
None. This is a test quality issue, not a security vulnerability. The product correctly redirects incomplete profiles to `/complete-profile`.

## Launch Impact
**P2 Demo BlockER** — We cannot certify that approved users reach the dashboard because the test data prevents them from reaching it. This blocks dashboard-specific UAT for all non-admin roles.

## Suggested Fix
Option A (preferred): Seed test users with complete profiles so they land on the dashboard, enabling true dashboard UAT.

For student:
```sql
UPDATE profiles SET degree_code='B.Tech', department_id='cs', expected_graduation_year=2025 WHERE email='e2e.student@forgecircle.test';
```

For alumni:
```sql
UPDATE profiles SET degree_code='B.Tech', department_id='cs', graduation_year=2020 WHERE email='e2e.alumni@forgecircle.test';
```

For employer:
```sql
UPDATE profiles SET company_name='TestCorp Inc' WHERE email='e2e.employer@forgecircle.test';
```

Option B: Update test expectations to accept `/complete-profile` and rename tests to "redirected to complete-profile or dashboard".

## Retest Steps
1. Populate academic fields for test users.
2. Re-run F1–F3 and F6–F9.
3. Verify screenshots show actual dashboard content (not `/complete-profile`).
4. Verify MD5 hashes are unique per test.
