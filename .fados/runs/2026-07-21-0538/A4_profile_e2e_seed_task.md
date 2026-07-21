# Agent A4 — Profile E2E Tests & Real Data Seed

## Objective
Create and run functional E2E tests for CIRCLE-27 Profile flows, seeded with realistic canonical data.

## Scope
- Profile routes:
  - `/profile`
  - `/profile/security`
  - `/profile/resume`
  - `/complete-profile`
  - `/profile/:userId`
- User flows: view profile, edit profile, change email, security questions, resume settings, complete profile, view public profile via directory.

## Allowed File Writes
- `apps/web/tests/e2e/profile/profile-functional.spec.ts`
- `apps/web/tests/e2e/profile/profile-seed.ts` (seed helpers/data)
- `apps/web/tests/e2e/profile/profile-fixtures.ts` (optional)
- `.fados/runs/2026-07-21-0538/FADOS_PROFILE_04_E2E_SEED_AUDIT.md`

## Forbidden
- Do NOT modify `apps/web/tests/e2e/_v2-pilot-helpers.ts` or `_canonical-accounts.ts`.
- Do NOT write secrets/passwords.
- Do NOT commit/push.

## Steps
1. Read `apps/web/tests/e2e/_v2-pilot-helpers.ts`, `_canonical-accounts.ts`, and existing `module-smoke-circle-27.spec.ts` to understand test patterns.
2. Read `apps/web/src/routes/ProfileRoutes.jsx` and relevant Profile components to identify user flows.
3. Create a seed helper that, using the existing `adminClient` or service-role client, creates/updates realistic profile data for canonical test accounts if needed.
4. Write a Playwright spec covering:
   - Alumni can view and edit their profile.
   - Student can complete profile.
   - Security page loads and saves security question.
   - Resume settings page loads.
   - Public `/profile/:userId` loads for another user in directory.
   - Use `loginV2(page, 'acme.alumni@forgecircle.test')` etc. and `expectNoFatalError`.
5. Run the spec with `npx playwright test apps/web/tests/e2e/profile/profile-functional.spec.ts --reporter=line`.
6. If tests fail due to missing DB columns/schema, record them but do not reset DB. Add to fix queue.

## Output
Write `.fados/runs/2026-07-21-0538/FADOS_PROFILE_04_E2E_SEED_AUDIT.md` with:
- Test scenarios covered
- Seed data created
- Test results (pass/fail counts)
- P0/P1/P2 issues
- Fix queue items
