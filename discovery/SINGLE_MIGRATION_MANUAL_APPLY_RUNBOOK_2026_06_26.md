# Manual Apply Runbook

## Goal

Apply only the placement drive visibility RLS policy to the confirmed staging/test `Schoolsphere` DB.

## Do Not Use

- `supabase db push`
- Production DB `Alumni-Standalone`
- Migration drift repair
- Broad migration apply
- MCP/M3/Supabase MCP

## Manual Steps

1. Open the Supabase Dashboard.
2. Select project: `Schoolsphere`.
3. Confirm this is the staging/test project, not `Alumni-Standalone`.
4. Open SQL Editor.
5. Paste only the contents of:
   `discovery/SINGLE_MIGRATION_APPLY_SQL_2026_06_26.sql`
6. Run it.
7. Do not paste any database URL, API key, password, or connection string anywhere.
8. Run the read-only verification SQL from:
   `discovery/SINGLE_MIGRATION_POST_APPLY_VERIFY_SQL_2026_06_26.sql`
9. Confirm the policy `placement_drives_student_select` appears in the result.

## Safe Status to Report

After applying, return only:

- "Apply succeeded" or "Apply failed"
- Whether the policy `placement_drives_student_select` exists
- Any non-secret error summary (do not include URLs, keys, or connection strings)

## If It Fails

- Do not retry multiple random fixes.
- Do not run `supabase db push`.
- Copy only the non-secret error message.
- Stop for next instruction.

## If the Wrong Project Is Open

- Do not run the SQL.
- Close the editor.
- Reconfirm the target project is `Schoolsphere` staging/test.

## Rollback (if needed)

If the policy must be removed, run only the SQL in:
`discovery/SINGLE_MIGRATION_ROLLBACK_SQL_2026_06_26.sql`

## After Apply

Wait for the next instruction to run the placement UI validation commands.
