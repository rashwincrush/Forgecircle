-- Migration: create_missing_public_enums_for_table_columns
-- Date: 2026-07-27
-- Purpose: Copy public enum types still used as column types in
--   forgecircle_ssot tables into the target schema. This is a prerequisite for
--   converting those columns from public.<enum> to forgecircle_ssot.<enum>.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  r RECORD;
  v_labels text;
  v_created int := 0;
  v_failed text[] := ARRAY[]::text[];
BEGIN
  FOR r IN
    SELECT DISTINCT t.typname AS enum_name
    FROM pg_attribute a
    JOIN pg_type t ON a.atttypid = t.oid
    JOIN pg_namespace n ON t.typnamespace = n.oid
    JOIN pg_class c ON a.attrelid = c.oid
    JOIN pg_namespace cn ON c.relnamespace = cn.oid
    WHERE cn.nspname = 'forgecircle_ssot'
      AND a.attnum > 0
      AND NOT a.attisdropped
      AND c.relkind = 'r'
      AND n.nspname = 'public'
      AND t.typtype = 'e'
      AND NOT EXISTS (
        SELECT 1 FROM pg_type tt JOIN pg_namespace nn ON tt.typnamespace = nn.oid
        WHERE nn.nspname = 'forgecircle_ssot' AND tt.typname = t.typname
      )
    ORDER BY t.typname
  LOOP
    SELECT string_agg(quote_literal(enumlabel), ', ' ORDER BY enumsortorder)
    INTO v_labels
    FROM pg_enum
    WHERE enumtypid = (quote_ident('public') || '.' || quote_ident(r.enum_name))::regtype;

    BEGIN
      EXECUTE 'CREATE TYPE forgecircle_ssot.' || quote_ident(r.enum_name) || ' AS ENUM (' || v_labels || ')';
      v_created := v_created + 1;
    EXCEPTION WHEN OTHERS THEN
      v_failed := array_append(v_failed, r.enum_name || ': ' || SQLERRM);
    END;
  END LOOP;

  RAISE NOTICE 'Created % target enums for table columns. Failed: %', v_created, v_failed;
END $$;
