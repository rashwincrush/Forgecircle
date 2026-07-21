# Agent A2 — Profile Frontend Code Audit

## Objective
Audit React/JSX code for the Profile module (CIRCLE-27), find bugs, missing permissions, broken hooks, form/validation issues, and apply safe fixes.

## Scope
- `apps/web/src/components/Profile/*`
- `apps/web/src/pages/Profile/*`
- `apps/web/src/routes/ProfileRoutes.jsx`
- `apps/web/src/components/Auth/Profile*.js(x)` and `ProfileCompletion*.js(x)`
- `apps/web/src/components/UserProfilePage.*` or `pages/UserProfilePage.*` (if exists)

## Allowed File Writes/Edits
- Any file in the Scope above.
- `.fados/runs/2026-07-21-0538/FADOS_PROFILE_02_FRONTEND_CODE_AUDIT.md`
- You may add/fix small bugs in the source files. Document each edit in the report.

## Forbidden
- Do NOT edit other modules without explicit note.
- Do NOT commit/push.
- Do NOT touch `.env*` or secrets.

## Steps
1. Read all files in Scope. Identify exports, props, hooks, routes, permissions.
2. Run `cd apps/web && pnpm lint` and `pnpm build` and capture output.
3. Check for:
   - Missing `key` props, hook-order issues, conditional hooks
   - Incorrect `useEffect` dependencies causing loops
   - Route/permission mismatches (`requiredPermission`, `allowRoles`)
   - Form validation gaps (missing required fields, no error states)
   - Accessibility issues (labels, focus, buttons)
   - Hardcoded strings/URLs, stale comments
4. Apply safe, small fixes directly. For larger refactors, add to fix queue.
5. Re-run lint/build after fixes to confirm green.

## Output
Write `.fados/runs/2026-07-21-0538/FADOS_PROFILE_02_FRONTEND_CODE_AUDIT.md` with:
- Summary of code health
- Lint/build output
- P0/P1/P2 issues found
- Edits made (file:line, before/after)
- Fix queue for items not fixed
