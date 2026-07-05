# DB Target Safety Gate — Migration Drift Check

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `9a8f8f8f31eb6cfce0963f4901a918afd1aa4f35`  
**Command:** `supabase migration list`

## Applied/pending migrations summary

| Local | Remote | Status |
|-------|--------|--------|
| `20241207` | `20241207` | aligned (baseline) |
| `20260622090026` | `20260622090026` | aligned |
| `20260623` | — | local only |
| — | `20260622201000` | remote only |
| — | `20260623` | remote only |
| — | `20260624` | remote only |
| `20260624164158` | — | local only |
| `20260624220000` | — | local only |
| `20260624220100` | — | local only |
| `20260624220200` | — | local only |
| `20260624220300` | — | local only |
| `20260624` | — | local only |
| `20260625000000` | — | local only |
| `20260626` | — | local only (intended migration plus others) |

## Intended migration

- `supabase/migrations/20260626_000000_p1_placement_student_drive_visibility.sql` is one of the `20260626` local entries.

## Whether `supabase db push` would be narrow or broad

- **Broad.** `supabase db push` would apply all local-only migrations to the remote database, not just the intended `20260626_000000_p1_placement_student_drive_visibility.sql` migration.
- The remote is missing several local migrations (at least `20260623`, `20260624164158`, `2026062422xxxx`, `20260625000000`, `20260626` entries).
- The remote also contains migrations that are not present locally (`20260622201000`, `20260623`, `20260624`).

## Recommendation: STOP

Do **not** run `supabase db push` without resolving the drift. Applying the intended migration through `supabase db push` would also apply multiple unrelated migrations, which is outside the scope of this narrow P1 fix and could mutate the test database in unexpected ways.

## Safe alternatives to consider

1. Apply only the intended SQL file through a targeted, non-broad mechanism (e.g., `psql` with a redacted connection string, or the Supabase SQL editor) after confirming the target DB is the intended staging/test environment.
2. Reconcile the migration drift first by aligning the local and remote migration history.
3. Run the migration on a freshly reset local stack (`supabase db reset`) if local-only validation is acceptable.

## Next required action

Ashwin must decide whether to:
- apply the single migration through a targeted manual SQL execution, or
- resolve migration drift before using `supabase db push`.
