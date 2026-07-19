-- V2 Final Migration Pack — Post-Load Validation
-- Run after all numbered migration files have completed.
-- This script must be run as service_role or with RLS disabled.

SET search_path = public;

-- ---------------------------------------------------------------------------
-- 1. Row-count parity: every source table should have a matching target count.
--    Allowable exception: quarantined rows explain any delta.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  r RECORD;
  v_source bigint;
  v_target bigint;
  v_quarantined bigint;
BEGIN
  FOR r IN
    SELECT DISTINCT migration_file, table_name
    FROM public.migration_row_counts
    WHERE phase = 'before'
      AND table_name LIKE 'live.%'
  LOOP
    SELECT COALESCE(MAX(row_count), 0) INTO v_source
      FROM public.migration_row_counts
     WHERE migration_file = r.migration_file
       AND table_name = r.table_name
       AND phase = 'before';

    SELECT COALESCE(MAX(row_count), 0) INTO v_target
      FROM public.migration_row_counts
     WHERE migration_file = r.migration_file
       AND table_name = replace(r.table_name, 'live.', 'public.')
       AND phase = 'after';

    SELECT COUNT(*) INTO v_quarantined
      FROM public.migration_failed_rows
     WHERE migration_file = r.migration_file
       AND source_table = replace(r.table_name, 'live.', '');

    IF (v_source - v_target) <> v_quarantined THEN
      RAISE EXCEPTION 'Migration %: source % has % rows, target public.% has % rows, but % rows are quarantined. Delta unaccounted: %',
        r.migration_file, r.table_name, v_source, replace(r.table_name,'live.',''), v_target, v_quarantined, (v_source - v_target - v_quarantined);
    END IF;
  END LOOP;
END $$;

-- ---------------------------------------------------------------------------
-- 2. Global database health check
-- ---------------------------------------------------------------------------
\ir ../../../scripts/db_health_check.sql

-- ---------------------------------------------------------------------------
-- 3. Two-tenant RLS isolation test
-- ---------------------------------------------------------------------------
\ir ../two_tenant_tests.sql

-- ---------------------------------------------------------------------------
-- 4. No orphan failed rows that are not linked to a known migration file
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_orphans bigint;
BEGIN
  SELECT COUNT(*) INTO v_orphans
    FROM public.migration_failed_rows
   WHERE migration_file IS NULL OR migration_file = '';

  IF v_orphans > 0 THEN
    RAISE EXCEPTION 'Found % quarantined rows with no migration_file', v_orphans;
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 5. Report summary
-- ---------------------------------------------------------------------------
SELECT 'migration_row_counts' AS report, COUNT(*) AS rows
  FROM public.migration_row_counts
UNION ALL
SELECT 'migration_failed_rows', COUNT(*)
  FROM public.migration_failed_rows
UNION ALL
SELECT 'failed_by_source_table', COUNT(*)
  FROM public.migration_failed_rows
 GROUP BY source_table;
