-- Migration: revoke_anon_public_all_forgecircle_ssot_functions
-- Date: 2026-07-27
-- Purpose: After drop/recreating functions, default PUBLIC grants were
--   reinstated. Revoke EXECUTE from anon and PUBLIC on every function in
--   forgecircle_ssot so the schema passes the anon-executable health checks.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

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
