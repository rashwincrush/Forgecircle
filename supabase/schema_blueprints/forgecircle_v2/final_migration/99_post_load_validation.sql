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
  v_target_before bigint;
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
     WHERE table_name = replace(r.table_name, 'live.', 'public.')
       AND phase = 'after';

    SELECT COALESCE(MAX(row_count), 0) INTO v_target_before
      FROM public.migration_row_counts
     WHERE table_name = replace(r.table_name, 'live.', 'public.')
       AND phase = 'before';

    SELECT COUNT(*) INTO v_quarantined
      FROM public.migration_failed_rows
     WHERE migration_file = r.migration_file
       AND source_table = replace(r.table_name, 'live.', '');

    IF (v_source - v_quarantined) <> (v_target - v_target_before) THEN
      RAISE EXCEPTION 'Migration %: source % has % rows, target public.% gained % rows (before %, after %), but % rows are quarantined. Delta unaccounted: %',
        r.migration_file, r.table_name, v_source, replace(r.table_name,'live.',''), (v_target - v_target_before), v_target_before, v_target, v_quarantined, (v_source - v_quarantined - (v_target - v_target_before));
    END IF;
  END LOOP;
END $$;

-- ---------------------------------------------------------------------------
-- 2. Remove temporary migration/FDW artifacts before health check
-- ---------------------------------------------------------------------------
DROP EXTENSION IF EXISTS postgres_fdw CASCADE;
DROP SCHEMA IF EXISTS live CASCADE;
DROP SCHEMA IF EXISTS live_test_fdw CASCADE;
DROP SCHEMA IF EXISTS live2 CASCADE;

DROP FUNCTION IF EXISTS public.migration_log_count(text,text,text,text);
DROP FUNCTION IF EXISTS public.migration_quarantine(text,text,text,text,jsonb);

-- ---------------------------------------------------------------------------
-- 3. Global database health check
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

-- ---------------------------------------------------------------------------
-- 6. Drop migration-only audit tables
-- ---------------------------------------------------------------------------
DROP TABLE IF EXISTS public.migration_row_counts, public.migration_failed_rows;
