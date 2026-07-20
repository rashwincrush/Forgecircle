-- CIRCLE-22 News module health cleanup
-- Run after local_fix_circle22_news.sql to remove anon EXECUTE grants and pass db_health_check.sql.
-- Date: 2026-07-20

-- Remove direct anon EXECUTE grants from all public functions.
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
          AND has_function_privilege('anon', p.oid, 'EXECUTE')
    LOOP
        EXECUTE 'REVOKE ALL ON FUNCTION ' || r.sig || ' FROM anon';
    END LOOP;
END $$;

-- trg_sync_profile_role is owned by supabase_admin and has a PUBLIC EXECUTE grant.
-- Local postgres role cannot revoke it until ownership is transferred.
ALTER FUNCTION public.trg_sync_profile_role() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_sync_profile_role() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_sync_profile_role() TO authenticated, service_role;
