# DB Target Safety Gate — Stop Report

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `9a8f8f8f31eb6cfce0963f4901a918afd1aa4f35`

## Stop decision

**DO NOT run `supabase db push` yet.**

## Why stopped

1. The currently linked Supabase project is `Schoolsphere`.
2. Historical project evidence (`RC_LOCAL_SUPABASE_VERIFICATION_REPORT_2026_06_24.md`) identifies `Schoolsphere` as the **staging** database and `Alumni-Standalone` as the **production** database.
3. `Schoolsphere` is confirmed as the non-production target, but the CLI migration state shows significant drift between local and remote migration history.
4. `supabase migration list` shows many local-only and remote-only migrations.
5. Running `supabase db push` would apply **all** local-only pending migrations, not just the intended `20260626_000000_p1_placement_student_drive_visibility.sql` migration.

## What is unclear

- The exact scope of the drift and whether the other pending migrations are safe to apply to `Schoolsphere`.
- Whether `Schoolsphere` currently contains the same schema/data state that the E2E tests expect, or only a partial/inconsistent state.

## What Ashwin must confirm

1. Is `Schoolsphere` the intended target for this migration apply, or should the migration be applied to a different test/development database?
2. Does `Schoolsphere` need to be reset/reconciled to match the local migration history before applying the migration?
3. Is a targeted single-migration SQL apply acceptable for this P1 fix, or must the migration drift be resolved first?

## Exact next safe action

1. Resolve the migration drift between local and `Schoolsphere`, **OR**
2. Apply only the intended migration SQL file through a targeted, non-broad mechanism (e.g., `psql` or Supabase SQL editor) to the confirmed staging/test database, **OR**
3. Start a local Supabase stack (`supabase start`) and apply the migration there for safe, isolated validation.

No `supabase db push` until the drift is resolved or the apply method is narrowed to the single intended migration.

## Safety confirmations

- No migration applied.
- No production DB touched.
- No MCP/M3/Supabase MCP used.
- No secrets printed.
