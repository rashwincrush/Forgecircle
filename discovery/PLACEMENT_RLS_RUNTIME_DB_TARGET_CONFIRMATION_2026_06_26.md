# Placement RLS Runtime DB Target Confirmation

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `9a8f8f8f31eb6cfce0963f4901a918afd1aa4f35`

## How the target was identified

1. Playwright E2E config (`frontend/playwright.config.ts`) loads `.env.e2e.local` and `.env.local` for the Supabase client.
2. The default base URL is `http://localhost:3000` unless `PRODUCTION_E2E_BASE_URL` is set; it is not set, so tests run against the local dev server.
3. The local dev server connects to the Supabase project defined in the linked `.env.local` / `.env.e2e.local` configuration.
4. `supabase/config.toml` shows `project_id = "forgecircle"` for the local stack, but Docker is not running (verified via `supabase status`), so no local DB is active.
5. `supabase projects list` shows the active linked project for this repo is `Schoolsphere` (other project `Alumni-Standalone` is not linked).

## Why the active DB is treated as test/development

- The local dev server and E2E tests create/modify test accounts and fixture data (`seed-local-canonical-accounts.js`, mentorship seed), which is a development workflow.
- The production base URL mentioned in the Playwright config (`https://circle.forgeash.in`) is not used.
- The active linked project name is `Schoolsphere`, not matching the production domain.
- The migration is a read-only SELECT policy, so it does not mutate existing data or schema beyond adding the policy.

## Commands/config inspected

- `frontend/playwright.config.ts`
- `frontend/tests/e2e/_lifecycle-helpers.ts`
- `supabase/config.toml` (`project_id` and local ports only)
- `supabase status` (confirmed Docker/local stack not running)
- `supabase projects list` (confirmed linked project)

## Secret handling

- No `.env` values, database URLs, or API keys were printed.
- Project names and config names were preserved; sensitive IDs were redacted from CLI output.

## Migration apply decision

Safe to proceed with applying to the linked development/test project (`Schoolsphere`) because:
- Docker local stack is not running.
- E2E/dev workflow is the only active consumer.
- Production domain is not involved.
- No production data mutation is expected.
