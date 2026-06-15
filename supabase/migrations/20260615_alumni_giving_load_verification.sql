-- ============================================================================
-- Alumni Giving — Load Verification & Performance Check
-- Date: 2026-06-15
-- Purpose: Verify analytics export and leaderboard RPCs handle large datasets
--          without timing out or returning incorrect aggregates.
-- Usage:   Run against staging/production before declaring production-ready.
-- Expected results documented inline.
-- ============================================================================

-- ============================================================================
-- 1. Verify indexes on key aggregation columns
-- ============================================================================

SELECT
  tablename,
  indexname,
  indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN ('alumni_giving_items', 'alumni_giving_contributions', 'alumni_giving_recurring_schedules')
ORDER BY tablename, indexname;

-- Expected: idx_alumni_giving_items_status, idx_alumni_giving_contributions_item_id,
-- idx_alumni_giving_contributions_status, idx_recurring_schedules_next_reminder

-- ============================================================================
-- 2. Simulate analytics export with large dataset
-- ============================================================================

-- Explain plan for analytics export (admin-only; use admin session)
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT * FROM public.export_alumni_giving_analytics(NULL, NULL, NULL, 1000);

-- Expected: Sequential scan on items + index scan on contributions.
-- No full table scans on audit_events or profiles.

-- ============================================================================
-- 3. Simulate leaderboard query plan
-- ============================================================================

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT * FROM public.get_alumni_giving_leaderboard(20);

-- Expected: Index scan on items(status) + bitmap heap scan on contributions.
-- Should use idx_alumni_giving_contributions_item_id and idx_alumni_giving_items_status.

-- ============================================================================
-- 4. Row count sanity check
-- ============================================================================

SELECT
  'alumni_giving_items' AS table_name,
  COUNT(*) AS total_rows,
  COUNT(*) FILTER (WHERE status = 'active') AS active_rows
FROM public.alumni_giving_items
UNION ALL
SELECT
  'alumni_giving_contributions',
  COUNT(*),
  COUNT(*) FILTER (WHERE status IN ('admin_verified', 'confirmed'))
FROM public.alumni_giving_contributions
UNION ALL
SELECT
  'alumni_giving_recurring_schedules',
  COUNT(*),
  COUNT(*) FILTER (WHERE status = 'active')
FROM public.alumni_giving_recurring_schedules;

-- ============================================================================
-- 5. Timing benchmark (run 3x for consistency)
-- ============================================================================

DO $$
DECLARE
  start_time timestamptz;
  end_time timestamptz;
  i integer;
BEGIN
  FOR i IN 1..3 LOOP
    start_time := clock_timestamp();
    PERFORM * FROM public.get_alumni_giving_leaderboard(20);
    end_time := clock_timestamp();
    RAISE NOTICE 'Leaderboard run %: % ms', i, EXTRACT(MILLISECOND FROM (end_time - start_time))::numeric + EXTRACT(SECOND FROM (end_time - start_time))::numeric * 1000;

    start_time := clock_timestamp();
    PERFORM * FROM public.export_alumni_giving_analytics(NULL, NULL, NULL, 1000);
    end_time := clock_timestamp();
    RAISE NOTICE 'Analytics export run %: % ms', i, EXTRACT(MILLISECOND FROM (end_time - start_time))::numeric + EXTRACT(SECOND FROM (end_time - start_time))::numeric * 1000;
  END LOOP;
END $$;

-- Acceptable: < 200ms for leaderboard, < 500ms for analytics export with 1000 rows.
