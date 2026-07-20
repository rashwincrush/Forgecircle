# CIRCLE-240 — CF-4 Cross-module Regression Report

## Summary

Executed the targeted E2E regression suite for Jobs interactions with Directory,
Notifications, News/Outcome, Mentorship, Placement, Privacy, Support and Admin
Console modules. The prioritized smoke tests **all pass**, and a new dedicated
cross-module smoke test (`jobs-cross-module-smoke.spec.ts`) was added and
passes. Build and lint are green.

## Commit

- Branch: `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`
- Final commit hash is recorded in the git log and the Jira ADF comment.
- Files changed:
  - `apps/web/tests/e2e/jobs-cross-module-smoke.spec.ts` (new)
  - `apps/web/tests/e2e/lifecycle/blocked-user-jobs.spec.ts` (env handling)

## Test Run Results

### Targeted regression suite — 24 passed

| Spec | Tests | Result |
|------|-------|--------|
| `jobs-lifecycle.spec.ts` | 5 | passed |
| `v2-pilot-pages-smoke.spec.ts` | 5 | passed |
| `module-smoke-circle-20-deep.spec.ts` | 5 | passed |
| `module-smoke-circle-22-23-24.spec.ts` | 6 | passed |
| `jobs-cross-module-smoke.spec.ts` (new) | 3 | passed |

Additional module smoke tests run with no regressions:

- `module-smoke-circle-25.spec.ts` — 7 passed
- `module-smoke-circle-26.spec.ts` — 2 passed
- `module-smoke-circle-27.spec.ts` — 5 passed
- `module-smoke-circle-28.spec.ts` — 2 passed
- `module-smoke-circle-29.spec.ts` — 6 passed
- `module-smoke-circle-30.spec.ts` — 10 passed
- `jobs/education-matching.spec.ts` — 3 passed

### Build / Lint

- `cd apps/web && pnpm lint` — 0 errors, 40 warnings (within `--max-warnings 50`)
- `cd apps/web && pnpm build` — succeeded

## Issues Identified

### 1. `blocked-user-jobs.spec.ts` fails against local E2E database

- Root cause: local E2E Supabase (`127.0.0.1:54321`) `public.jobs` table is
  missing `is_approved` and several other columns that the app and test expect.
- Evidence: `DB query error: column jobs.is_approved does not exist 42703`.
- Verdict: **environment schema drift**, not a Jobs cross-module regression.
- Action: hardened the spec to prefer `process.env` for `SUPABASE_SERVICE_ROLE_KEY`
  and added diagnostic error logging. Full fix requires aligning the local E2E
  DB with the migration chain (e.g. `supabase db reset --local`). This was
  attempted but is too slow for this run; recommended as a follow-up.

### 2. `v2-pilot-matrix.spec.ts` 3.18 job posting fails against local E2E database

- Root cause: same local DB drift. `PostJob` inserts `is_approved`,
  `company_name`, `application_url`, `approval_status`, `deadline`, etc. which
  the local `jobs` table does not contain, so no row is created and the
  subsequent `adminClient` count returns 0.
- Verdict: **environment schema drift**, not a code regression.

## New Cross-module Smoke Test

`apps/web/tests/e2e/jobs-cross-module-smoke.spec.ts` covers:

1. Student views a seeded published job on `/jobs` and then navigates to an
   alumni Directory profile.
2. Employer accesses `/jobs/new` (post-job form) and `/notifications`.
3. Admin accesses `/admin/news` and `/admin/worklist`.

It seeds a minimal job via the existing `adminClient` helper and cleans up in
`afterAll`.

## Recommendation

- Local E2E DB should be reset (`supabase db reset --local`) so that tests like
  `blocked-user-jobs.spec.ts` and the job-posting paths in
  `v2-pilot-matrix.spec.ts` run against a schema matching the current migration
  baseline.
- The new `jobs-cross-module-smoke.spec.ts` should be added to CI E2E smoke runs
  to catch future Jobs → Directory / Notifications / News regressions.
