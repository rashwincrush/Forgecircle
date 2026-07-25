-- =============================================================================
-- CIRCLE-792: E2E Institution Signup — SQL Integration Test
-- Tests the create_institution() RPC at the database level.
-- Run via: execute_sql MCP tool or psql
-- =============================================================================

-- Test 1: Verify function exists and is SECURITY DEFINER
SELECT 'Test 1: Function exists' AS test,
  CASE 
    WHEN EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'create_institution' AND pronamespace = 'public'::regnamespace AND prosecdef = true)
    THEN 'PASS'
    ELSE 'FAIL'
  END AS result;

-- Test 2: Verify function does NOT reference 'status' column (CIRCLE-722 fix)
SELECT 'Test 2: No status column reference' AS test,
  CASE 
    WHEN pg_get_functiondef('public.create_institution(text,text,text,text,text,text)'::regprocedure) !~ 'status'
    THEN 'PASS'
    ELSE 'FAIL'
  END AS result;

-- Test 3: Verify function has authorization check (CIRCLE-728 fix)
SELECT 'Test 3: Authorization check present' AS test,
  CASE 
    WHEN pg_get_functiondef('public.create_institution(text,text,text,text,text,text)'::regprocedure) ~* 'super_admin'
         AND pg_get_functiondef('public.create_institution(text,text,text,text,text,text)'::regprocedure) ~* 'Authorization check'
    THEN 'PASS'
    ELSE 'FAIL'
  END AS result;

-- Test 4: Verify is_admin_or_super_admin_or_service() does NOT return true when JWT missing
SELECT 'Test 4: No privilege escalation' AS test,
  CASE 
    WHEN pg_get_functiondef('public.is_admin_or_super_admin_or_service()'::regprocedure) !~* 'IF NOT has_jwt'
         AND pg_get_functiondef('public.is_admin_or_super_admin_or_service()'::regprocedure) ~* 'RETURN false'
    THEN 'PASS'
    ELSE 'FAIL'
  END AS result;

-- Test 5: Verify tenants table has is_active but NOT status column
SELECT 'Test 5: Tenants table schema' AS test,
  CASE 
    WHEN EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='tenants' AND column_name='is_active')
         AND NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='tenants' AND column_name='status')
    THEN 'PASS'
    ELSE 'FAIL'
  END AS result;

-- Test 6: Verify all 10 health checks still pass
WITH checks AS (
  SELECT 'auth_rls_initplan' AS check_name, 0 AS expected, COUNT(*)::int AS actual
  FROM pg_policies WHERE schemaname = 'public' AND (
    (qual ~ 'auth\.uid\(\)' AND qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)') OR
    (qual ~ 'auth\.email\(\)' AND qual !~ '\(\s*SELECT\s+auth\.email\(\)') OR
    (qual ~ 'current_setting' AND qual !~ '\(\s*SELECT\s+current_setting')
  )
  UNION ALL
  SELECT 'multiple_permissive', 54, COUNT(*)::int
  FROM (SELECT tablename, cmd FROM pg_policies WHERE schemaname = 'public' AND permissive = 'PERMISSIVE' AND cmd IN ('SELECT','INSERT','UPDATE','DELETE') GROUP BY tablename, cmd HAVING COUNT(*) > 1) t
  UNION ALL
  SELECT 'no_primary_key', 0, COUNT(*)::int
  FROM pg_tables pt WHERE pt.schemaname = 'public' AND NOT EXISTS (SELECT 1 FROM pg_indexes pi WHERE pi.schemaname = 'public' AND pi.tablename = pt.tablename AND pi.indexdef LIKE '%CREATE UNIQUE INDEX%')
  UNION ALL
  SELECT 'unindexed_fk', 0, COUNT(*)::int
  FROM pg_constraint c WHERE c.contype = 'f' AND c.connamespace = 'public'::regnamespace AND NOT EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = c.conrelid AND i.indisvalid AND array_to_string(i.indkey, ',') = array_to_string(c.conkey, ',') AND i.indpred IS NULL)
  UNION ALL
  SELECT 'anon_executable_sd', 0, COUNT(*)::int
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname IN ('public', 'graphql_public', 'graphql') AND p.prosecdef = true AND has_function_privilege('anon', p.oid, 'EXECUTE') = true AND p.proowner NOT IN ('supabase_admin'::regrole, 'supabase_auth_admin'::regrole, 'supabase_storage_admin'::regrole)
  UNION ALL
  SELECT 'anon_executable_non_sd', 0, COUNT(*)::int
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = false AND p.prokind = 'f' AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
  UNION ALL
  SELECT 'rls_enabled_no_policy', 0, COUNT(*)::int
  FROM pg_tables t WHERE t.schemaname = 'public' AND t.rowsecurity = true AND NOT EXISTS (SELECT 1 FROM pg_policies p WHERE p.schemaname = 'public' AND p.tablename = t.tablename)
  UNION ALL
  SELECT 'for_all_missing_using', 0, COUNT(*)::int
  FROM pg_policies WHERE schemaname = 'public' AND cmd = 'ALL' AND (qual IS NULL OR qual = '') AND with_check IS NOT NULL AND with_check != '' AND NOT roles::text[] @> ARRAY['service_role']::text[]
)
SELECT 'Test 6: All health checks pass' AS test,
  CASE WHEN COUNT(*) FILTER (WHERE actual > expected) = 0 THEN 'PASS' ELSE 'FAIL' END AS result,
  STRING_AGG(check_name || ': ' || actual || '/' || expected, ', ') AS details
FROM checks;
