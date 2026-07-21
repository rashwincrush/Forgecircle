# Agent A5 — Profile Cross-Module Integration Smoke

## Objective
Verify that Profile data flows correctly into Directory, Jobs, Companies, and other modules for CIRCLE-27.

## Scope
- `/directory/:userId` renders the profile data from `/profile/:userId`.
- Employer profile/company link flows.
- Any other cross-module profile usage you find (e.g., `Jobs`, `Messages`, `Mentorship`).

## Allowed File Writes
- `apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts`
- `.fados/runs/2026-07-21-0538/FADOS_PROFILE_05_CROSS_MODULE_AUDIT.md`

## Forbidden
- Do NOT edit source modules outside this spec.
- Do NOT commit/push.
- Do NOT touch secrets.

## Steps
1. Read `apps/web/src/routes/ProfileRoutes.jsx` and `apps/web/src/routes/DashboardRoutes.jsx` or relevant route files to find cross-module links.
2. Read `apps/web/tests/e2e/_v2-pilot-helpers.ts` to get canonical actors and `SEED_IDS`.
3. Create a Playwright spec that:
   - Logs in as `acme.alumni@forgecircle.test` and views `/profile`.
   - Navigates to `/directory/<some-profile-id>` and checks the same profile loads without fatal errors.
   - If possible, verifies that an employer profile is visible on `/company` or `/companies/:id`.
   - Checks that profile edits reflect in directory (if time permits).
4. Run `npx playwright test apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts --reporter=line`.

## Output
Write `.fados/runs/2026-07-21-0538/FADOS_PROFILE_05_CROSS_MODULE_AUDIT.md` with:
- Cross-module scenarios tested
- Test results
- P0/P1/P2 integration gaps
- Recommended fixes
