# Single-Migration Pre-Apply Checklist

**Date:** 2026-06-26  
**Target:** `Schoolsphere` staging/test project only
**Migration:** `discovery/SINGLE_MIGRATION_APPLY_SQL_2026_06_26.sql`

## Pre-apply checks

- [ ] Supabase Studio is open and the selected project is `Schoolsphere`.
- [ ] Confirmed `Schoolsphere` is the staging/test project.
- [ ] Production `Alumni-Standalone` is not open or selected.
- [ ] Only the SQL in `discovery/SINGLE_MIGRATION_APPLY_SQL_2026_06_26.sql` will be pasted/run.
- [ ] No other migrations are being applied.
- [ ] No secrets, database URLs, API keys, or connection strings are pasted into ChatGPT/Devin/Windsurf.
- [ ] Ashwin will not paste DB URLs or keys back into chat.

## Expected result

- Policy `placement_drives_student_select` is created or replaced.
- No table data is changed.
- Only policy metadata on `public.placement_drives` changes.

## After apply

- [ ] Run `discovery/SINGLE_MIGRATION_POST_APPLY_VERIFY_SQL_2026_06_26.sql` to confirm the policy exists.
- [ ] Return safe status only: "Apply succeeded" / "Apply failed", whether policy exists, and any non-secret error summary.
