-- Health patch for CIRCLE-15 Alumni Giving local DB compatibility.
-- Fixes db_health_check failures: auth_rls_initplan, unindexed_fk, anon_executable_sd.

BEGIN;

-- ============================================================================
-- 1. Add missing indexes on foreign-key columns
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_group_campaigns_created_by ON public.group_campaigns(created_by);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_verified_by ON public.campaign_contributions(verified_by);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_reviewed_by ON public.alumni_giving_items(reviewed_by);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_verified_by ON public.alumni_giving_contributions(verified_by);
CREATE INDEX IF NOT EXISTS idx_institution_settings_updated_by ON public.institution_settings(updated_by);

-- ============================================================================
-- 2. Rewrite RLS policies that use direct auth.uid() to use scalar subselect
-- ============================================================================
DO $$
DECLARE
  r RECORD;
  v_qual text;
  v_with_check text;
  v_roles text;
  v_sql text;
BEGIN
  FOR r IN
    SELECT
      p.schemaname,
      p.tablename,
      p.policyname,
      p.permissive,
      p.cmd,
      (SELECT string_agg(quote_ident(x), ', ') FROM unnest(p.roles) x) AS roles_str,
      p.qual,
      p.with_check
    FROM pg_policies p
    WHERE p.schemaname = 'public'
      AND (
        (p.qual ~ 'auth\.uid\(\)' AND p.qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
        OR (p.with_check ~ 'auth\.uid\(\)' AND p.with_check !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
      )
  LOOP
    v_qual := NULLIF(trim(r.qual), '');
    v_with_check := NULLIF(trim(r.with_check), '');

    IF v_qual IS NOT NULL THEN
      v_qual := regexp_replace(v_qual, 'auth\.uid\(\)', '(SELECT auth.uid() AS uid)', 'g');
    END IF;

    IF v_with_check IS NOT NULL THEN
      v_with_check := regexp_replace(v_with_check, 'auth\.uid\(\)', '(SELECT auth.uid() AS uid)', 'g');
    END IF;

    EXECUTE format(
      'DROP POLICY IF EXISTS %I ON %I.%I',
      r.policyname, r.schemaname, r.tablename
    );

    v_sql := format(
      'CREATE POLICY %I ON %I.%I AS %s FOR %s TO %s',
      r.policyname, r.schemaname, r.tablename, r.permissive, r.cmd, r.roles_str
    );

    IF v_qual IS NOT NULL THEN
      v_sql := v_sql || ' USING (' || v_qual || ')';
    END IF;

    IF v_with_check IS NOT NULL THEN
      v_sql := v_sql || ' WITH CHECK (' || v_with_check || ')';
    END IF;

    EXECUTE v_sql;
  END LOOP;
END $$;

-- ============================================================================
-- 3. Revoke anon/PUBLIC execute on Alumni Giving SECURITY DEFINER functions
-- ============================================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prosecdef = true
      AND p.proname LIKE 'alumni_giving%'
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%I(%s) FROM PUBLIC, anon', r.proname, r.args);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%I(%s) TO authenticated', r.proname, r.args);
  END LOOP;
END $$;

COMMIT;
