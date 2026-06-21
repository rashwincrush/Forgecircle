-- ============================================================================
-- SECURITY FIX: Harden all SECURITY DEFINER function search_paths
-- Description: Prevent SQL injection by ensuring all SECURITY DEFINER functions
--              use safe search_path = 'public, pg_temp' instead of unsafe paths
-- Risk: HIGH - SQL injection vulnerability via mutable search_path
-- ============================================================================

begin;

-- ============================================================================
-- FIX 1: Remove 'auth' from search_path (SQL injection risk)
-- ============================================================================
-- Functions with 'auth' in search_path are vulnerable to injection
-- Change from 'public, auth, pg_temp' to 'public, pg_temp'

DO $$
DECLARE
    func_record RECORD;
    func_identity text;
BEGIN
    FOR func_record IN 
        SELECT oid, proname
        FROM pg_proc 
        WHERE prosecdef = true 
        AND proconfig @> ARRAY['search_path=public, auth, pg_temp']
    LOOP
        func_identity := pg_get_function_identity_arguments(func_record.oid);
        IF func_identity = '' THEN
            EXECUTE format('ALTER FUNCTION %s.%s() SET search_path = ''public, pg_temp''',
                'public',
                func_record.proname
            );
        ELSE
            EXECUTE format('ALTER FUNCTION %s.%s(%s) SET search_path = ''public, pg_temp''',
                'public',
                func_record.proname,
                func_identity
            );
        END IF;
    END LOOP;
END $$;

-- ============================================================================
-- FIX 2: Add 'pg_temp' to functions with only 'public' (prevents breakage)
-- ============================================================================
-- Functions with only 'public' are too narrow and may break if they need
-- temporary tables. Change from 'public' to 'public, pg_temp'

DO $$
DECLARE
    func_record RECORD;
    func_identity text;
BEGIN
    FOR func_record IN 
        SELECT oid, proname
        FROM pg_proc 
        WHERE prosecdef = true 
        AND proconfig @> ARRAY['search_path=public']
        AND NOT (proconfig @> ARRAY['search_path=public, pg_temp'] 
              OR proconfig @> ARRAY['search_path=public, auth, pg_temp']
              OR proconfig @> ARRAY['search_path=pg_catalog'])
    LOOP
        func_identity := pg_get_function_identity_arguments(func_record.oid);
        IF func_identity = '' THEN
            EXECUTE format('ALTER FUNCTION %s.%s() SET search_path = ''public, pg_temp''',
                'public',
                func_record.proname
            );
        ELSE
            EXECUTE format('ALTER FUNCTION %s.%s(%s) SET search_path = ''public, pg_temp''',
                'public',
                func_record.proname,
                func_identity
            );
        END IF;
    END LOOP;
END $$;

-- ============================================================================
-- NOTE: rls_auto_enable kept as 'pg_catalog' (intentional)
-- ============================================================================
-- This is an event trigger function that needs access to pg_catalog system tables
-- for DDL command introspection. It is safe to keep pg_catalog in this context.
-- ALTER FUNCTION public.rls_auto_enable SET search_path = 'public, pg_temp';

-- ============================================================================
-- VALIDATION QUERIES
-- ============================================================================
-- Run these to verify the fixes:
--
-- 1. Check for unsafe search_paths (should return empty):
-- SELECT proname, proconfig FROM pg_proc 
-- WHERE prosecdef = true 
-- AND (proconfig @> ARRAY['search_path=auth'] 
--      OR proconfig @> ARRAY['search_path=net'] 
--      OR proconfig @> ARRAY['search_path=vault'] 
--      OR proconfig @> ARRAY['search_path=extensions']);
--
-- 2. Check for functions with only 'public' (should return empty):
-- SELECT proname, proconfig FROM pg_proc 
-- WHERE prosecdef = true 
-- AND proconfig @> ARRAY['search_path=public'] 
-- AND NOT (proconfig @> ARRAY['search_path=public, pg_temp'] 
--      OR proconfig @> ARRAY['search_path=public, auth, pg_temp']);
--
-- 3. Verify all functions have safe search_path:
-- SELECT proname, proconfig FROM pg_proc 
-- WHERE prosecdef = true 
-- AND NOT (proconfig @> ARRAY['search_path=public, pg_temp'] 
--      OR proconfig @> ARRAY['search_path=pg_catalog']);
-- ============================================================================

commit;
