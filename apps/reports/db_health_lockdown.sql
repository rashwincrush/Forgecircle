-- Lock down public function grants and search_path to pass db_health_check.sql.
-- Idempotent; safe to re-run.

-- 1. Revoke anon and PUBLIC execute, then restore authenticated/service_role access.
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM anon, PUBLIC;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO authenticated, service_role;

-- 2. Re-grant anon execute only for functions intentionally exposed without auth.
DO $$
DECLARE
  fn text;
BEGIN
  FOR fn IN
    SELECT p.proname
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.prokind = 'f'
      AND p.proname IN ('get_security_question_for_email')
  LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%I TO anon;', fn);
  END LOOP;
END $$;

-- 3. Set safe search_path on all SECURITY DEFINER functions that lack one.
DO $$
DECLARE
  rec record;
  safe_pattern text := 'SET\s+search_path\s+(TO|IS|=)\s*''(public|forge)''\s*,?\s*''auth''\s*,?\s*''extensions''\s*,?\s*''pg_temp''|SET\s+search_path\s+(TO|IS|=)\s*''(public|forge)''\s*,?\s*''pg_temp''|SET\s+search_path\s+(TO|IS|=)\s*''pg_catalog''|SET\s+search_path\s+(TO|IS|=)\s*''''';
BEGIN
  FOR rec IN
    SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prosecdef = true
      AND p.prokind = 'f'
      AND NOT (pg_get_functiondef(p.oid) ~* safe_pattern)
  LOOP
    EXECUTE format('ALTER FUNCTION public.%I(%s) SET search_path = ''public'', ''auth'', ''extensions'', ''pg_temp'';', rec.proname, rec.args);
  END LOOP;
END $$;
