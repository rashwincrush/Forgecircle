# Migration Archive

**Date:** 2026-06-16  
**Reason:** These migrations were successfully applied to production (`sjksibkuxvduuuvakwqx`) via MCP `execute_sql`. They were moved here to prevent confusion about which migrations are still pending.

## Archived Migrations

| File | Applied Date | What It Contains | Status |
|------|-------------|------------------|--------|
| `20260615_news_9plus_hardening.sql` | 2026-06-16 | `is_active_approved_user()` helper, `news` RLS hardening (group_id check, image URL validation), indexes | **FULLY APPLIED** |
| `20260615_news_10plus_final.sql` | 2026-06-16 | `news` column extensions (`scheduled_at`, `seo_title`, `seo_description`), analytics RPCs (`get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats`), `publish_scheduled_news()`, `news_comments` table + RLS + triggers, `news_comment_audit_log` table + RLS + trigger, realtime index | **FULLY APPLIED** |
| `20260615_news_gaps_fix.sql` | 2026-06-16 | `trg_news_count_views` (auto-increment `news.view_count`), `trg_news_touch` (auto-update `news.updated_at`), `news_audit_log` table + RLS + trigger | **FULLY APPLIED** |
| `20260616_news_analytics_export.sql` | 2026-06-16 | `export_news_analytics()` RPC, `check_news_comment_rate_limit()` helper | **FULLY APPLIED** |
| `20260616_notification_analytics_export_rpc.sql` | 2026-06-16 | `get_notification_analytics()` RPC + grant execute | **FULLY APPLIED** |

## Why They Were Moved

1. **Prevent confusion:** These migrations are now part of the production schema. Keeping them in `supabase/migrations/` makes it appear they are still pending.
2. **`supabase db push` is blocked:** The normal migration flow is blocked due to migration history mismatch. All recent deployments use MCP `execute_sql`.
3. **Local dev note:** If you need to bootstrap a fresh local database, you may need to copy these back to `supabase/migrations/` temporarily, or use a `schema.sql` dump from production instead.

## Do NOT Re-Apply These

All statements in these files are idempotent (`IF NOT EXISTS`, `CREATE OR REPLACE`, `DROP IF EXISTS`), but re-applying them via MCP is unnecessary and adds noise.

## Next Steps for New Migrations

1. Write new migrations in `supabase/migrations/` with standard naming: `YYYYMMDD_HHMMSS_description.sql`
2. Apply via MCP `execute_sql` (since `supabase db push` remains blocked)
3. Once applied and verified, move them to this archive folder
