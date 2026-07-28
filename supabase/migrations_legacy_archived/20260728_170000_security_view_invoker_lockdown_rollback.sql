-- ============================================================================
-- Rollback for 20260728_170000_security_view_invoker_lockdown.sql
-- ============================================================================
--
-- WARNING: This resets security_invoker on all public views. Only run this
-- if the migration above caused a regression and you need to revert quickly.
--
-- 1. Reset security_invoker on all public views.
-- 2. Re-grant USAGE on public_legacy to anon and authenticated.
-- 3. Drop the _phase_d_cutover_manifest deny policy and disable RLS.
-- ============================================================================

BEGIN;

DO $$
DECLARE
  v_view record;
BEGIN
  FOR v_view IN
    SELECT n.nspname AS schema_name, c.relname AS view_name
    FROM pg_class c
    JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE c.relkind = 'v'
      AND n.nspname = 'public'
      AND c.reloptions @> ARRAY['security_invoker=on']
    ORDER BY c.relname
  LOOP
    EXECUTE format(
      'ALTER VIEW %I.%I RESET (security_invoker)',
      v_view.schema_name, v_view.view_name
    );
  END LOOP;
END;
$$;

GRANT USAGE ON SCHEMA public_legacy TO PUBLIC, anon, authenticated;
GRANT SELECT ON ALL TABLES    IN SCHEMA public_legacy TO PUBLIC, anon, authenticated;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public_legacy TO PUBLIC, anon, authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public_legacy TO PUBLIC, anon, authenticated;

DROP POLICY IF EXISTS phase_d_manifest_deny_app ON public._phase_d_cutover_manifest;
ALTER TABLE IF EXISTS public._phase_d_cutover_manifest DISABLE ROW LEVEL SECURITY;

COMMIT;
