# Agent A1 — Profile Visual & UX Audit

## Objective
Run visual regression, UI/UX, and accessibility baseline checks for every Profile-related route in CIRCLE-27.

## Scope
- Routes from `apps/web/src/routes/ProfileRoutes.jsx`:
  - `/profile`
  - `/profile/security`
  - `/profile/resume`
  - `/complete-profile`
  - `/profile/:userId`
  - `/settings/notifications` (if profile-related)
  - `/company`, `/company/edit`, `/companies/:id` (company profile flows, optional if time allows)
- Components under `apps/web/src/components/Profile/`.

## Allowed File Writes
- `apps/web/tests/e2e/visual-inconsistency/profile*.spec.ts`
- `apps/web/tests/e2e/visual-inconsistency/profile/` (screenshots, if you create a subfolder)
- `.fados/runs/2026-07-21-0538/FADOS_PROFILE_01_VISUAL_UX_AUDIT.md`

## Forbidden
- Do NOT edit source components (`apps/web/src/components/Profile/*`, `apps/web/src/pages/Profile/*`, `apps/web/src/routes/ProfileRoutes.jsx`) in this phase.
- Do NOT commit/push.
- Do NOT touch `.env*` or secrets.

## Steps
1. Read `apps/web/src/routes/ProfileRoutes.jsx` and `apps/web/src/components/Profile/*` to understand UI surface.
2. Check existing visual tests under `apps/web/tests/e2e/visual-inconsistency/` for patterns to reuse.
3. Run `cd apps/web && pnpm lint` and `pnpm build` to capture baseline frontend health (optional, note results).
4. Create a Playwright visual regression spec that loads each Profile route as an alumni user (use `loginV2` from `tests/e2e/_v2-pilot-helpers.ts`) and captures a screenshot or checks for key UI elements (no fatal errors, visible body, no login redirect).
5. Run the spec with `npx playwright test <your-spec>`.
6. Perform an accessibility baseline check using axe-core or Playwright accessibility snapshots if available.
7. Record P0/P1/P2 findings with file/line evidence.

## Output
Write `.fados/runs/2026-07-21-0538/FADOS_PROFILE_01_VISUAL_UX_AUDIT.md` with:
- Summary
- Routes/screens tested
- Screenshots/test artifacts
- P0/P1/P2 issues
- Fix recommendations
- Evidence of tests passing/failing
