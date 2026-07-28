-- ============================================================================
-- B2F / SSOT Incident Response — 2026-07-28
-- Security: close 67 views running as SECURITY DEFINER and lock down public_legacy
-- ============================================================================
--
-- Context:
--   Fresh live scan shows 69 ERROR-level security findings after the SSOT
--   cutover that dropped profiles.role / profiles.is_admin. 67 public views
--   are running as SECURITY DEFINER (view owner privileges, not invoker),
--   public_legacy.admin_user_logins exposes auth.users data, and
--   _phase_d_cutover_manifest has RLS disabled.
--
-- Scope:
--   1. Set security_invoker='on' on every view in the public schema that does
--      not already have it (the canonical RLS-safe pattern used for
--      directory_profiles_base, public_profiles_view_v2, etc.).
--   2. Lock public_legacy down so no app role can read objects in it.
--   3. If _phase_d_cutover_manifest still exists in public, enable RLS and
--      default-deny app roles while preserving postgres / service_role access.
--
-- Reversibility:
--   The public_legacy revokes can be undone by re-granting USAGE/SELECT.
--   View security_invoker can be unset with:
--     ALTER VIEW <name> RESET (security_invoker);
--
-- Verification:
--   Run supabase/scripts/db_health_check.sql after apply.
--   Expected: public_legacy_app_accessible = 0; no views owned-by-privilege.
-- ============================================================================

BEGIN;

-- 1. Enable security_invoker on all public views that are missing it.
--    This converts them from SECURITY DEFINER (owner privilege) to
--    SECURITY INVOKER (caller privilege), so the invoker's RLS policies
--    and grants are respected.
DO $$
DECLARE
  v_view record;
BEGIN
  FOR v_view IN
    SELECT n.nspname AS schema_name,
           c.relname AS view_name
    FROM pg_class c
    JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE c.relkind = 'v'
      AND n.nspname = 'public'
      AND (c.reloptions IS NULL
           OR NOT c.reloptions @> ARRAY['security_invoker=on'])
    ORDER BY c.relname
  LOOP
    EXECUTE format(
      'ALTER VIEW %I.%I SET (security_invoker = ''on'')',
      v_view.schema_name, v_view.view_name
    );
  END LOOP;
END;
$$;

-- 2. Lock down public_legacy. The SSOT cutover should have made it
--    inaccessible to app roles. These revokes enforce that.
REVOKE ALL ON ALL TABLES    IN SCHEMA public_legacy FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public_legacy FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public_legacy FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL ROUTINES  IN SCHEMA public_legacy FROM PUBLIC, anon, authenticated;
REVOKE USAGE ON SCHEMA public_legacy FROM PUBLIC, anon, authenticated;

-- 3. Enable RLS on the Phase-D cutover manifest table if it was left in public.
--    Default-deny authenticated/anon; postgres and service_role bypass RLS.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM pg_class c
    JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE n.nspname = 'public'
      AND c.relname = '_phase_d_cutover_manifest'
      AND c.relkind = 'r'
  ) THEN
    EXECUTE 'ALTER TABLE public._phase_d_cutover_manifest ENABLE ROW LEVEL SECURITY';

    -- Drop any pre-existing app policies so we don't duplicate.
    IF EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public'
        AND tablename = '_phase_d_cutover_manifest'
        AND policyname = 'phase_d_manifest_deny_app'
    ) THEN
      EXECUTE 'DROP POLICY phase_d_manifest_deny_app ON public._phase_d_cutover_manifest';
    END IF;

    EXECUTE format(
      'CREATE POLICY phase_d_manifest_deny_app ON public._phase_d_cutover_manifest '
      'FOR ALL TO authenticated, anon USING (false) WITH CHECK (false)'
    );
  END IF;
END;
$$;

COMMIT;
