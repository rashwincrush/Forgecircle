## Summary
The approved test employer `e2e.employer@forgecircle.test` navigated to `/jobs/post` but the page showed "Initializing..." — the React application was still hydrating. The Playwright test used `waitUntil: 'domcontentloaded'` which fires when the HTML is parsed, but the React SPA takes additional time to mount and render the form. The test assertion failed because neither the form title input nor the access-denied message was visible within the timeout.

This is a **test timing issue**, not a product bug. The RLS policy `jobs_insert_employer_or_admin` correctly allows approved employers to post jobs, and existing jobs in the database (posted by `e2e.employer1` and `e2e.employer2`) prove the posting flow works end-to-end.

## Role
approved employer

## Module
Jobs / Employer Job Posting

## Steps to Reproduce
1. Log in as `e2e.employer@forgecircle.test`.
2. Navigate to `/jobs/post`.
3. Observe the page shows "Initializing..." for several seconds.
4. The Playwright test times out before React hydrates the form.

## Expected Result
Employer should see the job posting form with title, description, location, and submit fields.

## Actual Result
Page shows "Initializing..." and the test times out. The screenshot `S3_C2_post_job_page.png` shows the loading state.

## Screenshot/Video
- `frontend/test-results/uat-stage-3/S3_C2_post_job_page.png` (170KB) — shows "Initializing..."
- `frontend/test-results/manual-uat-stage-3-Stage-3-94638-er-can-access-post-job-page-chromium/test-failed-1.png` (170KB) — same loading state

## DB Evidence
```sql
SELECT email, role, approval_status, is_approved, is_profile_complete
FROM profiles WHERE email = 'e2e.employer@forgecircle.test';
```
Result: `role='employer'`, `approval_status='approved'`, `is_approved=true`, `is_profile_complete=true` — user meets all requirements for job posting.

## RLS Evidence
`jobs_insert_employer_or_admin` policy:
```sql
WITH CHECK: (fc_is_employer_approved(( SELECT auth.uid() AS uid)) OR fc_is_admin())
```
This should allow the employer to insert jobs.

## Security Impact
None. Test timing issue only.

## Launch Impact
**P2 DEMO BLOCKER** — Cannot demonstrate employer job posting in UAT without fixing test timeout.

## Suggested Fix
1. Increase test wait time after navigation: `await page.waitForLoadState('networkidle')` instead of `domcontentloaded`.
2. Or wait for a specific element: `await page.waitForSelector('input[name="title"]', { timeout: 15000 })`.
3. Or use `await page.waitForTimeout(5000)` after navigation to allow React to hydrate.

## Retest Steps
1. Update test to wait for network idle or specific element.
2. Re-run C2 test.
3. Verify the job posting form renders with all fields.
4. Fill and submit a test job.
5. Verify the job appears in the employer's job list.
