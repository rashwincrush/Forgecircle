-- Migration: drop_defaults_and_alter_target_enum_columns
-- Date: 2026-07-27
-- Purpose: Convert forgecircle_ssot table columns from public.<enum> to
--   forgecircle_ssot.<enum> where the target enum exists. Drops the default
--   before altering (defaults on public enum columns cannot be cast
--   automatically), then restores the default using the target enum.
-- Note: Columns still blocked by constraints, partial indexes, or generated
--   columns will be skipped and reported in the NOTICE output. They require
--   a follow-up migration that drops/recreates those dependencies with target
--   enum casts.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  r RECORD;
  v_literal text;
  v_sql text;
  v_altered int := 0;
  v_failed text[] := ARRAY[]::text[];
BEGIN
  FOR r IN
    SELECT c.relname AS table_name, a.attname AS column_name, t.typname AS enum_name, pg_get_expr(d.adbin, a.attrelid) AS default_expr
    FROM pg_attribute a
    JOIN pg_type t ON a.atttypid = t.oid
    JOIN pg_namespace n ON t.typnamespace = n.oid
    JOIN pg_class c ON a.attrelid = c.oid
    JOIN pg_namespace cn ON c.relnamespace = cn.oid
    LEFT JOIN pg_attrdef d ON a.attrelid = d.adrelid AND a.attnum = d.adnum
    WHERE cn.nspname = 'forgecircle_ssot'
      AND c.relkind = 'r'
      AND a.attnum > 0
      AND NOT a.attisdropped
      AND n.nspname = 'public'
      AND t.typtype = 'e'
      AND EXISTS (
        SELECT 1 FROM pg_type tt JOIN pg_namespace nn ON tt.typnamespace = nn.oid
        WHERE nn.nspname = 'forgecircle_ssot' AND tt.typname = t.typname
      )
    ORDER BY c.relname, a.attname
  LOOP
    BEGIN
      IF r.default_expr IS NOT NULL THEN
        EXECUTE 'ALTER TABLE forgecircle_ssot.' || quote_ident(r.table_name) || ' ALTER COLUMN ' || quote_ident(r.column_name) || ' DROP DEFAULT';
      END IF;

      EXECUTE 'ALTER TABLE forgecircle_ssot.' || quote_ident(r.table_name)
            || ' ALTER COLUMN ' || quote_ident(r.column_name)
            || ' TYPE forgecircle_ssot.' || quote_ident(r.enum_name)
            || ' USING ' || quote_ident(r.column_name) || '::text::forgecircle_ssot.' || quote_ident(r.enum_name);

      IF r.default_expr IS NOT NULL THEN
        v_literal := substring(r.default_expr from '''([^'']+)''');
        IF v_literal IS NOT NULL THEN
          EXECUTE 'ALTER TABLE forgecircle_ssot.' || quote_ident(r.table_name)
                || ' ALTER COLUMN ' || quote_ident(r.column_name)
                || ' SET DEFAULT ' || quote_literal(v_literal) || '::forgecircle_ssot.' || quote_ident(r.enum_name);
        END IF;
      END IF;

      v_altered := v_altered + 1;
    EXCEPTION WHEN OTHERS THEN
      v_failed := array_append(v_failed, r.table_name || '.' || r.column_name || ': ' || SQLERRM);
    END;
  END LOOP;

  RAISE NOTICE 'Altered % columns. Failed: %', v_altered, v_failed;
END $$;
