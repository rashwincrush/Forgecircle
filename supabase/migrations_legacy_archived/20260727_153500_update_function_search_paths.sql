-- Migration: update_function_search_paths
-- Date: 2026-07-27
-- Purpose: After the schema cutover, every function that had a hard-coded
--   search_path referencing forgecircle_ssot or public_legacy must be reset
--   to the new public schema. We set an explicit, safe search_path that
--   covers public, auth, extensions, and pg_temp.

DO $$
DECLARE
  r RECORD;
  v_updated int := 0;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS func_sig
    FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public'
      AND p.proconfig IS NOT NULL
      AND array_to_string(p.proconfig, ',') ILIKE '%forgecircle_ssot%'
  LOOP
    BEGIN
      EXECUTE 'ALTER FUNCTION ' || r.func_sig || ' SET search_path = ''public'', ''auth'', ''extensions'', ''pg_temp''';
      v_updated := v_updated + 1;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Could not update search_path for %: %', r.func_sig, SQLERRM;
    END;
  END LOOP;

  RAISE NOTICE 'Updated search_path for % functions', v_updated;
END $$;
