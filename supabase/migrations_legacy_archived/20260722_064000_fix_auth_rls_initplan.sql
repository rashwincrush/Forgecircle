-- Fix db_health_check auth_rls_initplan: wrap direct auth.uid() calls in
-- scalar subqueries so Postgres treats them as init plans instead of
-- per-row stable function calls.

BEGIN;

DO $$
DECLARE
  r RECORD;
  v_roles      text;
  v_qual       text;
  v_with_check text;
  v_perm       text;
  v_using      text;
  v_with       text;
BEGIN
  FOR r IN
    SELECT tablename, policyname, cmd, permissive, roles, qual, with_check
    FROM pg_policies
    WHERE schemaname = 'public'
      AND (
        (qual ~ 'auth\.uid\(\)' AND qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
        OR (with_check ~ 'auth\.uid\(\)' AND with_check !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
      )
  LOOP
    v_roles      := array_to_string(r.roles, ', ');
    v_qual       := replace(r.qual, 'auth.uid()', '(SELECT auth.uid() AS uid)');
    v_with_check := replace(r.with_check, 'auth.uid()', '(SELECT auth.uid() AS uid)');

    v_perm   := CASE WHEN r.permissive = 'RESTRICTIVE' THEN ' AS RESTRICTIVE' ELSE '' END;
    v_using  := CASE WHEN v_qual IS NOT NULL THEN ' USING (' || v_qual || ')' ELSE '' END;
    v_with   := CASE WHEN v_with_check IS NOT NULL THEN ' WITH CHECK (' || v_with_check || ')' ELSE '' END;

    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
    EXECUTE format(
      'CREATE POLICY %I ON public.%I%s FOR %s TO %s%s%s',
      r.policyname,
      r.tablename,
      v_perm,
      r.cmd,
      v_roles,
      v_using,
      v_with
    );
  END LOOP;
END $$;

COMMIT;
