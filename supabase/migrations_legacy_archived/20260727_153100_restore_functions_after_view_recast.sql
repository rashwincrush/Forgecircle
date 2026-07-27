-- Migration: restore_functions_after_view_recast
-- Date: 2026-07-27
-- Purpose: Restore all forgecircle_ssot functions from the saved definitions
--   after target wrapper views were recast to use forgecircle_ssot enum types.
--   Runs multiple passes, unqualifying public.<name> references to target
--   objects as they become resolvable, and drops/recreates when return types
--   change.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

DO $$
DECLARE
  r RECORD;
  v_def text;
  v_name text;
  v_exists boolean;
  i int;
  v_created int;
  v_total int;
BEGIN
  SELECT COUNT(*) INTO v_total FROM _ssot_function_defs;

  FOR i IN 1..10 LOOP
    v_created := 0;

    FOR r IN
      SELECT func_name, identity_args, def
      FROM _ssot_function_defs
      WHERE NOT is_created
      ORDER BY func_name, identity_args
    LOOP
      v_def := r.def;

      -- Unqualify public.<name> wherever the same object exists in target.
      FOR v_name IN
        SELECT DISTINCT (regexp_matches(v_def, 'public[.]([a-zA-Z_][a-zA-Z0-9_]*)', 'g'))[1]
      LOOP
        v_exists :=
          EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON c.relnamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND c.relname=v_name)
          OR EXISTS (SELECT 1 FROM pg_type t JOIN pg_namespace n ON t.typnamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND t.typname=v_name)
          OR EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid WHERE n.nspname='forgecircle_ssot' AND p.proname=v_name);

        IF v_exists THEN
          v_def := replace(v_def, 'public.' || v_name, v_name);
        END IF;
      END LOOP;

      BEGIN
        EXECUTE 'DROP FUNCTION IF EXISTS forgecircle_ssot.' || quote_ident(r.func_name) || '(' || r.identity_args || ')';
        EXECUTE v_def;
        UPDATE _ssot_function_defs SET is_created = true, last_error = NULL
        WHERE func_name = r.func_name AND identity_args = r.identity_args;
        v_created := v_created + 1;
      EXCEPTION WHEN OTHERS THEN
        UPDATE _ssot_function_defs SET last_error = SQLERRM
        WHERE func_name = r.func_name AND identity_args = r.identity_args;
      END;
    END LOOP;

    RAISE NOTICE 'Pass %: created/restored % functions (remaining %)',
      i, v_created, v_total - (SELECT COUNT(*) FROM _ssot_function_defs WHERE is_created);

    EXIT WHEN (SELECT COUNT(*) FROM _ssot_function_defs WHERE NOT is_created) = 0;
  END LOOP;
END $$;

-- Re-lock EXECUTE grants after function restoration
DO $$
DECLARE
  r RECORD;
  v_func_sig text;
  v_revoked int := 0;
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
      v_revoked := v_revoked + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not revoke %: %', r.func_sig, SQLERRM;
    END;
  END LOOP;
  RAISE NOTICE 'Revoked anon+PUBLIC EXECUTE on % forgecircle_ssot functions', v_revoked;
END $$;

DO $$
DECLARE
  r RECORD;
  v_func_sig text;
  v_granted int := 0;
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
      v_granted := v_granted + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not grant %: %', r.func_sig, SQLERRM;
    END;
  END LOOP;
  RAISE NOTICE 'Granted authenticated+service_role EXECUTE on % forgecircle_ssot functions', v_granted;
END $$;

-- Keep the helper table for the next migration/report; it is dropped in the
-- final cleanup step if desired.
