-- Migration: create_missing_public_enums_in_target
-- Date: 2026-07-27
-- Purpose: Create any public enums referenced by forgecircle_ssot functions in
--   the target schema so those functions can be unqualified to forgecircle_ssot.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  r RECORD;
  v_labels text;
  v_created int := 0;
  v_failed text[] := ARRAY[]::text[];
BEGIN
  FOR r IN
    WITH refs AS (
      SELECT DISTINCT (regexp_matches(p.prosrc, 'public[.]([a-zA-Z_][a-zA-Z0-9_]*)', 'g'))[1] AS ref
      FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
      WHERE n.nspname='forgecircle_ssot' AND p.prosrc ~ 'public[.][a-zA-Z_]'
    )
    SELECT refs.ref
    FROM refs
    JOIN pg_type t ON t.typname = refs.ref
    JOIN pg_namespace n ON t.typnamespace = n.oid
    WHERE n.nspname = 'public'
      AND t.typtype = 'e'
      AND NOT EXISTS (
        SELECT 1 FROM pg_type tt JOIN pg_namespace nn ON tt.typnamespace = nn.oid
        WHERE nn.nspname = 'forgecircle_ssot' AND tt.typname = refs.ref
      )
    ORDER BY refs.ref
  LOOP
    SELECT string_agg(quote_literal(enumlabel), ', ' ORDER BY enumsortorder)
    INTO v_labels
    FROM pg_enum
    WHERE enumtypid = (quote_ident('public') || '.' || quote_ident(r.ref))::regtype;

    BEGIN
      EXECUTE 'CREATE TYPE forgecircle_ssot.' || quote_ident(r.ref) || ' AS ENUM (' || v_labels || ')';
      v_created := v_created + 1;
    EXCEPTION WHEN OTHERS THEN
      v_failed := array_append(v_failed, r.ref);
    END;
  END LOOP;

  RAISE NOTICE 'Created % enums. Failed: %', v_created, v_failed;
END $$;
