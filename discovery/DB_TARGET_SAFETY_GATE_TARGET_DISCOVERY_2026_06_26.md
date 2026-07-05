# DB Target Safety Gate — Target Discovery

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `9a8f8f8f31eb6cfce0963f4901a918afd1aa4f35`

## Linked project from Supabase CLI

- `supabase projects list` shows the currently linked project as `Schoolsphere`.
- The other project listed is `Alumni-Standalone`, which is **not** linked.
- `supabase/config.toml` local `project_id` is `forgecircle`, but Docker is not running so no local stack is active.

## Evidence from previous reports

- `discovery/RC_LOCAL_SUPABASE_VERIFICATION_REPORT_2026_06_24.md` explicitly states:
  - Production DB: `sjksibkuxvduuuvakwqx` (Alumni-Standalone) — not modified.
  - Staging DB: `aifrmxokkgqylwqhnnmx` (Schoolsphere) — not used at that time.
- This matches the current `supabase projects list` output: `Schoolsphere` is the staging project.

## Why the active target is treated as test/development

- The linked project is `Schoolsphere` (staging), not `Alumni-Standalone` (production).
- Playwright E2E default base URL is `http://localhost:3000`, not production.
- The E2E global setup seeds test accounts via service role key, which is a development workflow.
- The production DB is not linked in the CLI.

## Uncertainty

- The 2026-06-24 report notes Schoolsphere was "not used; schema unrelated" at that time. Since then, E2E tests appear to seed data there, so the schema is likely now aligned. However, the CLI status cannot verify this until Docker is running or a migration list is fetched.

## Secret handling

- No project refs, database URLs, or API keys printed.
- Project names are treated as non-secret identifiers.
