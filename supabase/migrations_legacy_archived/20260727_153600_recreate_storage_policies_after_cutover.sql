-- Migration: recreate_storage_policies_after_cutover
-- Date: 2026-07-27
-- Purpose: After the schema cutover, storage RLS policies still reference the
--   legacy public schema (public_legacy.profiles, public_legacy.app_role_enum,
--   public_legacy.is_admin, etc.). Drop and recreate them so they lock onto the
--   new public schema objects.

SET LOCAL search_path = 'public', 'storage', 'auth', 'extensions', 'pg_temp';

DO $$
DECLARE
  pol RECORD;
  v_cmd text;
  v_roles text;
  v_permissive text;
  v_using text;
  v_withcheck text;
  v_sql text;
  v_done int := 0;
  v_failed text[] := ARRAY[]::text[];
BEGIN
  FOR pol IN
    SELECT p.polname, c.relname AS table_name,
           p.polcmd, p.polpermissive,
           pg_get_expr(p.polqual, p.polrelid) AS using_expr,
           pg_get_expr(p.polwithcheck, p.polrelid) AS withcheck_expr,
           array_to_string(ARRAY(SELECT rolname FROM pg_roles WHERE oid = ANY(p.polroles)), ', ') AS roles
    FROM pg_policy p
    JOIN pg_class c ON p.polrelid = c.oid
    JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE n.nspname = 'storage'
      AND c.relname IN ('objects','buckets')
  LOOP
    v_cmd := CASE pol.polcmd
      WHEN 'r' THEN 'SELECT'
      WHEN 'a' THEN 'INSERT'
      WHEN 'w' THEN 'UPDATE'
      WHEN 'd' THEN 'DELETE'
      WHEN '*' THEN 'ALL'
    END;

    v_permissive := CASE WHEN pol.polpermissive THEN '' ELSE 'AS RESTRICTIVE ' END;
    v_roles := CASE WHEN pol.roles = '' THEN 'TO PUBLIC' ELSE 'TO ' || pol.roles END;

    v_using := CASE WHEN pol.using_expr IS NULL THEN ''
               ELSE 'USING (' || regexp_replace(pol.using_expr, 'public_legacy\.([a-zA-Z_][a-zA-Z0-9_]*)', 'public.\1', 'g') || ')'
               END;

    v_withcheck := CASE WHEN pol.withcheck_expr IS NULL THEN ''
                   ELSE 'WITH CHECK (' || regexp_replace(pol.withcheck_expr, 'public_legacy\.([a-zA-Z_][a-zA-Z0-9_]*)', 'public.\1', 'g') || ')'
                   END;

    v_sql := 'DROP POLICY IF EXISTS ' || quote_ident(pol.polname) || ' ON storage.' || quote_ident(pol.table_name) || ';
' ||
             'CREATE POLICY ' || quote_ident(pol.polname) || ' ON storage.' || quote_ident(pol.table_name) || ' ' ||
             v_permissive || 'FOR ' || v_cmd || ' ' || v_roles || ' ' ||
             v_using || ' ' || v_withcheck;

    BEGIN
      EXECUTE v_sql;
      v_done := v_done + 1;
    EXCEPTION WHEN OTHERS THEN
      v_failed := array_append(v_failed, pol.polname || ': ' || SQLERRM);
    END;
  END LOOP;

  RAISE NOTICE 'Recreated % storage policies. Failed: %', v_done, v_failed;
END $$;
