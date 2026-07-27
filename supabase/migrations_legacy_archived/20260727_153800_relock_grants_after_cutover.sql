-- Migration: relock_grants_after_cutover
-- Date: 2026-07-27
-- Purpose: After the schema cutover, ensure the new public schema has the
--   correct role privileges and that anon has no direct EXECUTE on functions.

SET LOCAL search_path = 'public', 'public_legacy', 'pg_temp';

-- Schema usage for all app roles on the new public schema
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

-- Allow authenticated/service_role full access to tables/views/sequences.
-- RLS still governs row-level visibility for authenticated; service_role bypasses.
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated, service_role;

-- Default privileges for future objects created under the postgres role
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT ALL ON TABLES TO authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
  GRANT ALL ON SEQUENCES TO authenticated, service_role;

-- Function EXECUTE: remove anon/PUBLIC, keep authenticated/service_role.
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT p.oid, p.oid::regprocedure::text AS func_sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prokind = 'f'
  LOOP
    BEGIN
      EXECUTE 'REVOKE EXECUTE ON FUNCTION ' || r.func_sig || ' FROM anon, PUBLIC';
      EXECUTE 'GRANT EXECUTE ON FUNCTION ' || r.func_sig || ' TO authenticated, service_role';
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Grant adjustment failed for %: %', r.func_sig, SQLERRM;
    END;
  END LOOP;
END $$;
