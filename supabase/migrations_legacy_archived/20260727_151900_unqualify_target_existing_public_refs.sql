-- Migration: unqualify_target_existing_public_refs
-- Date: 2026-07-27
-- Purpose: Remove `public.` schema qualifiers from inside forgecircle_ssot
--   function bodies when the referenced object (table, type, or function) also
--   exists in the target schema. Functions whose return/variable types are
--   pinned to legacy public objects are skipped here and handled by a later
--   drop/recreate migration.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  fn_rec record;
  ref_rec record;
  v_def text;
  v_name text;
  v_exists boolean;
  v_failed text[] := ARRAY[]::text[];
  v_replaced_count int := 0;
BEGIN
  FOR fn_rec IN
    SELECT p.oid AS fn_oid, p.proname AS fn_name
    FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'forgecircle_ssot'
      AND p.prosrc ~ 'public[.][a-zA-Z_]'
  LOOP
    v_def := pg_get_functiondef(fn_rec.fn_oid);
    -- Protect schema-qualified function header so it stays in forgecircle_ssot
    v_def := regexp_replace(v_def, '^(CREATE\s+OR\s+REPLACE\s+FUNCTION\s+)forgecircle_ssot[.]', '\1__FN_SCHEMA__', 'n');

    FOR ref_rec IN
      SELECT DISTINCT (regexp_matches(v_def, 'public[.]([a-zA-Z_][a-zA-Z0-9_]*)', 'g'))[1] AS name
    LOOP
      v_name := ref_rec.name;
      v_exists :=
        EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON c.relnamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND c.relname=v_name)
        OR EXISTS (SELECT 1 FROM pg_type t JOIN pg_namespace n ON t.typnamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND t.typname=v_name)
        OR EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND p.proname=v_name);

      IF v_exists THEN
        v_def := replace(v_def, 'public.' || v_name, v_name);
        v_replaced_count := v_replaced_count + 1;
      END IF;
    END LOOP;

    v_def := replace(v_def, '__FN_SCHEMA__', 'forgecircle_ssot.');

    BEGIN
      EXECUTE v_def;
    EXCEPTION WHEN OTHERS THEN
      v_failed := array_append(v_failed, fn_rec.fn_name);
    END;
  END LOOP;

  RAISE NOTICE 'Replaced % public.<name> occurrences. Functions needing drop/recreate: %', v_replaced_count, v_failed;
END $$;
