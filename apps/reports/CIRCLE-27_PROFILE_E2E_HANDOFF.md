# CIRCLE-27 Profile Module — E2E Handoff

**Date:** 2026-07-21  
**Run ID:** local-20260721  
**Scope:** CIRCLE-27 Profile module E2E, local DB reset, seed scripts, related smoke tests.

## What changed

### 1. Database schema / migrations
- `supabase/main_schema.sql`
- `supabase/migrations/20260721000000_main_schema_baseline.sql`
  - Added `extensions` to the `search_path` of security RPCs so `pgcrypto` (`gen_salt`, `crypt`) resolves correctly:
    - `set_my_security_question`
    - `verify_my_security_answer`
    - `verify_security_answer_for_reset`

### 2. Web app / components
- `apps/web/src/hooks/useSecurityQuestion.js`
  - Exposed `setSecurityQuestionAsync` (`mutateAsync`) so callers can `await` the mutation.
- `apps/web/src/components/Profile/SecurityQuestionForm.jsx`
  - Switched `handleSubmit` to `async/await` with `setSecurityQuestionAsync` and collapses the form on success.
  - Fixes React Query v5 incompatibility where the old `mutate(variables, { onSuccess })` callback was ignored.

### 3. E2E test specs
- `apps/web/tests/e2e/profile/profile-functional.spec.ts`
  - `security page loads and saves security question`: removed toast assertion, waits for the set-state UI (`Your security question is set`), uses exact `#security-question` select locator.
  - `public /profile/:userId loads for another user in directory`: changed target from cross-tenant `betaAlumni` to same-tenant `acmeStudent` so RLS/tenant filtering allows the view.
- `apps/web/tests/e2e/profile/profile-seed.ts`
  - `resetProfileTestData` now clears the security question for `acmeAlumni` so the security test starts from the `Set Up` state.

### 4. Local canonical seed script
- `scripts/seed-local-canonical-accounts.js`
  - Added constants `TENANT_A` / `TENANT_B`.
  - `buildLegacyProfileFields` now emits `tenant_id` and parses `graduation_year` only when `batch` is supplied.
  - `createAuthUser` now stores `role` and `tenant_id` in `user_metadata` so the login redirect uses the correct role while the profile is still loading.
  - Added all V2 pilot accounts (`platform.owner`, `platform.admin`, `acme.owner`, `acme.admin`, `acme.placement`, `beta.owner`, `beta.admin`, `beta.placement`, `beta.student`) with correct roles and tenant assignment.

### 5. Mentorship E2E seed script
- `scripts/seed-mentorship-e2e.js`
  - Added `ensureDegreePrograms()` to seed `degree_programs` before profile inserts.
  - `ensureProfile()` now merges `degree_program` / `graduation_year` / `expected_graduation_year` defaults for `alumni` and `student` roles, satisfying `chk_alumni_degree_program` and `chk_alumni_graduation_year`.

## Verification results

| Check | Result |
|-------|--------|
| `supabase db reset --local` | Pass |
| `apps/web` `pnpm lint` | Pass (40 pre-existing warnings, 0 errors) |
| `apps/web` `pnpm build` | Pass |
| `npx playwright test tests/e2e/profile/` | 11 passed, 1 skipped, 0 failed |
| `npx playwright test tests/e2e/module-smoke-circle-27.spec.ts tests/e2e/v2-pilot-login.spec.ts tests/e2e/v2-pilot-pages-smoke.spec.ts` | 16 passed, 0 skipped, 0 failed |

### Skipped test (non-blocking)
- `public company profile is reachable at /companies/:id` — skipped because `companies.is_public` / `is_deleted` columns are missing from the DB.

## Known remaining gaps / rollback notes
- The `companies.is_public` / `is_deleted` columns are still missing; do not remove the skip on `public company profile` until those columns are restored.
- Mentorship deep seed (`seed-mentorship-deep.js`) still logs schema-cache warnings about `tenant_id`, `notes`, and `created_by` columns on `mentee_profiles` / `mentor_availability` / `mentorship_programs`. These are non-fatal for the profile suite but may need cleanup for mentorship-specific tests.
- Rollback of SQL changes: restore `supabase/main_schema.sql` and `supabase/migrations/20260721000000_main_schema_baseline.sql` from git and re-run `supabase db reset --local`.
- Rollback of seed changes: restore `scripts/seed-local-canonical-accounts.js` and `scripts/seed-mentorship-e2e.js` from git.
- Rollback of web changes: restore `apps/web/src/hooks/useSecurityQuestion.js`, `apps/web/src/components/Profile/SecurityQuestionForm.jsx`, `apps/web/tests/e2e/profile/profile-functional.spec.ts`, and `apps/web/tests/e2e/profile/profile-seed.ts` from git.

## Files touched

```
apps/web/src/components/Profile/SecurityQuestionForm.jsx
apps/web/src/hooks/useSecurityQuestion.js
apps/web/tests/e2e/profile/profile-functional.spec.ts
apps/web/tests/e2e/profile/profile-seed.ts
scripts/seed-local-canonical-accounts.js
scripts/seed-mentorship-e2e.js
supabase/main_schema.sql
supabase/migrations/20260721000000_main_schema_baseline.sql
apps/reports/CIRCLE-27_PROFILE_E2E_HANDOFF.md
```

## Next steps

1. Decide whether to restore `companies.is_public` / `is_deleted` columns to unskip the public company profile test.
2. Address `seed-mentorship-deep.js` schema-cache warnings if mentorship-specific E2E tests are needed.
3. Push changes and run CI (`pnpm lint`, `pnpm build`, E2E profile smoke, `supabase db reset --local`).
