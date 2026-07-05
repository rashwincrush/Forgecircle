# DB Target Safety Gate — Manual Apply Runbook

**Use this only if the target DB is the intended Schoolsphere staging project and you are comfortable applying a single migration outside the normal `supabase db push` flow due to drift.**

## Background

- `supabase db push` is **not** safe right now because `supabase migration list` shows drift.
- `supabase db push` would apply multiple local-only pending migrations, not just the intended one.
- This runbook describes a targeted, single-migration apply to the confirmed staging project `Schoolsphere`.

## Target DB

- Project: `Schoolsphere` (staging)
- Production project `Alumni-Standalone` must remain untouched.

## Method A — Command-line SQL apply (preferred for traceability)

1. Ensure you have `psql` installed.
2. Run:

```bash
cd /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE
DB_URL=$(supabase db url --db-url)
psql "$DB_URL" -f supabase/migrations/20260626_000000_p1_placement_student_drive_visibility.sql
```

## What safe output to expect

- `psql` prints the SQL statements as they execute (the migration file content is not a secret).
- A successful apply ends with `DO` or `CREATE POLICY` confirmation and no ERROR lines.
- Example acceptable output:
  ```
  DROP POLICY
  CREATE POLICY
  ```

## What unsafe output NOT to paste back

- Do not paste the full connection string.
- Do not paste the database host, password, or any API keys.
- Do not paste the project ref if it appears in error messages.
- If you need help, share only the error message text, not the connection details.

## How to confirm success without printing secrets

After applying, run a safe verification query that reveals only the policy name and table:

```sql
SELECT schemaname, tablename, policyname
FROM pg_policies
WHERE tablename = 'placement_drives'
  AND policyname = 'placement_drives_student_select';
```

If the policy is present, the migration is applied.

## What to do if Supabase CLI asks for confirmation

- If `supabase db url` prompts for a password, enter the local Supabase CLI password (not the project anon key).
- If any command asks whether to apply a broad migration, cancel it.

## What to do if multiple migrations appear pending

- Cancel the operation.
- Do not use `supabase db push` without resolving drift.
- Return to the `DB_TARGET_SAFETY_GATE_MIGRATION_DRIFT_2026_06_26.md` report and decide on a drift-resolution strategy.

## What to do if the linked project is wrong

- Run `supabase unlink` and `supabase link --project-ref <correct-staging-ref>` to point to the correct test/development project.
- Never link to the production `Alumni-Standalone` project for migration testing.

## Method B — Supabase Studio SQL Editor (alternative)

1. Open Supabase Studio for the `Schoolsphere` project.
2. Navigate to SQL Editor.
3. Copy the contents of `supabase/migrations/20260626_000000_p1_placement_student_drive_visibility.sql`.
4. Run the SQL.
5. Verify the policy exists using the same safe query above.

## After apply

- Re-run the placement UI tests:
  ```bash
  cd /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend
  npx playwright test tests/e2e/placement-lifecycle-closure.spec.ts --reporter=line
  ```
