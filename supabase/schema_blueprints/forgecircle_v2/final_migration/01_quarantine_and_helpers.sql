-- Quarantine and helper objects for V2 final migration pack.
-- These live in the public schema so the migration runner can query them.

-- Failed / orphan rows
CREATE TABLE IF NOT EXISTS public.migration_failed_rows (
  id bigserial PRIMARY KEY,
  migration_file text NOT NULL,
  source_table text NOT NULL,
  source_id text,
  reason text NOT NULL,
  payload jsonb,
  quarantined_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.migration_failed_rows IS
'Quarantined source rows that could not be migrated because a parent, type cast, or tenant reference was missing.';

-- Row-count ledger for before/after parity checks
CREATE TABLE IF NOT EXISTS public.migration_row_counts (
  id bigserial PRIMARY KEY,
  migration_file text NOT NULL,
  table_name text NOT NULL,
  phase text NOT NULL CHECK (phase IN ('before','after')),
  row_count bigint NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now()
);

-- Helper to log counts
CREATE OR REPLACE FUNCTION public.migration_log_count(
  p_migration_file text,
  p_schema_name text,
  p_table_name text,
  p_phase text
) RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  v_count bigint;
BEGIN
  EXECUTE format('SELECT COUNT(*) FROM %I.%I', p_schema_name, p_table_name)
    INTO v_count;
  INSERT INTO public.migration_row_counts (migration_file, table_name, phase, row_count)
  VALUES (p_migration_file, p_schema_name || '.' || p_table_name, p_phase, v_count);
END;
$$;

-- Snapshot pre-migration public table counts so row-count parity can account
-- for seed data or pre-existing target rows.
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT tablename FROM pg_tables
    WHERE schemaname = 'public'
      AND tablename NOT LIKE 'pg_%'
      AND tablename NOT LIKE 'sqlglot_%'
  LOOP
    PERFORM public.migration_log_count('pre_migration', 'public', r.tablename, 'before');
  END LOOP;
END $$;

-- Helper to quarantine an orphan/failed row
CREATE OR REPLACE FUNCTION public.migration_quarantine(
  p_migration_file text,
  p_source_table text,
  p_source_id text,
  p_reason text,
  p_payload jsonb
) RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  INSERT INTO public.migration_failed_rows
    (migration_file, source_table, source_id, reason, payload)
  VALUES
    (p_migration_file, p_source_table, p_source_id, p_reason, p_payload);
END;
$$;
