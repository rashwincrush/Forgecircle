-- 017g_fix_rls_auth_uid.sql
-- Rewrite forge RLS policies that use direct auth.uid() so they use an init-plan
-- subquery: (SELECT auth.uid() AS uid).

SET search_path = forge, public;

DO $$
DECLARE
  p RECORD;
  v_qual text;
  v_with_check text;
  v_sql text;
BEGIN
  FOR p IN
    SELECT
      policyname,
      tablename,
      cmd,
      permissive,
      qual,
      with_check,
      array_to_string(roles, ', ') AS role_list
    FROM pg_policies
    WHERE schemaname = 'forge'
      AND (
        (qual ~ 'auth\.uid\(\)' AND qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
        OR (with_check ~ 'auth\.uid\(\)' AND with_check !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
      )
  LOOP
    v_qual := regexp_replace(p.qual, 'auth\.uid\(\)', '(SELECT auth.uid() AS uid)', 'g');
    v_with_check := regexp_replace(p.with_check, 'auth\.uid\(\)', '(SELECT auth.uid() AS uid)', 'g');

    v_sql := format('DROP POLICY IF EXISTS %I ON forge.%I;', p.policyname, p.tablename);
    EXECUTE v_sql;

    v_sql := format(
      'CREATE POLICY %I ON forge.%I %s FOR %s TO %s %s %s',
      p.policyname,
      p.tablename,
      CASE WHEN p.permissive = 'RESTRICTIVE' THEN 'AS RESTRICTIVE' ELSE '' END,
      p.cmd,
      p.role_list,
      CASE WHEN v_qual IS NOT NULL THEN 'USING (' || v_qual || ')' ELSE '' END,
      CASE WHEN v_with_check IS NOT NULL THEN 'WITH CHECK (' || v_with_check || ')' ELSE '' END
    );
    EXECUTE v_sql;
  END LOOP;
END $$;
