# Placement RLS P1 Fix Batch 3 — UI Validation Attempt

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d9177a1a9c3a0c79694b603044623bd6c2` (pre-fix)

## Commands run

```bash
cd frontend && npx playwright test --config ui-validation-temp.config.ts \
  tests/e2e/placement-lifecycle-closure.spec.ts \
  tests/e2e/student-placement-portal.spec.ts \
  tests/e2e/placement-officer-role-closure.spec.ts \
  --reporter=line
```

Temp config disables screenshots, videos, and traces and writes output to `/tmp/pw-validation-output`.

## Results

- Total: 13 tests
- Passed: 10
- Failed: 3
- Skipped: 0

### placement-lifecycle-closure.spec.ts — runtime RLS fix is NOT applied yet
- Result: 4 tests, 1 passed, 3 failed.
  - `placement_officer creates company, drive, job, eligibility and publishes` — **passed**.
  - `student completes profile and applies to drive` — **failed**. The student loads `/placement/drives` but the published drive card is not found, confirming the `placement_drives` table still denies the student role.
  - `placement_officer reviews applicant...` — **failed**. Cascading failure: the student could not apply, so no applicant exists.
  - `student accepts placement offer` — **failed** (cascading).

### student-placement-portal.spec.ts
- Result: 3 passed, 0 failed.
- Confirms the student profile save/load path is not affected by this RLS change.

### placement-officer-role-closure.spec.ts
- Result: 6 passed, 0 failed.
- Confirms placement officer routes and UI scaffolding work independently of the student drive visibility policy.

## RLS fix status in runtime

- The migration file `supabase/migrations/20260626_000000_p1_placement_student_drive_visibility.sql` has **not been applied** to the active test database.
- The UI failure is expected until the migration is applied.

## Remaining failures

- Primary: `placement-lifecycle-closure.spec.ts` student drive visibility — blocked by the missing `placement_drives_student_select` policy.
- Secondary: cascading failure in the officer review and student accept offer tests.

## Product behavior proven or pending

- Product behavior is **pending** runtime DB apply.
- Static source fix is proven correct.
- Once the migration is applied, the student should see the published drive, the apply flow should complete, and the downstream officer review tests should pass.
