-- Migration: grant_auth_service_role_all_forgecircle_ssot_functions
-- Date: 2026-07-27
-- Purpose: Ensure authenticated and service_role can execute all functions in
--   the forgecircle_ssot target schema after the drop/recreate pass reset
--   their grants.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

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
