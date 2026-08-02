-- Migration: 20260730_412200_v1_lockdown_anon_function_grants
-- Purpose: Revoke PUBLIC/anon EXECUTE on admin-only and authenticated-only
--          SECURITY DEFINER functions that were exposing a PostgREST anon
--          attack surface. Grants are preserved for authenticated and
--          service_role. get_security_question_for_email is intentionally
--          excluded because it is the public forgot-password RPC.

BEGIN;

DO $$
DECLARE
  r record;
  v_args text;
BEGIN
  FOR r IN
    SELECT p.proname, p.oid
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prosecdef = true
      AND p.prokind = 'f'
      AND p.proname <> 'get_security_question_for_email'
      AND has_function_privilege('anon', p.oid, 'execute')
  LOOP
    v_args := pg_get_function_identity_arguments(r.oid);
    EXECUTE format('REVOKE ALL ON FUNCTION public.%I(%s) FROM PUBLIC, anon', r.proname, v_args);
  END LOOP;
END;
$$;

-- Two non-SECURITY DEFINER functions also had anon EXECUTE grants; they are
-- internal trigger/helper functions and should never be invoked by anon.
REVOKE ALL ON FUNCTION public.sync_module_template_module() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.trg_profile_capabilities_set_updated_at() FROM PUBLIC, anon;

COMMIT;
