# BATCH3 Migration Archive Report

Generated: 2026-07-21

## Summary

Archived 5 applied SQL migration files from `supabase/migrations/` to `supabase/migrations_legacy_archived/` per the locked migration workflow in `AGENTS.md`. Each migration's full SQL was appended to `supabase/applied_migrations_log.sql` with the agreed header format.

## Files Archived

| # | Filename | Version | Archived Path | Bytes | Backup Created |
|---|----------|---------|---------------|-------|----------------|
| 1 | `20260721_000000_batch_3_rls_fixes.sql` | `20260721000000` | `supabase/migrations_legacy_archived/20260721_000000_batch_3_rls_fixes.sql` | 28,830 | No |
| 2 | `20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql` | `20260721000001` | `supabase/migrations_legacy_archived/20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql` | 1,293 | No |
| 3 | `20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql` | `20260721000002` | `supabase/migrations_legacy_archived/20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql` | 1,421 | No |
| 4 | `20260721_010000_circle64_news_broadcasts.sql` | `20260721010000` | `supabase/migrations_legacy_archived/20260721_010000_circle64_news_broadcasts.sql` | 12,164 | No |
| 5 | `20260721_010001_circle64_health_check_fixes.sql` | `20260721010001` | `supabase/migrations_legacy_archived/20260721_010001_circle64_health_check_fixes.sql` | 2,144 | No |

## Files Already Present in Archive

None of the 2026-07-21 migration filenames already existed in `supabase/migrations_legacy_archived/`, so no backup/renaming was required.

## Log Update

`supabase/applied_migrations_log.sql` was appended with a `-- ============================================================================` header block for each migration, including:
- `Migration name` (filename without extension)
- `Version` (`YYYYMMDDHHMMSS` derived from filename timestamp)
- `Date` (full timestamp from filename)
- `Status: APPLIED + ARCHIVED`
- `File:` path in the archive
- Full SQL text of the migration

## Scope Constraints

- `supabase/scripts/` helper/fix scripts were intentionally not moved or archived.
- No git commit was made; changes are staged only.

## Staging Status

The following paths are staged for commit:
- `supabase/applied_migrations_log.sql`
- `supabase/migrations_legacy_archived/20260721_*.sql`
- `apps/reports/BATCH3_MIGRATION_ARCHIVE_REPORT.md`
