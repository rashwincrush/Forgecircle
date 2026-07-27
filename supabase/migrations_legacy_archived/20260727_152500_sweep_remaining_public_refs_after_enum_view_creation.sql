-- Migration: sweep_remaining_public_refs_after_enum_view_creation
-- Date: 2026-07-27
-- Purpose: After creating missing public enums, views, and sequence in the
--   target schema, re-run the unqualify and drop/recreate passes, then reset
--   EXECUTE grants so no forgecircle_ssot function is callable by anon/PUBLIC.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

-- 1) Unqualify public.<name> wherever the object now exists in the target schema.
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

  RAISE NOTICE 'Unqualify pass: replaced % public.<name> occurrences. Functions still needing drop/recreate: %', v_replaced_count, v_failed;
END $$;

-- 2) Drop and recreate functions where every public.<name> reference resolves
--    to a target object but CREATE OR REPLACE could not change return/variable
--    types pinned to legacy public OIDs.
DO $$
DECLARE
  fn_rec record;
  ref_rec record;
  v_def text;
  v_drop text;
  v_name text;
  v_exists boolean;
  v_failed text[] := ARRAY[]::text[];
  v_done int := 0;
BEGIN
  FOR fn_rec IN
    WITH fn_refs AS (
      SELECT p.oid AS fn_oid, p.proname AS fn_name,
        (regexp_matches(p.prosrc, 'public[.]([a-zA-Z_][a-zA-Z0-9_]*)', 'g'))[1] AS ref
      FROM pg_proc p
      JOIN pg_namespace n ON p.pronamespace = n.oid
      WHERE n.nspname = 'forgecircle_ssot' AND p.prosrc ~ 'public[.][a-zA-Z_]'
    ),
    ref_status AS (
      SELECT r.fn_oid, r.fn_name, r.ref,
        EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON c.relnamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND c.relname=r.ref) AS table_in_target,
        EXISTS (SELECT 1 FROM pg_type t JOIN pg_namespace n ON t.typnamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND t.typname=r.ref) AS type_in_target,
        EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND p.proname=r.ref) AS function_in_target
      FROM fn_refs r
    ),
    fn_ok AS (
      SELECT fn_oid, fn_name
      FROM ref_status
      GROUP BY fn_oid, fn_name
      HAVING bool_and(table_in_target OR type_in_target OR function_in_target)
    )
    SELECT fn_oid, fn_name FROM fn_ok
    ORDER BY fn_name
  LOOP
    v_def := pg_get_functiondef(fn_rec.fn_oid);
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
      END IF;
    END LOOP;

    v_def := replace(v_def, '__FN_SCHEMA__', 'forgecircle_ssot.');

    v_drop := 'DROP FUNCTION IF EXISTS forgecircle_ssot.' || quote_ident(fn_rec.fn_name) || '(' || pg_get_function_identity_arguments(fn_rec.fn_oid) || ')';

    BEGIN
      EXECUTE v_drop;
      EXECUTE v_def;
      v_done := v_done + 1;
    EXCEPTION WHEN OTHERS THEN
      v_failed := array_append(v_failed, fn_rec.fn_name);
    END;
  END LOOP;

  RAISE NOTICE 'Drop/recreate pass: recreated % functions. Failed: %', v_done, v_failed;
END $$;

-- 3) Re-lock down EXECUTE grants after drop/recreate reinstated defaults.
DO $$
DECLARE
  r RECORD;
  revoked_count int := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.oid::regprocedure::text AS func_sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'forgecircle_ssot'
      AND p.prokind = 'f'
  LOOP
    BEGIN
      EXECUTE 'REVOKE EXECUTE ON FUNCTION ' || r.func_sig || ' FROM anon, PUBLIC';
      revoked_count := revoked_count + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not revoke %: %', r.func_sig, SQLERRM;
    END;
  END LOOP;
  RAISE NOTICE 'Revoked anon+PUBLIC EXECUTE on % forgecircle_ssot functions', revoked_count;
END $$;

DO $$
DECLARE
  r RECORD;
  grant_count int := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.oid::regprocedure::text AS func_sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'forgecircle_ssot'
      AND p.prokind = 'f'
  LOOP
    BEGIN
      EXECUTE 'GRANT EXECUTE ON FUNCTION ' || r.func_sig || ' TO authenticated, service_role';
      grant_count := grant_count + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not grant %: %', r.func_sig, SQLERRM;
    END;
  END LOOP;
  RAISE NOTICE 'Granted authenticated+service_role EXECUTE on % forgecircle_ssot functions', grant_count;
END $$;
